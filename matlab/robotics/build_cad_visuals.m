function inventory = build_cad_visuals()
%BUILD_CAD_VISUALS Fit reduced Hanson STL geometry to the surrogate frames.
% The registration is a visual approximation. Dynamics use the nominal model.
cfg = project_config();
urdf = fullfile(cfg.root,'hardware','urdf');
source = fullfile(cfg.root,'hardware','cad','hanson','STL parts for NYLON');
target = fullfile(urdf,'meshes');
if ~isfolder(target), mkdir(target); end
parts = readtable(fullfile(urdf,'visual_registration.csv'),'TextType','string');
links = unique(parts.Link,'stable');
originalCount = zeros(height(parts),1);
reducedCount = zeros(height(parts),1);
for link = links'
    rows = parts.Link==link;
    groups = unique(parts.Group(rows),'stable');
    outputVertices = [];
    outputFaces = [];
    for group = groups'
        these = find(rows & parts.Group==group);
        meshes = cell(numel(these),1);
        lower = inf(1,3);
        upper = -inf(1,3);
        for j = 1:numel(these)
            i = these(j);
            part = parts(i,:);
            original = stlread(fullfile(source,part.Source));
            originalCount(i) = size(original.ConnectivityList,1);
            axisOrder = [part.Axis1 part.Axis2 part.Axis3];
            v = original.Points(:,abs(axisOrder)).*sign(axisOrder);
            lower = min(lower,min(v,[],1));
            upper = max(upper,max(v,[],1));
            faces = original.ConnectivityList;
            orientation = eye(3);
            orientation = orientation(:,abs(axisOrder)).*sign(axisOrder);
            if det(orientation)<0, faces = faces(:,[1 3 2]); end
            [faces,v] = reducepatch(faces,v,part.Faces);
            meshes{j} = {faces,v};
        end
        fit = parts(these(1),:);
        origin = [fit.X0,fit.Y-fit.Width/2,fit.Z-fit.Depth/2];
        extent = [fit.X1-fit.X0,fit.Width,fit.Depth];
        scale = extent./(upper-lower);
        for j = 1:numel(these)
            faces = meshes{j}{1};
            v = (meshes{j}{2}-lower).*scale+origin;
            outputFaces = [outputFaces;faces+size(outputVertices,1)]; %#ok<AGROW>
            outputVertices = [outputVertices;v]; %#ok<AGROW>
            reducedCount(these(j)) = size(faces,1);
        end
    end
    stlwrite(triangulation(outputFaces,outputVertices),fullfile(target,link+".stl"),'binary');
end
inventory = table(parts.Link,parts.Group,parts.Source,originalCount,reducedCount, ...
    'VariableNames',{'Link','Group','HansonSourceSTL','OriginalTriangles','ReducedTriangles'});
writetable(inventory,fullfile(cfg.root,'results','assembly_mesh_inventory.csv'));
build_urdf(fullfile(urdf,'neuroprosthesis_assembly.urdf'),true,true);
end
