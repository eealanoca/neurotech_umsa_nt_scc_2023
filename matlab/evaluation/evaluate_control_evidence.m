function evaluate_control_evidence()
%EVALUATE_CONTROL_EVIDENCE Summarize matched simulation and replay outcomes.
cfg = project_config();
root = fullfile(cfg.root,'results');
read = @(file) readtable(fullfile(root,file),'TextType','string');
raw = read('control_rollouts.csv');
rows = table();
rng(cfg.seed,'twister');
for dimension = unique(raw.Dimension)'
    selected = raw(raw.Dimension==dimension,:);
    baseline = sortrows(selected(selected.Strategy=="direct",:),'Replicate');
    for method = ["direct","sequential","synergy","shared"]
        values = sortrows(selected(selected.Strategy==method,:),'Replicate');
        assert(isequal(values.Replicate,baseline.Replicate));
        n = height(values);
        delta = values.TrackingRMSE-baseline.TrackingRMSE;
        boot = sort(mean(delta(randi(n,n,2000)),1));
        rows = [rows;table(dimension,method,n,mean(values.TrackingRMSE), ...
            std(values.TrackingRMSE),median(values.TerminalRMSE),nnz(values.Success), ...
            mean(delta),boot(50),boot(1950),'VariableNames',{'Dimension','Strategy','Runs', ...
            'MeanTracking','SDTracking','MedianTerminal','Successes','PairedDelta','Lower','Upper'})]; %#ok<AGROW>
    end
end
writetable(rows,fullfile(root,'control_paired_intervals.csv'));
plotData = table(unique(rows.Dimension),'VariableNames',{'Dimension'});
for method = ["direct","sequential","synergy","shared"]
    selected = sortrows(rows(rows.Strategy==method,:),'Dimension');
    plotData.(method+"Mean") = selected.MeanTracking;
    plotData.(method+"SD") = selected.SDTracking;
end
writetable(plotData,fullfile(root,'control_plot_data.csv'));

rl = table();
for method = ["TD3","SAC"]
    runs = read(lower(method)+"_rollouts.csv");
    baseline = sortrows(runs(runs.Policy=="setpoint",:),'Replicate');
    trained = sortrows(runs(runs.Policy==method,:),'Replicate');
    assert(isequal(baseline.Replicate,trained.Replicate));
    d = trained.TerminalRMSE-baseline.TerminalRMSE;
    n = numel(d);
    boot = sort(mean(d(randi(n,n,2000)),1));
    rl = [rl;table(method,n,mean(d),boot(50),boot(1950),nnz(d<0), ...
        'VariableNames',{'Policy','MatchedSeeds','DeltaTerminalRMSE','Lower','Upper','LowerErrorSeeds'})]; %#ok<AGROW>
end
writetable(rl,fullfile(root,'policy_paired_intervals.csv'));

sweep = read('posterior_sensitivity.csv');
replay = table();
for threshold = unique(sweep.Threshold)'
    values = sweep(sweep.Threshold==threshold,:);
    left = values(values.Cue=="CLH",:);
    right = values(values.Cue=="CRH",:);
    rest = values(values.Cue=="Rest",:);
    nHand = left.NoAction+left.Left+left.Right+right.NoAction+right.Left+right.Right;
    nRest = rest.NoAction+rest.Left+rest.Right;
    replay = [replay;table(threshold,nHand,nRest,(left.Left+right.Right)/nHand, ...
        (left.Right+right.Left)/nHand,(left.NoAction+right.NoAction)/nHand, ...
        (rest.Left+rest.Right)/nRest,'VariableNames',{'Threshold','HandTrials','RestTrials', ...
        'CorrectHand','WrongHand','AbstainedHand','ActivatedRest'})]; %#ok<AGROW>
end
writetable(replay,fullfile(root,'replay_operating_points.csv'));
end
