function comparison = write_milimb_finalist_results()
%WRITE_MILIMB_FINALIST_RESULTS Compare locked three-class decoders on matched subjects.
cfg = project_config();
results = fullfile(cfg.root,'results');
publication = fullfile(cfg.root,'docs','publications');
read = @(file) readtable(fullfile(results,file),'TextType','string');
protocol = read('milimb_comparison_lock.csv');
assert(isequal(sort(protocol.Family),["shallow";"spectral";"temporal"]));
primary = logical(protocol.Primary);
assert(nnz(primary)==1 && ...
    abs(protocol.ValidationSubjectBA(primary)-max(protocol.ValidationSubjectBA))<1e-12);
referenceMetrics = read('eeg_holdout_metrics.csv');
referenceMetrics = referenceMetrics(referenceMetrics.Method=="EEGNet",:);
referenceSubjects = read('eeg_holdout_subject_metrics.csv');
referenceSubjects = sortrows(referenceSubjects(referenceSubjects.Method=="EEGNet",:),'Subject');
referenceClasses = read('eeg_holdout_per_class.csv');
referenceClasses = referenceClasses(referenceClasses.Method=="EEGNet",:);
spectralLock = read('milimb_spectral_lock.csv');
referenceBA = referenceSubjects.BalancedAccuracy;
n = height(referenceSubjects);
assert(n==11 && all(isfinite(referenceBA)) && ...
    abs(mean(referenceBA)-referenceMetrics.SubjectBalancedAccuracy)<1e-12);
stream = RandStream('mt19937ar','Seed',cfg.seed+27);
draws = randi(stream,n,n,4000);
families = ["EEGNet";"temporal";"spectral";"shallow"];
methodNames = ["EEGNet";"Waveform model";"Kernel ridge";"Shallow ConvNet"];
comparison = table();
classRows = table();
plotPairs = table(referenceSubjects.Subject,referenceBA,'VariableNames',{'Subject','EEGNet'});
for i = 1:numel(families)
    family = families(i);
    if family=="EEGNet"
        metrics = referenceMetrics;
        subjects = referenceSubjects;
        perClass = referenceClasses;
        matrix = readmatrix(fullfile(results,'eegnet_confusion.csv'));
        val = spectralLock.EEGNetValidationBA;
        isPrimary = false;
    else
        match = protocol.Family==family;
        val = protocol.ValidationSubjectBA(match);
        isPrimary = primary(match);
        prefix = "milimb_"+family+"_";
        metrics = read(prefix+"metrics.csv");
        subjects = sortrows(read(prefix+"subjects.csv"),'Subject');
        perClass = read(prefix+"per_class.csv");
        matrix = readmatrix(fullfile(results,prefix+"confusion.csv"));
    end
    assert(isequal(subjects.Subject,referenceSubjects.Subject));
    assert(metrics.Trials==435 && metrics.Subjects==11);
    assert(isequal(sum(matrix,2),referenceClasses.Support,perClass.Support));
    assert(isequal(sum(matrix,1)',perClass.Predicted));
    assert(all(abs(diag(matrix)./sum(matrix,2)-perClass.Recall)<1e-12));
    ba = subjects.BalancedAccuracy;
    assert(all(isfinite(ba)) && abs(mean(ba)-metrics.SubjectBalancedAccuracy)<1e-12);
    delta = ba-referenceBA;
    ci = prctile(mean(ba(draws),1),[2.5 97.5]);
    paired = prctile(mean(delta(draws),1),[2.5 97.5]);
    metrics = metrics(:,referenceMetrics.Properties.VariableNames);
    metrics.Method = methodNames(i);
    metrics = addvars(metrics,family,isPrimary,val,'Before','Method', ...
        'NewVariableNames',{'Family','Primary','ValidationSubjectBA'});
    metrics.BALower = ci(1);
    metrics.BAUpper = ci(2);
    metrics.DeltaVsEEGNet = mean(delta);
    metrics.DeltaLower = paired(1);
    metrics.DeltaUpper = paired(2);
    comparison = [comparison;metrics]; %#ok<AGROW>
    perClass.Method(:) = methodNames(i);
    perClass.Class = referenceClasses.Class;
    classRows = [classRows;perClass]; %#ok<AGROW>
    if isPrimary
        plotPairs.Primary = ba;
        [r,c] = ndgrid(1:3,1:3);
        share = 100*matrix./sum(matrix,2);
        plotCells = table(r(:),c(:),matrix(:),share(:), ...
            'DimensionNames',{'Cells','Variables'},'VariableNames',{'Row','Col','Count','Share'});
    end
end
writetable(comparison,fullfile(results,'milimb_finalist_comparison.csv'));
writetable(classRows,fullfile(results,'milimb_finalist_per_class.csv'));
writetable(plotPairs,fullfile(results,'milimb_finalist_pair_plot.csv'));
writetable(plotCells,fullfile(results,'milimb_finalist_confusion_plot.csv'));
writeTable(comparison,fullfile(publication,'finalist-table.tex'));
writeValues(comparison(comparison.Primary,:),fullfile(publication,'finalist-values.tex'));
end

function writeTable(T,path)
fid = fopen(path,'w');
assert(fid>=0);
clean = onCleanup(@() fclose(fid));
for k=1:height(T)
    delta = sprintf('%+.1f [%+.1f, %+.1f]', ...
        100*T.DeltaVsEEGNet(k),100*T.DeltaLower(k),100*T.DeltaUpper(k));
    if T.Family(k)=="EEGNet", delta = 'Reference'; end
    fprintf(fid,'%s & %.3f & %.3f & %s & %.3f & %.3f %s\n', ...
        T.Method(k),T.ValidationSubjectBA(k),T.SubjectBalancedAccuracy(k), ...
        delta,T.MacroF1(k),T.MacroAUROC(k),'\\');
end
end

function writeValues(T,path)
fid = fopen(path,'w');
assert(fid>=0);
clean = onCleanup(@() fclose(fid));
names = ["PrimaryBA","PrimaryDelta","PrimaryLow","PrimaryHigh","PrimaryName","PrimaryFOne","PrimaryROC"];
values = [compose('%.3f',T.SubjectBalancedAccuracy),compose('%+.1f',100*T.DeltaVsEEGNet), ...
    compose('%+.1f',100*T.DeltaLower),compose('%+.1f',100*T.DeltaUpper),T.Method, ...
    compose('%.3f',T.MacroF1),compose('%.3f',T.MacroAUROC)];
for i=1:numel(names)
    fprintf(fid,'\\newcommand{\\%s}{%s}\n',names(i),values(i));
end
end
