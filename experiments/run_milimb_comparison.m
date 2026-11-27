function summary = run_milimb_comparison(stage)
%RUN_MILIMB_COMPARISON Select the primary family before scoring the common holdout.
% Develop all models first. Lock also supports parallel development jobs.
cfg = project_config();
out = fullfile(cfg.root,'results');
families = ["temporal";"spectral";"shallow"];
jobs = {@evaluate_milimb_temporal,@evaluate_milimb_spectral,@evaluate_milimb_shallow};
lockPath = fullfile(out,'milimb_comparison_lock.csv');
if stage=="develop"
    for i = 1:numel(jobs)
        jobs{i}("develop");
    end
end
ba = zeros(size(families));
digest = strings(size(families));
for i = 1:numel(families)
    path = fullfile(out,"milimb_"+families(i)+"_lock.csv");
    row = readtable(path);
    assert(height(row)==1 && isfinite(row.ValidationSubjectBA));
    ba(i) = row.ValidationSubjectBA;
    md = java.security.MessageDigest.getInstance('SHA-256');
    fid = fopen(path,'rb');
    assert(fid>=0);
    bytes = fread(fid,Inf,'*uint8'); fclose(fid);
    md.update(typecast(bytes,'int8'));
    digest(i) = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2)',1,[]));
end
[~,primary] = max(ba);
summary = table(families,ba,double((1:numel(jobs))'==primary),digest, ...
    'VariableNames',{'Family','ValidationSubjectBA','Primary','SettingsSHA256'});
if stage=="develop" || stage=="lock"
    writetable(summary,lockPath);
elseif stage=="test"
    frozen = readtable(lockPath,'TextType','string');
    assert(isequal(frozen.Family,summary.Family) && isequal(frozen.SettingsSHA256,summary.SettingsSHA256) ...
        && isequal(frozen.Primary,summary.Primary) && max(abs(frozen.ValidationSubjectBA-ba))<1e-12, ...
        'Family settings differ from the locked development results.');
    for i = 1:numel(jobs)
        jobs{i}("test");
    end
    write_milimb_finalist_results();
else
    error('Stage must be develop, lock or test.');
end
end
