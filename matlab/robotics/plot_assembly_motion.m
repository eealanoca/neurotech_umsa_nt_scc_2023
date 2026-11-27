function plot_assembly_motion(t,reference,positions,efforts,u,phases,joints,cfg)
%PLOT_ASSEMBLY_MOTION Report measured motion and inverse-dynamics effort.
f = figure('Visible','off','Color','w','Position',[0 0 820 600]);
theme(f,"light");
publication_figure(f);
layout = tiledlayout(f,2,2,'Padding','compact','TileSpacing','compact');
selected = ismember(joints.name,["shoulder_pitch","elbow_pitch","wrist_pitch"]);
names = replace(joints.name(selected),'_',' ');
ax = nexttile(layout);
h = plot(ax,t,rad2deg(positions(:,selected)),'LineWidth',1.4);
hold(ax,'on');
selectedColumns = find(selected);
for j = 1:numel(h)
    plot(ax,t,rad2deg(reference(:,selectedColumns(j))),':','Color',h(j).Color,'HandleVisibility','off');
end
xlabel(ax,'Time (s)'); ylabel(ax,'Angle (deg)');
title(ax,'Arm joint motion');
key = legend(ax,h,names,'NumColumns',3,'Box','off');
key.Layout.Tile = 'north';
reaches(ax,phases);
ax = nexttile(layout);
plot(ax,t,efforts(:,selected),'LineWidth',1.4);
xlabel(ax,'Time (s)'); ylabel(ax,'Torque (N m)');
title(ax,'Computed arm actuator torque');
reaches(ax,phases);
ax = nexttile(layout);
selected = ismember(joints.name,["thumb_flex","index_flex","middle_flex","ring_flex"]);
h = plot(ax,t,rad2deg(positions(:,selected)),'LineWidth',1.35);
xlabel(ax,'Time (s)'); ylabel(ax,'Angle (deg)');
title(ax,'Coupled hand closure');
key = legend(ax,h,replace(joints.name(selected),'_',' '),'NumColumns',4,'Box','off');
key.Layout.Tile = 'south';
reaches(ax,phases);
ax = nexttile(layout);
yyaxis(ax,'left');
plot(ax,t,1000*positions(:,1),'LineWidth',1.35);
ylabel(ax,'Displacement (mm)');
yyaxis(ax,'right');
plot(ax,t,efforts(:,1),'LineWidth',1.35);
ylabel(ax,'Force (N)');
xlabel(ax,'Time (s)'); title(ax,'Shoulder translation and effort');
reaches(ax,phases);
publication_figure(f);
exportgraphics(f,fullfile(cfg.root,'figures','assembly_motion.pdf'),'ContentType','vector');
close(f);
render_cad_assembly(u,t,cfg);
render_movement_sequence();
end

function reaches(ax,phases)
for x = phases.Start(2:end-1)'
    xline(ax,x,':','Color',[0.40 0.45 0.49],'HandleVisibility','off');
end
xlim(ax,[0 5]);
grid(ax,'on');
end
