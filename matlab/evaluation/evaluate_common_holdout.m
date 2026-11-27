function metrics = evaluate_common_holdout()
%EVALUATE_COMMON_HOLDOUT Compare trained decoders on the same 435 test trials.
cfg = project_config();
results = fullfile(cfg.root,'results');
raw = fullfile(cfg.root,'data','raw');
manifest = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),'TextType','string');
splits = readtable(fullfile(results,'deep_subject_split.csv'),'TextType','string');
classes = cfg.primaryLabels;
trials = manifest(manifest.status=="ok" & manifest.paradigm=="I" & ismember(manifest.label,classes),:);
ids = unique(trials.subject);
stream = RandStream('mt19937ar','Seed',cfg.seed);
ids = ids(randperm(stream,numel(ids)));
n = floor(numel(ids)/5);
train = ismember(trials.subject,ids(2*n+1:end));
test = ismember(trials.subject,ids(1:n));
assert(isequal(sort(unique(trials.subject(test))),sort(splits.Subject(splits.Split=="test"))));
count = min(arrayfun(@(c) nnz(train & trials.label==c),classes));
chosen = false(height(trials),1);
for c = classes
    rows = find(train & trials.label==c);
    chosen(rows(randperm(stream,numel(rows),count))) = true;
end
trials = trials(test | chosen,:);
train = ismember(trials.subject,ids(2*n+1:end));
test = ~train;
held = trials(test,:);
samples = 2*cfg.fs;
[C,band] = classicalFeatures(trials,raw,cfg,samples);
csp = fbcsp_features(C,train,trials.label,classes);
features = {band,csp};
methods = ["Bandpower-LDA","FBCSP-LDA","EEGNet","TCN"];
posterior = cell(1,4);
for i = 1:2
    x = features{i};
    scores = shrink_lda(x(train,:),trials.label(train),x(test,:),classes);
    values = exp(scores-max(scores,[],2));
    posterior{i} = values./sum(values,2);
end
[X,~,trialIndex] = eeg_trial_windows(held,raw,cfg,samples,cfg.fs);
for i = 3:4
    stored = load(fullfile(cfg.root,'data','processed',lower(methods(i))+"_mi.mat"));
    assert(isequal(classes,stored.classes));
    labels = string(stored.net.Layers(end).Classes);
    [present,order] = ismember(string(classes),labels);
    assert(all(present));
    scores = double(predict(stored.net,(X-stored.mu)./stored.sigma, ...
        'MiniBatchSize',64,'ExecutionEnvironment','cpu'));
    posterior{i} = zeros(height(held),numel(classes));
    for j = 1:numel(classes)
        posterior{i}(:,j) = accumarray(trialIndex,scores(:,order(j)),[],@mean);
    end
    [~,prediction] = max(posterior{i},[],2);
    counts = accumarray([classIndex(held.label,classes),prediction],1,[3 3]);
    assert(isequal(counts,readmatrix(fullfile(results,lower(methods(i))+"_confusion.csv"))), ...
        'Re-scoring a saved network differs from the original test confusion counts.');
end
[metrics,perClass,reliability,coverage,confusion,subject] = holdout_score_metrics( ...
    methods,posterior,classIndex(held.label,classes),held.subject,cfg.labels(classes));
writetable(metrics,fullfile(results,'eeg_holdout_metrics.csv'));
writetable(perClass,fullfile(results,'eeg_holdout_per_class.csv'));
writetable(reliability,fullfile(results,'eeg_holdout_calibration.csv'));
writetable(coverage,fullfile(results,'eeg_holdout_coverage.csv'));
writetable(subject,fullfile(results,'eeg_holdout_subject_metrics.csv'));
plot_holdout_evidence(methods,confusion,reliability,coverage,subject,cfg);
end

function index = classIndex(y,classes)
[found,index] = ismember(y,classes);
assert(all(found));
end

function [C,band] = classicalFeatures(trials,raw,cfg,samples)
c = numel(cfg.channels);
b = size(cfg.bands,1);
C = zeros(c,c,b,height(trials),'single');
band = zeros(height(trials),c*b);
for i = 1:height(trials)
    x = read_milimb_trial(fullfile(raw,trials.relativePath(i)),cfg);
    value = window_band_covariance(x,samples,cfg.fs,cfg.fs,cfg.bands);
    C(:,:,:,i) = value;
    for j = 1:b
        band(i,(j-1)*c+(1:c)) = log(max(diag(value(:,:,j)),1e-12));
    end
end
end
