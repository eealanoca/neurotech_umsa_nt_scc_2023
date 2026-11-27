function [t,u,q,phases] = assembly_motion_profile()
%ASSEMBLY_MOTION_PROFILE Bounded reach, close, hold and return for the surrogate.
[B,limits] = joint_projection();
phaseTime = [0 0.35 1.65 2.70 3.20 4.70 5.00];
neutral = [0 0 -0.02 -0.28 -0.60 0.06 -0.12 0.08 0.12 0.12 0.11];
reaching = [0.011 0.48 -0.10 -0.54 -1.00 0.41 0.15 0.20 0.17 0.14 0.16];
grasp = reaching;
grasp(8:11) = [0.39 0.72 0.78 0.85];
knots = [neutral;neutral;reaching;grasp;grasp;neutral;neutral];
t = (0:0.01:phaseTime(end))';
u = zeros(numel(t),size(B,2));
for i = 1:numel(phaseTime)-1
    selection = t>=phaseTime(i) & t<=phaseTime(i+1);
    s = (t(selection)-phaseTime(i))/(phaseTime(i+1)-phaseTime(i));
    w = 6*s.^5-15*s.^4+10*s.^3;
    u(selection,:) = knots(i,:)+w.*(knots(i+1,:)-knots(i,:));
end
assert(all(u>=limits(:,1)' & u<=limits(:,2)','all'));
q = u*B';
phases = table(phaseTime(1:end-1)',phaseTime(2:end)', ...
    ["neutral";"reach";"close";"hold";"return";"settle"], ...
    'VariableNames',{'Start','Stop','Phase'});
end
