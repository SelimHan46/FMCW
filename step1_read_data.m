clear all;
close all;
clc;

numADCSamples = 256;  % Her chirp'te kaç örnek
% Her chirp gönderildiğinde, geri dönen yankıdan 256 adet ölçüm alınıyor.

numADCBits = 16;      % ADC çözünürlüğü 

numRX = 4;            % 4 Alıcı anten
% Neden anten sayısı önemli?
% Her anten farklı konumdan sinyal alır. Bu sayede:
% Açı bilgisi elde edilir (obje hangi yönde?)
% Spatial diversity artar (daha iyi algılama)
%  4 antenin verisi iç içe saklanmış

numTX = 3;    % 3 Verici anten

Frame_Number = 8;  % Frame 
% Burada radar 8 frame veri toplanmış



NumChirp_per_Frame = 64;

% Bir frame = 64 chirp 
% Her chirp =  256 örnek
% Toplam frame = 8
% Bir RX için toplam örnek :
% 256 * 64 * 8 = 131.072 örnek

isReal = 0;           % Kompleks veri (0 = kompleks, 1 = gerçek)
% Kompleks veri kullanıldığı anlamına gelir.
% Kompleks veri nedir?
% Her örnek 2 değerden oluşur
% I (In-phase): Gerçek kısım, Q (Quadrature): Sanal kısım
% Birlikte: I + jQ
% Radar sinyallerinde faz bilgisi çok önemli:
% Sadece genlik → Mesafe bulunur
% Genlik + Faz → Mesafe + Hız + Açı bulunur


Tc = 40e-6;              % Chirp süresi (s)
idleTime = 60e-6;        % Idle time (s)
chirpRepetitionTime = Tc + idleTime;
c = 3e8;                 % Işık hızı
Bandwidth = 4e9;         % Bant genişliği
fc = 77e9;               % Taşıyıcı frekans (Hz)
lambda = c / fc;


disp('==== VERİ OKUMA ====');
fileName = 'adc_data_Hizli.bin';

adcData = readDCA1000(fileName, numADCSamples, numADCBits, numRX, isReal);

disp(['Veri boyutu: ', num2str(size(adcData))]);
disp('Veri okundu!');

% Range Profile → Objelerin mesafesi
% Range-Doppler → Mesafe + Hız
% Range-Angle → Mesafe + Açı

% 1.RX antenin verisini alacağız
% FFT Uygula
% FFT = Mesafe bilgisini çıkarır

% RANGE PROFILE
disp(' ');
disp('==== RANGE PROFILE ====');

% Parametrelerime göre kullanılacak veri miktarı
totalChirps = Frame_Number * NumChirp_per_Frame;
% 8 * 64 = 512 chirp


totalSamples_to_use = totalChirps * numADCSamples * numTX;
% 512 * 256 = 131.072 örnek
% tx added 
% 131072 * 3 = 393216

disp(['Kullanılacak chirp sayısı: ', num2str(totalChirps)]);
disp(['Kullanılacak örnek sayısı: ', num2str(totalSamples_to_use)]);

% Rx antenin ilk 8 frame'ini al 
rxData = adcData(1, 1:totalSamples_to_use);
disp('1. RX verisi alındı');
% tx added (3 Tx dahil)

% Veri yapısı: [TX1_C1][TX2_C1][TX3_C1][TX1_C2][TX2_C2][TX3_C2]...
%               256     256     256     256     256     256

% NEDEN RESHAPE YAPIYORUZ?

% Amaç: 512 chirp'in her birinin mesafe bilgisini ayrı ayrı bulmak

% RESHAPE ÖNCESI: rxData = 1 x 131072 (uzun dizi)
% Tüm chirpler yan yana karışık
% FFT uygularsak Tek bir çıktı (yanlış!)

% RESHAPE SONRASI: rxData = 256 x 512
% Her sütun = 1 chirp'in 256 örneği
% FFT uygularsak 512 ayrı çıktı (doğru!)

% NEDEN HER CHIRP'E AYRI FFT?

% Obje hareket edebilir:
%   Chirp 1: Araba 10.0 m uzakta
%   Chirp 2: Araba 10.5 m uzakta
%   Chirp 3: Araba 11.0 m uzakta
%
% Ayrı işlersek: Mesafe değişimini görürüz Hız hesaplayabiliriz
% Karıştırırsak: Bulanık sonuç, hız bulamayız

