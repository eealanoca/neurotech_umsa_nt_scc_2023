function x = read_milimb_trial(path,cfg)
%READ_MILIMB_TRIAL Read the 16 EEG channels and validate the export index.
fid = fopen(path,'r');
assert(fid>=0,'Cannot open %s.',path);
cleanup = onCleanup(@() fclose(fid));
header = string(fgetl(fid));
fields = split(header,',');
hasIndex = numel(fields)==numel(cfg.channels)+1 && (fields(1)=="" || strcmpi(fields(1),"NaN"));
if hasIndex
    fields(1) = [];
end
if ~isequal(str2double(fields(:))',0:numel(cfg.channels)-1)
    error('NeuroProsthesis:ChannelHeader','Expected EEG header slots 0 through 15: %s',path);
end
data = readmatrix(path,'FileType','text','NumHeaderLines',1);
if ~isequal(size(data),[cfg.trialRows numel(cfg.channels)+hasIndex])
    error('NeuroProsthesis:TrialShape','Unexpected trial sample or channel count: %s',path);
end
if hasIndex && ~isequal(data(:,1),(0:cfg.trialRows-1)')
    error('NeuroProsthesis:SampleIndex','Unexpected export sample index: %s',path);
end
x = data(:,1+hasIndex:end);
end
