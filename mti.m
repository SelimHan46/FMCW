clear all;
close all;
clc;

%% ============================================================
%  RADAR PARAMETRELERİ
%% ============================================================
numADCSamples = 256;
numADCBits = 16;
numRX = 4;
numTX = 3;
Frame_Number = 8;
NumChirp_per_Frame = 64;
isReal = 0;

Tc = 40e-6;
idleTime = 60e-6;
chirpRepetitionTime = Tc + idleTime;
c = 3e8;
Bandwidth = 4e9;
fc = 77e9;
lambda = c / fc;

%% ============================================================
%  VERİ OKUMA
%% ============================================================
disp('==== VERİ OKUMA ====');
fileName = 'adc_data_ref1.bin';
adcData = readDCA1000(fileName, numADCSamples, numADCBits, numRX, isReal);
disp(['Veri boyutu: ', num2str(size(adcData))]);

%% ============================================================
%  VERİ HAZIRLAMA
%% ============================================================
totalChirps = Frame_Number * NumChirp_per_Frame;
totalSamples_to_use = totalChirps * numADCSamples * numTX;

rxData = adcData(1, 1:totalSamples_to_use);
rxData = reshape(rxData, numADCSamples, []);

% TX'leri ayır
TX1_data = rxData(:, 1:numTX:end);
TX2_data = rxData(:, 2:numTX:end);
TX3_data = rxData(:, 3:numTX:end);

rxData_all = TX1_data;  % 256 x 512

%% ============================================================
%  MTI FİLTRE ÇEŞİTLERİ
%% ============================================================

% ========== 1. SIMPLE MTI (1-DELAY CANCELLER) ==========
% En basit MTI: Her chirp'ten bir öncekini çıkar
% Sabit objeler sıfırlanır, hareketli objeler kalır

disp(' ');
disp('==== 1. SIMPLE MTI FILTER ====');
rxData_MTI1 = rxData_all(:, 2:end) - rxData_all(:, 1:end-1);
disp(['MTI1 boyutu: ', num2str(size(rxData_MTI1))]);


% ========== 2. 2-PULSE MTI ==========
% Daha agresif: 2 chirp önceki ile karşılaştır
% Daha iyi clutter rejection ama hareketli hedef kaybı artabilir

disp(' ');
disp('==== 2. TWO-PULSE MTI FILTER ====');
rxData_MTI2 = rxData_all(:, 3:end) - rxData_all(:, 1:end-2);
disp(['MTI2 boyutu: ', num2str(size(rxData_MTI2))]);


% ========== 3. 3-PULSE MTI (DOUBLE DELAY) ==========
% 3 chirp'in farkını al - yüksek performans

disp(' ');
disp('==== 3. THREE-PULSE MTI FILTER ====');
rxData_MTI3 = rxData_all(:, 2:end-1) - 2*rxData_all(:, 1:end-2) + rxData_all(:, 3:end);
disp(['MTI3 boyutu: ', num2str(size(rxData_MTI3))]);


% ========== 4. HIGH-PASS IIR FILTER MTI ==========
% IIR filtre ile DC ve düşük frekansları kes

disp(' ');
disp('==== 4. IIR HIGH-PASS MTI FILTER ====');
[b, a] = butter(3, 0.05, 'high');  % 3. derece Butterworth, cutoff = 0.05
rxData_MTI4 = zeros(size(rxData_all));
for i = 1:numADCSamples
    rxData_MTI4(i, :) = filtfilt(b, a, rxData_all(i, :));
end
disp(['MTI4 boyutu: ', num2str(size(rxData_MTI4))]);


% ========== 5. ADAPTIVE MTI (MEAN SUBTRACTION) ==========
% Her range bin'in ortalamasını çıkar - sabit objeler kaybolur

disp(' ');
disp('==== 5. ADAPTIVE MTI (MEAN REMOVAL) ====');
rxData_MTI5 = rxData_all - mean(rxData_all, 2);
disp(['MTI5 boyutu: ', num2str(size(rxData_MTI5))]);


%% ============================================================
%  RANGE-DOPPLER HESAPLAMA FONKSİYONU
%% ============================================================
function [rdMap_dB, rangeAxis, velocityAxis] = compute_range_doppler(rxData, numADCSamples, NumChirp, Bandwidth, lambda, chirpRepTime, c)
    % Her frame için ilk NumChirp'i al
    rxData_frame = rxData(:, 1:NumChirp);
    
    % Range FFT
    rangeFFT = fft(rxData_frame, numADCSamples, 1);
    
    % Doppler FFT
    rangeDopplerFFT = fftshift(fft(rangeFFT, NumChirp, 2), 2);
    rdMap_dB = 20*log10(abs(rangeDopplerFFT) + eps);
    
    % Eksenler
    rangeResolution = c / (2 * Bandwidth);
    maxRange = (numADCSamples * c) / (2 * Bandwidth);
    rangeAxis = linspace(0, maxRange, numADCSamples);
    
    velocityResolution = lambda / (2 * NumChirp * chirpRepTime);
    maxVelocity = lambda / (4 * chirpRepTime);
    velocityAxis = linspace(-maxVelocity, maxVelocity, NumChirp);
