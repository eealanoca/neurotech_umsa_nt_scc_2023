function model = build_control_model()
%BUILD_CONTROL_MODEL Generate the discrete supervisor and servo test bench.
cfg = project_config();
model = 'neuroprosthesis_control';
if bdIsLoaded(model)
    close_system(model,0);
end
new_system(model);
set_param(model,'Solver','FixedStepDiscrete','FixedStep',num2str(cfg.sampleTime), ...
    'StartTime','0','StopTime','8','ReturnWorkspaceOutputs','on');
add_block('simulink/Sources/From Workspace',[model '/Replay'], ...
    'VariableName','replayInput','Interpolate','off','OutputAfterFinalValue','Holding final value','Position',[25 88 120 122]);
add_block('simulink/Sources/Constant',[model '/Settings'], ...
    'Value',mat2str(cfg.supervisor),'Position',[28 155 113 185]);
add_block('simulink/Sources/Constant',[model '/Period'], ...
    'Value',num2str(cfg.sampleTime),'Position',[28 205 113 235]);
block = [model '/Supervisor'];
add_block('simulink/User-Defined Functions/MATLAB Function',block, ...
    'Position',[177 83 322 182]);
chart = find(sfroot,'-isa','Stateflow.EMChart','Path',block);
chart.Script = strjoin([
    "function [request, mode, enabled] = controller(u, params, dt)"
    "%#codegen"
    "persistent previous"
    "if isempty(previous)"
    "    previous = [zeros(11,1);1;0];"
    "end"
    "[previous,mode,enabled] = supervisor_step(u(:),previous,params,dt);"
    "request = previous(1:11);"
    "end"],newline);
add_block('simulink/Math Operations/Sum',[model '/Tracking error'], ...
    'Inputs','+-','Position',[420 85 445 115]);
gain = 1-exp(-cfg.sampleTime/cfg.servoTimeConstant);
add_block('simulink/Math Operations/Gain',[model '/Servo response'], ...
    'Gain',num2str(gain,17),'Position',[475 85 525 115]);
add_block('simulink/Math Operations/Sum',[model '/Integrate step'], ...
    'Inputs','++','Position',[560 85 585 115]);
add_block('simulink/Discrete/Unit Delay',[model '/Servo state'], ...
    'InitialCondition','zeros(11,1)','SampleTime',num2str(cfg.sampleTime), ...
    'Position',[625 83 671 117]);
add_line(model,'Replay/1','Supervisor/1');
add_line(model,'Settings/1','Supervisor/2','autorouting','on');
add_line(model,'Period/1','Supervisor/3','autorouting','on');
add_line(model,'Supervisor/1','Tracking error/1');
add_line(model,'Tracking error/1','Servo response/1');
add_line(model,'Servo response/1','Integrate step/1');
add_line(model,'Integrate step/1','Servo state/1');
add_line(model,'Servo state/1','Tracking error/2','autorouting','on');
add_line(model,'Servo state/1','Integrate step/2','autorouting','on');
logSignal(model,'Supervisor/1','request',[405 32 515 57]);
logSignal(model,'Supervisor/2','mode',[388 150 490 176]);
logSignal(model,'Supervisor/3','enabled',[388 200 490 226]);
logSignal(model,'Servo state/1','position',[715 86 813 113]);
save_system(model,fullfile(cfg.root,'simulink',[model '.slx']));
end

function logSignal(model, source, name, position)
add_block('simulink/Sinks/To Workspace',[model '/' name], ...
    'VariableName',name,'SaveFormat','Timeseries','Position',position);
add_line(model,source,[name '/1'],'autorouting','on');
end
