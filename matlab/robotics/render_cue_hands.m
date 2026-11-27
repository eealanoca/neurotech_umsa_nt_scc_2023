function render_cue_hands()
%RENDER_CUE_HANDS Export dorsal open and flexed views at one scale.
cfg = project_config();
[robot,~,~,joints,~,order] = import_surrogate();
palm = find(joints.child=="palm");
links = joints.child(palm:end);
meshes = cell(size(links));
for i = 1:numel(links)
    path = fullfile(cfg.root,'hardware','urdf','meshes',links(i)+".stl");
    meshes{i} = stlread(path);
end
trace = readtable(fullfile(cfg.root,'results','assembly_motion_timeseries.csv'));
keyframes = readtable(fullfile(cfg.root,'results','movement_keyframes.csv'),'TextType','string');
key = ["B","C"];
pose = ["open","flexed"];
palettes = {[.39 .47 .50;.59 .64 .64],[.14 .35 .46;.72 .52 .34]};
fig = figure('Visible','off','Color','w','Position',[0 0 540 500]);
cleanup = onCleanup(@() close(fig));
views = gobjects(1,2);
for i = 1:numel(pose)
    t = keyframes.Time(keyframes.Frame==key(i));
    [distance,index] = min(abs(trace.Time-t));
    assert(distance<1e-8);
    q = trace{index,"pos_"+joints.name};
    palette = [palettes{i}(1,:);repmat(palettes{i}(2,:),numel(links)-1,1)];
    views(i) = axes(fig,'Position',[.015 .015 .97 .97],'Visible','off','Color','none');
    % Palm-frame +z faces the dorsal side. Align the digits (+x) upward and
    % the thumb base (-y) to the viewer's right in the unreflected view.
    project_cad_pose(views(i),robot,q(order)',links,meshes,palette,'palm',[-90 72]);
end
x = vertcat(views.XLim);
y = vertcat(views.YLim);
set(views,'XLim',[min(x(:,1)) max(x(:,2))],'YLim',[min(y(:,1)) max(y(:,2))]);
% Both assets keep the same projection, scale and palm position.
set(fig,'PaperUnits','inches','PaperPosition',[0 0 2.7 2.5], ...
    'PaperSize',[2.7 2.5],'PaperPositionMode','manual','InvertHardcopy','off');
for i = 1:numel(pose)
    set(views(i).Children,'Visible','on');
    set(views(3-i).Children,'Visible','off');
    print(fig,fullfile(cfg.root,'figures',"cue_hand_"+pose(i)+".png"),'-dpng','-r220');
end
end
