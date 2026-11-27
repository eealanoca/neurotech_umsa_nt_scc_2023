function metrics = run_urdf_validation()
%RUN_URDF_VALIDATION Verify imported geometry, inverse kinematics and dynamics.
cfg = project_config();
[robot,B,limits,~,~,order] = import_surrogate();
G = B(order,:);
u = mean(limits,2);
q = G*u;
tip = 'palm';
tool = getTransform(robot,q,tip);
J = geometricJacobian(robot,q,tip)*G;
step = 1e-6;
numerical = zeros(3,numel(u));
for i = 1:numel(u)
    delta = zeros(size(u));
    delta(i) = step;
    tPlus = getTransform(robot,G*(u+delta),tip);
    tMinus = getTransform(robot,G*(u-delta),tip);
    numerical(:,i) = (tPlus(1:3,4)-tMinus(1:3,4))/(2*step);
end
velocity = G*(0.02*cos((1:numel(u))'));
acceleration = G*(0.04*sin((1:numel(u))'));
torque = inverseDynamics(robot,q,velocity,acceleration);
recovered = forwardDynamics(robot,q,velocity,torque);
ik = inverseKinematics('RigidBodyTree',robot);
weights = [1 1 1 1 1 1];
targetU = u;
targetU(3) = u(3) + 0.18;
targetU(5) = u(5) - 0.16;
target = getTransform(robot,G*targetU,tip);
candidate = ik(tip,target,weights,q);
assert(all(isfinite(candidate)));
% Hand joints lie outside the palm chain and retain their coupled pose.
candidate = G*(G\candidate);
poseError = norm(getTransform(robot,candidate,tip)-target,'fro');
M = G'*massMatrix(robot,q)*G;
metrics = table(size(G,1),rank(G),norm(numerical-J(4:6,:),'fro'),poseError, ...
    norm(recovered-acceleration),min(eig(M)),norm(tool(1:3,4)), ...
    'VariableNames',{'RobotJoints','ActuationRank','JacobianError','IKTransformError', ...
    'AccelerationResidual','MinimumProjectedMassEigenvalue','NeutralPalmDistanceM'});
assert(metrics.JacobianError < 1e-6 && poseError < 0.02 && ...
    metrics.AccelerationResidual < 1e-8 && metrics.MinimumProjectedMassEigenvalue>0);
writetable(metrics,fullfile(cfg.root,'results','urdf_validation.csv'));
end
