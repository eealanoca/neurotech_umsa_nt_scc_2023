function summary = evaluate_milimb_shallow(stage)
%EVALUATE_MILIMB_SHALLOW Train a compact log-power CNN on completed MI trials.
cfg = project_config();
out = fullfile(cfg.root,'results');
modelPath = fullfile(cfg.root,'data','processed','milimb_shallow_locked.mat');
M = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),'TextType','string');
M = M(M.status=="ok" & M.paradigm=="I" & ismember(M.label,cfg.primaryLabels),:);
S = readtable(fullfile(out,'deep_subject_split.csv'),'TextType','string');
[ok,ix] = ismember(M.subject,S.Subject);
assert(all(ok));
M.Split = S.Split(ix);
mirror = [5 4 3 2 1 7 6 8 16 15 14 13 12 11 10 9];
assert(isequal(mirror(mirror),1:16));
lockFile = fullfile(out,'milimb_shallow_lock.csv');
if stage=="develop"
    train = M(M.Split=="train",:);
    valid = M(M.Split=="validation",:);
    count = min(arrayfun(@(c) nnz(train.label==c),cfg.primaryLabels));
    rng(cfg.seed,'twister');
    chosen = false(height(train),1);
    for c = cfg.primaryLabels
        ix = find(train.label==c);
        chosen(ix(randperm(numel(ix),count))) = true;
    end
    [X,y] = inputs(train(chosen,:),cfg);
    [V,truth] = inputs(valid,cfg);
    nets = cell(4,1);
    settings = [13 0;13 1;31 0;31 1];
    prob = zeros(height(valid),3,4);
    for k = 1:4
        kernel = settings(k,1);
        augment = settings(k,2);
        rng(cfg.seed,'twister');
        data = X;
        target = y;
        if augment
            data = cat(4,X,X(mirror,:,:,:));
            opposite = [2;1;3];
            target = [y;opposite(y)];
        end
        layers = [
            imageInputLayer([16 500 1],'Normalization','none')
            convolution2dLayer([1 kernel],6,'Padding','same','Stride',[1 2])
            convolution2dLayer([16 1],10)
            batchNormalizationLayer
            functionLayer(@(a) a.^2,'Name','square')
            averagePooling2dLayer([1 50],'Stride',[1 25])
            functionLayer(@(a) log(a+1e-5),'Name','logpower')
            dropoutLayer(.35)
            fullyConnectedLayer(3)
            softmaxLayer
            classificationLayer];
        opts = trainingOptions('adam','InitialLearnRate',.0015,'L2Regularization',1e-4, ...
            'MaxEpochs',10,'MiniBatchSize',32,'Shuffle','every-epoch', ...
            'Verbose',false,'ExecutionEnvironment','cpu');
        nets{k} = trainNetwork(data,categorical(target),layers,opts);
        prob(:,:,k) = predictTrial(nets{k},V,logical(augment),mirror);
        fprintf('Completed CPU shallow CNN %d/4\n',k);
    end
    grid = table();
    for k = 1:5
        if k==5
            p = mean(prob,3);
            kernel = NaN; augment = NaN;
        else
            p = prob(:,:,k);
            kernel = settings(k,1); augment = settings(k,2);
        end
        m = holdout_score_metrics("Shallow CNN",{p},truth,valid.subject,["Left","Right","Rest"]);
        grid = [grid;table(k,kernel,augment,m.SubjectBalancedAccuracy,m.MacroAUROC,m.LogLoss, ...
            'VariableNames',{'ID','Kernel','Mirror','ValidationSubjectBA','ValidationMacroAUROC','ValidationLogLoss'})]; %#ok<AGROW>
    end
    grid = sortrows(grid,{'ValidationSubjectBA','ValidationMacroAUROC','ValidationLogLoss'}, ...
        {'descend','descend','ascend'});
    summary = grid(1,:);
    if summary.ID<=4
        nets = nets(summary.ID);
        settings = settings(summary.ID,:);
    end
    save(modelPath,'nets','settings');
    writetable(grid,fullfile(out,'milimb_shallow_grid.csv'));
    writetable(summary,lockFile);
elseif stage=="test"
    lock = readtable(lockFile);
    state = load(modelPath);
    if lock.ID<=4
        assert(isequal(state.settings,[lock.Kernel lock.Mirror]));
    else
        assert(numel(state.nets)==4);
    end
    held = M(M.Split=="test",:);
    [X,truth] = inputs(held,cfg);
    p = zeros(height(held),3);
    for k = 1:numel(state.nets)
        p = p+predictTrial(state.nets{k},X,logical(state.settings(k,2)),mirror)/numel(state.nets);
    end
    [summary,perClass,~,~,cm,bySubject] = holdout_score_metrics("Shallow CNN",{p},truth, ...
        held.subject,["Left","Right","Rest"]);
    writetable(summary,fullfile(out,'milimb_shallow_metrics.csv'));
    writetable(perClass,fullfile(out,'milimb_shallow_per_class.csv'));
    writetable(bySubject,fullfile(out,'milimb_shallow_subjects.csv'));
    writematrix(cm{1},fullfile(out,'milimb_shallow_confusion.csv'));
    writetable(table(held.relativePath,held.subject,truth,p(:,1),p(:,2),p(:,3), ...
        'VariableNames',{'Trial','Subject','Cue','Left','Right','Rest'}), ...
        fullfile(out,'milimb_shallow_predictions.csv'));
else
    error('Stage must be develop or test.');
end
end

function [X,y] = inputs(T,cfg)
X = zeros(16,500,1,height(T),'single');
[~,y] = ismember(T.label,cfg.primaryLabels);
for i = 1:height(T)
    a = read_milimb_trial(fullfile(cfg.root,'data','raw',T.relativePath(i)),cfg);
    a = a-mean(a,1);
    a = a-mean(a,2);
    scale = max(median(std(a,0,1)),0.1);
    X(:,:,1,i) = single(max(-6,min(6,a/scale))');
end
end

function p = predictTrial(net,X,augment,mirror)
p = double(predict(net,X,'ExecutionEnvironment','cpu','MiniBatchSize',32));
assert(isequal(string(net.Layers(end).Classes(:)),["1";"2";"3"]));
if augment
    reversed = double(predict(net,X(mirror,:,:,:),'ExecutionEnvironment','cpu','MiniBatchSize',32));
    p = (p+reversed(:,[2 1 3]))/2;
end
end
