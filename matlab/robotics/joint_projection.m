function [B,limits,joints,drivers] = joint_projection()
%JOINT_PROJECTION Joint space q = B*u, with feasible independent limits.
cfg = project_config();
joints = readtable(fullfile(cfg.root,'hardware','urdf','joints.csv'), ...
    'TextType','string');
drivers = unique(joints.driver,'stable');
B = zeros(height(joints),numel(drivers));
limits = zeros(numel(drivers),2);
for i = 1:numel(drivers)
    rows = joints.driver == drivers(i);
    ratios = joints.ratio(rows);
    B(rows,i) = ratios;
    values = [joints.lower(rows) joints.upper(rows)]./ratios;
    limits(i,:) = [max(min(values,[],2)) min(max(values,[],2))];
end
assert(all(limits(:,1)<=limits(:,2)) && rank(B)==numel(drivers));
end
