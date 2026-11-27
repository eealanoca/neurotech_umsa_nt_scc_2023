function summary = run_eeg_baselines(rawRoot,manifest,provenance)
%RUN_EEG_BASELINES Evaluate trial-wise MI with no cross-subject fitting leakage.
cfg = project_config();
if nargin < 3
    provenance = "MILimbEEG-v2";
end
assert(any(provenance==["MILimbEEG-v2","synthetic"]));
trials = manifest(manifest.status=="ok" & manifest.paradigm=="I" & ...
    ismember(manifest.label,cfg.primaryLabels),:);
assert(numel(unique(trials.subject))>=3,'Need at least three eligible subjects.');
protocols = ["inter","loso","intra"];
tasks = {[2 3],[2 3 8]};
splits = cell(1,numel(protocols));
for p = 1:numel(protocols)
    splits{p} = eeg_splits(trials,protocols(p),cfg.primaryLabels,cfg.seed);
end
n = height(trials);
channels = numel(cfg.channels);
nb = size(cfg.bands,1);
durations = cfg.windowSeconds;
diaryDir = fullfile(cfg.root,'results');
if provenance=="synthetic"
    diaryDir = fullfile(diaryDir,'local');
    if ~isfolder(diaryDir), mkdir(diaryDir); end
end
caches = cell(1,numel(durations));
powers = cell(1,numel(durations));
for w = 1:numel(durations)
    caches{w} = zeros(channels,channels,nb,n,'single');
    powers{w} = zeros(n,channels*nb);
end
for i = 1:n
    x = read_milimb_trial(fullfile(rawRoot,trials.relativePath(i)),cfg);
    for w = 1:numel(durations)
        C = window_band_covariance(x,round(cfg.fs*durations(w)), ...
            round(cfg.fs*cfg.hopSeconds),cfg.fs,cfg.bands);
        caches{w}(:,:,:,i) = single(C);
        for b = 1:nb
            powers{w}(i,(b-1)*channels+(1:channels)) = log(max(diag(C(:,:,b)),1e-12));
        end
    end
end
rows = {};
for p = 1:numel(protocols)
    for w = 1:numel(durations)
        for t = 1:numel(tasks)
            classes = tasks{t};
            selected = ismember(trials.label,classes);
            for fold = splits{p}
                train = fold.train & selected;
                test = fold.test & selected;
                if ~any(test) || any(arrayfun(@(c) nnz(train & trials.label==c)<2,classes))
                    continue
                end
                filtered = fbcsp_features(caches{w},train,trials.label,classes);
                methods = ["Bandpower-LDA","FBCSP-LDA"];
                features = {powers{w},filtered};
                for m = 1:numel(methods)
                    f = features{m};
                    scores = shrink_lda(f(train,:),trials.label(train),f(test,:),classes);
                    [~,index] = max(scores,[],2);
                    yhat = reshape(classes(index),[],1);
                    truth = trials.label(test);
                    ids = trials.subject(test);
                    for subject = unique(ids)'
                        own = ids==subject;
                        for a = classes
                            for b = classes
                                count = nnz(own & truth==a & yhat==b);
                                rows{end+1,1} = {protocols(p),durations(w),numel(classes),methods(m),fold.id,subject,a,b,count}; %#ok<AGROW>
                            end
                        end
                    end
                end
            end
        end
    end
end
predictions = cell2table(vertcat(rows{:}),'VariableNames', ...
    {'Protocol','WindowSeconds','ClassCount','Method','Fold','Subject','TrueLabel','PredictedLabel','Count'});
writetable(predictions,fullfile(diaryDir,'eeg_confusion_counts.csv'));
summary = summarize(predictions,cfg.seed);
writetable(summary,fullfile(diaryDir,'eeg_baseline_summary.csv'));
if provenance=="MILimbEEG-v2"
    plot_eeg_baseline(summary,cfg.root);
end
end

function summary = summarize(counts,seed)
names = {'Protocol','WindowSeconds','ClassCount','Method'};
[group,keys] = findgroups(counts(:,[names {'Subject'}]));
recall = splitapply(@balanced,counts.TrueLabel,counts.PredictedLabel,counts.Count,counts.ClassCount,group);
keys.BalancedAccuracy = recall;
[group,summary] = findgroups(keys(:,names));
stream = RandStream('mt19937ar','Seed',seed);
summary.Subjects = zeros(height(summary),1);
summary.BalancedAccuracy = nan(height(summary),1);
summary.BootstrapLower = nan(height(summary),1);
summary.BootstrapUpper = nan(height(summary),1);
for i = 1:height(summary)
    value = keys.BalancedAccuracy(group==i & isfinite(keys.BalancedAccuracy));
    n = numel(value);
    if n==0, continue; end
    b = sort(mean(value(randi(stream,n,n,1000)),1));
    summary.Subjects(i) = n;
    summary.BalancedAccuracy(i) = mean(value);
    summary.BootstrapLower(i) = b(25);
    summary.BootstrapUpper(i) = b(975);
end
end

function value = balanced(y,yp,N,nClasses)
classes = unique(y);
denom = arrayfun(@(c) sum(N(y==c)),classes);
numer = arrayfun(@(c) sum(N(y==c & yp==c)),classes);
value = NaN;
if nnz(denom)>0 && all(denom>0) && numel(classes)==nClasses(1)
    value = mean(numer./denom);
end
end
