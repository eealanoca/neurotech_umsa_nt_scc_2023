function [traces,binMeans] = milimb_waveform_traces(raw)
%MILIMB_WAVEFORM_TRACES Scale one complete montage epoch and pool its signed voltage.
assert(isequal(size(raw),[500 16]) && all(isfinite(raw),'all'), ...
    'Expected one finite 500-sample, 16-channel trial in the MILimbEEG montage.');
common = median(raw,2);
x = [raw-common common];
x = x-median(x,1);
traces = max(-8,min(8,x./max(1.4826*median(abs(x),1),0.1)));
binMeans = reshape(mean(reshape(traces,50,10,17),1),1,170);
end
