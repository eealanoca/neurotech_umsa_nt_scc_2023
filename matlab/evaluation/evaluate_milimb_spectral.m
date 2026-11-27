function output = evaluate_milimb_spectral(stage)
%EVALUATE_MILIMB_SPECTRAL Select a kernel decoder on validation subjects, then test.
cfg = project_config();
results = fullfile(cfg.root,'results');
cache = fullfile(cfg.root,'.work','milimb_spectral_model.mat');
manifest = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),'TextType','string');
T = manifest(manifest.status=="ok" & manifest.paradigm=="I" & ismember(manifest.label,cfg.primaryLabels),:);
split = readtable(fullfile(results,'deep_subject_split.csv'),'TextType','string');
[ok,loc] = ismember(T.subject,split.Subject);
assert(all(ok));
parts = split.Split(loc);
[~,labels] = ismember(T.label,cfg.primaryLabels);
stored = load(fullfile(cfg.root,'data','processed','eegnet_mi.mat'));
switch string(stage)
    case "develop"
        train = parts=="train";
        val = parts=="validation";
        [A,~] = extractFeatures(T(train,:),stored,cfg);
        [V,base] = extractFeatures(T(val,:),stored,cfg);
        y = labels(train);
        ids = T.subject(train);
        subject = T.subject(val);
        truth = labels(val);
        grid = table();
        best = [-inf -inf -inf];
        for descriptor = ["Spectral","Embedding","Spectral+embedding"]
            [z,center,scale] = normalizeTrain(design(A,descriptor));
            zv = applyNormalization(design(V,descriptor),center,scale);
            for kernel = ["Linear","Gaussian"]
                K = kernelMatrix(z,z,kernel);
                Kv = kernelMatrix(zv,z,kernel);
                for penalty = [.005 .05]
                    for decision = ["Direct","Hierarchical"]
                        alpha = fitCoefficients(K,y,ids,penalty,decision);
                        p0 = kernelPosterior(Kv,alpha,decision);
                        for mixing = [0 .5]
                            p = (1-mixing)*p0+mixing*base;
                            [ba,roc,loss] = scoreValidation(p,truth,subject);
                            row = table(descriptor,kernel,penalty,decision,mixing,ba,roc,loss, ...
                                'VariableNames',{'Features','Kernel','Penalty','Decision','EEGNetWeight', ...
                                'ValidationSubjectBA','ValidationMacroAUROC','ValidationBalancedLogLoss'});
                            grid = [grid;row]; %#ok<AGROW>
                            criterion = [ba roc -loss];
                            first = find(criterion~=best,1);
                            if ~isempty(first) && criterion(first)>best(first)
                                best = criterion;
                                lock = row;
                                fit = struct('alpha',alpha,'reference',z,'center',center,'scale',scale);
                                bestProb = p;
                            end
                        end
                    end
                end
            end
        end
        lock.TrainingTrials = nnz(train);
        lock.ValidationTrials = nnz(val);
        lock.TrainingSubjects = numel(unique(ids));
        lock.ValidationSubjects = numel(unique(subject));
        lock.FamilyCandidates = height(grid);
        temperatures = [.5 .75 1 1.5 2 3 5];
        empiricalLoss = zeros(size(temperatures));
        one = sub2ind(size(bestProb),(1:numel(truth))',truth);
        for k=1:numel(temperatures)
            calibrated = applyTemperature(bestProb,temperatures(k));
            empiricalLoss(k) = -mean(log(max(calibrated(one),1e-12)));
        end
        [~,index] = min(empiricalLoss);
        lock.Temperature = temperatures(index);
        [lock.EEGNetValidationBA,~,~] = scoreValidation(base,truth,subject);
        writetable(grid,fullfile(results,'milimb_spectral_grid.csv'));
        writetable(lock,fullfile(results,'milimb_spectral_lock.csv'));
        if ~isfolder(fileparts(cache)), mkdir(fileparts(cache)); end
        save(cache,'fit','lock');
        output = lock;
    case "test"
        selection = load(cache);
        fit = selection.fit;
        lock = selection.lock;
        test = parts=="test";
        held = T(test,:);
        assert(height(held)==435 && numel(unique(held.subject))==11);
        [H,base] = extractFeatures(held,stored,cfg);
        z = applyNormalization(design(H,lock.Features),fit.center,fit.scale);
        K = kernelMatrix(z,fit.reference,lock.Kernel);
        p = kernelPosterior(K,fit.alpha,lock.Decision);
        p = applyTemperature((1-lock.EEGNetWeight)*p+lock.EEGNetWeight*base,lock.Temperature);
        truth = labels(test);
        name = "Spectral/embedding finalist";
        [metrics,perClass,reliability,coverage,C,subjects] = holdout_score_metrics( ...
            name,{p},truth,held.subject,cfg.labels(cfg.primaryLabels));
        [ref,~,~,~,refC,refSubjects] = holdout_score_metrics( ...
            "EEGNet",{base},truth,held.subject,cfg.labels(cfg.primaryLabels));
        assert(isequal(refC{1},readmatrix(fullfile(results,'eegnet_confusion.csv'))));
        assert(isequal(subjects.Subject,refSubjects.Subject));
        stream = RandStream('mt19937ar','Seed',cfg.seed+27);
        n = height(subjects);
        draws = randi(stream,n,n,4000);
        delta = subjects.BalancedAccuracy-refSubjects.BalancedAccuracy;
        ci = prctile(mean(subjects.BalancedAccuracy(draws),1),[2.5 97.5]);
        di = prctile(mean(delta(draws),1),[2.5 97.5]);
        metrics.BALower = ci(1);
        metrics.BAUpper = ci(2);
        metrics.DeltaVsEEGNet = metrics.SubjectBalancedAccuracy-ref.SubjectBalancedAccuracy;
        metrics.DeltaLower = di(1);
        metrics.DeltaUpper = di(2);
        subjects.EEGNetBA = refSubjects.BalancedAccuracy;
        subjects.DeltaVsEEGNet = delta;
        [~,prediction] = max(p,[],2);
        predictions = table(held.sha256,held.subject,truth,prediction,p(:,1),p(:,2),p(:,3), ...
            'VariableNames',{'TrialSHA256','Subject','Cue','Prediction','Left','Right','Rest'});
        writetable(metrics,fullfile(results,'milimb_spectral_metrics.csv'));
        writetable(perClass,fullfile(results,'milimb_spectral_per_class.csv'));
        writetable(subjects,fullfile(results,'milimb_spectral_subjects.csv'));
        writetable(predictions,fullfile(results,'milimb_spectral_predictions.csv'));
        writematrix(C{1},fullfile(results,'milimb_spectral_confusion.csv'));
        writetable(reliability,fullfile(results,'milimb_spectral_calibration.csv'));
        writetable(coverage,fullfile(results,'milimb_spectral_coverage.csv'));
        output = metrics;
    otherwise
        error('Choose develop or test.');
end
disp(output);
end

function [features,posterior] = extractFeatures(T,stored,cfg)
% Inference only through the saved network. Compute chronological window embeddings.
n = height(T);
posterior = zeros(n,3);
[ok,order] = ismember(string(cfg.primaryLabels),string(stored.net.Layers(end).Classes));
assert(all(ok));
root = fullfile(cfg.root,'data','raw');
for start = 1:24:n
    idx = start:min(start+23,n);
    nw = 3;
    X = zeros(16,250,1,nw*numel(idx),'single');
    for j = 1:numel(idx)
        x = read_milimb_trial(fullfile(root,T.relativePath(idx(j))),cfg);
        spec = spectralFeatures(x,cfg.fs);
        if idx(j)==1, features.spectral = zeros(n,numel(spec)); end
        features.spectral(idx(j),:) = spec;
        for w = 1:nw
            segment = x((w-1)*125+(1:250),:);
            X(:,:,1,(j-1)*nw+w) = single((segment-mean(segment,1))');
        end
    end
    X = (X-stored.mu)./stored.sigma;
    a = double(activations(stored.net,X,'pool_separable','OutputAs','rows', ...
        'MiniBatchSize',32,'ExecutionEnvironment','cpu'));
    p = double(predict(stored.net,X,'MiniBatchSize',32,'ExecutionEnvironment','cpu'));
    if start==1, features.embedding = zeros(n,2*size(a,2)); end
    for j = 1:numel(idx)
        selection = (j-1)*nw+(1:nw);
        windows = a(selection,:);
        features.embedding(idx(j),:) = [mean(windows,1) windows(end,:)-windows(1,:)];
        posterior(idx(j),:) = mean(p(selection,order),1);
    end
end
end

function row = spectralFeatures(x,fs)
% Common average and two local sensorimotor contrasts, five overlapping tapers.
x = x-mean(x,2);
x = [x x(:,11)-mean(x(:,[1 6 10 12]),2) x(:,14)-mean(x(:,[5 7 13 15]),2)];
bands = [5 8;8 12;12 16;16 22;22 30;30 40;40 48];
nfft = 256;
L = 250;
taper = 0.5-0.5*cos(2*pi*(0:L-1)'/(L-1));
starts = [1 63 126 188 251];
freq = (0:nfft-1)'*fs/nfft;
power = zeros(size(x,2),size(bands,1),numel(starts));
for w = 1:numel(starts)
    segment = x(starts(w)+(0:L-1),:);
    spectrum = abs(fft((segment-mean(segment,1)).*taper,nfft,1)).^2;
    for b = 1:size(bands,1)
        power(:,b,w) = sum(spectrum(freq>=bands(b,1) & freq<bands(b,2),:),1)';
    end
end
logPower = log(max(power,1e-12));
relative = logPower-log(max(sum(power,2),1e-12));
pooled = mean(relative,3);
change = mean(relative(:,:,4:5),3)-mean(relative(:,:,1:2),3);
left = [1 2 6 9 10 11 12 17];
right = [5 4 7 16 15 14 13 18];
asym = mean(logPower(left,:,:)-logPower(right,:,:),3);
level = mean(mean(logPower,3),1);
row = [pooled(:)' change(:)' asym(:)' level];
end

function x = design(F,descriptor)
switch descriptor
    case "Spectral"
        x = F.spectral;
    case "Embedding"
        x = F.embedding;
    case "Spectral+embedding"
        x = [F.spectral F.embedding];
end
end

function [z,center,scale] = normalizeTrain(x)
center = median(x,1);
scale = 1.4826*median(abs(x-center),1);
scale(scale<1e-8) = 1;
z = applyNormalization(x,center,scale);
end

function z = applyNormalization(x,center,scale)
z = max(-5,min(5,(x-center)./scale));
end

function K = kernelMatrix(A,B,kernel)
dot = A*B'/size(A,2);
switch kernel
    case "Linear"
        K = dot+1;
    case "Gaussian"
        distance = max(0,mean(A.^2,2)+mean(B.^2,2)'-2*dot);
        K = exp(-distance/2);
end
end

function alpha = fitCoefficients(K,y,subjects,lambda,decision)
n = numel(y);
if decision=="Direct"
    Y = double(y==(1:3));
    alpha = solveRidge(K,Y,y,subjects,lambda);
else
    hand = y<3;
    alpha = zeros(n,2);
    alpha(:,1) = solveRidge(K,double(hand),double(hand)+1,subjects,lambda);
    alpha(hand,2) = solveRidge(K(hand,hand),double(y(hand)==2),y(hand),subjects(hand),lambda);
end
end

function alpha = solveRidge(K,Y,group,subjects,lambda)
% Equalize the contributions of available subject/class cells during training.
[~,~,cellId] = unique([subjects group],'rows');
counts = accumarray(cellId,1);
w = 1./counts(cellId);
w = w/mean(w);
K(1:size(K,1)+1:end) = diag(K)+numel(w)*lambda./w;
alpha = K\Y;
end

function p = kernelPosterior(K,alpha,decision)
z = K*alpha;
if decision=="Direct"
    p = exp(4*(z-max(z,[],2)));
    p = p./sum(p,2);
else
    % The binary gate was fit with 1:1 hand/rest weights. Apply 2:1 odds
    % for equal class priors in the resulting three-way competition.
    hand = 1./(1+exp(-4*(z(:,1)-.5)-log(2)));
    right = 1./(1+exp(-4*(z(:,2)-.5)));
    p = [hand.*(1-right) hand.*right 1-hand];
end
end

function p = applyTemperature(p,t)
q = log(max(p,1e-12))/t;
p = exp(q-max(q,[],2));
p = p./sum(p,2);
end

function [ba,auc,loss] = scoreValidation(p,y,subjects)
[~,pred] = max(p,[],2);
[~,~,group] = unique(subjects);
recall = accumarray([group y],double(pred==y),[],@mean,NaN);
ba = mean(mean(recall,2),'omitnan');
aucs = zeros(1,3);
losses = zeros(1,3);
for k=1:3
    positive = y==k;
    n = nnz(positive);
    ranks = tiedrank(p(:,k));
    aucs(k) = (sum(ranks(positive))-n*(n+1)/2)/(n*nnz(~positive));
    losses(k) = -mean(log(max(p(positive,k),1e-12)));
end
auc = mean(aucs);
loss = mean(losses);
end
