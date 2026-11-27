function values = workspace_probe()
%WORKSPACE_PROBE Sample nominal geometry and sphere intersection in Robotics.
cfg = project_config();
[robot,B,limits,joints,~,order] = import_surrogate();
G = B(order,:);
stream = RandStream('mt19937ar','Seed',cfg.seed);
n = 96;
u = limits(:,1)+(limits(:,2)-limits(:,1)).*rand(stream,size(G,2),n);
xyz = zeros(n,3);
self = false(n,1);
object = false(n,1);
parentPairs = [cellstr(joints.parent) cellstr(joints.child)];
shoulderHousingPairs = {'shoulder_lift','shoulder_roll_link'; ...
    'shoulder_lift','upper_arm'; 'shoulder_yaw_link','upper_arm'};
skipped = [parentPairs;shoulderHousingPairs];
sphere = collisionSphere(0.045);
sphere.Pose = trvec2tform([0.50 0.10 0.21]);
for i = 1:n
    q = G*u(:,i);
    pose = getTransform(robot,q,'palm');
    xyz(i,:) = pose(1:3,4)';
    hit = checkCollision(robot,q,'SkippedSelfCollisions',skipped,'Exhaustive','on');
    self(i) = any(hit,'all');
    hit = checkCollision(robot,q,{sphere},'IgnoreSelfCollision','on','Exhaustive','on');
    object(i) = any(hit,'all');
end
values = table(xyz(:,1),xyz(:,2),xyz(:,3),self,object, ...
    'VariableNames',{'PalmX','PalmY','PalmZ','SelfOverlap','ObjectOverlap'});
writetable(values,fullfile(cfg.root,'results','workspace_probe.csv'));
render_workspace_arm(cfg,robot,G*mean(limits,2),joints.child);
end

function render_workspace_arm(cfg,robot,q,links)
% Isolate the registered geometry from the separate palm-position plots.
meshRoot = fullfile(cfg.root,'hardware','urdf','meshes');
meshes = cell(size(links));
for i = 1:numel(links)
    path = fullfile(meshRoot,links(i)+".stl");
    if isfile(path)
        meshes{i} = stlread(path);
    end
end
palette = [0.27 0.34 0.40; 0.70 0.74 0.75; 0.76 0.78 0.77; ...
    0.22 0.43 0.54; 0.29 0.53 0.62; 0.66 0.70 0.68; 0.19 0.36 0.44; ...
    repmat([0.72 0.52 0.35],9,1)];
f = figure('Visible','off','Color','w','Position',[0 0 700 490]);
cleanup = onCleanup(@() close(f));
ax = axes(f,'Position',[.015 .025 .97 .95]);
project_cad_pose(ax,robot,q,links,meshes,palette,[],[42 27]);
exportgraphics(ax,fullfile(cfg.root,'figures','urdf_workspace.png'), ...
    'Resolution',210,'BackgroundColor','white');
end
