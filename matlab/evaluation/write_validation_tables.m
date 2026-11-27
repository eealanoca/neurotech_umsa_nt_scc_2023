function write_validation_tables()
%WRITE_VALIDATION_TABLES Export revision validation tables from measured CSVs.
cfg = project_config();
root = fullfile(cfg.root,'results');
out = fullfile(cfg.root,'docs','publications');
read = @(file) readtable(fullfile(root,file),'TextType','string');
r = read('eeg_revision_holdout.csv');
v = read('eeg_revision_locked_model.csv');
old = read('eeg_holdout_metrics.csv');
old = old(old.Method=="EEGNet",:);
external = read('eegmmidb_metrics.csv');
cal = read('eegmmidb_final_calibration.csv');
temp = read('eegmmidb_temperature.csv');
write('validation-milimb-table',compose('%s & %.3f & %.3f & %.3f & %.3f & %.3f', ...
    ["EEGNet";"Spatial LDA"],[old.SubjectBalancedAccuracy;r.SubjectBalancedAccuracy], ...
    [old.MacroF1;r.MacroF1],[old.MacroAUROC;r.MacroAUROC],[old.LogLoss;r.LogLoss],[old.ECE;r.ECE]));
write('validation-external-table',compose('%s & %s & %d & %.3f [%.3f, %.3f] & %.3f', ...
    external.Protocol,external.Method,external.Trials,external.SubjectBalancedAccuracy, ...
    external.BALower,external.BAUpper,external.MacroAUROC));
write('validation-calibration-table',compose('%s & %.3f & %.3f & %.3f & %.3f', ...
    ["Raw tangent LDA";"Temperature-scaled"],cal.SubjectBalancedAccuracy, ...
    cal.StableLogLoss,cal.Brier,cal.ECE));
x = table((1:3)','VariableNames',{'Method'});
for tag = ["All","Final"]
    protocol = "Run-held-out";
    if tag=="Final", protocol = "Final run"; end
    chosen = external(external.Protocol==protocol,:);
    assert(isequal(chosen.Method,["Bandpower-LDA";"FBCSP-LDA";"Tangent LDA"]));
    x.(tag+"BA") = chosen.SubjectBalancedAccuracy;
    x.(tag+"Low") = chosen.SubjectBalancedAccuracy-chosen.BALower;
    x.(tag+"High") = chosen.BAUpper-chosen.SubjectBalancedAccuracy;
end
writetable(x,fullfile(root,'eegmmidb_plot_data.csv'));

fid = fopen(fullfile(out,'validation-values.tex'),'w');
assert(fid>=0);
cleanup = onCleanup(@() fclose(fid));
macro('SpatialHoldoutBA',r.SubjectBalancedAccuracy,'%.3f');
macro('SpatialValidationBA',v.ValidationSubjectBA,'%.3f');
macro('SpatialDelta',r.DeltaVsEEGNet,'%.4f');
macro('SpatialDeltaLow',r.DeltaLower,'%.4f');
macro('SpatialDeltaHigh',r.DeltaUpper,'%.4f');
macro('ExternalFinalBA',cal.SubjectBalancedAccuracy(2),'%.3f');
macro('ExternalSubjects',cal.Subjects(2),'%d');
macro('ExternalTemperature',temp.Temperature,'%.2f');
macro('ExternalLogRaw',cal.StableLogLoss(1),'%.3f');
macro('ExternalLogCalibrated',cal.StableLogLoss(2),'%.3f');
macro('ExternalRawECE',cal.ECE(1),'%.3f');
macro('ExternalScaledECE',cal.ECE(2),'%.3f');

    function write(name,lines)
        descriptor = fopen(fullfile(out,name+".tex"),'w');
        assert(descriptor>=0);
        for line = reshape(string(lines),1,[])
            fprintf(descriptor,'%s %s\n',line,'\\');
        end
        fclose(descriptor);
    end

    function macro(name,value,format)
        fprintf(fid,'\\newcommand{\\%s}{%s}\n',name,sprintf(format,value));
    end
end
