function summary = run_control_benchmark()
%RUN_CONTROL_BENCHMARK Matched within-dimension targets and seeded faults.
cfg = project_config();
rng(cfg.seed,'twister');
model = build_control_model();
cleanup = onCleanup(@() close_system(model,0));
T = (0:cfg.sampleTime:8)';
n = numel(T);
dimensions = cfg.controlDimensions(cfg.controlDimensions<=11);
replicates = 8;
strategies = ["direct","sequential","synergy","shared"];
rows = cell(numel(dimensions)*numel(strategies)*replicates,1);
example = table();
row = 0;
base = [ones(11,1)/sqrt(11) sqrt(2/11)*cos(pi*((0:10)'+0.5)*(1:10)/11)];
assert(size(base,2)==11);
for d = dimensions
    for repeat = 1:replicates
        goal = (2*rand(d,1)-1)*0.55;
        goal(abs(goal)<0.12) = 0.12;
        basis = base(:,1:d);
        desired = basis*goal;
        noise = 0.055*randn(n,d);
        confidence = min(1,max(0,0.88+0.09*randn(n,1)));
        stale = T>=2.30 & T<2.70;
        badSignal = T>=4.00 & T<4.30;
        neutral = T>=5.00 & T<5.30;
        emergency = T>=7.50;
        arm = T>=0.45;
        for method = strategies
            decoded = goal'+noise;
            if method == "direct"
                requested = (decoded*basis') + 0.11*randnMatched(n,11,repeat,d);
            elseif method == "sequential"
                progress = min(d,max(0,floor((T-0.45)/0.36)+1));
                requested = (decoded.*((1:d)<=progress))*basis';
            elseif method == "synergy"
                requested = decoded*basis';
            else
                requested = (0.65*goal'+0.35*decoded)*basis';
            end
            U = [requested confidence double(stale)*0.6 double(~badSignal) ...
                double(arm) ones(n,1) double(emergency) zeros(n,1) double(~neutral)];
            input = Simulink.SimulationInput(model);
            input = input.setVariable('replayInput',[T U]);
            input = input.setModelParameter('StopTime',num2str(T(end)));
            output = sim(input);
            position = squeeze(output.position.Data)';
            request = squeeze(output.request.Data)';
            if size(position,1)~=n
                position = position';
                request = request';
            end
            modes = double(output.mode.Data(:));
            allowed = logical(output.enabled.Data(:));
            errors = sqrt(mean((position-desired').^2,2));
            valid = T>=0.45 & T<7.50;
            delta = diff(request);
            speed = max(abs(delta),[],'all')/cfg.sampleTime;
            held = max(abs(delta),[],2)>1e-10;
            blocked = stale | badSignal | neutral | emergency | ~arm | confidence<cfg.supervisor(1);
            violations = nnz(allowed & blocked) + nnz(held & blocked(2:end));
            terminal = mean(errors(T>=7 & T<7.50));
            row = row+1;
            rows{row} = table(d,repeat,method,sqrt(mean(errors(valid).^2)), ...
                terminal,terminal<=0.05,speed,violations,nnz(modes==5), ...
                'VariableNames',{'Dimension','Replicate','Strategy','TrackingRMSE', ...
                'TerminalRMSE','Success','PeakRequestRate','BlockedMotionViolations','DegradedTicks'});
            assert(all(modes(emergency)==7) && violations==0 && speed<=cfg.supervisor(4)+1e-8);
            if d==3 && repeat==1 && method=="shared"
                example = table(T,position(:,1),request(:,1), ...
                    repmat(desired(1),n,1),modes,allowed,confidence, ...
                    'VariableNames',{'Time','Position','Request','Goal','Mode','Enabled','Confidence'});
            end
        end
    end
end
raw = vertcat(rows{:});
summary = groupsummary(raw,{'Dimension','Strategy'},'mean', ...
    {'TrackingRMSE','TerminalRMSE','Success','PeakRequestRate','BlockedMotionViolations','DegradedTicks'});
writetable(raw,fullfile(cfg.root,'results','control_rollouts.csv'));
writetable(summary,fullfile(cfg.root,'results','control_summary.csv'));
writetable(example,fullfile(cfg.root,'results','control_example.csv'));
draw_control_figures(summary,example,cfg.root);
end

function noise = randnMatched(rows,columns,repeat,d)
stream = RandStream('mt19937ar','Seed',1300+repeat+40*d);
noise = randn(stream,rows,columns);
end
