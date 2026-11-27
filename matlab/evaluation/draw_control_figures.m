function draw_control_figures(summary,example,root)
f = figure('Visible','off','Color','w','Position',[0 0 730 360]);
theme(f,"light");
hold on
strategies = ["direct","sequential","synergy","shared"];
markers = {'-o','-s','-^','-d'};
for i = 1:numel(strategies)
    selected = summary(summary.Strategy==strategies(i),:);
    plot(selected.Dimension,selected.mean_TrackingRMSE,markers{i},'LineWidth',1.3);
end
xlabel('Assigned command dimension');
ylabel('Tracking RMSE (normalized)');
legend(strategies,'Location','northwest','Box','off');
set(gca,'XTick',unique(summary.Dimension),'FontSize',11);
grid on
exportgraphics(f,fullfile(root,'figures','control_benchmark.pdf'),'ContentType','vector');
close(f);
f = figure('Visible','off','Color','w','Position',[0 0 730 440]);
theme(f,"light");
tiledlayout(2,1,'TileSpacing','compact','Padding','compact');
nexttile;
plot(example.Time,[example.Goal example.Request example.Position],'LineWidth',1.2);
ylabel('Normalized position');
legend('Goal','Supervisor request','Plant','Location','best','Box','off');
grid on
nexttile;
stairs(example.Time,example.Mode,'LineWidth',1.2);
ylim([0.7 7.3]); yticks(1:7);
yticklabels({'Init','Calibrate','Idle','Operate','Degrade','Fault','E-stop'});
xlabel('Simulation time (s)');
ylabel('Supervisor mode');
grid on
exportgraphics(f,fullfile(root,'figures','supervisor_trace.pdf'),'ContentType','vector');
close(f);
end
