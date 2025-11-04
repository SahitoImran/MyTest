function results = run_pv_comparison(cfg)
%RUN_PV_COMPARISON Execute comparative MPPT study in Simulink.
%
%   RESULTS = RUN_PV_COMPARISON() builds the grid-connected PV model using
%   BUILD_GRID_CONNECTED_PV_MODEL and then executes a set of simulations for
%   the scenarios defined in DEFAULT_CONFIG. The output is a structure
%   array containing quantitative metrics for the Perturb & Observe and PSO
%   MPPT algorithms.
%
%   The function requires Simulink and Simscape Electrical. To reproduce
%   the study, run this script from MATLAB after adding the repository root
%   to the MATLAB path (e.g. using ADDPATH).

if nargin == 0
    cfg = default_config();
end

build_grid_connected_pv_model(cfg);

model = cfg.model_name;

scenarios = cfg.scenarios;
variantPath = [model '/MPPT Controller'];

results = struct('scenario', {}, 'po', {}, 'pso', {});

for idx = 1:numel(scenarios)
    scenario = scenarios{idx};
    [time, sig] = pv.scenario_waveform(scenario, cfg.pv);
    irradiance_ts = timeseries(sig, time); %#ok<TNMLP>

    res = struct('scenario', scenario.name);

    % Baseline: Perturb and Observe
    set_param(variantPath, 'LabelModeActiveChoice', 'PerturbAndObserve');
    assignin('base', 'irradiance_ts', irradiance_ts);
    simIn = Simulink.SimulationInput(model);
    simIn = simIn.setModelParameter('StopTime', num2str(cfg.sim.Tstop), ...
        'Solver', cfg.sim.solver, 'FixedStep', cfg.sim.fixed_step);
    simOut = sim(simIn);
    res.po = local_extract_metrics(simOut);

    % Particle Swarm Optimisation
    set_param(variantPath, 'LabelModeActiveChoice', 'ParticleSwarm');
    assignin('base', 'irradiance_ts', irradiance_ts);
    simOut = sim(simIn);
    res.pso = local_extract_metrics(simOut);

    results(end+1) = res; %#ok<AGROW>
end

end

function metrics = local_extract_metrics(simOut)
%LOCAL_EXTRACT_METRICS Extract KPI from simulation output.

if isprop(simOut, 'logsout') && ~isempty(simOut.logsout)
    logs = simOut.logsout;
else
    logs = Simulink.SimulationData.Dataset;
end

metrics.tracking_efficiency = NaN;
metrics.convergence_time = NaN;
metrics.energy = NaN;

if logs.getLength > 0
    try
        power_ts = logs.get('pv_power');
    catch
        power_ts = [];
    end
    try
        v_ts = logs.get('pv_voltage');
    catch
        v_ts = [];
    end
    if ~isempty(power_ts)
        energy = trapz(power_ts.Values.Time, power_ts.Values.Data);
        metrics.energy = energy;
    end
    if ~isempty(v_ts)
        mpp_voltage = mean(v_ts.Values.Data(end-100:end));
        metrics.tracking_efficiency = mpp_voltage / max(v_ts.Values.Data);
        metrics.convergence_time = v_ts.Values.Time(find(abs(v_ts.Values.Data - mpp_voltage) < 0.01*mpp_voltage, 1));
    end
end

end
