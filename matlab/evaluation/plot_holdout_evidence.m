function plot_holdout_evidence(methods,matrices,reliability,coverage,subject,cfg)
%PLOT_HOLDOUT_EVIDENCE Compare row shares on one sequential color scale.
root = fullfile(cfg.root,'figures');
[colors,markers] = modelStyles();
names = ["Left","Right","Rest"];
f = figure('Visible','off','Color','w','Position',[0 0 830 645]);
theme(f,"light");
publication_figure(f);
layout = tiledlayout(f,2,2,'Padding','compact','TileSpacing','compact');
blues = [247 251 255; 222 235 247; 198 219 239; 158 202 225; 107 174 214; ...
    66 146 198; 33 113 181; 8 81 156; 8 48 107]/255;
scale = interp1(linspace(0,100,9),blues,0:100);
for i = 1:numel(methods)
    ax = nexttile(layout);
    C = matrices{i};
    values = round(100*C./sum(C,2),1);
    imagesc(ax,values,[0 100]);
    colormap(ax,scale);
    axis(ax,'square');
    xticks(ax,1:3); xticklabels(ax,names);
    yticks(ax,1:3); yticklabels(ax,names);
    title(ax,methods(i),'FontSize',12,'FontWeight','bold');
    ax.TickLength = [0 0]; ax.FontSize = 11;
    hold(ax,'on');
    for boundary = [1.5 2.5]
        line(ax,[.5 3.5],[boundary boundary],'Color','w','LineWidth',.85);
        line(ax,[boundary boundary],[.5 3.5],'Color','w','LineWidth',.85);
    end
    for r = 1:3
        for c = 1:3
            rgb = scale(round(values(r,c))+1,:);
            foreground = [0.08 0.13 0.18];
            if rgb*[0.2126;0.7152;0.0722]<0.50, foreground = [1 1 1]; end
            text(ax,c,r-.11,sprintf('%.0f%%',values(r,c)), ...
                'Color',foreground,'HorizontalAlignment','center','FontSize',12,'FontWeight','bold');
            text(ax,c,r+.16,sprintf('n = %d',C(r,c)), ...
                'Color',foreground,'HorizontalAlignment','center','FontSize',9.5);
        end
    end
end
c = colorbar(ax);
c.Layout.Tile = 'east';
c.Ticks = 0:25:100;
c.Label.String = 'Share of recorded cue (%)';
xTitle = xlabel(layout,'Predicted class');
yTitle = ylabel(layout,'Recorded cue');
set([xTitle yTitle],'FontName','Nimbus Roman No9 L');
publication_figure(f);
exportgraphics(f,fullfile(root,'eeg_holdout_confusion.pdf'),'ContentType','vector');
close(f);

f = figure('Visible','off','Color','w','Position',[0 0 900 370]);
theme(f,"light");
publication_figure(f);
layout = tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
ax1 = nexttile(layout);
plot(ax1,[0 1],[0 1],':','Color',[.37 .40 .43],'HandleVisibility','off'); hold(ax1,'on');
ax2 = nexttile(layout); hold(ax2,'on');
series = gobjects(1,numel(methods));
for i = 1:numel(methods)
    method = methods(i);
    data = reliability(reliability.Method==method,:);
    scatter(ax1,data.Confidence,data.Accuracy,13+38*sqrt(data.Trials/max(data.Trials)), ...
        'Marker',markers{i},'MarkerEdgeColor',colors(i,:), ...
        'LineWidth',1.2,'DisplayName',method);
    data = coverage(coverage.Method==method & isfinite(coverage.ErrorAmongAccepted),:);
    series(i) = plot(ax2,data.Coverage,data.ErrorAmongAccepted,'-', ...
        'Color',colors(i,:),'Marker',markers{i},'MarkerIndices',1:3:height(data), ...
        'MarkerSize',3.5,'LineWidth',1.2,'DisplayName',method);
end
axis(ax1,[0.29 1.01 -0.025 1.025]);
axis(ax2,[-0.015 1.015 -0.025 1.025]);
xticks(ax1,0.3:0.1:1); xticks(ax2,0:0.2:1);
yticks(ax1,0:0.2:1); yticks(ax2,0:0.2:1);
formatAxes(ax1,'Mean confidence','Observed accuracy','Reliability');
formatAxes(ax2,'Fraction of trials accepted','Error among accepted trials','Coverage and error');
key = legend(ax2,series,'NumColumns',4,'Box','off');
key.Layout.Tile = 'south';
publication_figure(f);
exportgraphics(f,fullfile(root,'eeg_confidence.pdf'),'ContentType','vector');
close(f);

f = figure('Visible','off','Color','w','Position',[0 0 895 385]);
theme(f,"light");
publication_figure(f);
layout = tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
ax = nexttile(layout);
hold(ax,'on');
for i = 1:2
    model = ["EEGNet","TCN"];
    method = model(i);
    data = readtable(fullfile(cfg.root,'results',lower(method)+"_learning_curve.csv"));
    plot(ax,data.Iteration,smoothdata(data.TrainingLoss,'movmean',9),'Color',colors(i,:), ...
        'LineWidth',1.3,'DisplayName',method+" train");
    valid = isfinite(data.ValidationLoss);
    plot(ax,data.Iteration(valid),data.ValidationLoss(valid),'--','Color',colors(i,:), ...
        'Marker',markers{i},'LineWidth',1.15,'DisplayName',method+" validation");
end
formatAxes(ax,'Training update','Cross-entropy','Learning curves');
key = legend(ax,'NumColumns',2,'Box','off');
key.Layout.Tile = 'south';
ax = nexttile(layout);
hold(ax,'on');
for id = unique(subject.Subject)'
    rows = subject(subject.Subject==id,:);
    plot(ax,1:numel(methods),rows.BalancedAccuracy,'-o','Color',[0.70 0.75 0.78], ...
        'HandleVisibility','off','MarkerSize',3);
end
means = arrayfun(@(m) mean(subject.BalancedAccuracy(subject.Method==m),'omitnan'),methods);
plot(ax,1:numel(methods),means,'-o','LineWidth',1.75,'Color',colors(1,:), ...
    'MarkerFaceColor',colors(1,:),'MarkerSize',4);
yline(ax,1/3,':','Color',[.38 .41 .44],'HandleVisibility','off');
xticks(ax,1:numel(methods)); xticklabels(ax,["Band LDA","CSP LDA","EEGNet","TCN"]);
xlim(ax,[0.75 4.25]); ylim(ax,[0 .75]);
formatAxes(ax,'Classifier','Balanced accuracy','Common holdout by subject');
publication_figure(f);
exportgraphics(f,fullfile(root,'eeg_model_diagnostics.pdf'),'ContentType','vector');
close(f);
end

function formatAxes(ax,x,y,heading)
xlabel(ax,x); ylabel(ax,y); title(ax,heading,'FontSize',12);
set(ax,'FontSize',10.5,'TickDir','out','Box','off','GridAlpha',.14);
grid(ax,'on');
end

function [colors,markers] = modelStyles()
colors = [0.085 0.32 0.50; 0.66 0.30 0.13; 0.14 0.44 0.38; 0.40 0.31 0.55];
markers = {'o','s','^','d'};
end
