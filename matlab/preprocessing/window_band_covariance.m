function [C,windows] = window_band_covariance(x,samples,hop,fs,bands)
%WINDOW_BAND_COVARIANCE Cross-spectral covariance of completed trailing windows.
count = size(x,2);
C = zeros(count,count,size(bands,1));
wins = 1:hop:(size(x,1)-samples+1);
windows = numel(wins);
assert(windows>0);
nfft = max(256,2^nextpow2(samples));
frequency = (0:floor(nfft/2))'*fs/nfft;
taper = 0.5-0.5*cos(2*pi*(0:samples-1)'/(samples-1));
for start = wins
    window = x(start:start+samples-1,:);
    window = (window-mean(window,1)).*taper;
    transformed = fft(window,nfft,1)/sqrt(sum(taper.^2)*nfft);
    for b = 1:size(bands,1)
        mask = frequency>=bands(b,1) & frequency<bands(b,2);
        data = transformed(mask,:);
        C(:,:,b) = C(:,:,b) + 2*real(data'*data);
    end
end
C = C/windows;
end
