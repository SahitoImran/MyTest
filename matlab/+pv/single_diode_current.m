function I = single_diode_current(V, G, T, params)
%SINGLE_DIODE_CURRENT Current produced by a PV submodule.
%
%   I = SINGLE_DIODE_CURRENT(V, G, T, PARAMS) evaluates the implicit
%   single-diode equation for a photovoltaic submodule and returns the
%   terminal current corresponding to the terminal voltage V. G is the
%   irradiance incident on the module (W/m^2) and T is the cell temperature
%   (K). PARAMS is a struct containing the usual one-diode parameters:
%       Isc_ref, Voc_ref, Rs, Rsh, a, T_cell_ref, Kv, Ki.
%
%   The function uses the Newton-Raphson method internally to solve the
%   nonlinear equation. V can be a vector, in which case the solution is
%   computed element-wise.

q = 1.602176634e-19;      % Elementary charge
k = 1.380649e-23;         % Boltzmann constant
Ns = 1;                   % Single equivalent cell per substring

Isc_ref = params.Isc_ref;
Voc_ref = params.Voc_ref;
Rs = params.Rs;
Rsh = params.Rsh;
a = params.a;
T_ref = params.T_cell_ref;
Kv = params.Kv;
Ki = params.Ki;

% Temperature-adjusted parameters
Tc = T;
DeltaT = Tc - T_ref;
Iph = Isc_ref * (G/1000) + Ki * DeltaT;
Voc_T = Voc_ref + Kv * DeltaT;
Vt = a * k * Tc / q;
Io = Isc_ref / (exp(Voc_ref/(a*Vt)) - 1);

V = V(:);
I = zeros(size(V));

for idx = 1:numel(V)
    Vi = V(idx);
    Ii = Iph; % initial guess close to short circuit
    for iter = 1:50
        exp_term = exp((Vi + Ii*Rs)/(Ns*a*Vt));
        f = Ii + Io*(exp_term - 1) + (Vi + Ii*Rs)/Rsh - Iph;
        df = 1 + Io*exp_term*(Rs/(Ns*a*Vt)) + Rs/Rsh;
        Ii_new = Ii - f/df;
        if abs(Ii_new - Ii) < 1e-6
            Ii = Ii_new;
            break;
        end
        Ii = Ii_new;
    end
    I(idx) = max(Ii, -1e3); % clamp negative runaway
end

I = reshape(I, size(V));

end
