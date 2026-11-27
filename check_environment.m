function env = check_environment()
%CHECK_ENVIRONMENT Describe install and probe feature licensing without checkout.
env.release = version('-release');
env.version = version;
env.architecture = computer('arch');
products = ver;
env.installed = string({products.Name});
features = ["SIMULINK","Neural_Network_Toolbox","Reinforcement_Learn_Toolbox", ...
    "Signal_Toolbox","Statistics_Toolbox","Signal_Blocks", ...
    "Robotics_System_Toolbox","Simscape","SimMechanics","Power_System_Blocks", ...
    "Control_Toolbox","Stateflow","Optimization_Toolbox", ...
    "Distrib_Computing_Toolbox","MATLAB_Coder","Real-Time_Workshop","RTW_Embedded_Coder"];
env.featureTests = table(features(:), arrayfun(@(f) logical(license('test',char(f))), ...
    features(:)), 'VariableNames', {'Feature','LicenseTest'});
env.gpuCount = NaN;
if exist('gpuDeviceCount','file') == 2
    try
        env.gpuCount = gpuDeviceCount('available');
    catch exception
        env.gpuProbeMessage = string(exception.identifier);
    end
end
env.cppCompiler = "";
if exist('mex.getCompilerConfigurations','file') == 2
    try
        compiler = mex.getCompilerConfigurations('C++','Selected');
        if ~isempty(compiler)
            env.cppCompiler = string(compiler(1).Name);
        end
    catch exception
        env.compilerProbeMessage = string(exception.identifier);
    end
end
env.brainFlow = exist('BoardShim','class') == 8;
env.supportPackages = strings(0,1);
try
    addons = matlab.addons.installedAddons;
    env.supportPackages = string(addons.Name);
catch exception
    env.addonProbeMessage = string(exception.identifier);
end
if nargout == 0
    disp(rmfield(env,'featureTests'));
    disp(env.featureTests);
end
end
