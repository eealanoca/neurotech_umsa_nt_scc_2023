function draw_control_figures(summary,example,root)
%DRAW_CONTROL_FIGURES Plot the control benchmark and annotated fault timing.
f = figure('Visible','off','Color','w','Position',[0 0 730 380]);
theme(f,"light");
publication_figure(f);
ax = axes(f,'Position',[.13 .18 .82 .72]);
hold(ax,'on');
strategies = ["direct","sequential","synergy","shared"];
markers = {'-o','-s','-^','-d'};
for i = 1:numel(strategies)
    selected = summary(summary.Strategy==strategies(i),:);
    plot(ax,selected.Dimension,selected.mean_TrackingRMSE,markers{i},'LineWidth',1.35, ...
        'MarkerSize',4.5,'DisplayName',strategies(i));
end
xlabel(ax,'Assigned command dimension');
ylabel(ax,'Tracking RMSE (normalized)');
legend(ax,'Location','northwest','Box','off');
set(ax,'XTick',unique(summary.Dimension),'FontSize',11,'TickDir','out','Box','off','GridAlpha',.16);
grid(ax,'on');
publication_figure(f);
exportgraphics(f,fullfile(root,'figures','control_benchmark.pdf'),'ContentType','vector');
close(f);

f = figure('Visible','off','Color','w','Position',[0 0 790 485]);
theme(f,"light");
publication_figure(f);
layout = tiledlayout(f,2,1,'TileSpacing','compact','Padding','compact');
a = nexttile(layout);
hold(a,'on');
goal = plot(a,example.Time,example.Goal,'--','LineWidth',1.2,'Color',[.39 .42 .45]);
requested = plot(a,example.Time,example.Request,'-','LineWidth',1.20,'Color',[.65 .30 .14]);
position = plot(a,example.Time,example.Position,'-','LineWidth',1.4,'Color',[.08 .33 .53]);
ylabel(a,'Normalized position');
b = nexttile(layout);
stairs(b,example.Time,example.Mode,'LineWidth',1.35,'Color',[.08 .33 .53]);
ylim(b,[0.65 7.35]); yticks(b,1:7);
yticklabels(b,{'Init','Calibrate','Idle','Operate','Degrade','Fault','E-stop'});
xlabel(b,'Simulation time (s)');
ylabel(b,'Supervisor mode');
for ax = [a b]
    set(ax,'FontSize',11,'TickDir','out','Box','off','GridAlpha',.14);
    grid(ax,'on');
    xlim(ax,[0 8]);
    limits = ylim(ax);
    for w = [2.30 4.00 5.00 7.50; 2.70 4.30 5.30 8.00]
        h = patch(ax,w([1 2 2 1]),limits([1 1 2 2]),[.47 .56 .63], ...
            'FaceAlpha',.13,'EdgeColor','none','HandleVisibility','off');
        uistack(h,'bottom');
    end
    ylim(ax,limits);
end
a.XTickLabel = [];
key = legend(a,[goal requested position],{'Goal','Supervisor request','Plant'}, ...
    'NumColumns',3,'Box','off');
key.Layout.Tile = 'north';
publication_figure(f);
exportgraphics(f,fullfile(root,'figures','supervisor_trace.pdf'),'ContentType','vector');
close(f);
end
