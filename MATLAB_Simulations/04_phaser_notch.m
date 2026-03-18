%% 4. Wah-Wah Implementation using All-Pass Filter
clear; clc; close all;

% Load the audio signal
try
    [x, Fm] = audioread('acoustic.wav');
catch
    warning('Could not load acoustic.wav.');
end

% Convert from stereo to mono
if size(x, 2) > 1, x = mean(x, 2); end
% Normalize the signal
x = x / max(abs(x));
N = length(x);

% Values for the effect
min_fc = 300;
max_fc = 3000;
f_LFO  = 0.5;

fb = 500;

% Compute c
tan_arg = tan(2 * pi * fb / Fm);
c = (tan_arg - 1) / (tan_arg + 1);

% Store 2 samples
x_prev1 = 0; x_prev2 = 0;
yap_prev1 = 0; yap_prev2 = 0;

y_out = zeros(N, 1);
fc_log = zeros(N, 1);


lfo_center = (max_fc + min_fc) / 2;
lfo_amp    = (max_fc - min_fc) / 2;

fprintf('Processing with All-Pass structure...\n');

% Sample-by-sample processing loop
for n = 1:N
    xn = x(n);

    % Compute current center frequency
    fc_current = lfo_center + lfo_amp * sin(2 * pi * f_LFO * (n-1) / Fm);
    fc_log(n) = fc_current;

    % d = -cos(2 * pi * fc / Fm)
    d = -cos(2 * pi * fc_current / Fm);

    % alpha = d*(1-c)
    alpha = d * (1 - c);

    % Output obtained by solving the transfer function:
    % yap(n) = -c*x(n) + alpha*x(n-1) + x(n-2) - alpha*yap(n-1) + c*yap(n-2)
    yap_n = -c * xn ...
            + alpha * x_prev1 ...
            + x_prev2 ...
            - alpha * yap_prev1 ...
            + c * yap_prev2;

    % Output from equation (Eq(1)) in the guide with plus sign:
    % H(z) = 1/2 * (1 + A(z))
    y_notch = 0.5 * (xn + yap_n);

    % Output
    y_out(n) = y_notch;

    % Update values
    x_prev2 = x_prev1;
    x_prev1 = xn;

    yap_prev2 = yap_prev1;
    yap_prev1 = yap_n;
end

% Normalize
y_out = y_out / max(abs(y_out));

%% Results
sound(y_out, Fm);

figure('Name', 'Phaser effect');
subplot(2,1,1);
spectrogram(y_out, 512, 256, 512, Fm, 'yaxis');
title('Phaser spectrogram');
colormap jet;

subplot(2,1,2);
plot((0:N-1)/Fm, fc_log);
title('Notch frequency variation');
xlabel('Time (s)');
grid on;
