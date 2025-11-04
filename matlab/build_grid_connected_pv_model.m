function build_grid_connected_pv_model(cfg)
%BUILD_GRID_CONNECTED_PV_MODEL Programmatically assemble the Simulink model.
%
%   BUILD_GRID_CONNECTED_PV_MODEL() creates (or updates) a Simulink model
%   named according to the configuration returned by DEFAULT_CONFIG. The
%   model contains a PV array with partial shading inputs, a DC-DC boost
%   converter, a DC link capacitor, and a three-phase grid-tied inverter
%   with an LCL filter. Two MPPT controllers (P&O and PSO) are provided in
%   a variant subsystem to allow runtime switching.
%
%   BUILD_GRID_CONNECTED_PV_MODEL(CFG) uses the supplied configuration
%   structure instead of the default.
%
%   The function relies on Simscape Electrical Specialized Power Systems
%   blocks; ensure the related libraries are installed and licensed before
%   executing the script inside MATLAB.

if nargin == 0
    cfg = default_config();
end

model = cfg.model_name;

% Create a clean model workspace
if bdIsLoaded(model)
    close_system(model, 0);
end
if exist([model '.slx'], 'file')
    delete([model '.slx']);
end

new_system(model);
open_system(model);

load_system('powerlib'); %#ok<*LOADSYS>

basePos = [30 30 30 30];

% PV Array block
pvBlock = add_block('powerlib/Renewable Energy/PV Array', [model '/PV Array'], ...
    'Position', basePos + [0 50 120 150]);
set_param(pvBlock, 'Voc_ref', num2str(cfg.pv.Voc_ref), ...
    'Isc_ref', num2str(cfg.pv.Isc_ref), ...
    'Vmp_ref', num2str(cfg.pv.Vmpp_ref), ...
    'Imp_ref', num2str(cfg.pv.Impp_ref), ...
    'Ns', num2str(cfg.pv.Ns), ...
    'Np', num2str(cfg.pv.Np), ...
    'Rs', num2str(cfg.pv.Rs), ...
    'Rsh', num2str(cfg.pv.Rsh), ...
    'T', num2str(cfg.pv.T_cell_ref));

% Irradiance input
irrBlock = add_block('simulink/Sources/From Workspace', [model '/Irradiance'], ...
    'VariableName', 'irradiance_ts', ...
    'Position', basePos + [-150 80 -50 130]);
add_line(model, 'Irradiance/1', 'PV Array/1');

% Temperature input (kept constant)
tempBlock = add_block('simulink/Sources/Constant', [model '/CellTemp'], ...
    'Value', num2str(cfg.pv.T_cell_ref), ...
    'Position', basePos + [-150 140 -50 190]);
add_line(model, 'CellTemp/1', 'PV Array/2');

% Boost converter subsystem
boostSub = add_block('simulink/Ports & Subsystems/Subsystem', [model '/BoostConverter'], ...
    'Position', basePos + [200 40 400 200]);
open_system(boostSub);
set_param(boostSub, 'TreatAsAtomicUnit', 'on');

% Inside Boost subsystem: inductor, switch, diode, capacitor, load
add_block('powerlib/Elements/Series RLC Branch', [boostSub '/Inductor'], ...
    'BranchType', 'L', 'Resistance', num2str(cfg.boost.R), 'Inductance', num2str(cfg.boost.L), ...
    'Position', [80 60 140 120]);
add_block('powerlib/Power Electronics/IGBT', [boostSub '/IGBT'], 'Position', [180 40 220 100]);
add_block('powerlib/Elements/Diode', [boostSub '/Diode'], 'Position', [180 120 220 180]);
add_block('powerlib/Elements/Capacitor', [boostSub '/Cdc'], 'Capacitance', num2str(cfg.dc_bus.C), 'Position', [260 80 300 140]);
add_block('simulink/Ports & Subsystems/In1', [boostSub '/PV+'], 'Position', [20 70 40 90]);
add_block('simulink/Ports & Subsystems/Out1', [boostSub '/DC+'], 'Position', [360 70 380 90]);
add_block('simulink/Ports & Subsystems/Out1', [boostSub '/I_meas'], 'Position', [360 140 380 160]);

