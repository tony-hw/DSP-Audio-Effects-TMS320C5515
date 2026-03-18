%% 3. Wah-Wah effect with State Variable Filter
clear; clc; close all;

% Load the audio signal
try
    [x, Fm] = audioread('acoustic.wav');
catch
    warning('Could not load acoustic.wav.');
end

% Convert from stereo to mono
if size(x, 2) > 1
    x = mean(x, 2);
end

% Normalize the signal
x = x / max(abs(x));

N = length(x);

% Values for the effect
min_fc = 500;
max_fc = 3000;
f_LFO  = 1.5;
d = 0.05;

lfo_center = (max_fc + min_fc) / 2;
lfo_amp = (max_fc - min_fc) / 2;

yb_prev = 0;
yl_prev = 0;

y_out = zeros(N, 1);
fc_log = zeros(N, 1);

% Sample-by-sample processing loop
for n = 1:N
    xn = x(n);

    % Compute current center frequency
    fc_current = lfo_center + lfo_amp * sin(2 * pi * f_LFO * (n-1) / Fm);
    fc_log(n) = fc_current;

    % Coefficients
    F1 = 2 * sin(pi * fc_current / Fm);
    Q1 = 2 * d;

    % State variable filter
    yhn = xn - yl_prev - (Q1 * yb_prev);
    ybn = (F1 * yhn) + yb_prev;
    yln = (F1 * ybn) + yl_prev;

    % Output structure from figure 1
    y_out(n) = xn + ybn;

    yb_prev = ybn;
    yl_prev = yln;
end

% Normalize
y_out = y_out / max(abs(y_out));


fprintf('Playing audio with Wah-Wah effect\n');
sound(y_out, Fm);

figure('Name', 'Wah-Wah Analysis', 'Position', [100, 100, 1000, 600]);

subplot(2,1,1);
spectrogram(y_out, 512, 256, 512, Fm, 'yaxis');
title('Output spectrogram');
colormap jet;

subplot(2,1,2);
t_vec = (0:N-1)/Fm;
plot(t_vec, fc_log, 'r', 'LineWidth', 1.5);
xlim([0 2]);
grid on;
title('Center frequency variation');
xlabel('Time (s)');
ylabel('Frequency (Hz)');
