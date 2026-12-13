# GDD: Dokunmatik Kontrol Şeması

*Oluşturulma: 2026-12-13 · Durum: Taslak · Kaynak: tasarım oturumu (kullanıcı kararları)*

**Kullanıcı kararları (kesin):** yüzen joystick, büyük saldırı + zıpla + yakala, üstte 4 portreyle geçiş, süper saldırı için ortak çubuk.
**Önerilen (onay bekleyen) değerler:** boyutlar, konumlar, süreler. Aşağıda "öneri" diye işaretli.

---

## 1. Genel Bakış

Oyun yatay (landscape) ekranda, tek oyunculu ve dokunmatik oynanır. **Sol başparmak hareket eder** (yüzen joystick), **sağ başparmak dövüşür** (saldırı, zıpla, yakala/al, özel hareket, süper). Ekranın üstündeki **4 kahraman portresi** hem durum göstergesi hem kahraman geçiş tuşudur. Şema, klasik beat 'em up'ın üç tuşunu (saldırı, zıpla, yakala) korur ve Android'e uyarlar.

## 2. Oyuncu Fantezisi

Oyuncu iki başparmakla akıcı dövüşür: sola bakmadan yürür, sağda bilinçli tuşlara basar. Bir bakışta tüm ekibin durumunu üstten görür ve tek dokunuşla uygun kahramana geçer. Hiçbir an "tuşu kaçırdım" hissi olmaz.

## 3. Detaylı Kurallar

### 3.1 Ekran yerleşimi (yatay)

```
 ┌──────────────────────────────────────────────────────────────┐
 │ [Bao][Raya][Suna][Miko]   ort. süper çubuğu ▓▓▓░░   [II]    │  üst şerit
 │                                                              │
 │                     (oyun alanı)                             │
 │                                                              │
 │ (yüzen joystick                         [Özel] [Süper]       │
 │  alanı: sol yarı)                    [Yakala] [Zıpla]        │
 │                                           [  SALDIR  ]       │
 └──────────────────────────────────────────────────────────────┘
```

| Bölge | İçerik |
|---|---|
| Sol yarı (alt 2/3) | Yüzen joystick alanı (görünmez, dokununca belirir) |
| Sağ alt | Saldırı kümesi (aşağıdaki tablo) |
| Üst orta/sol | 4 kahraman portresi (can çubuğu, aktif kahraman vurgulu) |
| Üst orta-sağ | Ortak süper çubuğu |
| Üst sağ köşe | Duraklat (pause) |

### 3.2 Hareket: yüzen joystick

- Sol yarıdaki (alt 2/3) ilk dokunuş joystick'in merkezini belirler. Parmak sürüklenince kahraman o yöne yürür/koşar.
- 2.5D hareket: yatay = ileri/geri, dikey = derinlik (şerit içinde yukarı/aşağı).
- Parmak bırakılınca joystick kaybolur.
- **Dash:** Joystick'i aynı yatay yöne (sol ya da sağ) kısa sürede **iki kez itmek** dash yapar. Her itiş, joystick'in azami yarıçapının en az %80'ine ulaşmalı ve iki itiş arasında joystick nötr bölgeye (ölü bölgeye) dönmelidir. Dash yalnızca yatay (sol/sağ), derinlikte (yukarı/aşağı) yoktur. Dash mesafesi, bekleme süresi, dokunulmazlık ve bedeli **[TBD]** (`heroes.md` ile ortak).

### 3.3 Eylem tuşları (sağ başparmak)

| Tuş | Eylem | Not |
|---|---|---|
| **Saldır** (büyük) | Temel kombo; havadayken hava saldırısı | Üst üste dokunma = kombo zinciri. Basılı tutma **[TBD]**. |
| **Zıpla** | Zıplama | Saldırıyla birleşince hava saldırısı |
| **Yakala / Al** | Yakın düşmanı yakala, fırlat; yerdeki eşyayı al | Öğreticide fırlatma ve eşya almanın tuşu budur. Yakınındaki hedefe göre bağlama duyarlı. |
| **Özel** (küçük) | Kahramanın özel hareketi (Göbek Darbesi, Kaplan Atılışı, Rüzgar Perdesi, Kanca Çekişi) | Kahraman başına kısa bekleme süresi, tuşta geri sayım gösterilir |
| **Süper** (küçük) | Kahramanın süper saldırısı | Ortak çubuk doluyken parlar, aksi halde soluk/pasif |

