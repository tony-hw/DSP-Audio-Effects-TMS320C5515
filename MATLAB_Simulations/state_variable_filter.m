function [yb, yl, yh] = state_variable_filter(x, Fm, fc, d)
% state_variable_filter.m  Implementation of the state variable filter
%
% Inputs:
%   x  : Noise signal to be filtered
%   Fm : Sampling frequency (Hz)
%   fc : Center frequency (Hz)
%   d  : Damping factor
%
% Outputs:
%   yb : Band-pass filter output - used for the "Wah-Wah" effect
%   yl : Low-pass filter output
%   yh : High-pass filter output

% Coefficients
F1 = 2 * sin(pi * fc / Fm);
Q1 = 2 * d;

% Output vectors
N = length(x);
yb = zeros(N, 1);
yl = zeros(N, 1);
yh = zeros(N, 1);

% Represent yl(n-1) and yb(n-1)
yl_prev = 0;
yb_prev = 0;

    % Sample-by-sample processing
    for n = 1:N
        xn = x(n); % Current input

        % yh(n) = x(n) - yl(n-1) - Q1*yb(n-1)
        yhn = xn - yl_prev - (Q1 * yb_prev);

        % yb(n) = F1*yh(n) + yb(n-1)
        ybn = (F1 * yhn) + yb_prev;

        % yl(n) = F1*yb(n) + yl(n-1)
        yln = (F1 * ybn) + yl_prev;

        % Store in output vectors
        yh(n) = yhn;
        yb(n) = ybn;
        yl(n) = yln;

        % Update state variables for the next iteration
        yl_prev = yln;
        yb_prev = ybn;
    end
end
