function [time, signal] = scenario_waveform(scenario, params)
%SCENARIO_WAVEFORM Generate irradiance signals for a scenario.
%
%   [TIME, SIGNAL] = SCENARIO_WAVEFORM(SCENARIO, PARAMS) converts a
%   scenario definition (as returned by DEFAULT_CONFIG) into a matrix of
%   signals suitable for feeding into a Simulink "From Workspace" block.
%   The signal is arranged as a timeseries with size [length(time) x (Ns*Ns_submodule)].

Ns = params.Ns;
Nsub = params.Ns_submodule;
expected_cols = Ns*Nsub;

if size(scenario.irradiance,2) ~= expected_cols
    error('scenario_waveform:irradiance', 'Scenario irradiance must have %d columns.', expected_cols);
end

if numel(scenario.time) ~= size(scenario.irradiance,1)
    error('scenario_waveform:time', 'Scenario time vector length must match irradiance rows.');
end

time = scenario.time(:);
signal = scenario.irradiance;

end
