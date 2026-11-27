function project_cad_pose(ax,robot,q,links,meshes,palette,reference,angles)
%PROJECT_CAD_POSE Render an orthographic view at [azimuth elevation (roll)].
A = angles(1);
E = angles(2);
normal = [sind(A)*cosd(E) -cosd(A)*cosd(E) sind(E)];
right = cross([0 0 1],normal);
right = right/norm(right);
up = cross(normal,right);
if numel(angles)==3
    roll = angles(3);
    horizontal = cosd(roll)*right-sind(roll)*up;
    up = sind(roll)*right+cosd(roll)*up;
    right = horizontal;
end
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
