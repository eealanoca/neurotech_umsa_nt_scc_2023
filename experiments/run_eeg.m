function run_eeg(which)
%RUN_EEG Run audited offline EEG experiments.
cfg = startup_neuroprosthesis();
if nargin < 1, which = "all"; end
raw = fullfile(cfg.root,'data','raw');
path = fullfile(cfg.root,'data','manifests','milimb_trials.csv');
if string(which)=="audit" || ~isfile(path)
    manifest = audit_milimb(raw,path);
else
    manifest = readtable(path,'TextType','string');
end
if any(string(which)==["all","baseline"])
    disp(run_eeg_baselines(raw,manifest));
end
if any(string(which)==["all","deep"])
    disp(run_eeg_deep(raw,manifest));
end
end