% RESHAPE İŞLEMİ

% rxData = reshape(rxData, numADCSamples, totalChirps);
rxData = reshape(rxData, numADCSamples, []);
% 256 x 1536 yapar (256 × 3×512)
% Veri 3 TX için olduğunda
% Veri boyutu: 393,216 (256 × 3 × 512)
disp(['Veri şekillendirildi: ', num2str(size(rxData))]);

% TX'lere göre ayır
TX1_data = rxData(:, 1:numTX:end);  
TX2_data = rxData(:, 2:numTX:end);  
TX3_data = rxData(:, 3:numTX:end);  

rxData = TX1_data;
% Virtual Array: 3 TX'in ortalaması
%rxData = (TX1_data + TX2_data + TX3_data) / 3;
%disp('Virtual Array oluşturuldu');
%disp(['Veri şekillendirildi: ', num2str(size(rxData))]);
% Sonuç: 256 satır (örnekler) x 512 sütun (chirpler)

%  FFT NEDİR VE NEDEN KULLANIYORUZ?

%  Radar sinyali zaman domeninde gelir
%  FFT bunu frekans domenine çevirir
%  Radar için: Frekans = Mesafe
%  Yani FFT sayesinde hangi mesafede obje var buluruz


%  RADAR FİZİK PRENSİBİ

%  1. Radar bir chirp gönderir (Frekansı değişen sinyal)
%     Örnek: 77 GHz → 81 GHz (40 mikrosaniye içinde)
%
%  2. Obje yansıtır (gecikmeli geri gelir)
%
%  3. Radar hem gönderdiği hem aldığı sinyali görür

%  BEAT FREKANSI

%  Radar gönderdiği ile aldığı sinyali karıştırır:
%
%  Gönderilen: 79.5 GHz (şu anda)
%  Alınan:     79.2 GHz (gecikme yüzünden)
%  Fark:       0.3 GHz ← Bu BEAT frekansı
%  MESAFE İLİŞKİSİ:
%  Beat frekansı ∝ Mesafe
%  Formül: Mesafe = (c × beat_frekansı) / (2 × S)
%  
%  c = 3×10⁸ m/s (Işık hızı)
%  S = 60012×10¹² Hz/s (Chirp eğimi)
%  beat_frekansı = FFT'den bulacağımız
%
%  Uzak obje Fazla gecikme  Yüksek beat frekansı


%  FFT NEREDE DEVREYE GİRİYOR?

%  ADC'den gelen 256 örnek = Beat sinyali (zaman domeninde)

%  ZAMAN DOMENİNDE:
%    Tüm frekanslar karışık
%    Hangi mesafede obje var bilinmiyor

%  FFT SONRASI (FREKANS DOMENİNDE):
%    Her frekans ayrılmış
%    Hangi frekansta güçlü sinyal varsa, obje o mesafede

%  ÖZET:
%    FFT Beat frekansını bulur 
%    Beat frekansı Mesafeye çevrilir
%    Hangi FFT bin'de pik varsa, obje o mesafede


%  FFT PARAMETRELERİ

%  fft(rxData, numADCSamples, 1)
%
%  1. Parametre: rxData (256 x 512)
%     FFT uygulanacak veri
%
%  2. Parametre: 256
%     FFT uzunluğu
%     Çıktı da 256 uzunluğunda olur (256 range bin)
%
%  3. Parametre: 1
%     Hangi boyut boyunca FFT yapılacak
%     1 = Her SÜTUNA ayrı FFT (512 kez FFT)


%   FFT UYGULA

rangeFFT = fft(rxData, numADCSamples, 1);
disp('FFT uygulandı');
%  Sonuç: rangeFFT = 256 x 512
%  256 satır = 256 mesafe kutusu (range bin)
%  512 sütun = 512 chirp

% FFT çıktısı kompleks sayı:
% rangeFFT = a + jb
% a = Gerçek kısım (Real)
% b = Sanal kısım (Imaginary)
% Örnek:
% rangeFFT(50) = 3 + 4j

% Magnitude = Kompleks sayının uzunluğu (büyüklüğü)
% Formül:
% Magnitude = √(a² + b²)
% Örnek:
% 3 + 4j → Magnitude = √(3² + 4²) = √(9 + 16) = √25 = 5

