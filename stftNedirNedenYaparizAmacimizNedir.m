%% PROBLEM: Range-Doppler'ın Eksikliği
% Range-Doppler haritası bize şunu veriyor:

% Mesafe ✓
% Hız ✓
% Zaman bilgisi ✗

% Örnek Senaryo:
% Diyelim ki bir araba önce durdu, sonra hızlandı, sonra tekrar durdu.
% Range-Doppler'da ne görürüz?

% 0 m/s'de bir sinyal (durduğu anlar)
% 10 m/s'de bir sinyal (hızlı gittiği anlar)

% AMA HANGİSİ ÖNCE OLDU BİLEMEYİZ!
% STFT İLE ÇÖZÜM
% STFT (Short-Time Fourier Transform) = Zamana bağlı spektrum analizi

% Range-Doppler: Tüm zamanın ortalaması → Statik bir fotoğraf
% STFT: Her zaman diliminde ayrı analiz → Video gibi

% Senaryo: Bir arabanın 5 saniyelik hareketi

% Saniye 0-1: Araba duruyor (0 m/s)
% Saniye 1-2: Araba hızlanıyor (0 5 m/s)  
% Saniye 2-3: Sabit hızda (5 m/s)
% Saniye 3-4: Hızlanmaya devam (5 10 m/s)
% Saniye 4-5: Frenleme (10 0 m/s)

% Range-Doppler gösterimi

% Sadece: "Bu arabadan 0, 5, 10 m/s sinyalleri geldi"
% Ne zaman? Bilmiyoruz!

% TEKNİK AÇIKLAMA

% STFT'nin Çalışma Prensibi

% 1. Pencere Kaydırma:
   % 512 chirp'imiz var (8 frame × 64 chirp)
   % Bir pencere boyutu seçiyoruz (örn: 32 chirp)
   % Bu pencereyi kaydırarak ilerliyoruz

% 2. Her Pencerede FFT:

  % Pencere 1: Chirp 1-32    FFT  Doppler spektrum 1
  % Pencere 2: Chirp 17-48   FFT  Doppler spektrum 2  
  % Pencere 3: Chirp 33-64   FFT  Doppler spektrum 3

% Sonuç: 3D Veri

% X ekseni: Hız (Doppler)
% Y ekseni: Mesafe (Range)
% Z ekseni: Zaman

% STFT'NİN FAYDALARI

% Micro-Doppler İmzaları:

% İnsan yürürken: Kollar, bacaklar farklı hızlarda
% Drone: Pervaneler dönüyor
% Her birinin kendine özgü zamansal imzası var


% Hareketli Hedef Takibi:

% Objenin hızının nasıl değiştiğini görürüz
% Hızlanma/yavaşlama anlarını tespit ederiz


% Sınıflandırma:

% İnsan mı? Araba mı? Bisiklet mi?
% Her birinin farklı STFT deseni vardır

% 1. WINDOWSIZE NEDİR?
% WindowSize = STFT'de her seferinde analiz edeceğimiz chirp sayısı
% WindowSize=32: [========] ← Bir seferde 32 chirp'e bakıyoruz

% WindowSize'ın etkisi:
% windowSize = 8;   % → Hızlı güncelleme, kaba frekans
% windowSize = 32;  % → Dengeli çözüm
% windowSize = 128; % → Yavaş güncelleme, hassas frekans

% NEDEN 32 SEÇTİK ?

% Frame Boyutuna Uygun:

% 1 Frame = 64 chirp
% 32 chirp = Yarım frame

% Mantık:
% Bir frame'i 2 parçaya bölebiliriz
% Her yarım frame'de analiz yapabiliriz

% 2'nin Kuvveti (FFT Optimizasyonu):

% 32 = 2^5

