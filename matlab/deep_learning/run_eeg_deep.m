function summary = run_eeg_deep(rawRoot,manifest,maxEpochs)
%RUN_EEG_DEEP Fit compact CPU networks using a predefined subject holdout.
cfg = project_config();
if nargin < 3
    maxEpochs = 8;
end
trials = manifest(manifest.status=="ok" & manifest.paradigm=="I" & ...
    ismember(manifest.label,cfg.primaryLabels),:);
ids = unique(trials.subject);
assert(numel(ids)>=10);
stream = RandStream('mt19937ar','Seed',cfg.seed);
ids = ids(randperm(stream,numel(ids)));
nHold = floor(numel(ids)/5);
train = trials(ismember(trials.subject,ids(2*nHold+1:end)),:);
valid = trials(ismember(trials.subject,ids(nHold+1:2*nHold)),:);
test = trials(ismember(trials.subject,ids(1:nHold)),:);
classes = cfg.primaryLabels;
maxTrain = min(arrayfun(@(c) nnz(train.label==c),classes));
use = false(height(train),1);
for c = classes
    rows = find(train.label==c);
    use(rows(randperm(stream,numel(rows),maxTrain))) = true;
end
train = train(use,:);
parts = table(sort(ids(:)),strings(numel(ids),1),'VariableNames',{'Subject','Split'});
parts.Split(ismember(parts.Subject,train.subject)) = "train";
parts.Split(ismember(parts.Subject,valid.subject)) = "validation";
parts.Split(ismember(parts.Subject,test.subject)) = "test";
writetable(parts,fullfile(cfg.root,'results','deep_subject_split.csv'));
samples = 2*cfg.fs;
hop = cfg.fs;
[X,Y] = loadWindows(train,rawRoot,cfg,samples,hop);
[Xv,Yv] = loadWindows(valid,rawRoot,cfg,samples,hop);
[Xt,~,trialIndex,endSample] = loadWindows(test,rawRoot,cfg,samples,hop);
mu = mean(X,[2 3 4]);
sigma = max(std(reshape(X,16,[]),0,2),single(0.01));
X = (X-mu)./sigma;
Xv = (Xv-mu)./sigma;
Xt = (Xt-mu)./sigma;
methods = ["EEGNet","TCN"];
summary = table();
output = fullfile(cfg.root,'data','processed');
for kind = methods
    rng(cfg.seed,'twister');
    layers = eeg_layers(kind,numel(cfg.channels),samples,numel(classes));
    options = trainingOptions('adam','MaxEpochs',maxEpochs,'MiniBatchSize',32, ...
        'InitialLearnRate',0.002,'L2Regularization',1e-4, ...
        'Shuffle','every-epoch','ExecutionEnvironment','cpu','Verbose',false, ...
        'ValidationData',{Xv,Yv},'ValidationFrequency',max(1,floor(numel(Y)/32)), ...
        'ValidationPatience',3,'OutputNetwork','best-validation-loss');
    [net,info] = trainNetwork(X,Y,layers,options);
    labels = string(net.Layers(end).Classes);
    [present,order] = ismember(string(classes),labels);
    assert(all(present));
    post = predict(net,Xt,'MiniBatchSize',64,'ExecutionEnvironment','cpu');
    post = post(:,order);
    trialPosterior = zeros(height(test),numel(classes));
    for i = 1:numel(classes)
        trialPosterior(:,i) = accumarray(trialIndex,double(post(:,i)),[height(test),1],@mean);
    end
    [~,predicted] = max(trialPosterior,[],2);
    decoded = reshape(classes(predicted),[],1);
    subjectBA = nan(nHold,1);
    allRecall = nan(nHold,numel(classes));
    for i = 1:nHold
        subject = test.subject==ids(i);
        for j = 1:numel(classes)
            selected = subject & test.label==classes(j);
            if any(selected)
                allRecall(i,j) = mean(decoded(selected)==classes(j));
            end
        end
        subjectBA(i) = mean(allRecall(i,:));
    end
    count = zeros(numel(classes));
    for i = 1:numel(classes)
        for j = 1:numel(classes)
            count(i,j) = nnz(test.label==classes(i) & decoded==classes(j));
        end
    end
    writematrix(count,fullfile(cfg.root,'results',lower(kind)+"_confusion.csv"));
    curves = table((1:numel(info.TrainingLoss))',info.TrainingLoss(:),info.ValidationLoss(:), ...
        'VariableNames',{'Iteration','TrainingLoss','ValidationLoss'});
    writetable(curves,fullfile(cfg.root,'results',lower(kind)+"_learning_curve.csv"));
    trainCount = height(train);
    validCount = height(valid);
    testCount = height(test);
    accuracy = mean(decoded==test.label);
    available = subjectBA(isfinite(subjectBA));
    bootStream = RandStream('mt19937ar','Seed',cfg.seed);
    boot = sort(mean(available(randi(bootStream,numel(available),numel(available),1000)),1));
    parameters = countParameters(net);
    summary = [summary;table(kind,trainCount,validCount,testCount,numel(available), ...
        mean(available),boot(25),boot(975),accuracy,parameters,'VariableNames', ...
        {'Method','TrainingTrials','ValidationTrials','TestTrials','TestSubjects', ...
        'BalancedAccuracy','BootstrapLower','BootstrapUpper','PooledAccuracy','TrainableParameters'})]; %#ok<AGROW>
    bySubject = table(reshape(ids(1:nHold),[],1),subjectBA,allRecall(:,1),allRecall(:,2),allRecall(:,3), ...
        'VariableNames',{'Subject','BalancedAccuracy','RecallLeft','RecallRight','RecallRest'});
    writetable(bySubject,fullfile(cfg.root,'results',lower(kind)+"_subjects.csv"));
    save(fullfile(output,lower(kind)+"_mi.mat"),'net','mu','sigma','classes');
    if kind=="EEGNet"
        posterior = table(test.subject(trialIndex),test.run(trialIndex), ...
            test.label(trialIndex),test.precedingTask(trialIndex),test.repeat(trialIndex),endSample/cfg.fs, ...
            post(:,1),post(:,2),post(:,3),'VariableNames', ...
            {'Subject','Run','Label','PrecedingTask','Repeat','WindowEndSeconds','Left','Right','Rest'});
        writetable(posterior,fullfile(cfg.root,'results','local_eegnet_posterior.csv'));
    end
end
writetable(summary,fullfile(cfg.root,'results','eeg_deep_summary.csv'));
end

function [X,Y,trialIndex,endSample] = loadWindows(list,root,cfg,samples,hop)
starts = 1:hop:(cfg.trialRows-samples+1);
count = numel(starts);
X = zeros(numel(cfg.channels),samples,1,height(list)*count,'single');
trialIndex = repelem((1:height(list))',count);
endSample = repmat((starts+samples-1)',height(list),1);
for i = 1:height(list)
    signal = read_milimb_trial(fullfile(root,list.relativePath(i)),cfg);
    for j = 1:count
        first = starts(j);
        window = signal(first:first+samples-1,:);
        X(:,:,1,(i-1)*count+j) = single((window-mean(window,1))');
    end
end
Y = categorical(list.label(trialIndex));
end

function n = countParameters(net)
n = 0;
for i = 1:numel(net.Layers)
    layer = net.Layers(i);
    for name = ["Weights","Bias","Scale","Offset"]
        if isprop(layer,name)
            n = n+numel(layer.(name));
        end
    end
end
end
