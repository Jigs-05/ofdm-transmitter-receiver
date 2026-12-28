clc;
clear;
close all;

N = 64;
CP_length = 16;
SNR_dB = 20;

% Multipath channel
h = [0.9, 0.4+0.2j, 0.2-0.1j];

% Known pilot symbols
pilot_symbols = ones(N,1);

% Generate random data bits
bits = randi([0 1], 2*N, 1);

% QPSK modulation
I = 2*bits(1:2:end) - 1;
Q = 2*bits(2:2:end) - 1;

data_symbols = (I + 1j*Q)/sqrt(2);

% Generate pilot and data OFDM symbols
pilot_time = ifft(pilot_symbols, N);
data_time = ifft(data_symbols, N);

% Add cyclic prefixes
pilot_tx = [pilot_time(end-CP_length+1:end); pilot_time];
data_tx = [data_time(end-CP_length+1:end); data_time];

% Multipath channel
pilot_channel = conv(pilot_tx, h);
data_channel = conv(data_tx, h);

% Remove cyclic prefix
pilot_rx = pilot_channel(CP_length+1:CP_length+N);
data_rx = data_channel(CP_length+1:CP_length+N);

% Add AWGN
pilot_power = mean(abs(pilot_rx).^2);
noise_power = pilot_power / (10^(SNR_dB/10));

pilot_noise = sqrt(noise_power/2) * ...
    (randn(N,1) + 1j*randn(N,1));

data_noise = sqrt(noise_power/2) * ...
    (randn(N,1) + 1j*randn(N,1));

pilot_rx = pilot_rx(:) + pilot_noise;
data_rx = data_rx(:) + data_noise;

% FFT at receiver
Y_pilot = fft(pilot_rx, N);
Y_data = fft(data_rx, N);

% Estimate channel using pilot
H_estimated = Y_pilot ./ pilot_symbols;

% Actual channel response (for comparison only)
H_actual = fft(h, N);

% Equalisation using estimated channel
equalized_symbols = Y_data ./ H_estimated;

% QPSK demodulation
received_bits = zeros(2*N,1);

received_bits(1:2:end) = real(equalized_symbols) >= 0;
received_bits(2:2:end) = imag(equalized_symbols) >= 0;

% Calculate BER
BER = mean(bits ~= received_bits);

fprintf('SNR: %d dB\n', SNR_dB);
fprintf('BER after pilot-based equalisation: %.6f\n', BER);

% Compare actual and estimated channel
figure;

subplot(2,1,1);
plot(abs(H_actual), 'b', 'LineWidth', 1.3);
hold on;
plot(abs(H_estimated), 'r--');
title('Channel Magnitude');
xlabel('Subcarrier Index');
ylabel('Magnitude');
legend('Actual Channel', 'Estimated Channel');
grid on;

subplot(2,1,2);
plot(angle(H_actual), 'b', 'LineWidth', 1.3);
hold on;
plot(angle(H_estimated), 'r--');
title('Channel Phase');
xlabel('Subcarrier Index');
ylabel('Phase (radians)');
legend('Actual Channel', 'Estimated Channel');
grid on;
