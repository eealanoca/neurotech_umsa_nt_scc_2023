function render_movement_sequence()
%RENDER_MOVEMENT_SEQUENCE Reconstruct five poses from Simscape joint sensors.
cfg = project_config();
root = fullfile(cfg.root,'results');
trace = readtable(fullfile(root,'assembly_motion_timeseries.csv'));
phases = readtable(fullfile(root,'assembly_motion_phases.csv'),'TextType','string');
assert(isequal(phases.Phase,["neutral";"reach";"close";"hold";"return";"settle"]));
times = [phases.Start(1);phases.Stop(2);mean([phases.Start(4) phases.Stop(4)]); ...
    mean([phases.Start(5) phases.Stop(5)]);phases.Stop(6)];
[~,sample] = arrayfun(@(t) min(abs(trace.Time-t)),times);
assert(max(abs(trace.Time(sample)-times))<1e-8);
[robot,~,~,joints,~,order] = import_surrogate();
sensor = trace{sample,"pos_"+joints.name};
links = joints.child;
meshes = cell(size(links));
for j = 1:numel(links)
    name = fullfile(cfg.root,'hardware','urdf','meshes',links(j)+".stl");
    if isfile(name), meshes{j} = stlread(name); end
end
palette = repmat([.68 .48 .32],numel(links),1);
palette(1:7,:) = [.30 .36 .39;.70 .74 .75;.74 .78 .77;.22 .43 .54; ...
    .29 .53 .62;.65 .70 .68;.19 .36 .44];
f = figure('Visible','off','Color','w','Position',[0 0 1200 430]);
cleanup = onCleanup(@() close(f));
ax = gobjects(2,numel(times));
for i=1:numel(times)
    q = sensor(i,order)';
    left = (i-1)/numel(times);
    ax(1,i) = axes(f,'Position',[left+.004 .47 .192 .52]);
    project_cad_pose(ax(1,i),robot,q,links,meshes,palette,[],[32 18]);
    ax(2,i) = axes(f,'Position',[left+.010 .035 .18 .39]);
    project_cad_pose(ax(2,i),robot,q,links(7:end),meshes(7:end), ...
        palette(7:end,:),'palm',[56 24]);
end
for row=1:2
    x = vertcat(ax(row,:).XLim);
    y = vertcat(ax(row,:).YLim);
    set(ax(row,:),'XLim',[min(x(:,1)) max(x(:,2))], ...
        'YLim',[min(y(:,1)) max(y(:,2))]);
end
% Keep the canvas extent fixed so LaTeX can align each column with a keyframe.
set(f,'PaperUnits','inches','PaperPosition',[0 0 7.8 2.795], ...
    'PaperSize',[7.8 2.795],'PaperPositionMode','manual');
print(f,fullfile(cfg.root,'figures','movement_sequence.png'),'-dpng','-r180');
% Select two independent drives in their native sensor order and convert to degrees.
keyframes = table(["A";"B";"C";"D";"E"],trace.Time(sample), ...
    rad2deg(sensor(:,joints.name=="shoulder_yaw")),rad2deg(sensor(:,joints.name=="index_flex")), ...
    'VariableNames',{'Frame','Time','ShoulderYawDeg','IndexFlexDeg'});
writetable(keyframes,fullfile(root,'movement_keyframes.csv'));
end
