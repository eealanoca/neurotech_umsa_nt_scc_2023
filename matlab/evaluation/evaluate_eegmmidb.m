function metrics = evaluate_eegmmidb()
%EVALUATE_EEGMMIDB Test per-subject calibration on independent public EEG.
cfg = project_config();
root = fullfile(cfg.root,'results');
raw = fullfile(cfg.root,'data','raw','EEGMMIDB-1.0.0');
subjects = (1:3:109)';
runs = [4 8 12];
names = ["FC3","FC1","FCZ","FC2","FC4","C3","C1","CZ","C2","C4", ...
    "CP3","CP1","CPZ","CP2","CP4"];
bands = [8 12;12 16;16 24;24 30];
methods = ["Bandpower-LDA","FBCSP-LDA","Tangent LDA"];
rawRows = table();
audit = table();
calibrationMargins = [];
calibrationTruth = [];
for id = subjects'
    cache = cell(numel(runs),1);
    labels = cache;
    for j = 1:numel(runs)
        run = runs(j);
        input = fullfile(raw,sprintf('S%03d',id),sprintf('S%03dR%02d.edf',id,run));
        [cache{j},labels{j},status] = readRun(input,names,bands);
        audit = [audit; table(id,run,status,numel(labels{j}), ...
            'VariableNames',{'Subject','Run','Status','Trials'})]; %#ok<AGROW>
    end
    if any(cellfun(@isempty,labels)), continue; end
    for validationRun = 1:2
        calibrationRun = 3-validationRun;
        fitY = labels{calibrationRun};
        valY = labels{validationRun};
        if min(arrayfun(@(k) nnz(fitY==k),1:2))<2, continue; end
        q = cat(4,cache{calibrationRun},cache{validationRun});
        sample = (1:numel([fitY;valY]))'<=numel(fitY);
        z = covariance_tangent(q,sample);
        v = shrink_lda(z(sample,:),fitY,z(~sample,:),1:2,0.65);
        calibrationMargins = [calibrationMargins;v(:,2)-v(:,1)]; %#ok<AGROW>
        calibrationTruth = [calibrationTruth;valY]; %#ok<AGROW>
    end
    for j = 1:numel(runs)
        trainingRuns = setdiff(1:numel(runs),j,'stable');
        yTrain = vertcat(labels{trainingRuns});
        yTest = labels{j};
        if min(arrayfun(@(k) nnz(yTrain==k),1:2))<2 || any(~ismember(1:2,yTest)), continue; end
        labelsAll = [yTrain;yTest];
        active = cache([trainingRuns j]);
        C = cat(4,active{:});
        fit = (1:numel(labelsAll))'<=numel(yTrain);
        x = {logPower(C),fbcsp_features(C,fit,labelsAll,1:2),covariance_tangent(C,fit)};
        for k = 1:numel(methods)
            z = x{k};
            score = shrink_lda(z(fit,:),yTrain,z(~fit,:),1:2,0.65);
            p = exp(score-max(score,[],2));
            p = p./sum(p,2);
            n = numel(yTest);
            rawRows = [rawRows;table(repmat(methods(k),n,1),repmat(id,n,1), ...
                repmat(runs(j),n,1),(1:n)',yTest,p(:,1),p(:,2),score(:,2)-score(:,1),'VariableNames', ...
                {'Method','Subject','Run','Trial','Cue','Left','Right','Margin'})]; %#ok<AGROW>
        end
    end
end
assert(~isempty(rawRows),'No complete subject contributed eligible motor imagery runs.');
assert(all(audit.Status~="Missing"),'The predeclared public EDF subset is incomplete.');
writetable(audit,fullfile(root,'eegmmidb_audit.csv'));
writetable(rawRows,fullfile(root,'eegmmidb_predictions.csv'));
metrics = table();
subjectStats = table();
for protocol = ["Run-held-out","Final run"]
    selected = rawRows;
    if protocol=="Final run", selected = selected(selected.Run==12,:); end
    posterior = cell(1,numel(methods));
    for k = 1:numel(methods)
        rows = selected(selected.Method==methods(k),:);
        posterior{k} = [rows.Left rows.Right];
        if k==1
            truth = rows.Cue;
            ids = rows.Subject;
            heldKeys = rows(:,{'Subject','Run','Trial'});
        else
            assert(isequal(ids,rows.Subject) && isequal(truth,rows.Cue) && ...
                isequal(heldKeys,rows(:,{'Subject','Run','Trial'})));
        end
    end
    [summary,~,~,~,~,individual] = holdout_score_metrics( ...
        methods,posterior,truth,ids,["Left","Right"]);
    summary.BALower = nan(height(summary),1);
    summary.BAUpper = nan(height(summary),1);
    stream = RandStream('mt19937ar','Seed',cfg.seed);
    for k = 1:height(summary)
        value = individual.BalancedAccuracy(individual.Method==summary.Method(k));
        value = value(isfinite(value));
        draws = value(randi(stream,numel(value),numel(value),4000));
        interval = prctile(mean(draws,1),[2.5 97.5]);
        summary.BALower(k) = interval(1);
        summary.BAUpper(k) = interval(2);
    end
    metrics = [metrics;addvars(summary,repmat(protocol,height(summary),1),'Before',1, ...
        'NewVariableNames','Protocol')]; %#ok<AGROW>
    subjectStats = [subjectStats;addvars(individual,repmat(protocol,height(individual),1), ...
        'Before',1,'NewVariableNames','Protocol')]; %#ok<AGROW>
