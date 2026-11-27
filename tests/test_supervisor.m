function test_supervisor()
%TEST_SUPERVISOR Exercise arm, quality gates, latches and state priorities.
cfg = project_config();
step = @(u,s) supervisor_step(u,s,cfg.supervisor,cfg.sampleTime);
s = [zeros(11,1);1;0];
p = [ones(11,1);0.9;0;1;0;1;0;0;1];
for i = 1:5
    [s,mode,enable] = step(p,s);
    assert(~enable);
end
assert(mode==3);
p(15) = 1;
[s,mode,enable] = step(p,s);
assert(mode==4 && enable && max(s(1:11))<=0.09+eps);
command = s(1:11);
p(13) = Inf;
[s,mode,enable] = step(p,s);
assert(mode==5 && ~enable && isequal(s(1:11),command));
p(13) = 0;
[s,mode,enable] = step(p,s);
assert(mode==3 && ~enable);
p(16) = 0;
[s,mode,enable] = step(p,s);
assert(mode==6 && ~enable);
p(17) = 1;
[s,mode,enable] = step(p,s);
assert(mode==7 && ~enable);
p(16:18) = [1 0 1];
[s,mode,enable] = step(p,s);
assert(mode==7 && ~enable);
p(15) = 0;
[~,mode,enable] = step(p,s);
assert(mode==1 && ~enable);
end
