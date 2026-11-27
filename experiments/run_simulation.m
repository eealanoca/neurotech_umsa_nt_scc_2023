function run_simulation()
%RUN_SIMULATION Generate both models and run compact validation experiments.
cfg = startup_neuroprosthesis();
env = check_environment();
writetable(env.featureTests,fullfile(cfg.root,'results','matlab_features.csv'));
fid = fopen(fullfile(cfg.root,'results','matlab_environment.txt'),'w');
assert(fid>=0);
fprintf(fid,'%s\n%s\n',env.version,env.architecture);
fprintf(fid,'Installed products: %s\n',strjoin(env.installed,', '));
fprintf(fid,'BrainFlow MATLAB binding detected: %d\n',env.brainFlow);
compiler = env.cppCompiler;
if strlength(compiler)==0, compiler = "none selected"; end
fprintf(fid,'GPU count: %g\nSelected C++ compiler: %s\n',env.gpuCount,compiler);
fclose(fid);
test_supervisor();
build_urdf();
disp(run_urdf_validation());
disp(build_multibody_model());
disp(run_control_benchmark());
end
