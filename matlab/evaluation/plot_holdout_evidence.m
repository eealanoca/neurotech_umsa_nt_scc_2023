function plot_holdout_evidence(methods,matrices,reliability,coverage,subject,cfg)
%PLOT_HOLDOUT_EVIDENCE Draw comparable test-set confusion and confidence plots.
f = figure('Visible','off','Color','w','Position',[0 0 820 670]);
theme(f,"light");
tiledlayout(f,2,2,'Padding','compact','TileSpacing','compact');
names = cfg.labels(cfg.primaryLabels);
for i = 1:numel(methods)
    ax = nexttile;
    C = matrices{i};
    values = 100*C./sum(C,2);
    imagesc(ax,values,[0 100]);
    colormap(ax,parula(120));
    axis(ax,'square');
    xticks(ax,1:3); xticklabels(ax,names);
    yticks(ax,1:3); yticklabels(ax,names);
    xlabel(ax,'Predicted'); ylabel(ax,'Recorded');
    title(ax,methods(i));
    for r = 1:3
        for c = 1:3
            color = 'k';
            if values(r,c)<58, color = 'w'; end
            text(ax,c,r,sprintf('%d\n%.0f%%',C(r,c),values(r,c)), ...
                'Color',color,'HorizontalAlignment','center','FontWeight','bold');
        end
    end
end
exportgraphics(f,fullfile(cfg.root,'figures','eeg_holdout_confusion.pdf'),'ContentType','vector');
close(f);

f = figure('Visible','off','Color','w','Position',[0 0 850 370]);
theme(f,"light");
tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
ax = nexttile;
plot(ax,[0 1],[0 1],':k','HandleVisibility','off'); hold(ax,'on');
for method = methods
    data = reliability(reliability.Method==method,:);
    plot(ax,data.Confidence,data.Accuracy,'-o','LineWidth',1.25,'DisplayName',method);
end
axis(ax,[0.30 1 0 1]);
xlabel(ax,'Mean top-label confidence'); ylabel(ax,'Observed accuracy');
title(ax,'Reliability by confidence bin');
grid(ax,'on');
ax = nexttile;
hold(ax,'on');
for method = methods
    data = coverage(coverage.Method==method & isfinite(coverage.ErrorAmongAccepted),:);
    plot(ax,data.Coverage,data.ErrorAmongAccepted,'-.','LineWidth',1.5,'DisplayName',method);
end
axis(ax,[0 1 0 1]);
xlabel(ax,'Fraction of trials accepted'); ylabel(ax,'Error among accepted trials');
title(ax,'Offline confidence rejection');
legend(ax,'Location','best','Box','off');
grid(ax,'on');
exportgraphics(f,fullfile(cfg.root,'figures','eeg_confidence.pdf'),'ContentType','vector');
close(f);

f = figure('Visible','off','Color','w','Position',[0 0 850 380]);
theme(f,"light");
tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
ax = nexttile;
hold(ax,'on');
for method = ["EEGNet","TCN"]
    data = readtable(fullfile(cfg.root,'results',lower(method)+"_learning_curve.csv"));
    plot(ax,data.Iteration,smoothdata(data.TrainingLoss,'movmean',9),'LineWidth',1.35, ...
        'DisplayName',method+" train");
    valid = isfinite(data.ValidationLoss);
    plot(ax,data.Iteration(valid),data.ValidationLoss(valid),'--o','LineWidth',1.2, ...
        'DisplayName',method+" validation");
end
xlabel(ax,'Update'); ylabel(ax,'Cross-entropy'); title(ax,'Training and validation loss');
grid(ax,'on'); legend(ax,'Location','best','Box','off');
ax = nexttile;
hold(ax,'on');
for id = unique(subject.Subject)'
    rows = subject(subject.Subject==id,:);
    plot(ax,1:numel(methods),rows.BalancedAccuracy,'-o','Color',[0.56 0.67 0.74], ...
        'HandleVisibility','off','MarkerSize',4);
end
means = arrayfun(@(m) mean(subject.BalancedAccuracy(subject.Method==m),'omitnan'),methods);
plot(ax,1:numel(methods),means,'-o','LineWidth',2,'Color',[0.06 0.28 0.48],'DisplayName','Mean');
yline(ax,1/3,':k','HandleVisibility','off');
xticks(ax,1:numel(methods)); xticklabels(ax,methods); xtickangle(ax,17);
xlim(ax,[0.7 4.3]); ylim(ax,[0 0.75]); ylabel(ax,'Subject balanced accuracy');
title(ax,'Test subjects on shared split');
grid(ax,'on'); legend(ax,'Location','best','Box','off');
exportgraphics(f,fullfile(cfg.root,'figures','eeg_model_diagnostics.pdf'),'ContentType','vector');
close(f);
end
