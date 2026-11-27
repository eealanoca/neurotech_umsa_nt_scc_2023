function render_cad_assembly(u,t,cfg)
%RENDER_CAD_ASSEMBLY Publish registered meshes in posed and exploded views.
[robot,B,~,joints,~,order] = import_surrogate();
meshRoot = fullfile(cfg.root,'hardware','urdf','meshes');
links = joints.child;
loaded = cell(size(links));
for i = 1:numel(links)
    path = fullfile(meshRoot,links(i)+".stl");
    if isfile(path), loaded{i} = stlread(path); end
end
palette = [0.27 0.34 0.40; 0.70 0.74 0.75; 0.76 0.78 0.77; ...
    0.22 0.43 0.54; 0.29 0.53 0.62; 0.66 0.70 0.68; 0.19 0.36 0.44; ...
    repmat([0.72 0.52 0.35],9,1)];
G = B(order,:);
fig = figure('Visible','off','Color','w','Position',[0 0 1080 400]);
theme(fig,"light");
publication_figure(fig);
ax = axes(fig,'Position',[.025 .09 .47 .77]);
projectPose(ax,robot,G*u(1,:)',links,loaded,palette,[],[39 22]);
annotation(fig,'textbox',[.025 .87 .47 .09],'String','A  Neutral arm assembly', ...
    'EdgeColor','none','HorizontalAlignment','center','FontWeight','bold','FontSize',12);
reach = find(t>=1.65,1);
ax = axes(fig,'Position',[.52 .13 .21 .68]);
projectPose(ax,robot,G*u(reach,:)',links(7:end),loaded(7:end),palette(7:end,:), ...
    'palm',[50 37]);
annotation(fig,'textbox',[.52 .87 .21 .09],'String','B  Open hand', ...
    'EdgeColor','none','HorizontalAlignment','center','FontWeight','bold','FontSize',12);
holdIndex = find(t>=2.85,1);
ax = axes(fig,'Position',[.76 .13 .21 .68]);
projectPose(ax,robot,G*u(holdIndex,:)',links(7:end),loaded(7:end),palette(7:end,:), ...
    'palm',[50 37]);
annotation(fig,'textbox',[.76 .87 .21 .09],'String','C  Closed hand', ...
    'EdgeColor','none','HorizontalAlignment','center','FontWeight','bold','FontSize',12);
fig.PaperPositionMode = 'auto';
publication_figure(fig);
print(fig,fullfile(cfg.root,'figures','assembly_render.png'),'-dpng','-r180');
close(fig);
fig = figure('Visible','off','Color','w','Position',[0 0 1080 345]);
theme(fig,"light");
publication_figure(fig);
ax = axes(fig,'Position',[0.045 0.12 0.90 0.78]);
offset = [0 0 0 .06 .14 .20 .243 repmat(.303,1,9)]';
draw(ax,robot,G*zeros(11,1),links,loaded,palette,offset);
view(ax,[0 90]);
plot3(ax,[-.05 1.03],[0 0],[0.14 0.14],':','Color',[0.50 0.56 0.59],'LineWidth',0.8);
centers = [0 .195 .54 .701 .817 .978];
groups = ["Shoulder","Upper arm","Forearm","Wrist","Palm","Digits"];
for i = 1:numel(centers)
    p = centers(i);
    plot3(ax,[p p],[.045 .078],[.27 .27],'-','Color',[0.32 0.39 0.42],'LineWidth',0.8);
    text(ax,p,.089,.27,groups(i),'HorizontalAlignment','center','FontSize',10, ...
        'FontWeight','bold','Color',[0.12 0.18 0.23]);
end
xlim(ax,[-.06 1.09]); ylim(ax,[-.082 .119]);
publication_figure(fig);
exportgraphics(fig,fullfile(cfg.root,'figures','assembly_exploded.png'),'Resolution',190,'BackgroundColor','white');
close(fig);
end

function draw(ax,robot,q,links,meshes,palette,displacement)
hold(ax,'on');
for i = 1:numel(links)
    mesh = meshes{i};
    if isempty(mesh), continue; end
    frame = getTransform(robot,q,links(i));
    points = mesh.Points*frame(1:3,1:3)'+frame(1:3,4)'+[displacement(i) 0 0];
    patch(ax,'Vertices',points,'Faces',mesh.ConnectivityList,'FaceColor',palette(i,:), ...
        'EdgeColor','none','FaceLighting','gouraud','AmbientStrength',0.58, ...
        'DiffuseStrength',0.64,'SpecularStrength',0.14);
end
axis(ax,'equal'); axis(ax,'padded'); axis(ax,'off');
camproj(ax,'orthographic');
view(ax,[45 25]);
camlight(ax,'headlight');
camlight(ax,'right');
end

function projectPose(ax,robot,q,links,meshes,palette,reference,angles)
% Orthographic projection keeps camera direction and panel framing independent.
A = angles(1);
E = angles(2);
normal = [sind(A)*cosd(E) -cosd(A)*cosd(E) sind(E)];
right = cross([0 0 1],normal);
right = right/norm(right);
up = cross(normal,right);
camera = [right' up' normal'];
local = eye(4);
if ~isempty(reference)
    local = inv(getTransform(robot,q,reference));
end
hold(ax,'on');
bounds = [inf inf; -inf -inf];
for i = 1:numel(links)
    mesh = meshes{i};
    if isempty(mesh), continue; end
    frame = local*getTransform(robot,q,links(i));
    original = mesh.Points*frame(1:3,1:3)'+frame(1:3,4)';
    visible = original*camera;
    faces = mesh.ConnectivityList;
    rays1 = visible(faces(:,2),:)-visible(faces(:,1),:);
    rays2 = visible(faces(:,3),:)-visible(faces(:,1),:);
    surface = cross(rays1,rays2,2);
    surface = surface./max(vecnorm(surface,2,2),eps);
    direction = [-.38 .47 .79]';
    lighting = 0.68+0.36*max(0,surface*direction);
    tint = min(1,lighting.*palette(i,:));
    patch(ax,'Vertices',visible,'Faces',faces,'FaceVertexCData',tint, ...
        'FaceColor','flat','EdgeColor','none');
    bounds(1,:) = min(bounds(1,:),min(visible(:,1:2),[],1));
    bounds(2,:) = max(bounds(2,:),max(visible(:,1:2),[],1));
end
view(ax,2); axis(ax,'equal'); axis(ax,'off'); ax.SortMethod = 'depth';
padding = 0.06*(bounds(2,:)-bounds(1,:));
xlim(ax,bounds(:,1)'+[-1 1]*padding(1));
ylim(ax,bounds(:,2)'+[-1 1]*padding(2));
end
