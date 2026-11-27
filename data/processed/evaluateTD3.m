function action1 = evaluateTD3(observation1)
%#codegen

% Reinforcement Learning Toolbox
% Generated on: 26-Nov-2026 20:50:46

persistent policy;
if isempty(policy)
	policy = coder.loadRLPolicy("td3ActorData.mat");
end
% evaluate the policy
action1 = getAction(policy,observation1);