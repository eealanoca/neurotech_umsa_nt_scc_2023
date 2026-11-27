function summary = eeg_descriptives()
%EEG_DESCRIPTIVES Summarize MI band power and electrode correlation by cue.
cfg = project_config();
root = fullfile(cfg.root,'data','raw');
manifest = readtable(fullfile(cfg.root,'data','manifests','milimb_trials.csv'),'TextType','string');
trials = manifest(manifest.status=="ok" & manifest.paradigm=="I" & ...
    ismember(manifest.label,[1 cfg.primaryLabels]),:);
classes = [1 cfg.primaryLabels];
freq = (0:256)'*cfg.fs/512;
power = zeros(numel(freq),16,numel(classes));
channelR = zeros(16,16,numel(classes));
N = zeros(numel(classes),1);
taper = 0.5-0.5*cos(2*pi*(0:499)'/499);
for i = 1:height(trials)
    x = read_milimb_trial(fullfile(root,trials.relativePath(i)),cfg);
    class = find(classes==trials.label(i));
    z = fft((x-mean(x,1)).*taper,512,1);
    psd = abs(z(1:257,:)).^2/(cfg.fs*sum(taper.^2));
    psd(2:end-1,:) = 2*psd(2:end-1,:);
    power(:,:,class) = power(:,:,class)+psd;
    channelR(:,:,class) = channelR(:,:,class)+corrcoef(x);
    N(class) = N(class)+1;
end
summary = table();
root = fullfile(cfg.root,'results');
f = figure('Color','w','Visible','off','Position',[0 0 660 340]);
theme(f,"light");
publication_figure(f);
hold on
for i = 1:numel(classes)
    label = cfg.labels(classes(i));
    psd = power(:,:,i)/N(i);
    channelR(:,:,i) = channelR(:,:,i)/N(i);
    writematrix(channelR(:,:,i),fullfile(root,"eeg_corr_"+lower(label)+".csv"));
    band = zeros(16,2);
    for b = 1:2
        use = freq>=cfg.bands(b,1) & freq<cfg.bands(b,2);
        band(:,b) = sum(psd(use,:),1)'*(freq(2)-freq(1));
    end
    summary = [summary;table(repmat(label,16,1),cfg.channels', ...
        band(:,1),band(:,2),repmat(N(i),16,1),'VariableNames', ...
        {'Cue','Electrode','MuPowerUV2','BetaPowerUV2','Trials'})]; %#ok<AGROW>
    plot(freq,10*log10(mean(psd,2)),'LineWidth',1.2,'DisplayName',label);
end
xlabel('Frequency (Hz)');
ylabel('Mean power spectral density (dB re 1 µV²/Hz)','Interpreter','none');
xlim([5 45]); grid on
legend('Location','best','Box','off');
publication_figure(f);
exportgraphics(f,fullfile(cfg.root,'figures','eeg_descriptives.pdf'),'ContentType','vector');
close(f);
writetable(summary,fullfile(root,'eeg_channels.csv'));
end
