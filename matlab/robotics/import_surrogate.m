function [robot,B,limits,joints,drivers,order] = import_surrogate()
%IMPORT_SURROGATE Import all joints and apply coupling explicitly in MATLAB.
cfg = project_config();
folder = fullfile(cfg.root,'.work');
if ~isfolder(folder)
    mkdir(folder);
end
path = [tempname(folder) '.urdf'];
build_urdf(path,false);
cleanup = onCleanup(@() delete(path));
robot = importrobot(path,'DataFormat','struct');
names = string({homeConfiguration(robot).JointName});
[B,limits,joints,drivers] = joint_projection();
[found,order] = ismember(names,joints.name);
assert(all(found) && numel(unique(order))==height(joints));
robot.DataFormat = 'column';
robot.Gravity = [0 0 -9.81];
end
