function summary = run_assembly_motion()
%RUN_ASSEMBLY_MOTION Simulate inverse dynamics and validate driver coupling.
cfg = project_config();
model = build_assembly_model();
cleanup = onCleanup(@() close_system(model,0));
out = sim(model);
[B,~,joints] = joint_projection();
[t,uReference,qReference,phases] = assembly_motion_profile();
result = out.measuredQ;
positions = interp1(result.Time,squeeze(result.Data),t,'linear');
effort = out.measuredEffort;
efforts = interp1(effort.Time,squeeze(effort.Data),t,'linear');
assert(isequal(size(positions),size(qReference),size(efforts)));
assert(all(isfinite(positions),'all') && all(isfinite(efforts),'all'));
uMeasured = positions/B';
fit = uMeasured*B';
mismatch = positions-fit;
qError = positions-qReference;
assert(max(abs(mismatch),[],'all')<1e-6,'Mimic relations drifted during the trajectory.');
assert(max(abs(qError),[],'all')<0.12,'Check prescribed joint port ordering and units.');
unit = repmat("rad",height(joints),1);
unit(joints.type=="prismatic") = "m";
effortUnit = repmat("N m",height(joints),1);
effortUnit(joints.type=="prismatic") = "N";
velocity = zeros(size(positions));
for i = 1:width(positions)
    velocity(:,i) = gradient(positions(:,i),t);
end
work = trapz(t,abs(efforts.*velocity),1);
summary = table(joints.name,joints.type,unit,effortUnit, ...
    min(positions,[],1)',max(positions,[],1)',sqrt(mean(qError.^2,1))', ...
    max(abs(qError),[],1)',sqrt(mean(efforts.^2,1))',max(abs(efforts),[],1)',work', ...
    'VariableNames',{'Joint','Type','PositionUnit','EffortUnit','MinPosition','MaxPosition', ...
    'PositionRMSE','PeakPositionError','EffortRMS','PeakAbsoluteEffort','AbsoluteJointWorkJ'});
root = fullfile(cfg.root,'results');
writetable(summary,fullfile(root,'assembly_motion_joint_metrics.csv'));
writetable(phases,fullfile(root,'assembly_motion_phases.csv'));
writetable([table(t,'VariableNames',{'Time'}), ...
    array2table(qReference,'VariableNames',"ref_"+joints.name), ...
    array2table(positions,'VariableNames',"pos_"+joints.name), ...
    array2table(efforts,'VariableNames',"effort_"+joints.name)], ...
    fullfile(root,'assembly_motion_timeseries.csv'));
writetable(table(max(abs(mismatch),[],'all'),min(t),max(t),numel(t), ...
    'VariableNames',{'MaxNativeCoordinateCouplingResidual','Start','Stop','Samples'}), ...
    fullfile(root,'assembly_motion_validation.csv'));
plot_assembly_motion(t,qReference,positions,efforts,uReference,phases,joints,cfg);
end
