function summary = train_position_policy(method,episodes)
%TRAIN_POSITION_POLICY Train and evaluate a bounded simulation-only policy.
cfg = project_config();
if nargin < 1, method = "TD3"; end
if nargin < 2, episodes = 48; end
method = upper(string(method));
rng(cfg.seed,'twister');
observation = rlNumericSpec([14 1],'Name','position_velocity_cue_quality_reference');
action = rlNumericSpec([3 1],'LowerLimit',-ones(3,1), ...
    'UpperLimit',ones(3,1),'Name','bounded_position_residual');
environment = rlFunctionEnv(observation,action, ...
    @(a,s) advance(a,s),@resetEpisode);
initial = rlAgentInitializationOptions('NumHiddenUnit',32);
switch method
    case "TD3"
        agent = rlTD3Agent(observation,action,initial);
    case "SAC"
        agent = rlSACAgent(observation,action,initial);
    otherwise
        error('Choose TD3 or SAC.');
end
agent.AgentOptions.SampleTime = cfg.sampleTime;
agent.AgentOptions.MiniBatchSize = 32;
agent.AgentOptions.ExperienceBufferLength = 10000;
options = rlTrainingOptions('MaxEpisodes',episodes,'MaxStepsPerEpisode',42, ...
    'Verbose',false,'Plots','none','UseParallel',false);
training = train(agent,environment,options);
score = summaryEpisode(training);
writetable(score,fullfile(cfg.root,'results',lower(method)+"_training.csv"));
agent.UseExplorationPolicy = false;
rows = {};
for k = 1:24
    for policy = ["setpoint",method]
        rng(cfg.seed+1000+k,'twister');
        [state,in] = resetEpisode();
        stop = false;
        rewardSum = 0;
        while ~stop
            if policy=="setpoint"
                residual = zeros(3,1);
            else
                value = getAction(agent,{state});
                residual = value{1};
            end
            [state,reward,stop,in] = advance(residual,in);
            rewardSum = rewardSum+reward;
        end
        terminal = norm(in.goal-in.position)/sqrt(3);
        rows{end+1,1} = table(policy,k,rewardSum,terminal,terminal<=0.08, ...
            in.collisions,'VariableNames',{'Policy','Replicate','Return', ...
            'TerminalRMSE','Success','ObstacleTicks'}); %#ok<AGROW>
    end
end
runs = vertcat(rows{:});
summary = groupsummary(runs,'Policy','mean',{'Return','TerminalRMSE','Success','ObstacleTicks'});
writetable(runs,fullfile(cfg.root,'results',lower(method)+"_rollouts.csv"));
writetable(summary,fullfile(cfg.root,'results',lower(method)+"_summary.csv"));
save(fullfile(cfg.root,'data','processed',lower(method)+"_policy.mat"),'agent');
end

function [state,sim] = resetEpisode()
sim.position = zeros(3,1);
sim.velocity = zeros(3,1);
sim.command = zeros(3,1);
sim.goal = (rand(3,1)-0.5)*1.10;
sim.cue = randi(3);
if sim.cue==3
    sim.goal(:) = 0;
end
sim.response = 0.13+0.18*rand();
sim.delay = randi([0 3]);
sim.history = zeros(3,4);
sim.tick = 0;
sim.collisions = 0;
sim = sense(sim);
state = observationVector(sim);
end

function [state,reward,done,sim] = advance(action,sim)
sim.tick = sim.tick+1;
action = min(1,max(-1,action(:)));
request = max(-1,min(1,sim.reference+0.35*action));
last = sim.command;
[predicted,which] = max(sim.probabilities);
if predicted>=0.70 && which~=3 && sim.quality
    sim.command = last+min(0.09,max(-0.09,request-last));
end
sim.history = [sim.command sim.history(:,1:3)];
previous = sim.position;
sim.position = previous+sim.response*(sim.history(:,sim.delay+1)-previous);
sim.velocity = (sim.position-previous)/0.05;
error = sum((sim.goal-sim.position).^2);
obstacle = norm(sim.position-[0.42;-0.32;0.42])<0.14;
sim.collisions = sim.collisions+obstacle;
reward = -error-0.02*sum(sim.velocity.^2)-0.03*sum((sim.command-last).^2)-0.8*obstacle;
done = sim.tick>=42;
sim = sense(sim);
state = observationVector(sim);
end

function sim = sense(sim)
p = 0.11+0.06*rand(3,1);
p(sim.cue) = 0.70+0.25*rand();
if rand()<0.12
    p = p(randperm(3));
end
sim.probabilities = p(:)/sum(p);
sim.quality = rand()>0.08;
sim.reference = min(0.7,max(-0.7,sim.goal+0.055*randn(3,1)));
if sim.cue==3
    sim.reference(:) = 0;
end
end

function x = observationVector(sim)
x = [sim.position;sim.velocity;sim.probabilities;max(sim.probabilities); ...
    sim.reference;double(sim.quality)];
end

function score = summaryEpisode(training)
score = table(training.EpisodeIndex(:),training.EpisodeReward(:),training.AverageReward(:), ...
    'VariableNames',{'Episode','Return','TrailingMean'});
end