% abs() = Absolute value = Mutlak değer
% Kompleks sayı için: Magnitude hesaplar
% z = 3 + 4j;
% abs(z)  % Sonuç: 5
% Neden Magnitude Alıyoruz?
% FFT çıktısında bizi ilgilendiren: Sinyal ne kadar güçlü?
% Kompleks sayıda:

% Gerçek kısım = Faz bilgisinin bir parçası
% Sanal kısım = Faz bilgisinin diğer parçası
% Magnitude = Toplam güç

% Biz sadece gücü istiyoruz, fazı değil.

% Örnek
% Diyelim iki chirp var:
% Chirp 1:
% rangeFFT(50) = 3 + 4j
% Magnitude = 5

% Chirp 2:
% rangeFFT(50) = 4 + 3j
% Magnitude = 5
% İkisi de aynı güçte ama farklı fazda.
% Biz mesafe için sadece gücü kullanacağız, faz bilgisi şimdilik önemsiz.

% Özet
% FFT Kompleks sayı verir (a + jb)
% abs()  Magnitude alır (√(a² + b²))
% Magnitude Sinyal gücünü gösterir
% Güçlü sinyal = Obje var

%  Magnitude al (kompleks sayıdan büyüklük)

rangeMagnitude = abs(rangeFFT);


%  MAGNİTUDE (BÜYÜKLÜK) ALMA

%
%  FFT ÇIKTISI KOMPLEKS SAYIDIR:
%    rangeFFT = a + jb
%    a = Gerçek kısım (Real)
%    b = Sanal kısım (Imaginary)

%  ÖRNEK:
%    rangeFFT(50) = 3 + 4j
%

%  MAGNİTUDE NEDİR?

%  Magnitude = Kompleks sayının uzunluğu
  
%  FORMÜL:
%    Magnitude = √(a² + b²)

%  ÖRNEK:
%    3 + 4j → Magnitude = √(3² + 4²) = √(9 + 16) = √25 = 5
%

%  abs() FONKSİYONU

%  abs() = Mutlak değer (Absolute value)
%  Kompleks sayı için → Magnitude hesaplar
%
%  MATLAB ÖRNEĞİ:
%    z = 3 + 4j;
%    abs(z)  % Sonuç: 5


%  NEDEN MAGNİTUDE ALIYORUZ?

%  Bizi ilgilendiren: Sinyal ne kadar güçlü?

%  KOMPLEKS SAYIDA:
%    Gerçek kısım (a) → Faz bilgisinin bir parçası
%    Sanal kısım (b)  → Faz bilgisinin diğer parçası
%    Magnitude        → Toplam sinyal gücü

%  BİZ SADECE GÜCÜ İSTİYORUZ, FAZI DEĞİL


%  KARŞILAŞTIRMA ÖRNEĞİ

%  İki farklı chirp:

%  Chirp 1: rangeFFT(50) = 3 + 4j  →  Magnitude = 5
%  Chirp 2: rangeFFT(50) = 4 + 3j  →  Magnitude = 5

%  İkisi de AYNI GÜÇTE ama FARKLI FAZDA
%  Mesafe için sadece gücü kullanacağız


%  ÖZET

%  FFT          Kompleks sayı (a + jb)
%  abs()        Magnitude hesaplar √(a² + b²)
%  Magnitude    Sinyal gücünü gösterir
%  Güçlü sinyal Obje var demektir


%  MAGNİTUDE AL


%  Sonuç: rangeMagnitude = 256 x 512
%  Her hücre artık sadece güç değeri (pozitif sayı)




%  ORTALAMA ALMA (MEAN)


%  NEDEN ORTALAMA ALIYORUZ?
%    512 chirp var, her birinde mesafe bilgisi var
%    Ama gürültü ve rastgele dalgalanmalar da var

%  ORTALAMA ALINCA:
%    - Gürültü azalır
%    - Gerçek sinyal daha net çıkar
%    - Objenin mesafesi daha kesin bulunur


%  MEAN FONKSİYONU PARAMETRELERİ

%  mean(rangeMagnitude, 2)

%  1. Parametre: rangeMagnitude
%     Ortalaması alınacak matris (256 x 512)

%  2. Parametre: 2
%     Hangi boyut boyunca ortalama alınacak
%     2 = İkinci boyut = Sütunlar boyunca git


%  İŞLEMİN SONUCU

%  rangeMagnitude: 256 satır x 512 sütun

