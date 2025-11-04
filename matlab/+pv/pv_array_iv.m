function data = pv_array_iv(Vvec, irradiance, temperature, params)
%PV_ARRAY_IV Compute I-V curve for a partially shaded PV array.
%
%   DATA = PV_ARRAY_IV(VVEC, IRRADIANCE, TEMPERATURE, PARAMS) evaluates the
%   photovoltaic array power for a given set of terminal voltages VVEC. The
%   array is composed of PARAMS.Ns modules per string, PARAMS.Np strings in
%   parallel, and PARAMS.Ns_submodule substrings per module (each protected
%   by a bypass diode).
%
%   IRRADIANCE is expected to be a matrix of size [Ns*Ns_submodule, 1] or a
%   matching matrix where each row corresponds to a substring in the series
%   chain. TEMPERATURE may be a scalar or vector of the same length.
%
%   The output structure DATA contains the fields:
%       voltage  - copy of VVEC
%       current  - array current corresponding to each voltage sample
%       power    - electrical power (V .* I)
%
%   The implementation approximates bypass diode behaviour by clipping the
%   voltage across substrings to zero whenever the computed forward current
%   would force them into reverse bias beyond -0.7 V.

Ns = params.Ns;
Np = params.Np;
Nsub = params.Ns_submodule;

if size(irradiance,2) ~= 1
    irradiance = irradiance(:);
end
if numel(irradiance) ~= Ns*Nsub
    error('pv_array_iv:irradiance', 'Irradiance vector must have Ns*Ns_submodule elements.');
end

if isscalar(temperature)
    temperature = repmat(temperature, Ns*Nsub, 1);
else
    temperature = temperature(:);
    if numel(temperature) ~= Ns*Nsub
        error('pv_array_iv:temperature', 'Temperature vector must match irradiance vector length.');
    end
end

Vvec = Vvec(:).';
I = zeros(size(Vvec));

for idx = 1:numel(Vvec)
    Vstring = Vvec(idx) / Ns; % assume uniform voltage distribution initial guess
    substr_voltage = repmat(Vstring / Nsub, Ns*Nsub, 1);
    substr_current = pv.single_diode_current(substr_voltage, irradiance, temperature, params);

    % Enforce bypass diodes: clamp reverse biased substrings to ~0.1 V drop
    reverse_idx = substr_current < 0;
    if any(reverse_idx)
        substr_voltage(reverse_idx) = 0.1;
        substr_current(reverse_idx) = pv.single_diode_current(substr_voltage(reverse_idx), irradiance(reverse_idx), temperature(reverse_idx), params);
    end

    I(idx) = Np * min(substr_current(1:Nsub:end));
end

data.voltage = Vvec;
data.current = I;
data.power = Vvec .* I;

end