end


%% ============================================================
%  ORİJİNAL VERİ - RANGE DOPPLER
%% ============================================================
disp(' ');
disp('==== ORİJİNAL RANGE-DOPPLER ====');
[rdMap_orig, rangeAxis, velocityAxis] = compute_range_doppler(...
    rxData_all, numADCSamples, NumChirp_per_Frame, Bandwidth, lambda, chirpRepetitionTime, c);

figure('Name', 'Original vs MTI Filters', 'Position', [100 100 1400 900]);

subplot(3,2,1);
imagesc(velocityAxis, rangeAxis, rdMap_orig);
colorbar;
colormap('jet');
title('ORIGINAL (Filtresiz)', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('Hız (m/s)', 'FontSize', 12);
ylabel('Mesafe (m)', 'FontSize', 12);
axis xy;
caxis([min(rdMap_orig(:)) max(rdMap_orig(:))]);


%% ============================================================
%  MTI 1 - RANGE DOPPLER
%% ============================================================
disp('==== MTI1 RANGE-DOPPLER ====');
[rdMap_mti1, ~, ~] = compute_range_doppler(...
    rxData_MTI1, numADCSamples, NumChirp_per_Frame-1, Bandwidth, lambda, chirpRepetitionTime, c);

subplot(3,2,2);
imagesc(velocityAxis, rangeAxis, rdMap_mti1);
colorbar;
colormap('jet');
title('MTI-1: Simple Canceller', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('Hız (m/s)', 'FontSize', 12);
ylabel('Mesafe (m)', 'FontSize', 12);
axis xy;
caxis([min(rdMap_mti1(:)) max(rdMap_mti1(:))]);


%% ============================================================
%  MTI 2 - RANGE DOPPLER
%% ============================================================
disp('==== MTI2 RANGE-DOPPLER ====');
[rdMap_mti2, ~, ~] = compute_range_doppler(...
    rxData_MTI2, numADCSamples, NumChirp_per_Frame-2, Bandwidth, lambda, chirpRepetitionTime, c);

subplot(3,2,3);
imagesc(velocityAxis, rangeAxis, rdMap_mti2);
colorbar;
colormap('jet');
title('MTI-2: Two-Pulse Canceller', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('Hız (m/s)', 'FontSize', 12);
ylabel('Mesafe (m)', 'FontSize', 12);
axis xy;
caxis([min(rdMap_mti2(:)) max(rdMap_mti2(:))]);


%% ============================================================
%  MTI 4 - RANGE DOPPLER (IIR FILTER)
%% ============================================================
disp('==== MTI4 RANGE-DOPPLER ====');
[rdMap_mti4, ~, ~] = compute_range_doppler(...
    rxData_MTI4, numADCSamples, NumChirp_per_Frame, Bandwidth, lambda, chirpRepetitionTime, c);

subplot(3,2,4);
imagesc(velocityAxis, rangeAxis, rdMap_mti4);
colorbar;
colormap('jet');
title('MTI-4: IIR High-Pass Filter', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('Hız (m/s)', 'FontSize', 12);
ylabel('Mesafe (m)', 'FontSize', 12);
axis xy;
caxis([min(rdMap_mti4(:)) max(rdMap_mti4(:))]);


%% ============================================================
%  MTI 5 - RANGE DOPPLER (ADAPTIVE MEAN)
%% ============================================================
disp('==== MTI5 RANGE-DOPPLER ====');
[rdMap_mti5, ~, ~] = compute_range_doppler(...
    rxData_MTI5, numADCSamples, NumChirp_per_Frame, Bandwidth, lambda, chirpRepetitionTime, c);

subplot(3,2,5);
imagesc(velocityAxis, rangeAxis, rdMap_mti5);
colorbar;
colormap('jet');
title('MTI-5: Adaptive Mean Removal', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('Hız (m/s)', 'FontSize', 12);
ylabel('Mesafe (m)', 'FontSize', 12);
axis xy;
caxis([min(rdMap_mti5(:)) max(rdMap_mti5(:))]);


%% ============================================================
%  MTI 3 - RANGE DOPPLER (3-PULSE)
%% ============================================================
disp('==== MTI3 RANGE-DOPPLER ====');
[rdMap_mti3, ~, ~] = compute_range_doppler(...
    rxData_MTI3, numADCSamples, NumChirp_per_Frame-2, Bandwidth, lambda, chirpRepetitionTime, c);

subplot(3,2,6);
imagesc(velocityAxis, rangeAxis, rdMap_mti3);
colorbar;
colormap('jet');
title('MTI-3: Three-Pulse Canceller', 'FontSize', 14, 'FontWeight', 'bold');
xlabel('Hız (m/s)', 'FontSize', 12);
ylabel('Mesafe (m)', 'FontSize', 12);
axis xy;
caxis([min(rdMap_mti3(:)) max(rdMap_mti3(:))]);


%% ============================================================
%  KARŞILAŞTIRMA: 0 Hz ETRAFINDAKİ GÜÇ
%% ============================================================
figure('Name', 'MTI Filter Comparison - Zero Velocity Power');

% Her haritadaki 0 Hz etrafındaki gücü ölçelim (clutter seviyesi)
zeroVelIdx = round(length(velocityAxis)/2);
velWindow = 5;  % ±5 bin etrafı

powerOrig = mean(rdMap_orig(:, zeroVelIdx-velWindow:zeroVelIdx+velWindow), 'all');
powerMTI1 = mean(rdMap_mti1(:, zeroVelIdx-velWindow:zeroVelIdx+velWindow), 'all');
powerMTI2 = mean(rdMap_mti2(:, zeroVelIdx-velWindow:zeroVelIdx+velWindow), 'all');
powerMTI3 = mean(rdMap_mti3(:, zeroVelIdx-velWindow:zeroVelIdx+velWindow), 'all');
powerMTI4 = mean(rdMap_mti4(:, zeroVelIdx-velWindow:zeroVelIdx+velWindow), 'all');
powerMTI5 = mean(rdMap_mti5(:, zeroVelIdx-velWindow:zeroVelIdx+velWindow), 'all');

methods = {'Original', 'MTI-1', 'MTI-2', 'MTI-3', 'MTI-4 (IIR)', 'MTI-5 (Adaptive)'};
powers = [powerOrig, powerMTI1, powerMTI2, powerMTI3, powerMTI4, powerMTI5];

bar(powers);
set(gca, 'XTickLabel', methods);
xtickangle(45);
ylabel('Ortalama Güç (dB)', 'FontSize', 12, 'FontWeight', 'bold');
title('MTI Filter Comparison: Zero-Velocity Clutter Power', 'FontSize', 14, 'FontWeight', 'bold');
grid on;

% En iyi performans gösteren filtreyi belirle
[minPower, bestIdx] = min(powers(2:end));
disp(' ');
disp('==== SONUÇ ====');
disp(['En iyi MTI filtre: ', methods{bestIdx+1}]);
disp(['Clutter bastırma: ', num2str(powerOrig - minPower), ' dB']);


%% ============================================================
%  ÖNERİLEN FİLTRE ÇIKTISI (STFT İÇİN)
%% ============================================================
% En iyi performans gösteren filtreyi seç
if bestIdx == 4
    rxData_filtered = rxData_MTI4;
elseif bestIdx == 5
    rxData_filtered = rxData_MTI5;
else
    rxData_filtered = rxData_MTI1;
end

disp(' ');
disp('==== ÖNERİLEN FİLTRELİ VERİ HAZIR ====');
disp('STFT için rxData_filtered değişkenini kullanabilirsiniz.');
disp(['Filtre boyutu: ', num2str(size(rxData_filtered))]);

% STFT için hazır hale getir
rawSignal_Filtered = rxData_filtered(:);

% STFT parametreleri
windowSize_STFT = 256;
overlap_STFT = 128;
hopSize_STFT = windowSize_STFT - overlap_STFT;

numWindows_STFT = floor((length(rawSignal_Filtered) - windowSize_STFT) / hopSize_STFT) + 1;
stftResult_Filtered = zeros(windowSize_STFT, numWindows_STFT);

for winIdx = 1:numWindows_STFT
    startIdx = (winIdx - 1) * hopSize_STFT + 1;
    endIdx = startIdx + windowSize_STFT - 1;
    windowData = rawSignal_Filtered(startIdx:endIdx);
    stftResult_Filtered(:, winIdx) = fft(windowData, windowSize_STFT);
end

stftMagnitude_Filtered = abs(stftResult_Filtered);
stftMagnitude_dB_Filtered = 20 * log10(stftMagnitude_Filtered + eps);

% Eksenler
fs = 1 / (Tc / numADCSamples);
timeAxis_STFT = (0:numWindows_STFT-1) * hopSize_STFT * (Tc / numADCSamples);
freqAxis_STFT = (0:windowSize_STFT-1) * fs / windowSize_STFT;

halfBin = floor(windowSize_STFT / 2);
stftMagnitude_dB_Filtered_half = stftMagnitude_dB_Filtered(1:halfBin, :);
freqAxis_STFT_half = freqAxis_STFT(1:halfBin);

S = Bandwidth / Tc;
rangeAxis_STFT = (freqAxis_STFT_half * c) / (2 * S);

% Filtrelenmiş STFT
figure('Name', 'MTI Filtered STFT');
imagesc(timeAxis_STFT, rangeAxis_STFT, stftMagnitude_dB_Filtered_half);
colorbar;
colormap('jet');
title(['STFT - ', methods{bestIdx+1}, ' Filtered'], 'FontSize', 16, 'FontWeight', 'bold');
xlabel('Zaman (saniye)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('Mesafe (metre)', 'FontSize', 14, 'FontWeight', 'bold');
axis xy;

disp(' ');
disp('Tüm işlemler tamamlandı!');