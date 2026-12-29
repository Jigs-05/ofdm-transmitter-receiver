clc;
clear;
close all;

N = 64;
CP_length = 16;
SNR_dB = 20;

% Generate random bits
bits = randi([0 1], 2*N, 1);

% QPSK modulation
I = 2*bits(1:2:end) - 1;
Q = 2*bits(2:2:end) - 1;

tx_symbols = (I + 1j*Q)/sqrt(2);

% OFDM modulation
tx_signal = ifft(tx_symbols, N);

% Add cyclic prefix
cp = tx_signal(end-CP_length+1:end);
tx_signal_cp = [cp; tx_signal];

% Multipath channel
h = [0.9, 0.4+0.2j, 0.2-0.1j];

% Pass signal through channel
channel_output = conv(tx_signal_cp, h);

% Select useful OFDM samples
rx_clean = channel_output(CP_length+1:CP_length+N);

% Add AWGN
signal_power = mean(abs(rx_clean).^2);
noise_power = signal_power / (10^(SNR_dB/10));

noise = sqrt(noise_power/2) * ...
    (randn(N,1) + 1j*randn(N,1));

rx_signal = rx_clean(:) + noise;

% Receiver FFT
Y = fft(rx_signal, N);

% Without equalisation
rx_bits_before = zeros(2*N,1);
rx_bits_before(1:2:end) = real(Y) >= 0;
rx_bits_before(2:2:end) = imag(Y) >= 0;

BER_before = mean(bits ~= rx_bits_before);

% Frequency-domain equalisation
H = fft(h, N);
equalized_symbols = Y ./ H(:);

% QPSK demodulation
rx_bits_after = zeros(2*N,1);
rx_bits_after(1:2:end) = real(equalized_symbols) >= 0;
rx_bits_after(2:2:end) = imag(equalized_symbols) >= 0;

BER_after = mean(bits ~= rx_bits_after);

% Results
fprintf('SNR: %d dB\n', SNR_dB);
fprintf('BER before equalisation: %.6f\n', BER_before);
fprintf('BER after equalisation: %.6f\n', BER_after);

% Constellation comparison
figure;

subplot(1,2,1);
plot(real(Y), imag(Y), 'rx');
title('Before Equalisation');
xlabel('In-phase');
ylabel('Quadrature');
grid on;
axis equal;

subplot(1,2,2);
plot(real(equalized_symbols), imag(equalized_symbols), 'bo');
title('After Equalisation');
xlabel('In-phase');
ylabel('Quadrature');
grid on;
axis equal;
