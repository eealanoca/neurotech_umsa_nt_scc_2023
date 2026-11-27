function model = export_milimb_waveform()
%EXPORT_MILIMB_WAVEFORM Package the validation-selected offline waveform readout.
cfg = project_config();
out = fullfile(cfg.root,'results');
lock = readtable(fullfile(out,'milimb_temporal_lock.csv'),'TextType','string');
assert(lock.Features=="Signed bin means" && lock.Domain=="Imagery + execution" && lock.WaveformWeight==1);
split = readtable(fullfile(out,'deep_subject_split.csv'),'TextType','string');
M = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),'TextType','string');
M = M(M.status=="ok" & ismember(M.label,cfg.primaryLabels) & ...
    ismember(M.paradigm,["I","M"]) & ismember(M.subject,split.Subject(split.Split=="train")),:);
x = zeros(height(M),170);
for i = 1:height(M)
    raw = read_milimb_trial(fullfile(cfg.root,'data','raw',M.relativePath(i)),cfg);
    [~,x(i,:)] = milimb_waveform_traces(raw);
end
[~,y] = ismember(M.label,cfg.primaryLabels);
[trainScore,model] = shrink_lda(x,y,x,1:3,lock.Shrinkage);
model.logitScale = max(sqrt(mean(var(trainScore-mean(trainScore,2),0,1))),1e-8);
model.channels = cfg.channels;
model.classes = cfg.labels(cfg.primaryLabels);
model.samplingRate = cfg.fs;
save(fullfile(cfg.root,'data','processed','milimb_waveform_lda.mat'),'model');
end
