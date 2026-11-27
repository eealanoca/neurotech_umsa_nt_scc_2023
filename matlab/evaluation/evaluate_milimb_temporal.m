function summary = evaluate_milimb_temporal(stage)
%EVALUATE_MILIMB_TEMPORAL Validation-locked trial waveform and EEGNet comparison.
cfg = project_config();
out = fullfile(cfg.root,'results');
manifest = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),'TextType','string');
split = readtable(fullfile(out,'deep_subject_split.csv'),'TextType','string');
T = manifest(manifest.status=="ok" & ismember(manifest.label,cfg.primaryLabels),:);
[found,id] = ismember(T.subject,split.Subject);
T = T(found,:);
T.Split = split.Split(id(found));
train = T(T.Split=="train",:);
valid = T(T.Split=="validation" & T.paradigm=="I",:);
[~,y] = ismember(train.label,cfg.primaryLabels);
lockFile = fullfile(out,'milimb_temporal_lock.csv');
if stage=="develop"
    [~,truth] = ismember(valid.label,cfg.primaryLabels);
    x = waveformFeatures(train,cfg);
    z = waveformFeatures(valid,cfg);
    network = eegnetTrialScores(valid,cfg);
    grid = table();
    for name = ["Signed bin means","Multiscale contrasts"]
        for domain = ["Imagery","Imagery + execution"]
            fit = train.paradigm=="I" | (domain=="Imagery + execution" & train.paradigm=="M");
            for shrinkage = [0.25 0.65 0.95]
                waveform = linearPosterior(x,fit,y,z,name,shrinkage);
                for w = [0.25 0.5 0.75 1]
                    p = w*waveform+(1-w)*network;
                    grid = [grid; developmentRow(name,domain,shrinkage,w,p,truth,valid.subject)]; %#ok<AGROW>
                end
            end
        end
    end
    grid = [grid;developmentRow("EEGNet","Imagery",NaN,0,network,truth,valid.subject)];
    grid = sortrows(grid,{'ValidationSubjectBA','ValidationMacroAUROC','ValidationLogLoss'}, ...
        {'descend','descend','ascend'});
    writetable(grid,fullfile(out,'milimb_temporal_grid.csv'));
    summary = grid(1,:);
    writetable(summary,lockFile);
elseif stage=="test"
    lock = readtable(lockFile,'TextType','string');
    held = T(T.Split=="test" & T.paradigm=="I",:);
    [~,truth] = ismember(held.label,cfg.primaryLabels);
    p = zeros(height(held),3);
    if lock.WaveformWeight<1
        p = (1-lock.WaveformWeight)*eegnetTrialScores(held,cfg);
    end
    if lock.WaveformWeight>0
        fit = train.paradigm=="I" | (lock.Domain=="Imagery + execution" & train.paradigm=="M");
        waveform = linearPosterior(waveformFeatures(train,cfg),fit,y,waveformFeatures(held,cfg), ...
            lock.Features,lock.Shrinkage);
        p = p+lock.WaveformWeight*waveform;
    end
    labels = ["Left","Right","Rest"];
    [summary,perClass,~,~,cm,bySubject] = holdout_score_metrics( ...
        "Temporal finalist",{p},truth,held.subject,labels);
    writetable(summary,fullfile(out,'milimb_temporal_metrics.csv'));
    writetable(perClass,fullfile(out,'milimb_temporal_per_class.csv'));
    writetable(bySubject,fullfile(out,'milimb_temporal_subjects.csv'));
    writematrix(cm{1},fullfile(out,'milimb_temporal_confusion.csv'));
    predictions = table(held.relativePath,held.subject,truth,p(:,1),p(:,2),p(:,3), ...
        'VariableNames',{'Trial','Subject','Cue','Left','Right','Rest'});
    writetable(predictions,fullfile(out,'milimb_temporal_predictions.csv'));
else
    error('Stage must be develop or test.');
end
end

function p = eegnetTrialScores(T,cfg)
raw = fullfile(cfg.root,'data','raw');
[X,~,trial] = eeg_trial_windows(T,raw,cfg,2*cfg.fs,cfg.fs);
net = load(fullfile(cfg.root,'data','processed','eegnet_mi.mat'));
[ok,ord] = ismember(string(cfg.primaryLabels),string(net.net.Layers(end).Classes));
assert(all(ok));
s = predict(net.net,(X-net.mu)./net.sigma,'ExecutionEnvironment','cpu','MiniBatchSize',64);
p = zeros(height(T),3);
for c = 1:3
    p(:,c) = accumarray(trial,double(s(:,ord(c))),[],@mean);
end
end

function feature = waveformFeatures(T,cfg)
% The extra channel retains the spatial median removed in the other channels.
n = height(T);
bin = zeros(n,17*10);
contrast = zeros(n,17*4*3*2);
for j = 1:n
    raw = read_milimb_trial(fullfile(cfg.root,'data','raw',T.relativePath(j)),cfg);
    [x,bin(j,:)] = milimb_waveform_traces(raw);
    values = zeros(17,2,4,3);
    scales = [2 8 24];
    for s = 1:numel(scales)
        k = scales(s);
        for q = 1:4
            part = x((q-1)*125+(1:125),:);
            blocks = reshape(part(1:floor(125/(2*k))*2*k,:),k,[],17);
            averages = reshape(mean(blocks,1),[],17);
            detail = averages(2:2:end,:)-averages(1:2:end,:);
            values(:,1,q,s) = mean(detail,1)';
            values(:,2,q,s) = log(1e-3+mean(detail.^2,1))';
        end
    end
    contrast(j,:) = values(:)';
end
feature = {bin,contrast};
end

function p = linearPosterior(x,fit,y,z,name,shrinkage)
index = 1+(name=="Multiscale contrasts");
x = x{index}(fit,:);
[s,model] = shrink_lda(x,y(fit),z{index},1:3,shrinkage);
% The training dispersion sets logit units before mixing with EEGNet.
trainScore = ((x-model.center)./model.scale)*model.weights+model.bias;
scale = max(sqrt(mean(var(trainScore-mean(trainScore,2),0,1))),1e-8);
s = (s-max(s,[],2))/scale;
p = exp(s);
p = p./sum(p,2);
end

function row = developmentRow(name,domain,shrinkage,weight,p,truth,ids)
m = holdout_score_metrics("development",{p},truth,ids,["Left","Right","Rest"]);
row = table(name,domain,shrinkage,weight,m.SubjectBalancedAccuracy,m.MacroAUROC,m.LogLoss, ...
    'VariableNames',{'Features','Domain','Shrinkage','WaveformWeight','ValidationSubjectBA', ...
    'ValidationMacroAUROC','ValidationLogLoss'});
end
