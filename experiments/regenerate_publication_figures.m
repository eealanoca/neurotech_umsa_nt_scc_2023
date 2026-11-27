function regenerate_publication_figures()
%REGENERATE_PUBLICATION_FIGURES Rebuild figure assets without retraining models.
cfg = startup_neuroprosthesis();
root = fullfile(cfg.root,'results');
read = @(name) readtable(fullfile(root,name),'TextType','string');
draw_control_figures(read('control_summary.csv'),read('control_example.csv'),cfg.root);
plot_eeg_baseline(read('eeg_baseline_summary.csv'),cfg.root);
workspace_probe();
eeg_descriptives();
[~,~,joints] = joint_projection();
[t,u] = assembly_motion_profile();
data = read('assembly_motion_timeseries.csv');
assert(max(abs(data.Time-t))<1e-12);
plot_assembly_motion(t,data{:,"ref_"+joints.name},data{:,"pos_"+joints.name}, ...
    data{:,"effort_"+joints.name},u,read('assembly_motion_phases.csv'),joints,cfg);
render_cue_hands();
evaluate_common_holdout();
end
