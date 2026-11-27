function counts = run_finalist_replay()
%RUN_FINALIST_REPLAY Replay the single observed decision of each complete trial.
cfg = project_config();
root = fullfile(cfg.root,'results');
model = 'neuroprosthesis_control';
P = readtable(fullfile(root,'milimb_temporal_predictions.csv'), ...
    'Delimiter',',','TextType','string');
comparison = readtable(fullfile(root,'milimb_finalist_comparison.csv'),'TextType','string');
assert(isequal(comparison.Family(logical(comparison.Primary)),"temporal"));
assert(height(P)==435 && numel(unique(P.Trial))==435 && numel(unique(P.Subject))==11);
posterior = P{:,[ "Left", "Right", "Rest" ]};
assert(all(isfinite(posterior),'all') && all(posterior>=0,'all') && ...
    all(abs(sum(posterior,2)-1)<1e-5));
[confidence,winner] = max(posterior,[],2);
templates = [0.27 -0.20 0.20; -0.27 0.20 -0.20; 0 0 0];
time = (0:round(4/cfg.sampleTime))'*cfg.sampleTime;
n = height(P);
modes = zeros(n,1);
permitted = false(n,1);
request = zeros(n,3);
U = zeros(numel(time),19);
U(:,12) = 1;   % Valid synthetic disarmed calibration and idle packets.
U(:,14) = 1;   % Quality and sensor flags are healthy throughout.
U(:,16) = 1;
U(end,15) = 1; % Arm only at the observed trial-end timestamp.
load_system(fullfile(cfg.root,'simulink',model+".slx"));
cleanup = onCleanup(@() close_system(model,0));
input(1,n) = Simulink.SimulationInput(model);
for i = 1:n
    U(end,2:4) = templates(winner(i),:);
    U(end,12) = confidence(i);
    U(end,19) = double(winner(i)~=3);
    input(i) = Simulink.SimulationInput(model);
    input(i) = input(i).setVariable('replayInput',[time U]);
    input(i) = input(i).setModelParameter('StopTime','4');
end
% Each simulation cold-starts controller and plant, while reusing compilation.
outputs = sim(input,'UseFastRestart','on','ShowProgress','off');
for i = 1:n
    out = outputs(i);
    assert(isempty(out.ErrorMessage),out.ErrorMessage);
    allowed = logical(out.enabled.Data(:));
    assert(numel(allowed)==numel(time) && all(abs(out.enabled.Time(:)-time)<1e-10));
    q = squeeze(out.request.Data);
    if size(q,1)==11, q=q'; end
    assert(isequal(size(q),[numel(time) 11]));
    assert(~any(allowed(1:end-1)) && all(q(1:end-1,:)==0,'all'));
    assert(out.mode.Data(end-1)==3 && all(out.mode.Data(5:end-1)==3));
    enabledExpected = confidence(i)>=cfg.supervisor(1) && winner(i)~=3;
    assert(allowed(end)==enabledExpected);
    expected = zeros(1,11);
    if enabledExpected
        expected(2:4) = sign(templates(winner(i),:))*cfg.supervisor(4)*cfg.sampleTime;
    end
    assert(max(abs(q(end,:)-expected))<1e-8);
    modes(i) = out.mode.Data(end);
    permitted(i) = allowed(end);
    request(i,:) = q(end,2:4);
end
eventTable = table(P.Trial,P.Subject,P.Cue,winner,confidence,modes,permitted, ...
    request(:,1),request(:,2),request(:,3),'VariableNames', ...
    {'Trial','Subject','Cue','Predicted','Confidence','Mode','Enabled','Request2','Request3','Request4'});
writetable(eventTable,fullfile(root,'milimb_finalist_replay_events.csv'));
event = double(permitted).*winner;
counts = zeros(3,3);
for k = 1:3
    counts(k,:) = [nnz(P.Cue==k & event==0),nnz(P.Cue==k & event==1),nnz(P.Cue==k & event==2)];
end
counts = array2table(counts,'VariableNames',{'Held','Left','Right'});
counts = addvars(counts,["CLH";"CRH";"Rest"],'Before',1,'NewVariableNames','Cue');
writetable(counts,fullfile(root,'milimb_finalist_replay.csv'));
fid = fopen(fullfile(cfg.root,'docs','publications','milimb-finalist-replay-table.tex'),'w');
assert(fid>=0);
fileCleanup = onCleanup(@() fclose(fid));
for i = 1:height(counts)
    fprintf(fid,'%s & %d & %d & %d %s\n',counts.Cue(i),counts.Held(i), ...
        counts.Left(i),counts.Right(i),'\\');
end
end
