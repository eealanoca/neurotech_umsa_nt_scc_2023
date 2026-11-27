function summary = summarize_runtime_bench()
%SUMMARIZE_RUNTIME_BENCH Summarize process wall time and RSS without extrapolation.
cfg = project_config();
root = fullfile(cfg.root,'results');
samples = readtable(fullfile(root,'deployment_process_runs.csv'),'TextType','string');
[g,summary] = findgroups(samples(:,{'Backend','Workload'}));
summary.Runs = splitapply(@numel,samples.ElapsedMilliseconds,g);
summary.MedianMs = splitapply(@median,samples.ElapsedMilliseconds,g);
summary.P95Ms = splitapply(@(x)prctile(x,95),samples.ElapsedMilliseconds,g);
summary.MedianKiB = splitapply(@median,samples.PeakRSSKiB,g);
summary.PeakKiB = splitapply(@max,samples.PeakRSSKiB,g);
writetable(summary,fullfile(root,'deployment_process_summary.csv'));
end
