
clc;
clear;
close all;

% OFDM Parameters
N = 64;
CP = 16;
numSymbols = 2000;
pilot_counts = [1 2 5 10 20];
SNR_dB = 10;

% Multipath Channel
h = [0.9, 0.4+0.2j, 0.2-0.1j];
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

% Noise Power
signal_power = mean(abs(rx_clean(:)).^2);
noise_power = signal_power / (10^(SNR_dB/10));

% Storage
BER = zeros(size(pilot_counts));
Channel_MSE = zeros(size(pilot_counts));

% Pilot Analysis
for p = 1:length(pilot_counts)

    numPilots = pilot_counts(p);

    % Known Pilot
    pilot_symbols = ones(N,1);
    pilot_time = ifft(pilot_symbols,N);
    pilot_time = pilot_time(:);

    pilot_cp = [pilot_time(end-CP+1:end); pilot_time];

    pilot_rx = zeros(N,numPilots);

    % Pilot Transmission
    for k = 1:numPilots

        temp = conv(pilot_cp,h(:));
        pilot_clean = temp(CP+1:CP+N);

        pilot_noise = sqrt(noise_power/2) .* ...
            (randn(N,1) + 1j*randn(N,1));

        pilot_received = pilot_clean(:) + pilot_noise;

        pilot_rx(:,k) = fft(pilot_received,N);

    end

    % Channel Estimation
    H_est = mean(pilot_rx,2) ./ pilot_symbols;

    % Channel Estimation MSE
    Channel_MSE(p) = mean(abs(H-H_est).^2);

    % Data Transmission
    noise = sqrt(noise_power/2) .* ...
        (randn(size(rx_clean)) + ...
         1j*randn(size(rx_clean)));

    rx = rx_clean + noise;

    Y = fft(rx,N,1);

    % Equalisation
    X_estimated = Y ./ H_est;

    % QPSK Detection
    bits_estimated = zeros(size(bits));

    bits_estimated(:,1:2:end) = real(X_estimated) > 0;
    bits_estimated(:,2:2:end) = imag(X_estimated) > 0;

    % BER
    BER(p) = mean(bits(:) ~= bits_estimated(:));

end

% Display Results
fprintf('\nPilot Count    Channel MSE       BER\n');

for p = 1:length(pilot_counts)

    fprintf('%5d          %.6f       %.6f\n', ...
        pilot_counts(p), Channel_MSE(p), BER(p));

end

% Plot BER
figure;

semilogx(pilot_counts,BER,'-o','LineWidth',1.5);

grid on;
xlabel('Number of Pilot Symbols');
ylabel('Bit Error Rate');
title('Pilot Count vs BER');

% Plot Channel Estimation MSE
figure;

semilogx(pilot_counts,Channel_MSE,'-s','LineWidth',1.5);

grid on;
xlabel('Number of Pilot Symbols');
ylabel('Channel Estimation MSE');
title('Pilot Count vs Channel Estimation MSE');
