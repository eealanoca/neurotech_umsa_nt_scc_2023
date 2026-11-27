function manifest = audit_milimb(rawRoot,outputPath)
%AUDIT_MILIMB Audit v2 trial files without modifying the originals.
cfg = project_config();
if nargin < 1
    rawRoot = fullfile(cfg.root,'data','raw');
end
if nargin < 2
    outputPath = fullfile(cfg.root,'data','manifests','milimb_trials.csv');
end
assert(isfolder(rawRoot),'Extract MILimbEEG v2 beneath %s.',rawRoot);
listing = dir(fullfile(rawRoot,'**','*.csv'));
N = numel(listing);
assert(N>0,'No MILimbEEG CSV files beneath %s.',rawRoot);
relativePath = strings(N,1);
subject = zeros(N,1);
run = zeros(N,1);
paradigm = strings(N,1);
label = zeros(N,1);
repeat = zeros(N,1);
precedingTask = zeros(N,1);
sampleCount = zeros(N,1);
peakUV = nan(N,1);
minSDUV = nan(N,1);
status = strings(N,1);
sketch = zeros(N,48,'single');
sha256 = strings(N,1);
rawRoot = string(char(java.io.File(rawRoot).getCanonicalPath()));
for i = 1:N
    name = listing(i).name;
    path = string(fullfile(listing(i).folder,name));
    relativePath(i) = extractAfter(path,strlength(rawRoot)+1);
    sha256(i) = sha_file(path);
    if strcmpi(name,'Test_Subject_Annotations.csv')
        status(i) = "annotations";
        continue
    end
    token = regexp(name,'^S([1-9]\d*)R([1-9]\d*)([IM])([1-8])_([0-9_]+)\.csv$', ...
        'tokens','once','ignorecase');
    if isempty(token)
        status(i) = "unrecognized";
        continue
    end
    subject(i) = str2double(token{1});
    run(i) = str2double(token{2});
    paradigm(i) = upper(string(token{3}));
    label(i) = str2double(token{4});
    suffix = str2double(split(string(token{5}),'_'));
    if any(~isfinite(suffix)) || numel(suffix)>2 || (numel(suffix)==2 && label(i)~=8)
        status(i) = "unexpected_suffix";
        continue
    end
    repeat(i) = suffix(end);
    if numel(suffix)==2
        precedingTask(i) = suffix(1);
    end
    try
        x = read_milimb_trial(path,cfg);
        sampleCount(i) = size(x,1);
        if all(isfinite(x),'all')
            snippet = x(round(linspace(1,size(x,1),16)),[1 8 16]);
            snippet = snippet-mean(snippet,1);
            snippet = snippet./max(vecnorm(snippet,2,1),1e-10);
            sketch(i,:) = single(snippet(:)'/sqrt(3));
        end
        peakUV(i) = max(abs(x),[],'all');
        minSDUV(i) = min(std(x,0,1));
        if subject(i)>60
            status(i) = "unexpected_subject";
        elseif any(~isfinite(x),'all')
            status(i) = "nonfinite";
        elseif peakUV(i)>cfg.qualityPeakUV
            status(i) = "large_amplitude";
        elseif minSDUV(i)<cfg.qualityFlatUV
            status(i) = "flat_channel";
        else
            status(i) = "ok";
        end
    catch exception
        if startsWith(exception.identifier,'NeuroProsthesis:')
            status(i) = string(extractAfter(exception.identifier,':'));
        else
            rethrow(exception);
        end
    end
end
manifest = table(relativePath,subject,run,paradigm,label,precedingTask,repeat,sampleCount, ...
    peakUV,minSDUV,status,sha256);
[pairs,affected] = duplicate_trials(manifest,sketch,rawRoot,cfg);
manifest.duplicateSignal = affected;
manifest.status(affected & manifest.status=="ok") = "cross_subject_duplicate";
writetable(pairs,fullfile(cfg.root,'results','milimb_duplicate_pairs.csv'));
manifest = sortrows(manifest,'relativePath');
good = manifest.status=="ok";
[~,uniqueRows] = unique(manifest(good,{'subject','run','paradigm','label','precedingTask','repeat'}),'stable');
if numel(uniqueRows)~=nnz(good)
    keys = manifest(good,{'subject','run','paradigm','label','precedingTask','repeat'});
    [~,~,rowGroup] = unique(keys);
    repeated = accumarray(rowGroup,1)>1;
    goodRows = find(good);
    manifest.status(goodRows(repeated(rowGroup))) = "duplicate_identity";
end
good = manifest.status=="ok";
writetable(manifest,outputPath);
summary = groupsummary(manifest,{'paradigm','label','status'});
writetable(summary,fullfile(cfg.root,'results','milimb_audit.csv'));
fprintf('MILimbEEG located %d CSV files, %d valid trials, %d numbered subjects; %d duplicate pairs.\n', ...
    height(manifest),nnz(good),numel(unique(subject(subject>0))),height(pairs));
end

function hash = sha_file(path)
fid = fopen(path,'r');
assert(fid>=0,'Cannot read %s.',path);
cleanup = onCleanup(@() fclose(fid));
sha = java.security.MessageDigest.getInstance('SHA-256');
while ~feof(fid)
    bytes = fread(fid,65536,'*uint8');
    sha.update(typecast(bytes,'int8'));
end
hash = lower(string(reshape(dec2hex(typecast(sha.digest(),'uint8'),2).',1,[])));
end
