function rawRoot = extract_milimb(archive)
%EXTRACT_MILIMB Unpack a locally downloaded Mendeley version-2 archive.
cfg = project_config();
if nargin < 1
    archive = fullfile(cfg.root,'data','external','MILimbEEG-v2.zip');
end
rawRoot = fullfile(cfg.root,'data','raw','MILimbEEG-v2');
assert(isfile(archive),'Download MILimbEEG v2 from https://doi.org/10.17632/x8psbz3f6x.2.');
assert(~isfolder(rawRoot),'Extraction directory already exists: %s',rawRoot);
mkdir(rawRoot);
unzip(archive,rawRoot);
end
