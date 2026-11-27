function folder = export_supervisor_coder()
%EXPORT_SUPERVISOR_CODER Generate fixed-size C++ for the MATLAB supervisor.
cfg = project_config();
folder = fullfile(cfg.root,'.work','coder_supervisor');
if ~isfolder(folder), mkdir(folder); end
configuration = coder.config('lib');
configuration.TargetLang = 'C++';
configuration.GenCodeOnly = true;
codegen('-config',configuration,'supervisor_step','-args', ...
    {zeros(19,1),zeros(13,1),cfg.supervisor,cfg.sampleTime},'-d',folder);
end
