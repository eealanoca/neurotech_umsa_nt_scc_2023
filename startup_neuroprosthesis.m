function cfg = startup_neuroprosthesis()
%STARTUP_NEUROPROSTHESIS Put project source directories on the MATLAB path.
root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root,'matlab')),fullfile(root,'simulink'), ...
    fullfile(root,'experiments'),fullfile(root,'tests'));
cfg = project_config();
end
