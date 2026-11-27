function export_bench_decoder()
%EXPORT_BENCH_DECODER Fit a portable LDA on the deep-training subject pool.
cfg = project_config();
root = fullfile(cfg.root,'data','raw');
trials = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),'TextType','string');
trials = trials(trials.status=="ok" & trials.paradigm=="I" & ismember(trials.label,cfg.primaryLabels),:);
ids = unique(trials.subject);
stream = RandStream('mt19937ar','Seed',cfg.seed);
ids = ids(randperm(stream,numel(ids)));
n = floor(numel(ids)/5);
trials = trials(ismember(trials.subject,ids(2*n+1:end)),:);
feat = zeros(height(trials),32);
for i = 1:height(trials)
    feat(i,:) = features(read_milimb_trial(fullfile(root,trials.relativePath(i)),cfg),cfg);
end
t = (0:cfg.trialRows-1)'/cfg.fs;
phase = (0:15)*0.18;
synthetic = 8*sin(2*pi*10*t+phase)+4*cos(2*pi*21*t-phase);
[scores,core] = shrink_lda(feat,trials.label,features(synthetic,cfg),cfg.primaryLabels);
out = fullfile(cfg.root,'deployment','raspberry_pi');
fid = fopen(fullfile(out,'bandpower-model.csv'),'w');
assert(fid>=0);
fprintf(fid,'%.17g,%.17g,%.17g\n',core.bias);
fprintf(fid,'%.17g,%.17g,%.17g,%.17g,%.17g\n',[core.center' core.scale' core.weights]');
fclose(fid);
writematrix(scores,fullfile(out,'fixture-lda-scores.csv'));
export_supervisor_fixture(out);
end

function f = features(x,cfg)
C = window_band_covariance(x,2*cfg.fs,round(cfg.hopSeconds*cfg.fs),cfg.fs,cfg.bands);
f = log(max([diag(C(:,:,1));diag(C(:,:,2))],1e-12))';
end

function export_supervisor_fixture(out)
cfg = project_config();
n = 23;
input = repmat([ones(1,11) 0.9 0 1 0 1 0 0 1],n,1);
input(6:16,15) = 1;
input(7,13) = 0.6;
input(10,19) = 0;
input(11,12) = 0.58;
input(13,16) = 0;
input(15,17) = 1;
input(16:17,18) = 1;
input(23,15) = 1;
writematrix(input,fullfile(out,'fixture-input.csv'));
writematrix([cfg.supervisor cfg.sampleTime],fullfile(out,'settings.csv'));
reference = zeros(n,14);
s = [zeros(11,1);1;0];
for i = 1:n
    [s,mode,enable] = supervisor_step(input(i,:)',s,cfg.supervisor,cfg.sampleTime);
    reference(i,:) = [i mode double(enable) s(1:11)'];
end
writematrix(reference,fullfile(out,'fixture-supervisor-output.csv'));
end
