function write_extension_tables()
%WRITE_EXTENSION_TABLES Make LaTeX table rows directly from the revision CSVs.
cfg = project_config();
out = fullfile(cfg.root,'docs','publications');
read = @(name) readtable(fullfile(cfg.root,'results',name),'TextType','string');
m = read('eeg_holdout_metrics.csv');
write('holdout-table',compose('%s & %.3f & %.3f & %.3f & %.3f & %.3f & %.3f', ...
    m.Method,m.PooledAccuracy,m.SubjectBalancedAccuracy,m.MacroF1,m.MacroAUROC,m.Brier,m.ECE));
c = read('eeg_holdout_per_class.csv');
write('holdout-class-table',compose('%s & %s & %d & %d & %.3f & %.3f & %.3f', ...
    c.Method,upper(c.Class),c.Support,c.Predicted,c.Precision,c.Recall,c.F1));
r = read('replay_operating_points.csv');
write('replay-operating-table',compose('%.2f & %.1f & %.1f & %.1f & %.1f', ...
    r.Threshold,100*r.CorrectHand,100*r.WrongHand,100*r.AbstainedHand,100*r.ActivatedRest));
t = read('control_paired_intervals.csv');
t = t(t.Dimension==11,:);
write('tracking-table',compose('%s & %.3f & %.3f & %.3f & %d/%d & %+.3f [%+.3f, %+.3f]', ...
    t.Strategy,t.MeanTracking,t.SDTracking,t.MedianTerminal,t.Successes,t.Runs,t.PairedDelta,t.Lower,t.Upper));
p = read('policy_paired_intervals.csv');
write('policy-table',compose('%s & %d & %+.3f [%+.3f, %+.3f] & %d', ...
    p.Policy,p.MatchedSeeds,p.DeltaTerminalRMSE,p.Lower,p.Upper,p.LowerErrorSeeds));
s = read('assembly_motion_joint_metrics.csv');
names = ["shoulder_shrug","shoulder_pitch","elbow_pitch","wrist_pitch","middle_flex","middle_distal"];
[ok,i] = ismember(names,s.Joint);
assert(all(ok));
s = s(i,:);
position = s.PositionRMSE;
position(s.Type=="prismatic") = 1000*position(s.Type=="prismatic");
units = repmat("rad",height(s),1);
units(s.Type=="prismatic") = "mm";
effort = s.EffortUnit;
write('assembly-effort-table',compose('%s & %.3f %s & %.3f & %.3f %s & %.3f', ...
    replace(s.Joint,'_',' '),position,units,s.EffortRMS,s.PeakAbsoluteEffort,effort,s.AbsoluteJointWorkJ));
b = read('deployment_process_summary.csv');
write('deployment-table',compose('%s & %s & %d & %.1f & %.1f & %.0f & %d', ...
    b.Backend,b.Workload,b.Runs,b.MedianMs,b.P95Ms,b.MedianKiB,b.PeakKiB));
meshes = read('assembly_mesh_inventory.csv');
v = read('assembly_motion_validation.csv');
fid = fopen(fullfile(out,'extension-values.tex'),'w');
assert(fid>=0);
fprintf(fid,'%s\n',sprintf('\\newcommand{\\MeshSourceParts}{%d}',height(meshes)));
fprintf(fid,'%s\n',sprintf('\\newcommand{\\MeshTriangles}{%d}',sum(meshes.ReducedTriangles)));
fprintf(fid,'%s\n',sprintf('\\newcommand{\\MeshOriginalTriangles}{%d}',sum(meshes.OriginalTriangles)));
fprintf(fid,'%s\n',sprintf('\\newcommand{\\MaxCouplingError}{%s}',asScientific(v.MaxNativeCoordinateCouplingResidual)));
fclose(fid);

    function write(name,lines)
        descriptor = fopen(fullfile(out,name+".tex"),'w');
        assert(descriptor>=0);
        for line = reshape(string(lines),1,[])
            fprintf(descriptor,'%s %s\n',line,'\\');
        end
        fclose(descriptor);
    end
end

function textValue = asScientific(x)
power = floor(log10(x));
textValue = sprintf('$%.2f\\times10^{%d}$',x/10^power,power);
end