### 3.4 Kahraman geçişi

- Ekran üstündeki dört portreden birine **dokunmak** o kahramana geçer. Bırakılan kahraman bot olur.
- Aktif kahraman portresi vurgulanır. Düşmüş kahraman gri ve dokunulamaz, henüz katılmamış kahraman kilitli görünür.
- Portre, kahramanın can çubuğunu ve özel hareket bekleme göstergesini içerir.

### 3.5 Süper çubuk (ortak)

- **Tek ortak çubuk:** tüm ekip aynı süper çubuğunu doldurur ve kullanır. Aktif kahramanın süper saldırısı çubuğu harcar.
- **Botlar süper saldırı kullanamaz.** Süper yalnızca oyuncunun yönettiği kahramanın eylemidir. **Onaylandı.**
- Çubuk dolum kaynağı (oyuncu ve botların vurduğu hasar mı, yalnızca oyuncunun mu) **[TBD]**.
- Geçiş çubuğu etkilemez: çubuk ekibin olduğu için geçişte kaybolmaz. Bu yüzden oyuncu süper saldırı için en uygun kahramana geçebilir.

### 3.6 Genel kurallar

- **Oyun alanı koruması (prototip bulgusu):** Prototipte tuş kümesi sağ ~%25'i kapatıyordu, sağ duvar çarpması ve Gergedan tuşların arkasında kalıyordu. Kural: tuş kümesi ekran genişliğinin en çok **%22**'sini kaplar (ölçek 1.0'da). Oyun alanı (kilitli arenada duvarlar, sütunlar, çan dahil) görünür alanın **sol %78'ine** sığdırılır. Sağ şerit boş/dekor kalır. Kamera kuralları sistem 4'te (2.5D alan ve kamera) tanımlanacak: kahraman ekranın %30-60 yatay bandında tutulur, etkileşim noktaları (duvar, sütun, halat) ve boss sağ %22 şeride girmez. Kullanıcı tuş ölçeğini büyütürse (1.4'e kadar) şerit payı buna göre artar ve kamera bunu hesaba katar.
- Güvenli alan: ekran kenarlarına ve çentik/jest bölgesine en az **24 dp** boşluk bırakılır (Android sistem jestleriyle çakışmasın).
- Her tuşun dokunma alanı görünür boyutundan büyük olabilir ama **en az 48 dp** (Android erişilebilirlik tavsiyesi).
- Yerleşim ayarlanabilir: sol/sağ el için aynalama, tuş boyutu ve saydamlığı. Ayar menüsünde, varsayılan öneriye göre.
- Çok parmaklı: joystick ve bir eylem tuşu aynı anda çalışmalıdır. Aynı anda en az **3 eş zamanlı dokunuş** (hareket + saldırı + zıpla) desteklenir.
- Ekran dışı veya kaza ile basma: duraklat tuşu köşede, onay gerektirmeden yalnızca duraklatır (çıkış değil).

## 4. Formüller

Tüm boyutlar dp cinsindendir (cihazdan bağımsız).

```
joystick_yönü      = normalize(dokunma_noktası - merkez)
joystick_etkin     = |dokunma_noktası - merkez| >= ölü_bölge
hareket_hızı       = kahraman_hızı * clamp((|d| - ölü_bölge) / (azami_yarıçap - ölü_bölge), 0, 1)
tuş_dokunma_alanı  = max(tuş_görünür_çapı * 1.15, 48)   // dp
tuş_boyutu         = taban_boyut * kullanıcı_ölçeği       // 0.8 .. 1.4
itiş_sayılır       = |d| >= 0.8 * azami_yarıçap             // dash için bir itiş
dash_tetik         = iki_itiş AND aynı_yatay_yön AND nötre_dönüş_arada AND (t2 - t1) <= dash_pencere
```

