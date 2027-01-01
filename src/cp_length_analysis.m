
clc;
clear;
close all;

%% OFDM Parameters
N = 64;
numSymbols = 2000;
SNR_dB = 10;

CP_lengths = [0 1 2 4 8 16];

%% Multipath Channel
h = [0.9 0.4+0.2j 0.2-0.1j];
h = h(:);

H = fft(h,N);

BER = zeros(length(CP_lengths),1);

%% Test Different Cyclic Prefix Lengths
for c = 1:length(CP_lengths)

    CP = CP_lengths(c);

    %% Generate QPSK Data
    bits = randi([0 1],2*N,numSymbols);

    X = ((1-2*bits(1:2:end,:)) + ...
         1j*(1-2*bits(2:2:end,:))) / sqrt(2);

    %% OFDM Modulation
    x = ifft(X,N,1);

    %% Add Cyclic Prefix and Serialize
    tx = zeros((N+CP)*numSymbols,1);

    for k = 1:numSymbols

        symbol = x(:,k);

        if CP > 0
            symbol_cp = [symbol(end-CP+1:end); symbol];
        else
            symbol_cp = symbol;
        end

        start_idx = (k-1)*(N+CP)+1;

        tx(start_idx:start_idx+N+CP-1) = symbol_cp;

    end

    %% Continuous Multipath Channel
    rx_channel = conv(tx,h);

    %% Add AWGN
    signal_power = mean(abs(rx_channel).^2);
    noise_power = signal_power / (10^(SNR_dB/10));

    noise = sqrt(noise_power/2) * ...
        (randn(size(rx_channel)) + 1j*randn(size(rx_channel)));

    rx_channel = rx_channel + noise;

    %% Receiver
    rx_bits = zeros(size(bits));

    for k = 1:numSymbols

        start_idx = (k-1)*(N+CP)+1;

        data_start = start_idx + CP;
        data_end = data_start + N - 1;

        received = rx_channel(data_start:data_end);

        Y = fft(received,N);

        %% Frequency Domain Equalisation
        X_eq = Y ./ H;

        %% QPSK Demodulation
        rx_bits(1:2:end,k) = real(X_eq) < 0;
        rx_bits(2:2:end,k) = imag(X_eq) < 0;

    end

    %% BER Calculation
    BER(c) = mean(bits(:) ~= rx_bits(:));

end

%% Display Results
fprintf('CP Length       BER\n');

for c = 1:length(CP_lengths)
    fprintf('%8d       %.6f\n',CP_lengths(c),BER(c));
end

%% Plot Results
figure;

semilogy(CP_lengths,BER,'o-','LineWidth',1.5);

xlabel('Cyclic Prefix Length');
ylabel('Bit Error Rate (BER)');
title('BER vs Cyclic Prefix Length');

grid on;
