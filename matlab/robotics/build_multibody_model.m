function path = build_multibody_model()
%BUILD_MULTIBODY_MODEL Import a geometry-only version with explicit joint ports.
% The reusable URDF contains mimic tags. Simscape gets the full free-joint
% tree. Apply q=B*u through actuation ports when wiring a coupled experiment.
cfg = project_config();
temporary = [tempname(fullfile(cfg.root,'.work')) '.urdf'];
if ~isfolder(fullfile(cfg.root,'.work'))
    mkdir(fullfile(cfg.root,'.work'));
end
build_urdf(temporary,false);
cleanup = onCleanup(@() delete(temporary));
name = 'neuroprosthesis_multibody';
if bdIsLoaded(name)
    close_system(name,0);
end
smimport(temporary,'ModelName',name);
path = fullfile(cfg.root,'simulink',[name '.slx']);
save_system(name,path);
close_system(name,0);
end