%        Chirp1  Chirp2  ...  Chirp512
%  Bin1:  [5]     [6]    ...   [5]     →  Ort: 5.2
%  Bin2:  [3]     [4]    ...   [3]     →  Ort: 3.3
%  ...
%  Bin256:[8]     [9]    ...   [8]     →  Ort: 8.1

%  Her satır için sütunlar boyunca git ve ortala
%  Sonuç: 256 x 1 (tek sütun)
%  Her değer = Bir mesafe kutusunun ortalama gücü

%  TÜM CHİRPLERİN ORTALAMASI

rangeProfile = mean(rangeMagnitude, 2);
disp('Ortalama alındı');
%  rangeProfile: 256 x 1 vektör
%  Her eleman bir range bin'in ortalama gücü

totalTime = totalChirps * chirpRepetitionTime;
timeAxis = linspace(0, totalTime, totalChirps);       % Y ekseni (zaman)

rangeResolution = c / (2 * Bandwidth);
maxRange = (numADCSamples * c) / (2 * Bandwidth);
rangeAxis = linspace(0, maxRange, numADCSamples);     % X ekseni (mesafe)


figure;
imagesc(rangeAxis, timeAxis, rangeMagnitude.');
xlabel('Mesafe (metre)','FontSize',14,'FontWeight','bold');
ylabel('Zaman (saniye)','FontSize',14,'FontWeight','bold');
title('Range Profile - Y:Zaman, X:Mesafe','FontSize',16);
grid on;

% Range-Doppler Nedir ? 
% Range Profile: Sadece mesafe gösteriyordu Range-Doppler: Mesafe + Hız birlikte
% Obje yaklaşıyor → Frekans yükselir
% Obje uzaklaşıyor → Frekans düşer

% Nasıl Buluyoruz?
% 512 chirp var. Her chirp'te objenin mesafesi biraz farklı:
% Chirp 1: 10.0 m
% Chirp 2: 10.1 m
% Chirp 3: 10.2 m
% Bu değişim = Hız

% Chirpler arası FFT yaparsak Doppler (hız) buluruz

% Obje hareket ediyorsa, her chirp'te faz değişimi oluyor.

% Obje SABIT durursa:
% Chirp 1: Mesafe = 10.0 m, Faz = 0°
% Chirp 2: Mesafe = 10.0 m, Faz = 0°
% Chirp 3: Mesafe = 10.0 m, Faz = 0°

% Faz değişmiyor Frekans = 0 Hz

% Obje HAREKET ediyorsa:
% Chirp 1: Mesafe = 10.0 m, Faz = 0°
% Chirp 2: Mesafe = 10.1 m, Faz = 15°
% Chirp 3: Mesafe = 10.2 m, Faz = 30°
% Chirp 4: Mesafe = 10.3 m, Faz = 45°

% Faz düzenli artıyor Bu bir frekans!
% Faz Değişimi = Frekans

% Chirpler arası faz düzenli değişiyorsa, bu sinüzoidal bir sinyal oluşturur.
% Doppler frekansı = Hız bilgisi
% Yüksek frekans = Hızlı hareket
% Düşük frekans = Yavaş hareket
% Sıfır frekans = Sabit

% Range FFT Her chirp'in mesafe bilgisi 
% Chirpler arası faz değişimi Doppler etkisi
% İkinci FFT Bu faz değişimini frekansa çevirir
% Frekans, Hız bilgisi

% 8 frame × 64 chirp/frame = 512 toplam chirp 

% Range-Doppler için: Sadece 1 frame kullanacağız (64 chirp)
% 64 chirp'e FFT Doppler (hız) buluruz


% Doppler FFT (chirpler arası)


totalChirps = Frame_Number * NumChirp_per_Frame;  % 512
totalSamples_to_use = totalChirps * numADCSamples * numTX;  % 393216

rxData_all = adcData(1, 1:totalSamples_to_use);

% 3 TX'i ayır
rxData_all = reshape(rxData_all, numADCSamples, []);
TX1 = rxData_all(:, 1:numTX:end);
TX2 = rxData_all(:, 2:numTX:end);
TX3 = rxData_all(:, 3:numTX:end);
%rxData_all = (TX1 + TX2 + TX3) / 3;  % 256 x 512

rxData_all = TX1;

rxData_original = rxData_all;

rxData_filtered = zeros(size(rxData_all));
for frameIdx = 1:Frame_Number
    startCol = (frameIdx - 1) * NumChirp_per_Frame + 1;
    endCol = frameIdx * NumChirp_per_Frame;
    frameData = rxData_all(:, startCol:endCol);
    
    % DC çıkar
    frameDC = mean(frameData, 2);  % mean yerine median (robust)
    rxData_filtered(:, startCol:endCol) = frameData - frameDC;
end



% ADAPTIF MTI
% Her range bin için:
%   1. 512 chirp'in ortalamasını al
%   2. Bu ortalamayı her chirp'ten çıkar
%   3. Sonuç: Sabit objeler = 0, Hareketli objeler kalır


rxData_frame1 = rxData_filtered(:, 1:NumChirp_per_Frame);  % İlk 64 SÜTUN


rangeFFT = fft(rxData_frame1, numADCSamples, 1);

% Negatif frekans = Obje uzaklaşıyor
% Sıfır = Obje sabit
% Pozitif frekans = Obje yaklaşıyor

% fftshift ile:
% Grafik ortası = 0 Hz (sabit objeler)
% Sol taraf = Uzaklaşan
% Sağ taraf = Yaklaşan

rangeDopplerFFT = fftshift(fft(rangeFFT, NumChirp_per_Frame, 2), 2);

% Linear magnitude (CFAR için)
rdMap_linear = abs(rangeDopplerFFT);


% CFAR Parametreleri
guardCells_range = 3;
guardCells_doppler = 3;
trainingCells_range = 6;
trainingCells_doppler = 6;
Pfa = 5e-4;


% Alpha hesaplama
totalCells = (2*trainingCells_range + 2*guardCells_range + 1) * ...
             (2*trainingCells_doppler + 2*guardCells_doppler + 1);

guardCellCount = (2*guardCells_range + 1) * (2*guardCells_doppler + 1);

N = totalCells - guardCellCount;
alpha = N * (Pfa^(-1/N) - 1);

% Detection map
% Range-Doppler haritasının boyutunu al
% numRangeBins = 256 (mesafe kutusu sayısı)
% numDopplerBins = 64 (hız kutusu sayısı)

[numRangeBins, numDopplerBins] = size(rdMap_linear);

detectionMap = zeros(numRangeBins, numDopplerBins);

% Her range bin'i tara

% Başlangıç: 4 + 2 + 1 = 7. satır


% İlk 6 satırda pencere dışarı taşar
% 7. satırdan itibaren pencere sığar


% Bitiş: 256 - 4 - 2 = 250. satır


% Son 6 satırda pencere dışarı taşar
% 250'ye kadar pencere sığar

% rangeIdx = 7, 8, 9, ..., 250
% Toplam 244 satır taranır



% Başlangıç: 4 + 2 + 1 = 7. sütun
% Bitiş: 64 - 4 - 2 = 58. sütun

% dopplerIdx = 7, 8, 9, ..., 58
% Toplam 52 sütun taranır


% 244 satır × 52 sütun = 12,688 hücre test edilir

% 2D CFAR Sliding Window
% for rangeIdx = (trainingCells_range + guardCells_range + 1) : ...
%                (numRangeBins - trainingCells_range - guardCells_range)
% 
%     for dopplerIdx = (trainingCells_doppler + guardCells_doppler + 1) : ...
%                      (numDopplerBins - trainingCells_doppler - guardCells_doppler)
% 
%         % CUT Test edilecek hücreyi al
%         CUT = rdMap_linear(rangeIdx, dopplerIdx);
% 
%         % Training region
% 
%          % Pencere sınırlarını hesapla
%          % rangeIdx = 50
% 
%          % rangeMin = 50 - 4 - 2 = 44
%          % rangeMax = 50 + 4 + 2 = 56
% 
%          % Pencere: 44:56 = 13 satır
%          %  13×13 pencereyi çıkar
% 
%         rangeMin = rangeIdx - trainingCells_range - guardCells_range;
%         rangeMax = rangeIdx + trainingCells_range + guardCells_range;
%         dopplerMin = dopplerIdx - trainingCells_doppler - guardCells_doppler;
%         dopplerMax = dopplerIdx + trainingCells_doppler + guardCells_doppler;
% 
%         % trainingRegion = 13 × 13 matris (169 hücre)
% 
%         trainingRegion = rdMap_linear(rangeMin:rangeMax, dopplerMin:dopplerMax);
% 
%         % Guard + CUT bölgesinin pencere içindeki koordinatlarını hesapla
% 
%         % guardRangeMin = 4 + 1 = 5
%         % guardRangeMax = 4 + 2×2 + 1 = 9
% 
%         % Guard bölgesi: 5:9 (5 satır, ortada)
% 
%         guardRangeMin = trainingCells_range + 1;
%         guardRangeMax = trainingCells_range + 2*guardCells_range + 1;
%         guardDopplerMin = trainingCells_doppler + 1;
%         guardDopplerMax = trainingCells_doppler + 2*guardCells_doppler + 1;
% 
%        % Guard + CUT bölgesini sıfırla
% 
%        % Noise hesabına guard ve CUT dahil olmasın
%        % Sadece training cells kullanılsın
% 
%        % trainingRegion = 13×13, hepsi dolu
%        % trainingRegion = 13×13, ortası 5×5 sıfır
% 
%         trainingRegion(guardRangeMin:guardRangeMax, guardDopplerMin:guardDopplerMax) = 0;
% 
%         % Noise power
%         % Training cells'in ortalamasını al
%         % Bu, noise gücünü temsil eder
%         noisePower = mean(trainingRegion(trainingRegion > 0));
% 
%         % Threshold
%         threshold = alpha * noisePower;
% 
%         % CUT'u threshold ile karşılaştır
%         % Eğer büyükse HEDEF TESPİT EDİLDİ
% 
%         % Detection
%         if CUT > threshold
%             detectionMap(rangeIdx, dopplerIdx) = 1;
%         end
%     end
% end

% OS-CFAR (Ordered Statistic) - Daha robust
k_rank = round(0.75 * N);  % %75'lik percentile

for rangeIdx = (trainingCells_range + guardCells_range + 1) : ...
               (numRangeBins - trainingCells_range - guardCells_range)
    
    for dopplerIdx = (trainingCells_doppler + guardCells_doppler + 1) : ...
                     (numDopplerBins - trainingCells_doppler - guardCells_doppler)
        
        CUT = rdMap_linear(rangeIdx, dopplerIdx);
        
        rangeMin = rangeIdx - trainingCells_range - guardCells_range;
        rangeMax = rangeIdx + trainingCells_range + guardCells_range;
        dopplerMin = dopplerIdx - trainingCells_doppler - guardCells_doppler;
        dopplerMax = dopplerIdx + trainingCells_doppler + guardCells_doppler;
        
        trainingRegion = rdMap_linear(rangeMin:rangeMax, dopplerMin:dopplerMax);
        
        guardRangeMin = trainingCells_range + 1;
        guardRangeMax = trainingCells_range + 2*guardCells_range + 1;
        guardDopplerMin = trainingCells_doppler + 1;
        guardDopplerMax = trainingCells_doppler + 2*guardCells_doppler + 1;
        
        trainingRegion(guardRangeMin:guardRangeMax, guardDopplerMin:guardDopplerMax) = 0;
        
        % OS-CFAR: k'inci büyük değeri al (outlier'lara karşı robust)
        trainingValues = sort(trainingRegion(trainingRegion > 0), 'descend');
        if length(trainingValues) >= k_rank
            noisePower = trainingValues(k_rank);
        else
            noisePower = mean(trainingValues);
        end
        
        threshold = alpha * noisePower;
        
        if CUT > threshold
            detectionMap(rangeIdx, dopplerIdx) = 1;
        end
    end
