function cfg = project_config()
%PROJECT_CONFIG Shared simulation and EEG parameters.
cfg.root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
cfg.seed = 2307;
cfg.fs = 125;
cfg.channels = ["FC5","F3","Fz","F4","FC6","FC1","FC2","Cz", ...
    "T7","CP5","C3","CP1","CP2","C4","CP6","T8"];
cfg.labels = ["BEO","CLH","CRH","DLF","PLF","DRF","PRF","rest"];
cfg.primaryLabels = [2 3 8];
cfg.trialRows = 500;
cfg.windowSeconds = [0.5 1 2 3 4];
cfg.hopSeconds = 0.25;
cfg.bands = [8 13; 13 30];
cfg.qualityPeakUV = 500;
cfg.qualityFlatUV = 0.05;
cfg.sampleTime = 0.05;
cfg.servoTimeConstant = 0.22;
% Supervisor parameters: confidence, freshness, calibration ticks, and rate.
cfg.supervisor = [0.70 0.30 4 1.8];
cfg.controlDimensions = [1 2 3 5 7 11 16];
end
