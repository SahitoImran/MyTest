function duty = pso(V, I)
%PSO Particle Swarm Optimisation MPPT controller.
%
%   DUTY = PSO(V, I) updates the MPPT duty cycle estimate using a discrete
%   particle swarm optimiser. The algorithm treats the duty cycle as the
%   decision variable and seeks to maximise PV output power.

persistent swarm velocity best_local best_global iter_count cfg params

if isempty(cfg)
    cfg = default_config();
    params = cfg.mppt.pso;
    duty_init = linspace(0.1, 0.9, params.population)';
    swarm = duty_init;
    velocity = zeros(size(duty_init));
    best_local = struct('position', swarm, 'fitness', zeros(size(swarm)));
    best_global = struct('position', 0.5, 'fitness', -Inf);
    iter_count = 0;
end

P = V * I;

% Evaluate swarm fitness assuming a static power surface around current operating point.
fitness = P - (swarm - V/cfg.dc_bus.Vdc_nom).^2; %#ok<NASGU> placeholder relation
for k = 1:numel(swarm)
    if P > best_local.fitness(k)
        best_local.fitness(k) = P;
        best_local.position(k) = swarm(k);
    end
    if P > best_global.fitness
        best_global.fitness = P;
        best_global.position = swarm(k);
    end
end

% Update velocities and positions
r1 = rand(size(swarm));
r2 = rand(size(swarm));
velocity = params.inertia .* velocity + ...
    params.cognitive .* r1 .* (best_local.position - swarm) + ...
    params.social .* r2 .* (best_global.position - swarm);

velocity = max(min(velocity, params.vmax), -params.vmax);

swarm = swarm + velocity;
swarm = min(max(swarm, 0.05), 0.95);

iter_count = iter_count + 1;
if mod(iter_count, params.iterations) == 0
    % Reinitialise swarm periodically to avoid stagnation
    swarm = 0.05 + 0.9*rand(size(swarm));
    velocity(:) = 0;
    best_local.fitness(:) = -Inf;
end

duty = best_global.position;

end
