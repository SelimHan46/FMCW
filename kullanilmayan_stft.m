totalChirps_STFT = Frame_Number * NumChirp_per_Frame;  % 8 x 64 = 512 chirp
totalSamples = totalChirps_STFT * numADCSamples * numTX; % 512 * 256 * 3

% Ham veriyi oku
rxData_stft = adcData(1, 1:totalSamples);
% 1. RX anteninden 393,216 örnek

% Reshape: 256 satır (örnekler) x (512*3) sütun
rxData_stft = reshape(rxData_stft, numADCSamples, []);
% Sonuç: 256 x 1536

% 3 TX'i ayır
TX1_stft = rxData_stft(:, 1:numTX:end);   % 256 x 512
TX2_stft = rxData_stft(:, 2:numTX:end);   % 256 x 512
TX3_stft = rxData_stft(:, 3:numTX:end);   % 256 x 512

rxData_stft = TX1_stft;  % 256 x 512

windowSize = 64;        % Pencere boyutu (chirp sayısı)
overlap = 32;           % Örtüşme (chirp sayısı)  
hopSize = windowSize - overlap;  % Adım boyutu = 32

numWindows = floor((totalChirps_STFT - windowSize) / hopSize) + 1;
% (512 - 64) / 32 + 1 = 448/32 + 1 = 14 + 1 = 15 pencere

% 3 boyutlu matris: (Range bins x Doppler bins x Pencereler)
stftResult = zeros(numADCSamples, windowSize, numWindows);
% 256 x 64 x 15
% 256  Mesafe kutuları
% 64  Hız kutuları
% 15  Zaman pencereleri

% STFT DÖNGÜSÜ - HER PENCERE İÇİN RANGE-DOPPLER

for winIdx = 1:numWindows

    % Başlangıç indeksi
    startIdx = (winIdx - 1) * hopSize + 1;
    % Pencere 1: (1-1)*32 + 1 = 1
    % Pencere 2: (2-1)*32 + 1 = 33
    % Pencere 3: (3-1)*32 + 1 = 65

    % Bitiş indeksi
    endIdx = startIdx + windowSize - 1;
    % Pencere 1: 1 + 64 - 1 = 64
    % Pencere 2: 33 + 64 - 1 = 96
    % Pencere 3: 65 + 64 - 1 = 128

    % 0 pencere için chirp'leri al
    windowData = rxData_stft(:, startIdx:endIdx);
    % Pencere 1: 256 x 64 (chirp 1-64)
    % Pencere 2: 256 x 64 (chirp 33-96)
    % Pencere 3: 256 x 64 (chirp 65-128)


    % (Mesafe analizi)

    rangeFFT_win = fft(windowData, numADCSamples, 1);
    % Boyut: 256 x 64
    % 256 range bin x 64 chirp

    % (Hız analizi)
    dopplerFFT_win = fft(rangeFFT_win, windowSize, 2);

    % (Sıfır frekansı ortala)
    % Doppler eksenini düzenle: negatif hızlar sol, pozitif sağ
    dopplerFFT_win = fftshift(dopplerFFT_win, 2);

    stftResult(:, :, winIdx) = dopplerFFT_win;
end

    stftMagnitude = abs(stftResult);

    stftMagnitude_dB = 20 * log10(stftMagnitude + eps);

    % Her pencere kaç saniyeyi kapsıyor?
    timePerWindow = windowSize * chirpRepetitionTime;
    % 64 * 100e-6 = 0.0064 saniye = 6.4 ms


    % Zaman ekseni
    timeAxis_stft = ((0:numWindows-1) * hopSize * chirpRepetitionTime) + timePerWindow/2;
    % Pencere 1: 0 * 32 * 100e-6 + 3.2ms = 3.2 ms (orta nokta)
    % Pencere 2: 1 * 32 * 100e-6 + 3.2ms = 6.4 ms
    

    rangeOfInterest_min = 0.7;  % metre 
    rangeOfInterest_max = 1.0;  % metre 

    % Mesafe çözünürlüğünü hesapla
    rangeResolution = c / (2 * Bandwidth);
    % 3e8 / (2 * 4e9) = 0.0375 m = 3.75 cm

    % Range bin'leri bul
    rangeBin_min = round(rangeOfInterest_min / rangeResolution);
    rangeBin_max = round(rangeOfInterest_max / rangeResolution);

    velocityTimeMap = squeeze(mean(stftMagnitude_dB(rangeBin_min:rangeBin_max, :, :), 1));

    figure;

    imagesc(timeAxis_stft * 1000, velocityAxis, velocityTimeMap);
    xlabel('Zaman (ms)', 'FontSize', 14, 'FontWeight', 'bold');
    ylabel('Hız (m/s)', 'FontSize', 14, 'FontWeight', 'bold');

    axis xy;
    grid on;

   %  hold on;
   %  for winIdx = 1:numWindows
   %      [~, maxIdx] = max(velocityTimeMap(:, winIdx));
   %      plot(timeAxis_stft(winIdx) * 1000, velocityAxis(maxIdx), ...
   %              'wo', 'MarkerSize', 8, 'LineWidth', 2);
   % end
   % hold off;