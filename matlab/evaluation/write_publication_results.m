function write_publication_results()
%WRITE_PUBLICATION_RESULTS Export numeric macros and table rows from evidence.
cfg = project_config();
r = fullfile(cfg.root,'results');
out = fullfile(cfg.root,'docs','publications');
opts = {'TextType','string'};
audit = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),opts{:});
duplicates = readlines(fullfile(r,'milimb_duplicate_pairs.csv'));
robot = readtable(fullfile(r,'urdf_validation.csv'),opts{:});
workspace = readtable(fullfile(r,'workspace_probe.csv'),opts{:});
raw = readtable(fullfile(r,'control_rollouts.csv'),opts{:});
control = readtable(fullfile(r,'control_summary.csv'),opts{:});
td = readtable(fullfile(r,'td3_summary.csv'),opts{:});
sac = readtable(fullfile(r,'sac_summary.csv'),opts{:});
baseline = readtable(fullfile(r,'eeg_baseline_summary.csv'),opts{:});
deep = readtable(fullfile(r,'eeg_deep_summary.csv'),opts{:});
replay = readtable(fullfile(r,'posterior_replay.csv'),opts{:});
sweep = readtable(fullfile(r,'posterior_sensitivity.csv'),opts{:});
lo = sweep(sweep.Threshold==0.4,:);
assert(all(raw.BlockedMotionViolations==0));
fid = fopen(fullfile(out,'reported-results.tex'),'w');
assert(fid>=0);
appendMacro(fid,'AuditTrials',sprintf('%d',nnz(audit.subject>0)));
appendMacro(fid,'AuditSubjects',sprintf('%d',numel(unique(audit.subject(audit.subject>0)))));
appendMacro(fid,'AuditEligible',sprintf('%d',nnz(audit.status=="ok")));
appendMacro(fid,'AuditPrimary',sprintf('%d',nnz(audit.status=="ok" & audit.paradigm=="I" & ...
    ismember(audit.label,cfg.primaryLabels))));
appendMacro(fid,'DuplicatePairs',sprintf('%d',nnz(strlength(duplicates)>0)-1));
appendMacro(fid,'JacobianResidual',scientific(robot.JacobianError));
appendMacro(fid,'IKResidual',scientific(robot.IKTransformError));
appendMacro(fid,'DynamicsResidual',scientific(robot.AccelerationResidual));
appendMacro(fid,'ObjectOverlaps',sprintf('%d',nnz(workspace.ObjectOverlap)));
appendMacro(fid,'SelfOverlaps',sprintf('%d',nnz(workspace.SelfOverlap)));
appendMacro(fid,'ControlRollouts',sprintf('%d',height(raw)));
for method = ["direct","sequential","synergy","shared"]
    row = control.Dimension==11 & control.Strategy==method;
    appendMacro(fid,"Control"+upper(extractBefore(method,2))+extractAfter(method,1)+"Eleven", ...
        sprintf('%.3f',control.mean_TrackingRMSE(row)));
end
appendMacro(fid,'TDThree',sprintf('%.3f',td.mean_TerminalRMSE(td.Policy=="TD3")));
appendMacro(fid,'TDReference',sprintf('%.3f',td.mean_TerminalRMSE(td.Policy=="setpoint")));
appendMacro(fid,'TDThreeReturn',sprintf('%.2f',td.mean_Return(td.Policy=="TD3")));
appendMacro(fid,'TDReferenceReturn',sprintf('%.2f',td.mean_Return(td.Policy=="setpoint")));
appendMacro(fid,'SACRMSE',sprintf('%.3f',sac.mean_TerminalRMSE(sac.Policy=="SAC")));
appendMacro(fid,'SACReturn',sprintf('%.2f',sac.mean_Return(sac.Policy=="SAC")));
appendMacro(fid,'EEGNetBA',sprintf('%.3f',deep.BalancedAccuracy(deep.Method=="EEGNet")));
appendMacro(fid,'TemporalBA',sprintf('%.3f',deep.BalancedAccuracy(deep.Method=="TCN")));
appendMacro(fid,'TemporalAccuracy',sprintf('%.3f',deep.PooledAccuracy(deep.Method=="TCN")));
appendMacro(fid,'SweepCorrect',sprintf('%d',lo.Left(lo.Cue=="CLH")+lo.Right(lo.Cue=="CRH")));
appendMacro(fid,'SweepFalseRest',sprintf('%d',lo.Left(lo.Cue=="Rest")+lo.Right(lo.Cue=="Rest")));
fclose(fid);
fid = fopen(fullfile(out,'eeg-table.tex'),'w');
assert(fid>=0);
for protocol = ["loso","inter","intra"]
    for method = ["Bandpower-LDA","FBCSP-LDA"]
        for labels = [2 3]
            row = baseline(baseline.Method==method & baseline.WindowSeconds==2 & ...
                baseline.Protocol==protocol & baseline.ClassCount==labels,:);
            assert(height(row)==1);
            fprintf(fid,'%s & %s & %d & %d & %.3f [%.3f, %.3f] \\\\\n',method, ...
                upper(protocol),labels,row.Subjects,row.BalancedAccuracy,row.BootstrapLower,row.BootstrapUpper);
        end
    end
end
for i = 1:height(deep)
    d = deep(i,:);
    fprintf(fid,'%s & Holdout & 3 & %d & %.3f [%.3f, %.3f] \\\\\n',d.Method, ...
        d.TestSubjects,d.BalancedAccuracy,d.BootstrapLower,d.BootstrapUpper);
end
fclose(fid);
fid = fopen(fullfile(out,'replay-table.tex'),'w');
assert(fid>=0);
for i = 1:height(replay)
    fprintf(fid,'%s & %d & %d & %d \\\\\n',replay.Cue(i), ...
        replay.NoAction(i),replay.Left(i),replay.Right(i));
end
fclose(fid);
end

function appendMacro(fid,name,value)
fprintf(fid,'\\newcommand{\\%s}{%s}\n',name,value);
end

function value = scientific(number)
exponent = floor(log10(abs(number)));
value = sprintf('$%.2f\\times 10^{%d}$',number/10^exponent,exponent);
end