end
disp(['Tespit sayısı (clustering öncesi): ', num2str(sum(detectionMap(:)))]);

% CLUSTERING: Yakın tespitleri birleştir (false alarm azalt)
detectionMap_clustered = zeros(size(detectionMap));
[detRows, detCols] = find(detectionMap == 1);

if ~isempty(detRows)
    clustered = zeros(length(detRows), 1);
    clusterRadius = 3;  % 2 hücre yarıçap
    
    for i = 1:length(detRows)
        if clustered(i) == 0
            % Yeni cluster başlat
            distances = sqrt((detRows - detRows(i)).^2 + (detCols - detCols(i)).^2);
            clusterMembers = find(distances <= clusterRadius);
            
            % Cluster'ın merkezini bul (en güçlü sinyal)
            maxPower = -inf;
            maxIdx = i;
            for j = clusterMembers'
                if rdMap_linear(detRows(j), detCols(j)) > maxPower
                    maxPower = rdMap_linear(detRows(j), detCols(j));
                    maxIdx = j;
                end
            end
            
            % Sadece merkezi işaretle
            detectionMap_clustered(detRows(maxIdx), detCols(maxIdx)) = 1;
            clustered(clusterMembers) = 1;
        end
    end
end

detectionMap = detectionMap_clustered;

