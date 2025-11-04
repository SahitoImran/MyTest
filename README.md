# Grid-Connected PV Simulation Toolkit

This repository contains MATLAB/Simulink assets for building and analysing a grid-connected photovoltaic (PV) system featuring partial shading, a DC-DC boost converter, and a grid-tied inverter. Two maximum power point tracking (MPPT) strategies are included for comparative studies: a classic Perturb & Observe (P&O) controller and an AI-inspired Particle Swarm Optimisation (PSO) controller.

## Repository structure

```
matlab/
  build_grid_connected_pv_model.m   % Script that programmatically assembles the Simulink model
  run_pv_comparison.m               % Batch runner for comparative MPPT simulations
  +pv/                              % PV modelling utilities (partial shading, I–V curves)
  +mppt/                            % MPPT controller implementations (P&O and PSO)
  config/default_config.m           % Central configuration for electrical ratings and scenarios
```

## Getting started

1. Launch MATLAB with Simulink and Simscape Electrical installed.
2. Clone or download this repository and add the `matlab` folder to the MATLAB path:
   ```matlab
   addpath(genpath('path/to/repo/matlab'));
   ```
3. Generate the Simulink model:
   ```matlab
   cfg = default_config();
   build_grid_connected_pv_model(cfg);
   ```
   The script creates a model named `GridConnectedPV.slx` with variant subsystems for the two MPPT algorithms. Inspect the model to complete any manual signal routing (PWM gating, measurement logging) highlighted by the warnings printed in MATLAB.
4. Run the comparative MPPT analysis:
   ```matlab
   results = run_pv_comparison(cfg);
   disp(results)
   ```
   The helper script iterates through uniform and partially shaded irradiance scenarios, logging tracking efficiency, convergence time, and harvested energy for both MPPT algorithms. Add Simulink `To Workspace` blocks named `pv_voltage` and `pv_power` to capture the required signals before running the study.

## Extending the study

- Edit `matlab/config/default_config.m` to modify PV array ratings, converter parameters, solver settings, or to add additional irradiance scenarios.
- Extend the `pv` package with more detailed thermal models or measured I–V curve fitting to improve accuracy under extreme partial shading.
- Replace the placeholder fitness calculation in `mppt/pso.m` with a plant-informed estimation (e.g., duty-cycle probing) for improved convergence.
- Use the structure produced by `run_pv_comparison` to generate plots comparing MPPT trajectories across scenarios.

## Requirements

- MATLAB R2020b or newer (tested scripts rely on `Simulink.SimulationInput` APIs introduced in R2014b+).
- Simulink and Simscape Electrical (Specialized Power Systems).
- Optimization Toolbox (optional, for more advanced PSO variants).

## License

This project is provided without a formal license; adapt the scripts to suit your research or coursework needs.
