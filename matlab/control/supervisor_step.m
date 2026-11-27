function [next, state, enabled] = supervisor_step(u, previous, params, dt)
%SUPERVISOR_STEP Independent discrete supervisor for eleven bench coordinates.
% u = [request(11), confidence, age, quality, arm, sensors, eStop, reset, intent].
% previous = [position(11); mode; calibrationTicks].
% Modes 1-7: initialize, calibrate, idle, operate, degrade, fault, emergency.
%#codegen
command = previous(1:11);
state = previous(12);
count = previous(13);
enabled = false;
authority = u(15)==1;
critical = u(16)~=1;
emergency = u(17)~=0;
reset = u(18)==1 && ~authority;
packet = all(isfinite(u(1:13))) && u(12)>=0 && u(12)<=1 && ...
    u(13)>=0 && u(13)<=params(2) && u(14)==1;
trusted = packet && u(12)>=params(1);

if emergency
    state = 7;
elseif state==7
    if reset && ~critical
        state = 1;
        count = 0;
    end
elseif critical
    state = 6;
elseif state==6
    if reset
        state = 1;
        count = 0;
    end
elseif state==1
    state = 2;
    count = 0;
elseif state==2
    if packet && ~authority
        count = count+1;
    else
        count = 0;
    end
    if count>=params(3)
        state = 3;
    end
elseif ~authority
    state = 3;
elseif ~trusted
    state = 5;
elseif state==5
    state = 3;
elseif u(19)==1
    state = 4;
    enabled = true;
    target = min(1,max(-1,u(1:11)));
    slew = params(4)*dt;
    command = command + min(slew,max(-slew,target-command));
else
    state = 3;
end
next = [command;state;count];
end
