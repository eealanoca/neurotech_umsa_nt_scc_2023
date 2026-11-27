function build_urdf(path, includeMimic, showCad)
%BUILD_URDF Create the nominal surrogate from the joint parameter table.
cfg = project_config();
if nargin < 1
    path = fullfile(cfg.root,'hardware','urdf','neuroprosthesis.urdf');
end
if nargin < 2
    includeMimic = true;
end
if nargin < 3
    showCad = false;
end
meshFolder = fullfile(cfg.root,'hardware','urdf','meshes');
joints = readtable(fullfile(cfg.root,'hardware','urdf','joints.csv'), ...
    'TextType','string');
fid = fopen(path,'w');
assert(fid >= 0,'Cannot write URDF %s.',path);
closeFile = onCleanup(@() fclose(fid));
fprintf(fid,'<?xml version="1.0"?>\n');
fprintf(fid,'<!-- Dynamics and collision geometry use nominal engineering estimates. -->\n');
if showCad
    fprintf(fid,'<!-- Visual surfaces adapted from Gerardo Morales and Hanson Robotics, CC BY-SA 4.0. -->\n');
end
fprintf(fid,'<robot name="neuroprosthesis_surrogate">\n');
fprintf(fid,'  <link name="base"/>\n');
for i = 1:height(joints)
    j = joints(i,:);
    com = j.length/2;
    thickness = 0.8*j.width;
    box = [j.length j.width thickness];
    inertia = j.mass/12*[box(2)^2+box(3)^2 box(1)^2+box(3)^2 box(1)^2+box(2)^2];
    fprintf(fid,'  <link name="%s">\n',j.child);
    fprintf(fid,['    <inertial><origin xyz="%.9g 0 0"/><mass value="%.9g"/>' ...
        '<inertia ixx="%.9g" ixy="0" ixz="0" iyy="%.9g" iyz="0" izz="%.9g"/></inertial>\n'], ...
        com,j.mass,inertia);
    mesh = fullfile(meshFolder,j.child+".stl");
    if showCad && isfile(mesh)
        if strcmp(fileparts(path),fileparts(meshFolder))
            mesh = "meshes/"+j.child+".stl";
        end
        fprintf(fid,['    <visual><geometry><mesh filename="%s"/></geometry>' ...
            '<material name="%s"><color rgba="%s"/></material></visual>\n'], ...
            mesh,colorName(i),colorRGBA(i));
    elseif ~showCad || j.child~="shoulder_roll_link"
        fprintf(fid,['    <visual><origin xyz="%.9g 0 0"/><geometry><box size="%.9g %.9g %.9g"/></geometry>' ...
            '<material name="%s"><color rgba="%s"/></material></visual>\n'], ...
            com,box,colorName(i),colorRGBA(i));
    end
    fprintf(fid,['    <collision><origin xyz="%.9g 0 0"/><geometry>' ...
        '<box size="%.9g %.9g %.9g"/></geometry></collision>\n'],com,box);
    fprintf(fid,'  </link>\n  <joint name="%s" type="%s">\n',j.name,j.type);
    fprintf(fid,'    <parent link="%s"/><child link="%s"/>\n',j.parent,j.child);
    fprintf(fid,'    <origin xyz="%.9g %.9g %.9g"/><axis xyz="%.9g %.9g %.9g"/>\n', ...
        j.x,j.y,j.z,j.ax,j.ay,j.az);
    fprintf(fid,'    <limit lower="%.9g" upper="%.9g" velocity="%.9g" effort="%.9g"/>\n', ...
        j.lower,j.upper,j.velocity,j.effort);
    fprintf(fid,'    <dynamics damping="0.02" friction="0.01"/>\n');
    if includeMimic && j.driver ~= j.name
        fprintf(fid,'    <mimic joint="%s" multiplier="%.9g" offset="0"/>\n',j.driver,j.ratio);
    end
    fprintf(fid,'  </joint>\n');
end
fprintf(fid,'</robot>\n');
end

function name = colorName(i)
if i <= 7
    name = 'arm';
else
    name = 'hand';
end
end

function rgba = colorRGBA(i)
if i <= 7
    rgba = '0.22 0.40 0.57 1';
else
    rgba = '0.15 0.58 0.51 1';
end
end