add_line(boostSub, 'PV+/1', 'Inductor/1');
add_line(boostSub, 'Inductor/2', 'IGBT/1');
add_line(boostSub, 'IGBT/1', 'Diode/1');
add_line(boostSub, 'IGBT/2', 'Diode/2');
add_line(boostSub, 'Diode/1', 'Cdc/1');
add_line(boostSub, 'Cdc/1', 'DC+/1');
add_line(boostSub, 'Inductor/1', 'I_meas/1');

close_system(boostSub);

add_line(model, 'PV Array/+', 'BoostConverter/1', 'autorouting', 'on');
add_line(model, 'PV Array/-', 'BoostConverter/2', 'autorouting', 'on');

% MPPT subsystem controlling duty cycle
mpptSub = add_block('simulink/Ports & Subsystems/Variant Subsystem', [model '/MPPT Controller'], ...
    'Position', basePos + [220 220 420 360]);
open_system(mpptSub);

% Variant choice for P&O
poSub = add_block('simulink/Ports & Subsystems/Subsystem', [mpptSub '/PerturbAndObserve']);
set_param(poSub, 'Position', [80 60 260 180]);
open_system(poSub);
add_block('simulink/Ports & Subsystems/In1', [poSub '/Vpv'], 'Position', [20 50 40 70]);
add_block('simulink/Ports & Subsystems/In1', [poSub '/Ipv'], 'Position', [20 100 40 120]);
add_block('simulink/Ports & Subsystems/Out1', [poSub '/Duty'], 'Position', [220 80 240 100]);
add_block('simulink/User-Defined Functions/MATLAB Function', [poSub '/po_logic'], ...
    'Position', [80 60 200 140]);
set_param([poSub '/po_logic'], 'MATLABFcn', 'd = mppt.po(u(1), u(2));');
add_line(poSub, 'Vpv/1', 'po_logic/1');
add_line(poSub, 'Ipv/1', 'po_logic/2');
add_line(poSub, 'po_logic/1', 'Duty/1');
close_system(poSub);

% Variant choice for PSO
psoSub = add_block('simulink/Ports & Subsystems/Subsystem', [mpptSub '/ParticleSwarm']);
set_param(psoSub, 'Position', [80 220 260 340]);
open_system(psoSub);
add_block('simulink/Ports & Subsystems/In1', [psoSub '/Vpv'], 'Position', [20 50 40 70]);
add_block('simulink/Ports & Subsystems/In1', [psoSub '/Ipv'], 'Position', [20 100 40 120]);
add_block('simulink/Ports & Subsystems/Out1', [psoSub '/Duty'], 'Position', [220 80 240 100]);
add_block('simulink/User-Defined Functions/MATLAB Function', [psoSub '/pso_logic'], ...
    'Position', [80 60 200 140]);
set_param([psoSub '/pso_logic'], 'MATLABFcn', 'd = mppt.pso(u(1), u(2));');
add_line(psoSub, 'Vpv/1', 'pso_logic/1');
add_line(psoSub, 'Ipv/1', 'pso_logic/2');
add_line(psoSub, 'pso_logic/1', 'Duty/1');
close_system(psoSub);

% Variant control variable
set_param(mpptSub, 'LabelModeActiveChoice', 'PerturbAndObserve');
add_block('simulink/Ports & Subsystems/In1', [mpptSub '/Vpv'], 'Position', [20 80 40 100]);
add_block('simulink/Ports & Subsystems/In1', [mpptSub '/Ipv'], 'Position', [20 140 40 160]);
add_block('simulink/Ports & Subsystems/Out1', [mpptSub '/Duty'], 'Position', [360 120 380 140]);
add_line(mpptSub, 'Vpv/1', 'PerturbAndObserve/1');
add_line(mpptSub, 'Ipv/1', 'PerturbAndObserve/2');
add_line(mpptSub, 'PerturbAndObserve/1', 'Duty/1');
close_system(mpptSub);

% TODO: Complete connections to PWM and inverter
warning('build_grid_connected_pv_model:partial', ['The automatically generated model establishes the main structure but ' ...
    'requires manual review inside Simulink to connect measurement blocks, ' ...
    'implement PWM gating, and finalise the inverter stage.']);

save_system(model);

end
