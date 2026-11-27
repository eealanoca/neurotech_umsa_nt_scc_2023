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
f = figure('Visible','off','Color','w','Position',[0 0 580 430]);
theme(f,"light");
publication_figure(f);
ax = axes(f);
neutral = G*mean(limits,2);
show(robot,neutral,'Parent',ax,'Frames','off');
hold(ax,'on');
scatter3(ax,xyz(:,1),xyz(:,2),xyz(:,3),14,[0.22 0.46 0.58], ...
    'filled','MarkerFaceAlpha',0.35);
xlabel(ax,'x (m)'); ylabel(ax,'y (m)'); zlabel(ax,'z (m)');
axis(ax,'equal');
view(ax,135,24);
ax.Position = [0.16 0.15 0.72 0.76];
f.PaperPositionMode = 'auto';
publication_figure(f);
print(f,fullfile(cfg.root,'figures','urdf_workspace.png'),'-dpng','-r150');
close(f);
end
