% linspace = Linear Space = Doğrusal Aralık
% linspace(başlangıç, bitiş, nokta_sayısı)


% x = linspace(0, 10, 5);

% Sonuç:
% x = [0, 2.5, 5, 7.5, 10]
      
    %   1.  2.  3.  4.   5. nokta

% Başlangıç: 0
% Bitiş: maxRange
% Nokta sayısı: windowSize_STFT

% maxRange = (numADCSamples * c) / (2 * Bandwidth)
         %  = (256 * 3e8) / (2 * 4e9)
         %  = 9.6 metre

% windowSize_STFT = 256


% rangeAxis_STFT = linspace(0, 9.6, 256);