| Değişken | Aralık (öneri) | Etki |
|---|---|---|
| ölü_bölge | 8-20 dp (varsayılan 12) | Titreme/istemsiz hareket |
| azami_yarıçap | 48-80 dp (varsayılan 64) | Tam hıza ulaşma mesafesi |
| Saldır tuşu çapı | 64-96 dp (varsayılan 72) | Baş parmakla isabet |
| Zıpla / Yakala çapı | 48-64 dp (varsayılan 52) | |
| Özel / Süper çapı | 48-56 dp (varsayılan 48; dokunma alanı 55 dp) | Kazara basmayı azaltır |
| kullanıcı_ölçeği | 0.8-1.4 (varsayılan 1.0) | Erişilebilirlik |

**Dash örneği:** dash_pencere = 250 ms. Sağa itiş t1 = 0 ms, nötre dönüş 100 ms, ikinci sağa itiş t2 = 220 ms: (220 - 0) = 220 ms <= 250, dash tetiklenir. Aynı itişler t2 = 400 ms'de yapılırsa 400 > 250, dash olmaz (normal yürüyüş). Sağ, sonra sol itiş: yön farklı, dash olmaz.

**Örnek hesap:** ölü_bölge = 12, azami_yarıçap = 64, kullanıcı parmağı merkezden 38 dp uzakta, kahraman hızı = 4 (Raya).
Oran = (38 - 12) / (64 - 12) = 0,5, hareket hızı = 4 × 0,5 = 2. Merkezden 8 dp uzakta oran 0 (ölü bölge), 70 dp uzakta oran 1 (tam hız).

## 5. Uç Durumlar

- Joystick'i tutan parmak alanın dışına (sağ yarıya) kayarsa: joystick, parmak ekrandan kalkana kadar etkin kalır, ancak sağ yarıdaki tuşlara basma sayılmaz. Parmak bırakılınca sıfırlanır.
- Parmak ikinci kez sol yarıya dokunursa (iki parmak sol yarıda): ilk dokunuş joystick'i yönetir, ikincisi yok sayılır.
- Aynı anda Saldır ve Yakala basılırsa: bağlama göre yakalama önceliklidir (yakın düşman varsa yakalar).
- Süper çubuk dolu değilken Süper'e basılırsa: tuş pasif, kısa "dolmadı" geri bildirimi (titreşim/ses) verir ve süper başlamaz.
- Özel hareket bekleme süresindeyken basılırsa: eylem başlamaz, geri sayım yanıp söner.
- Geçiş portresine dokunulurken kahraman bir eylemin ortasındaysa (ör. havada atılış): eylem **bota** devredilir (bot eylemi tamamlar), geçiş hemen olur. **Onaylandı.**
- Geçiş girdisine çok hızlı arka arkaya dokunulursa: geçiş bekleme süresi (bkz. `heroes.md`) bunu sınırlar; bekleme sürerken portreler soluk.
- Hızlı, kazara üst şeride (portrelere) basma: portre tuşları yalnızca dokunma bırakıldığında (tap-up) tetiklenir, kaydırmada tetiklenmez.
- Telefon çok küçükse (kısa kenar < 360 dp): tuş boyutları otomatik küçülür ama 48 dp alt sınırının altına inmez.
- Uygulama arka plana alınırsa veya arama gelirse: oyun duraklar, parmak durumları sıfırlanır.

## 6. Bağımlılıklar

- `heroes.md`: eylemler, özel hareket, süper saldırı, geçiş, bot yoldaşlar (geçiş ve ortak süper çubuk kuralı bu belgeyle uyumlu olmalı).
- `enemies.md`: saldırı uyarıları dokunmatik tepki süresine uygun olmalı (parmakla tepki, kontrolcüden yavaştır).
- `level-01-fener-gecesi.md`: öğretici bölge bu tuşları sırayla öğretir (hareket, saldır, yakala/fırlat, eşya al, zıpla, özel, süper, geçiş).
- UI sistemi: portre şeridi, süper çubuk, tuş geri sayımları.
- Erişilebilirlik: tuş yerleşimi/boyutu ayarı, titreşim geri bildirimi.