% FFT hızları:
% 30 chirp → YAVAŞ (2'nin kuvveti değil)
% 32 chirp → HIZLI (2^5)
% 33 chirp → YAVAŞ

% 2. OVERLAP NEDİR?
% Overlap YOK (0 chirp):
% Pencere 1: [1-32]
% Pencere 2: [33-64] 
% Pencere 3: [65-96]

% Overlap VAR (16 chirp):
% Pencere 1: [1-32]
% Pencere 2: [17-48]  ← 16 chirp örtüşme
% Pencere 3: [33-64]

% OVERLAP'IN AMACI:

%  Veri Kaybını Önleme:

% OVERLAP YOK:
% t=3.2ms'de bir olay → Pencere 1'in sonu
% t=3.3ms'de devamı  → Pencere 2'nin başı
% SONUÇ: Olay tam ortadan bölündü! 

% OVERLAP VAR:
% Aynı olay → Hem Pencere 1'de hem Pencere 2'de
% SONUÇ: Olayın tamamı yakalandı

%Matematiksel Sebep:

% yüzde 50 overlap ile:
% Her chirp tam 2 pencerede görünür
% Ne eksik ne fazla


% Formül:
% Optimal Overlap = WindowSize / 2 = 32 / 2 = 16

% STEPSIZE NEDİR?
% stepSize = windowSize - overlap = 32 - 16 = 16

% StepSize = Pencereyi kaç chirp kaydıracağız

% stepSize = 16 demek:
% Pencere 1: Chirp [1-32]
           % 16 chirp kaydir 
% Pencere 2: Chirp [17-48]
          %  16 chirp kaydir →
% Pencere 3: Chirp [33-64]

% floor() = Aşağı yuvarlama fonksiyonu


% Neden floor kullanıyoruz?

% Diyelim hesaplama sonucu 29.7 pencere çıktı
% 29.7 pencere OLMAZ!  Ya 29 ya 30
% floor(29.7) = 29 TAM pencere sayısı

% totalChirps_STFT - windowSize

% NEDEN ÇIKARIYORUZ?

% 512 chirp var, pencere 32 chirp

% SON PENCERE nerede başlayabilir?
% Chirp 481'de başlarsa  481-512 arası = 32 chirp eksik
% Chirp 482'de başlarsa  482-512 arası = 31 chirp

% Yani: 512 - 32 = 480
% Son pencere EN FAZLA 480. chirp'te başlayabilir

% stepSize = 16  Her seferinde 16 chirp atlıyoruz
% 480 / 16 = 30 adım

% Başlangıç: 0
% Adım 1: 0 + 16 = 16
% Adım 2: 16 + 16 = 32
% Adım 3: 32 + 16 = 48

% Adım 30: 464 + 16 = 480

% NEDEN +1 EKLİYORUZ?

% 0. adımda  1. pencere
% 1. adımda  2. pencere
% 2. adımda  3. pencere

% 30. adımda  31. pencere

% 30 adım = 31 pencere!

% Asansör Analojisi:

% 0. kat 5. kata çıkmak için kaç kat çıkarsın?
% 5 - 0 = 5? YANLIŞ!
% 0,1,2,3,4,5  6 kat var!

% numWindows = floor((512 - 32) / 16) + 1
          % = floor(480 / 16) + 1
          % = floor(30) + 1
          % = 30 + 1
          % = 31 pencere

% 31 Pencerenin Konumları:

% Pencere 1:  [1-32]
% Pencere 2:  [17-48]
% Pencere 3:  [33-64]
% Pencere 4:  [49-80]

% Pencere 30: [465-496]
% Pencere 31: [481-512] Son pencere

% ÖZET TABLO

% totalChirps_STFT  512  Toplam veri miktarı 
% windowSize  32  Bir pencerenin boyutu 
% stepSize  16  Pencere kaydırma adımı 
% 480  512-32  Son pencere başlangıcı 
% 30  480/16   Toplam adım sayısı 
% 31  30+1  TOPLAM PENCERE SAYISI 

% stftMagnitude_dB = 256 x 64 x 15
  %  15 zaman penceresi  
  % 64 hız kutusu (velocity bin)
  % 256 mesafe kutusu (range bin)
  % 3 boyutlu bir küp! 

 %  matris(satır, sütun, katman)

 % stftMagnitude_dB(rangeBin_min:rangeBin_max, :, :)
 % 19:27 (9 range bin)
 % Tüm velocity bin'ler (64)
 % Tüm zaman pencereleri (15)

 % mean(stftMagnitude_dB(rangeBin_min:rangeBin_max, :, :), 1)
 %   1. boyut boyunca ortala

 % ÖNCE (9 x 64 x 15):
 % SONRA (1 x 64 x 15):

 %  Obje 0.7-1.0 metre arasında bir yerde (kesin bilmiyoruz)
 % Bu 1 x 64 x 15 matris aslında:
 % 64 x 15 olabilir (1 gereksiz)
 % velocityTimeMap = squeeze(ortalamalı);  % 64 x 15


 % imeAxis_stft = ((0:numWindows-1) * hopSize * chirpRepetitionTime) + timePerWindow/2;
 % Her pencerenin "zaman damgası" ne olmalı?
 %  Her pencere farklı zamanda

 % PENCERE BAŞLANGIÇTAN ORTAYA KAYDIR

 % Başlangıç           Bitiş
 % (0 ms)              (6.4 ms)

 % Neden orta nokta?
 % Pencere 64 chirp kapsıyor
 % Objenin konumu pencerenin ortalaması
 % Başlangıç noktası temsili değil!

 % Örnekleme Oranı = Pencere Boyutu / Atlama Miktarı
                %  = windowSize / hopSize

% rawSignal_1D uzunluğu = 131,072 örnek
% windowSize_STFT = 256
% hopSize_STFT = 128

% numWindows_STFT = floor((131072 - 256) / 128) + 1
               % = floor(130816 / 128) + 1
               % = floor(1022) + 1
               % = 1022 + 1
               % = 1023 pencere

% HAM VERİ ÜZERİNDE STFT
% 1D ham sinyal boyutu: 131072
% STFT Pencere boyutu: 256 örnek
% STFT Overlap: 128 örnek
% Toplam STFT pencere sayısı: 1023 


% PENCERE İNDEKSLERİ MANTIGI

% rawSignal_1D = 131,072 örnek (1D dizi)

% Pencere 1:

% Kaç örneklik? 256
% Nereden başlayacak? İndeks 1'den
% Nerede bitecek? İndeks 256'da

% startIdx = 1
% endIdx = 256

% Alınan: rawSignal_1D(1:256)   256 örnek 

% Pencere 1: 1-256
% hopSize kadar ilerle: +128
% Yeni başlangıç: 1 + 128 = 129

% startIdx = 129
% endIdx = 129 + 256 - 1 = 384

% Alınan: rawSignal_1D(129:384)   256 örnek

% Pencere 3:

% Pencere 2 başladı: 129
% hopSize kadar ilerle: +128
% Yeni başlangıç: 129 + 128 = 257 

% startIdx = 257
% endIdx = 257 + 256 - 1 = 512

% Alınan: rawSignal_1D(257:512)  256 örnek 

% startIdx = (winIdx - 1) * hopSize_STFT + 1;

         %  Pencere no   Her adımda       İlk indeks
         %  (0'dan başla) ne kadar ilerle? 1'den başlar


% Pencere 1 (winIdx = 1):
% startIdx = (1 - 1) * 128 + 1
         % = 0 * 128 + 1
         % = 0 + 1
         %  = 1 

% endIdx = 1 + 256 - 1
      %  = 256

% Alınan: 1:256 (256 örnek)



