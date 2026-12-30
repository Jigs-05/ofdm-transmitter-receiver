
clc;
clear;
close all;

% OFDM Parameters
N = 64;
CP = 16;
numSymbols = 2000;
numPilots = 20;
SNR_dB = 0:2:20;

% Multipath Channel
h = [0.9, 0.4+0.2j, 0.2-0.1j];
h = h(:).';
H = fft(h, N).';

% Generate QPSK Data
bits = randi([0 1], N, 2*numSymbols);

X = (2*bits(:,1:2:end)-1) + ...
    1j*(2*bits(:,2:2:end)-1);

X = X / sqrt(2);

% OFDM Modulation
x = ifft(X, N, 1);

% Add Cyclic Prefix
x_cp = [x(end-CP+1:end,:); x];

% Multipath Channel
rx_clean = zeros(N, numSymbols);

for k = 1:numSymbols

    temp = conv(x_cp(:,k), h(:));

    rx_clean(:,k) = temp(CP+1:CP+N);

end

% Known Pilot Symbols
pilot_symbols = ones(N,1);

pilot_time = ifft(pilot_symbols, N);

pilot_time = pilot_time(:);

pilot_cp = [pilot_time(end-CP+1:end); pilot_time];

% Result Storage
BER_Perfect = zeros(size(SNR_dB));
BER_Estimated = zeros(size(SNR_dB));

% SNR Loop
for s = 1:length(SNR_dB)

    % Noise Power
    signal_power = mean(abs(rx_clean(:)).^2);

    noise_power = signal_power / ...
        (10^(SNR_dB(s)/10));

    % Channel Estimation Using Pilots
    pilot_rx = zeros(N, numPilots);

    for p = 1:numPilots

        temp = conv(pilot_cp, h(:));

        % Remove Cyclic Prefix
        pilot_clean = temp(CP+1:CP+N);

        pilot_clean = pilot_clean(:);

        % Add Pilot Noise
        pilot_noise = sqrt(noise_power/2) .* ...
            (randn(N,1) + 1j*randn(N,1));

        pilot_received = pilot_clean + pilot_noise;

        % FFT
        pilot_rx(:,p) = fft(pilot_received, N);

    end

    % Estimate Channel
    H_est = mean(pilot_rx, 2) ./ pilot_symbols;

    % Add Noise to Data
    noise = sqrt(noise_power/2) .* ...
        (randn(size(rx_clean)) + ...
         1j*randn(size(rx_clean)));

    rx = rx_clean + noise;

    % OFDM Demodulation
    Y = fft(rx, N, 1);

    % Perfect CSI Equalisation
    X_perfect = Y ./ H;

    % Estimated CSI Equalisation
    X_estimated = Y ./ H_est;

    % QPSK Detection
    bits_perfect = zeros(size(bits));
    bits_estimated = zeros(size(bits));

    bits_perfect(:,1:2:end) = real(X_perfect) > 0;
    bits_perfect(:,2:2:end) = imag(X_perfect) > 0;

    bits_estimated(:,1:2:end) = real(X_estimated) > 0;
    bits_estimated(:,2:2:end) = imag(X_estimated) > 0;

    % BER Calculation
    BER_Perfect(s) = ...
        mean(bits(:) ~= bits_perfect(:));

    BER_Estimated(s) = ...
        mean(bits(:) ~= bits_estimated(:));

end

% Display Results
fprintf('\nSNR       BER-Perfect-CSI       BER-Estimated-CSI\n');

for s = 1:length(SNR_dB)

    fprintf('%2d dB     %.6f              %.6f\n', ...
        SNR_dB(s), BER_Perfect(s), BER_Estimated(s));

end

% Plot BER Comparison
figure;

semilogy(SNR_dB, BER_Perfect, '-o', ...
    'LineWidth', 1.5);

hold on;

semilogy(SNR_dB, BER_Estimated, '-s', ...
    'LineWidth', 1.5);

grid on;

xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');

title('Perfect CSI vs Estimated CSI');

legend('Perfect CSI', 'Estimated CSI');
