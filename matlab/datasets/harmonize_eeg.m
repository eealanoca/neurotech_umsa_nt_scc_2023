function out = harmonize_eeg(x,source,target)
%HARMONIZE_EEG Align explicitly compatible channels, units and sample rate.
% Source fields: channels, fs, unit, reference. Target fields: channels,
% fs, reference. A dataset adapter must provide trial labels and boundaries.
arguments
    x (:,:) double {mustBeFinite}
    source (1,1) struct
    target (1,1) struct
end
sourceNames = lower(strtrim(string(source.channels(:))));
targetNames = lower(strtrim(string(target.channels(:))));
assert(numel(unique(sourceNames))==numel(sourceNames) && ...
    numel(unique(targetNames))==numel(targetNames) && size(x,2)==numel(sourceNames));
assert(strlength(string(source.reference))>0 && ...
    strcmpi(strtrim(source.reference),strtrim(target.reference)), ...
    'References differ. Provide explicitly rereferenced data and provenance first.');
[present,permutation] = ismember(targetNames,sourceNames);
assert(all(present) && ~isempty(permutation),'Target channels must exist in the source montage.');
assert(isscalar(source.fs) && isscalar(target.fs) && ...
    isfinite(source.fs) && isfinite(target.fs) && source.fs>0 && target.fs>0);
switch string(source.unit)
    case "uV"
        scale = 1;
    case "mV"
        scale = 1e3;
    case "V"
        scale = 1e6;
    otherwise
        error('Declare the source voltage unit as uV, mV or V.');
end
out = x(:,permutation)*scale;
if source.fs~=target.fs
    [p,q] = rat(target.fs/source.fs,1e-8);
    out = resample(out,p,q);
end
end
