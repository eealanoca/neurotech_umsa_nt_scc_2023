function metrics = evaluate_decoder_revision()
%EVALUATE_DECODER_REVISION Lock a spatial model on validation, then test once.
cfg = project_config();
root = fullfile(cfg.root,'results');
manifest = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),'TextType','string');
groups = readtable(fullfile(root,'deep_subject_split.csv'),'TextType','string');
classes = cfg.primaryLabels;
T = manifest(manifest.status=="ok" & manifest.paradigm=="I" & ismember(manifest.label,classes),:);
[found,group] = ismember(T.subject,groups.Subject);
assert(all(found));
training = groups.Split(group)=="train";
validation = groups.Split(group)=="validation";
test = groups.Split(group)=="test";
assert(all(training|validation|test) && ~any(training&validation) && ...
    ~any(training&test) && ~any(validation&test));
[~,y] = ismember(T.label,classes);
dev = training|validation;
[A,featureLabels] = datasetCovariances(T,dev,cfg);
fit = training(dev);
val = validation(dev);
labelsDev = y(dev);
subjectsDev = T.subject(dev);
% Candidates are confined to train/validation, including the spatial transform.
montages = {1:16,[6 7 8 10 11 12 13 14 15]};
families = ["bandpower","FBCSP","tangent","tangent+bandpower"];
penalties = [0.20 0.55 0.85];
results = cell(0,1);
for m = 1:numel(montages)
    C = A(montages{m},montages{m},:,:);
    power = logPower(C);
    tangent = covariance_tangent(C,fit);
    csp = fbcsp_features(C,fit,labelsDev,1:3);
    features = {power,csp,tangent,[tangent power]};
    for f = 1:numel(families)
        for s = penalties
            x = features{f};
            scores = shrink_lda(x(fit,:),labelsDev(fit),x(val,:),1:3,s);
            [p,temperature] = calibratedProbabilities(scores,labelsDev(val));
            one = holdout_score_metrics("candidate",{p},labelsDev(val),subjectsDev(val),cfg.labels(classes));
            score = one.SubjectBalancedAccuracy;
            results{end+1,1} = table(m,f,families(f),s,temperature,score,one.MacroAUROC,one.LogLoss, ...
                'VariableNames',{'MontageIndex','FamilyIndex','Family','Shrinkage','Temperature', ...
                'ValidationSubjectBA','ValidationMacroAUROC','ValidationLogLoss'}); %#ok<AGROW>
        end
    end
end
validationGrid = vertcat(results{:});
[~,order] = sortrows([-validationGrid.ValidationSubjectBA,-validationGrid.ValidationMacroAUROC, ...
    validationGrid.ValidationLogLoss],[1 2 3]);
selected = validationGrid(order(1),:);
montageNames = ["full";"sensorimotor"];
selected.Montage = montageNames(selected.MontageIndex);
selected.BandsHz = featureLabels;
writetable(validationGrid,fullfile(root,'eeg_revision_validation_grid.csv'));
% Write the decision rule and fitted temperature before constructing test features.
writetable(selected,fullfile(root,'eeg_revision_locked_model.csv'));
clear A C csp tangent power features
[A,~] = datasetCovariances(T,training|test,cfg);
active = training|test;
fit = training(active);
scoreRows = test(active);
C = A(montages{selected.MontageIndex},montages{selected.MontageIndex},:,:);
labelsActive = y(active);
switch selected.Family
    case "bandpower"
        x = logPower(C);
    case "FBCSP"
        x = fbcsp_features(C,fit,labelsActive,1:3);
    case "tangent"
        x = covariance_tangent(C,fit);
    case "tangent+bandpower"
        x = [covariance_tangent(C,fit) logPower(C)];
end
score = shrink_lda(x(fit,:),labelsActive(fit),x(scoreRows,:),1:3,selected.Shrinkage);
P = softmaxRows(score/selected.Temperature);
[metrics,perClass,~,~,confusion,bySubject] = holdout_score_metrics( ...
    "Validation-selected spatial LDA",{P},y(test),T.subject(test),cfg.labels(classes));
baseline = readtable(fullfile(root,'eeg_holdout_subject_metrics.csv'),'TextType','string');
baseline = baseline(baseline.Method=="EEGNet",:);
[matched,idx] = ismember(bySubject.Subject,baseline.Subject);
assert(all(matched));
d = bySubject.BalancedAccuracy-baseline.BalancedAccuracy(idx);
d = d(isfinite(d));
stream = RandStream('mt19937ar','Seed',cfg.seed+17);
bootstrap = mean(d(randi(stream,numel(d),numel(d),4000)),1);
ci = prctile(bootstrap,[2.5 97.5]);
metrics.DeltaVsEEGNet = mean(d);
metrics.DeltaLower = ci(1);
metrics.DeltaUpper = ci(2);
writetable(metrics,fullfile(root,'eeg_revision_holdout.csv'));
writetable(perClass,fullfile(root,'eeg_revision_per_class.csv'));
writetable(bySubject,fullfile(root,'eeg_revision_subjects.csv'));
writematrix(confusion{1},fullfile(root,'eeg_revision_confusion.csv'));
end

function [A,description] = datasetCovariances(T,mask,cfg)
bands = [7 12;12 18;18 24;24 32;32 45];
description = "7-12, 12-18, 18-24, 24-32, 32-45";
T = T(mask,:);
A = zeros(16,16,size(bands,1),height(T),'single');
raw = fullfile(cfg.root,'data','raw');
for j = 1:height(T)
    x = read_milimb_trial(fullfile(raw,T.relativePath(j)),cfg);
    A(:,:,:,j) = window_band_covariance(x,2*cfg.fs,cfg.fs,cfg.fs,bands);
end
end

function x = logPower(C)
channels = size(C,1);
trials = size(C,4);
bands = size(C,3);
x = zeros(trials,channels*bands);
for b = 1:bands
    flat = double(reshape(C(:,:,b,:),channels^2,trials));
    x(:,(b-1)*channels+(1:channels)) = log(max(flat(1:channels+1:end,:)',1e-12));
end
end

function [p,temperature] = calibratedProbabilities(scores,y)
grid = [0.55 0.75 1 1.35 1.8 2.5 3.5 5];
linear = sub2ind(size(scores),(1:numel(y))',y);
classCount = accumarray(y,1,[size(scores,2) 1]);
weights = 1./(numel(classCount)*classCount(y));
loss = zeros(size(grid));
for j = 1:numel(grid)
    p = softmaxRows(scores/grid(j));
    loss(j) = -sum(weights.*log(max(p(linear),1e-12)));
end
[~,i] = min(loss);
temperature = grid(i);
p = softmaxRows(scores/temperature);
end

function p = softmaxRows(score)
score = exp(score-max(score,[],2));
p = score./sum(score,2);
end
