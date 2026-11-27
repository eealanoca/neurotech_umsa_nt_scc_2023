function counts = run_posterior_replay()
%RUN_POSTERIOR_REPLAY Drive Simulink using held-out EEGNet window probabilities.
cfg = project_config();
source = fullfile(cfg.root,'results','local_eegnet_posterior.csv');
P = readtable(source);
trial = findgroups(P(:,{'Subject','Run','Label','PrecedingTask','Repeat'}));
[n,~] = size(P);
assert(n==3*max(trial),'Three windows are expected per held-out trial.');
[~,winner] = max([P.Left P.Right P.Rest],[],2);
confidence = max([P.Left P.Right P.Rest],[],2);
% Each batch has 4.5 s of replay and inter-trial disarm.
frames = 90;
U = zeros(frames*max(trial),19);
T = (0:size(U,1)-1)'*cfg.sampleTime;
expected = zeros(size(U,1),1);
for i = 1:max(trial)
    indices = find(trial==i);
    [~,order] = sort(P.WindowEndSeconds(indices));
    sequence = indices(order);
    block = (i-1)*frames+(1:frames);
    U(block,12) = 1;
    U(block,14) = 1;
    U(block,16) = 1;
    U(block(12:end),15) = 1;
    for k = sequence'
        start = round(P.WindowEndSeconds(k)/cfg.sampleTime)+1;
        range = start:min(start+round(1/cfg.sampleTime)-1,frames);
        rows = block(range);
        U(rows,12) = confidence(k);
        U(rows,13) = (0:numel(rows)-1)'*cfg.sampleTime;
        U(rows,19) = winner(k)~=3;
        if winner(k)==1
            U(rows,2:4) = repmat([0.27 -0.20 0.20],numel(rows),1);
        elseif winner(k)==2
            U(rows,2:4) = repmat([-0.27 0.20 -0.20],numel(rows),1);
        end
        expected(rows) = winner(k);
    end
end
model = build_control_model();
cleanup = onCleanup(@() close_system(model,0));
input = Simulink.SimulationInput(model);
input = input.setVariable('replayInput',[T U]);
input = input.setModelParameter('StopTime',num2str(T(end),17));
output = sim(input);
allowed = logical(output.enabled.Data(:));
assert(numel(allowed)==numel(T));
assert(~any(allowed & (U(:,13)>cfg.supervisor(2) | U(:,12)<cfg.supervisor(1) | expected==3)));
trueLabel = splitapply(@(x)x(1),P.Label,trial);
counts = tally(allowed,expected,trueLabel,frames,cfg.primaryLabels);
writetable(counts,fullfile(cfg.root,'results','posterior_replay.csv'));

% Descriptive sensitivity on the same held-out data. No threshold is selected.
sweep = table();
for threshold = [0.40 0.50 0.60 cfg.supervisor(1)]
    settings = cfg.supervisor;
    settings(1) = threshold;
    state = [zeros(11,1);1;0];
    enabled = false(size(U,1),1);
    for k = 1:size(U,1)
        [state,~,enabled(k)] = supervisor_step(U(k,:)',state,settings,cfg.sampleTime);
    end
    if threshold==cfg.supervisor(1)
        assert(isequal(allowed,enabled),'MATLAB and Simulink supervisor decisions differ.');
    end
    tab = tally(enabled,expected,trueLabel,frames,cfg.primaryLabels);
    sweep = [sweep;addvars(tab,repmat(threshold,3,1),'Before',1, ...
        'NewVariableNames','Threshold')]; %#ok<AGROW>
end
writetable(sweep,fullfile(cfg.root,'results','posterior_sensitivity.csv'));
end

function counts = tally(allowed,expected,trueLabel,frames,labels)
first = zeros(numel(trueLabel),1);
for i = 1:numel(trueLabel)
    rows = (i-1)*frames+(1:frames);
    firstAction = find(allowed(rows),1);
    if ~isempty(firstAction), first(i) = expected(rows(firstAction)); end
end
counts = zeros(3,4);
for i = 1:3
    for j = 0:3
        counts(i,j+1) = nnz(trueLabel==labels(i) & first==j);
    end
end
assert(all(counts(:,4)==0));
counts = array2table(counts(:,1:3),'VariableNames',{'NoAction','Left','Right'});
counts = addvars(counts,["CLH";"CRH";"Rest"],'Before',1,'NewVariableNames','Cue');
end
