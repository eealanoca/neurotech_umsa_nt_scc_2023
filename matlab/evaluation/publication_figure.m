function publication_figure(fig)
%PUBLICATION_FIGURE Use the paper's Nimbus Roman family for figure text.
face = 'Nimbus Roman No9 L';
set(fig,'DefaultAxesFontName',face,'DefaultTextFontName',face);
set(fig,'DefaultAxesColorOrder',[0.085 0.32 0.50;0.66 0.30 0.13; ...
    0.14 0.44 0.38;0.40 0.31 0.55;0.32 0.36 0.40]);
for h = reshape(findall(fig,'-property','FontName'),1,[])
    set(h,'FontName',face);
end
end
