function model = build_assembly_model()
%BUILD_ASSEMBLY_MODEL Prescribed-motion Simscape model with registered CAD visuals.
cfg = project_config();
root = fullfile(cfg.root,'simulink');
folder = fullfile(cfg.root,'.work');
if ~isfolder(folder), mkdir(folder); end
source = [tempname(folder) '.urdf'];
cleanup = onCleanup(@() delete(source));
build_urdf(source,false,true);
model = 'neuroprosthesis_assembly';
if bdIsLoaded(model), close_system(model,0); end
smimport(source,'ModelName',model);
[~,~,joints] = joint_projection();
[t,~,q] = assembly_motion_profile();
workspace = get_param(model,'ModelWorkspace');
assignin(workspace,'assemblyDrive',[t q]);
set_param(model,'Solver','ode15s','RelTol','1e-5','MaxStep','0.015', ...
    'StopTime',num2str(t(end)),'ReturnWorkspaceOutputs','on');
load_system('nesl_utility');
geometry = find_system(model,'LookUnderMasks','all','FollowLinks','on','Regexp','on', ...
    'ReferenceBlock','/File Solid$');
for i = 1:numel(geometry)
    block = geometry{i};
    [~,name,ext] = fileparts(get_param(block,'ExtGeomFileName'));
    set_param(block,'ExtGeomFileName',[name ext]);
end
callback = sprintf(['p=fileparts(get_param(''%s'',''FileName''));' ...
    'addpath(fullfile(p,''..'',''hardware'',''urdf'',''meshes''));'],model);
set_param(model,'PostLoadFcn',callback);
addpath(fullfile(cfg.root,'hardware','urdf','meshes'));
add_block('simulink/Sources/From Workspace',[model '/Prescribed position'], ...
    'VariableName','assemblyDrive','Interpolate','on','OutputAfterFinalValue','Holding final value', ...
    'Position',[-680 78 -540 110]);
add_block('simulink/Signal Routing/Demux',[model '/Reference vector'], ...
    'Outputs',num2str(height(joints)),'Position',[-478 55 -473 982]);
add_block('simulink/Signal Routing/Mux',[model '/Position vector'], ...
    'Inputs',num2str(height(joints)),'Position',[-42 55 -37 982]);
add_block('simulink/Signal Routing/Mux',[model '/Effort vector'], ...
    'Inputs',num2str(height(joints)),'Position',[36 55 41 982]);
add_line(model,'Prescribed position/1','Reference vector/1','autorouting','on');
sink(model,'Position vector','measuredQ',[105 35 225 65]);
sink(model,'Effort vector','measuredEffort',[105 89 225 119]);
for i = 1:height(joints)
    joint = model+"/"+joints.name(i);
    set_param(joint,'MotionActuationMode','InputMotion','TorqueActuationMode','ComputedTorque', ...
        'SensePosition','on','SenseTorqueForce','on');
    ports = get_param(joint,'PortHandles');
    assert(numel(ports.LConn)==2 && numel(ports.RConn)==3,'Unexpected joint connectors.');
    qUnit = 'rad';
    effortUnit = 'N*m';
    if joints.type(i)=="prismatic"
        qUnit = 'm';
        effortUnit = 'N';
    end
    y = 42+56*i;
    qi = add_block('nesl_utility/Simulink-PS Converter',model+"/q_"+joints.name(i), ...
        'Unit',qUnit,'FilteringAndDerivatives','filter','SimscapeFilterOrder','2', ...
        'InputFilterTimeConstant','0.012','Position',[-412 y -385 y+27]);
    position = add_block('nesl_utility/PS-Simulink Converter',model+"/position_"+joints.name(i), ...
        'Unit',qUnit,'Position',[-280 y -253 y+25]);
    effort = add_block('nesl_utility/PS-Simulink Converter',model+"/effort_"+joints.name(i), ...
        'Unit',effortUnit,'Position',[-167 y -140 y+25]);
    input = get_param(qi,'PortHandles');
    posOutput = get_param(position,'PortHandles');
    effortOutput = get_param(effort,'PortHandles');
    reference = get_param(model+"/Reference vector",'PortHandles');
    qMux = get_param(model+"/Position vector",'PortHandles');
    effortMux = get_param(model+"/Effort vector",'PortHandles');
    add_line(model,reference.Outport(i),input.Inport(1),'autorouting','on');
    add_line(model,input.RConn(1),ports.LConn(2),'autorouting','on');
    add_line(model,ports.RConn(2),posOutput.LConn(1),'autorouting','on');
    add_line(model,ports.RConn(3),effortOutput.LConn(1),'autorouting','on');
    add_line(model,posOutput.Outport(1),qMux.Inport(i),'autorouting','on');
    add_line(model,effortOutput.Outport(1),effortMux.Inport(i),'autorouting','on');
end
save_system(model,fullfile(root,model+".slx"));
end

function sink(model,source,variable,position)
add_block('simulink/Sinks/To Workspace',model+"/"+variable, ...
    'VariableName',variable,'SaveFormat','Timeseries','Position',position);
add_line(model,source+"/1",variable+"/1",'autorouting','on');
end
