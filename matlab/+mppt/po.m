function duty = po(V, I)
%PO Classic perturb and observe MPPT controller.
%
%   DUTY = PO(V, I) computes the updated duty cycle for the DC-DC boost
%   converter given the instantaneous PV voltage V and current I. The
%   implementation keeps internal state using persistent variables so it
%   can be called from a MATLAB Function block in Simulink.

persistent prevV prevP duty_cycle step_size
cfg = default_config();
params = cfg.mppt.po;

if isempty(duty_cycle)
    duty_cycle = 0.5;
    prevV = V;
    prevP = V*I;
    step_size = params.step;
end

P = V * I;
deltaP = P - prevP;
deltaV = V - prevV;

if deltaP > 0
    if deltaV > 0
        duty_cycle = duty_cycle - step_size;
    else
        duty_cycle = duty_cycle + step_size;
    end
else
    if deltaV > 0
        duty_cycle = duty_cycle + step_size;
    else
        duty_cycle = duty_cycle - step_size;
    end
end

% Limit duty cycle to safe range
duty_cycle = min(max(duty_cycle, 0.05), 0.95);

prevV = V;
prevP = P;

% Adaptive step size to accelerate convergence near MPP
step_size = max(0.1*params.step, min(2*params.step, abs(deltaP)/(abs(P)+eps)));

duty = duty_cycle;

end
