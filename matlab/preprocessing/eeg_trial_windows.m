function [X,Y,trialIndex,endSample] = eeg_trial_windows(list,root,cfg,samples,hop)
%EEG_TRIAL_WINDOWS Assemble demeaned completed windows with trial identifiers.
starts = 1:hop:(cfg.trialRows-samples+1);
count = numel(starts);
X = zeros(numel(cfg.channels),samples,1,height(list)*count,'single');
trialIndex = repelem((1:height(list))',count);
endSample = repmat((starts+samples-1)',height(list),1);
for i = 1:height(list)
    signal = read_milimb_trial(fullfile(root,list.relativePath(i)),cfg);
    for j = 1:count
        first = starts(j);
        window = signal(first:first+samples-1,:);
        X(:,:,1,(i-1)*count+j) = single((window-mean(window,1))');
    end
end
Y = categorical(list.label(trialIndex));
end