end
writetable(metrics,fullfile(root,'eegmmidb_metrics.csv'));
writetable(subjectStats,fullfile(root,'eegmmidb_subject_metrics.csv'));
calibrateFinalRun(calibrationMargins,calibrationTruth,rawRows,root);
end

function calibrateFinalRun(margin,truth,rows,root)
assert(~isempty(margin));
grid = exp(linspace(log(0.25),log(128),121));
loss = zeros(size(grid));
for i = 1:numel(grid)
    loss(i) = binaryLoss(margin/grid(i),truth);
end
[minimum,index] = min(loss);
temperature = grid(index);
fit = table(temperature,numel(truth),minimum, ...
    'VariableNames',{'Temperature','CalibrationTrials','CalibrationLogLoss'});
writetable(fit,fullfile(root,'eegmmidb_temperature.csv'));
test = rows(rows.Run==12 & rows.Method=="Tangent LDA",:);
p1 = test.Left;
p2 = 1./(1+exp(-test.Margin/temperature));
p = {[p1 test.Right],[1-p2 p2]};
[m,~,~,~,~,~] = holdout_score_metrics(["Raw tangent LDA","Temperature-scaled tangent LDA"], ...
    p,test.Cue,test.Subject,["Left","Right"]);
m.StableLogLoss = [binaryLoss(test.Margin,test.Cue);binaryLoss(test.Margin/temperature,test.Cue)];
assert(abs(m.SubjectBalancedAccuracy(1)-m.SubjectBalancedAccuracy(2))<1e-12);
writetable(m,fullfile(root,'eegmmidb_final_calibration.csv'));
end

function loss = binaryLoss(margin,truth)
signed = margin.*(2*(truth==2)-1);
loss = mean(max(-signed,0)+log1p(exp(-abs(signed))));
end

function [C,y,status] = readRun(input,names,bands)
C = [];
y = [];
status = "Missing";
if ~isfile(input), return; end
info = edfinfo(input);
fs = info.NumSamples(1)/seconds(info.DataRecordDuration);
keys = regexprep(upper(string(info.SignalLabels)),'[^A-Z0-9]','');
[supported,selected] = ismember(names,keys);
if fs~=160 || ~all(supported) || any(info.NumSamples(selected)~=info.NumSamples(1))
    status = "Montage or rate";
    return
end
[data,annotations] = edfread(input,'DataRecordOutputType','vector');
N = height(data)*info.NumSamples(1);
values = zeros(N,numel(names));
for i = 1:numel(selected)
    records = data.(selected(i));
    values(:,i) = vertcat(records{:});
end
onset = seconds(annotations.Properties.RowTimes);
period = seconds(annotations.Duration);
cue = string(annotations.Annotations);
use = ismember(cue,["T1","T2"]);
C = zeros(numel(names),numel(names),size(bands,1),nnz(use),'single');
y = zeros(nnz(use),1);
accepted = 0;
for i = find(use)'
    first = round(fs*(onset(i)+0.5))+1;
    last = first+3*fs-1;
    if ~isfinite(period(i)) || period(i)<3.5 || last>N || first<1, continue; end
    x = values(first:last,:);
    x = x-mean(x,2);
    if any(~isfinite(x),'all') || any(std(x,0,1)<eps), continue; end
    accepted = accepted+1;
    C(:,:,:,accepted) = window_band_covariance(x,round(1.5*fs),round(0.5*fs),fs,bands);
    y(accepted) = 1+(cue(i)=="T2");
end
C = C(:,:,:,1:accepted);
y = y(1:accepted);
status = "OK";
if ~all(ismember(1:2,y))
    status = "Insufficient cues";
    y = [];
    C = [];
end
end

function x = logPower(C)
ch = size(C,1);
nb = size(C,3);
n = size(C,4);
x = zeros(n,ch*nb);
for b = 1:nb
    f = double(reshape(C(:,:,b,:),ch^2,n));
    x(:,(b-1)*ch+(1:ch)) = log(max(f(1:ch+1:end,:)',1e-12));
end
end
