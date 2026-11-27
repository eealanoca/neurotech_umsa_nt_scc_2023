function plot_eeg_baseline(summary,root)
f = figure('Visible','off','Color','w','Position',[0 0 700 340]);
theme(f,"light");
publication_figure(f);
hold on
methods = ["Bandpower-LDA","FBCSP-LDA"];
offsets = [-.035 .035];
styles = ["-o","-s"];
for i = 1:numel(methods)
    rows = summary(summary.Protocol=="loso" & summary.ClassCount==3 & summary.Method==methods(i),:);
    errorbar(rows.WindowSeconds+offsets(i),rows.BalancedAccuracy, ...
        rows.BalancedAccuracy-rows.BootstrapLower,rows.BootstrapUpper-rows.BalancedAccuracy, ...
        styles(i),'LineWidth',1.2,'DisplayName',methods(i));
end
yline(1/3,':','DisplayName','Chance (1/3)','LineWidth',1);
xlabel('Completed window length (s)');
ylabel('Subject mean balanced accuracy');
legend('Location','best','Box','off');
ylim([0.28 0.39]);
xticks(unique(summary.WindowSeconds));
grid on
publication_figure(f);
exportgraphics(f,fullfile(root,'figures','eeg_baseline.pdf'),'ContentType','vector');
close(f);
end