## 7. Ayar Değerleri

| Parametre | Güvenli aralık | Varsayılan | Etkilediği şey |
|---|---|---|---|
| Joystick ölü bölge | 8-20 dp | 12 | İstemsiz hareket / duyarlılık |
| Joystick azami yarıçap | 48-80 dp | 64 | Hız kontrol hassasiyeti |
| Saldır tuşu çapı | 64-96 dp | 72 | Kombo isabeti |
| Zıpla/Yakala çapı | 48-64 dp | 52 | |
| Özel/Süper çapı | 48-56 dp | 48 | Kazara basma |
| Tuş kümesi payı (ekran genişliğinin sağ şeridi) | 15-25% | en çok 22% | Oyun alanının tuşlarca kapanması |
| Kullanıcı tuş ölçeği | 0.8-1.4 | 1.0 | Erişilebilirlik |
| Tuş saydamlığı | 40-100% | 80% | Ekran görünürlüğü |
| Güvenli kenar boşluğu | 16-40 dp | 24 | Sistem jestleriyle çakışma |
| Dash çift itiş penceresi | 150-350 ms | 250 | Kazara dash / dash'i yapabilme kolaylığı |
| Dash itiş eşiği (yarıçapın %'si) | 60-95% | 80 | Yürürken kazara dash |
| Geçiş bekleme süresi | [TBD] | [TBD] | `heroes.md` ile ortak |
| Özel hareket bekleme süresi | [TBD] | [TBD] | `heroes.md` ile ortak |
| Süper çubuk dolum hızı | [TBD] | [TBD] | `heroes.md` ile ortak |

Tüm değerler harici veri dosyasındadır, kodda sabit değildir.

## 8. Kabul Kriterleri

- [ ] Sol yarıya dokunmak joystick'i dokunma noktasında belirler. Parmağı bırakınca kaybolur.
- [ ] Hareket hızı formüle uyar: ölü bölgede 0, azami yarıçapta tam hız, aradaki mesafede doğrusal (birim testi, örnek hesaptaki 0,5 oranı doğrulanır).
- [ ] Joystick'i aynı yöne, 250 ms içinde nötre dönerek iki kez itmek dash yapar. Aynı süre dışında ya da zıt yönde itmek dash yapmaz. Yukarı/aşağı itiş dash yapmaz (birim testi, örneklerdeki 220 ms ve 400 ms durumları).
- [ ] Normal yürürken (sürekli itiş, nötre dönmeden) kazara dash olmaz.
- [ ] Botlar süper saldırı yapmaz (oyun testi/birim testi).
- [ ] Joystick ile aynı anda Saldır ve Zıpla tuşları çalışır (en az 3 eş zamanlı dokunuş).
- [ ] Tüm tuşların dokunma alanı en az 48 dp'dir (otomatik UI testi).
- [ ] Tuşlar ekran kenarından en az güvenli boşluk kadar uzaktadır, 360-480 dp kısa kenar aralığında (küçük ve büyük telefonda) tüm tuşlar görünür ve üst üste binmez (ekran görüntüsü karşılaştırması).
- [ ] Portreye dokunmak ilgili kahramana geçirir. Düşmüş/katılmamış kahramana dokunmak geçiş yapmaz.
- [ ] Süper tuşu çubuk dolu değilken basılmaz, doluyken parlar ve süper saldırıyı başlatır. Geçişten sonra çubuk dolu kalır (ortak çubuk testi).
- [ ] Özel tuşu bekleme süresindeyken geri sayım gösterir ve basılınca eylem başlamaz.
- [ ] Sol el aynalama ve tuş ölçeği ayarı çalışır.
- [ ] Uygulama arka plana alınınca oyun duraklar ve geri dönüşte takılı dokunuş kalmaz.