% Hedef koordinatları
% detectionMap'te 1 olan hücreleri bul
[detectedRangeIdx, detectedDopplerIdx] = find(detectionMap == 1);
detectedRanges = rangeAxis(detectedRangeIdx);



% DOPPLER PARAMETRELERİ VE VELOCITY EKSENİ
velocityResolution = lambda / (2 * NumChirp_per_Frame * chirpRepetitionTime);
maxVelocity = lambda / (4 * chirpRepetitionTime);
velocityAxis = linspace(-maxVelocity, maxVelocity, NumChirp_per_Frame);
detectedVelocities = velocityAxis(detectedDopplerIdx);

rdMap_dB = 20*log10(rdMap_linear + eps);

figure;
imagesc(velocityAxis, rangeAxis, rdMap_dB);
colorbar;
colormap('jet');
title('Range-Doppler Heatmap');
xlabel('Hız (m/s)','FontSize',14,'FontWeight','bold');
ylabel('Mesafe (m)','FontSize',14,'FontWeight','bold');
axis xy;


figure;
imagesc(velocityAxis, rangeAxis, rdMap_dB);
colorbar;
colormap('jet');
title('Range-Doppler Heatmap (MTI + CFAR - Hedefler İşaretli)','FontSize',16,'FontWeight','bold');
xlabel('Hız (m/s)','FontSize',14,'FontWeight','bold');
ylabel('Mesafe (m)','FontSize',14,'FontWeight','bold');
axis xy;
hold on;
plot(detectedVelocities, detectedRanges, 'wo', 'MarkerSize', 10, 'LineWidth', 2);
plot(detectedVelocities, detectedRanges, 'wx', 'MarkerSize', 12, 'LineWidth', 2);
hold off;

