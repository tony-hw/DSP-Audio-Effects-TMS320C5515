%% 2
clear; clc; close all;

Fm = 48000;
duration = 1;
t = 0:1/Fm:duration-1/Fm;

% White noise signal
x = randn(size(t));

%% Keep "d" fixed and vary "fc"
d_fixed = 0.05;
frequencies = [500, 1500, 3000]; % Hz

figure();
hold on; grid on;
colors = ['b', 'r', 'k'];

for i = 1:length(frequencies)
    fc_val = frequencies(i);

    % Call our function
    [yb, yl, yh] = state_variable_filter(x, Fm, fc_val, d_fixed);

    % Compute FFT with pwelch to reduce noise
    [pxx, f] = pwelch(yb, [], [], [], Fm);

    % Convert to dB and normalize
    H_db = 10*log10(pxx);
    H_db = H_db - max(H_db);

    plot(f, H_db, 'Color', colors(i), 'LineWidth', 1.5, ...
        'DisplayName', sprintf('fc = %d Hz', fc_val));
end

xlim([0 5000]);
ylim([-40 5]);
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title('Band-pass frequency response (yb) varying fc');
legend show;


%% Keep 'fc' fixed and vary 'd'
fc_fixed = 1000;
d_values = [0.01, 0.05, 0.2];

figure();
hold on; grid on;
colors = ['g', 'm', 'c'];

for i = 1:length(d_values)
    d_val = d_values(i);

    % Call our function
    [yb, yl, yh] = state_variable_filter(x, Fm, fc_fixed, d_val);

    [pxx, f] = pwelch(yb, [], [], [], Fm);
    H_db = 10*log10(pxx);
    H_db = H_db - max(H_db);

    plot(f, H_db, 'Color', colors(i), 'LineWidth', 1.5, ...
        'DisplayName', sprintf('d = %.2f', d_val));
end

xlim([0 3000]);
ylim([-40 5]);
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title('Band-pass frequency response (yb) varying d');
legend show;

%% View all 3 filters
fc_test = 2000;
d_test = 0.1;

[yb, yl, yh] = state_variable_filter(x, Fm, fc_test, d_test);

figure();
[pxx_l, f] = pwelch(yl, [], [], [], Fm);
[pxx_b, ~] = pwelch(yb, [], [], [], Fm);
[pxx_h, ~] = pwelch(yh, [], [], [], Fm);

plot(f, 10*log10(pxx_l), 'b', 'LineWidth', 1.5, 'DisplayName', 'Low-pass (yl)');
hold on;
plot(f, 10*log10(pxx_b), 'r', 'LineWidth', 1.5, 'DisplayName', 'Band-pass (yb)');
plot(f, 10*log10(pxx_h), 'g', 'LineWidth', 1.5, 'DisplayName', 'High-pass (yh)');
grid on;
xlim([0 10000]);
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title(['All filters (fc=', num2str(fc_test), 'Hz)']);
legend show;