% TX1_data zaten var (256 x 512)
rawSignal_1D = TX1_data(:);  % 131072 x 1


windowSize_STFT = 256;    % 256 örnek (1 chirp)
overlap_STFT = 128;       % 50 overlap
hopSize_STFT = windowSize_STFT - overlap_STFT; % 128

% Kaç pencere
numWindows_STFT = floor((length(rawSignal_1D) - windowSize_STFT) / hopSize_STFT) + 1;

stftResult_1D = zeros(windowSize_STFT, numWindows_STFT);
% 256 x 1023

for winIdx = 1:numWindows_STFT
    startIdx = (winIdx - 1) * hopSize_STFT + 1;
    endIdx = startIdx + windowSize_STFT - 1;

    % 256 örnekli dilim
    windowData_1D = rawSignal_1D(startIdx:endIdx);
    stftResult_1D(:, winIdx) = fft(windowData_1D, windowSize_STFT);
end

stftMagnitude_1D = abs(stftResult_1D);
stftMagnitude_dB_1D = 20 * log10(stftMagnitude_1D + eps);

fs = 1 / (Tc / numADCSamples);  % Örnekleme frekansı
timeAxis_STFT = (0:numWindows_STFT-1) * hopSize_STFT * (Tc / numADCSamples);
freqAxis_STFT = (0:windowSize_STFT-1) * fs / windowSize_STFT;

% Sadece pozitif frekanslar (ilk yarı)
halfBin = floor(windowSize_STFT / 2);
stftMagnitude_dB_1D_half = stftMagnitude_dB_1D(1:halfBin, :);
freqAxis_STFT_half = freqAxis_STFT(1:halfBin);

% Frekansı mesafeye çevir
S = Bandwidth / Tc;  % Chirp eğimi
rangeAxis_STFT = (freqAxis_STFT_half * c) / (2 * S);

% STFT görselleştir
figure;
imagesc(timeAxis_STFT, rangeAxis_STFT, stftMagnitude_dB_1D_half);
colorbar;
colormap('jet');
title('STFT - Ham Veri', 'FontSize', 16);
xlabel('Zaman (saniye)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('Mesafe (metre)', 'FontSize', 14, 'FontWeight', 'bold');
axis xy;


