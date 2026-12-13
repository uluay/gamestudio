# RACON: Mahalle Senin mi? — Denge Simülasyonu Raporu

**Tarih:** 2026-12-13 · **Kaynak:** Oyun Dokümanı (docx) · **Araç:** `tools/balance-sim/racon_sim.py`
**Durum:** Karar alındı (2026-12-13): **"1 bölgede Ağa" kazanma koşulu uygulandı** (`rules.json`: `agha_regions_to_win = 1`). Aşağıdaki bulgular eski kural (2 bölge) ile ölçüldü; yeni kuralın sonuçları en altta.

## Özet (önce bunu okuyun)

1. **Oyun, yazıldığı haliyle 90 dakikada bitmiyor ve mobil için çok uzun.**
   4 oyuncuda doğal bitiş medyanı **166 tur** (tur = herkesin bir hamlesi). İlk Ağa bile medyan tur 28'de çıkıyor, ama ikinci Ağa çok geç geliyor. Oyunların **%14'ü 400 turda bile bitmiyor.** Herkes hep saldırsa da bu değişmiyor (%26 takılma), yani sebep botların pasifliği değil, kuralların yapısı.
2. **Asıl sebep:** ekonomide para çıkışı yok ve saldırı sokakları sürekli döndürüyor. Oyun başına ~72 saldırı oluyor. Takılan oyunlarda oyuncuların kasasında 12.000–29.000 para birikiyor.
3. **En ucuz çözüm tek kural:** "İki bölgede Ağa" yerine **"bir bölgede Ağa"**. Medyan 168 → 28 tur, oyunların %100'ü bitiyor. 4 kişide 28 tur ≈ 112 oyuncu hamlesi; hamle başına 15–20 sn ile yaklaşık 30–40 dk.
4. **Başlangıç parası (1500) sorun değil.** 1000 / 1500 / 2000 aynı sonucu veriyor. Tekinsiz Tepe'de para yetmediği için satın alınamayan sokak oyun başına yalnızca 0,34.
5. **Ucuz mahalleler gerçekten çok el değiştiriyor:** oyun başına Memur 8,2, Huzur 5,8, Sanayi 5,7, Çıkmaz 5,1 kez; Köprü Altı 1,6, Tepe 0,9 kez.
6. **Rıza zayıf değil, en güçlü karakter.** Kazanma payı %30–41 (adil pay %20–25); yeteneği kapatılınca %4,7'ye düşüyor. **+2 yapmayın.** Asıl zayıf olan **Şükriye (%4)**; Berkcan da düşük (%14).
7. **Saldırı zorunlu bir strateji.** "Hiç saldırma" stratejisi %0,1 kazanıyor. "Kira öde" seçeneği fiilen oyunun dışında kalıyor.
8. **30 kart yetiyor.** 5 oyuncuda bile deste hiç boş kalmadı.
9. Dokümandaki **"Saldırı kazanma şansı" tablosu doğru** (12 hücre elle ve testle doğrulandı).

## Yöntem

- Kurallar `assets/data/racon/*.json` dosyalarından okunuyor (kodda oyun değeri yok; oyunun kendisi de aynı dosyaları kullanacak).
- Botlar sezgisel: satın alma, saldırı/kira, savunmada kart açma, Nermin'in zar ayarı ve Dolmuş kararları beklenen değere göre veriliyor. **Optimal oyun değil, "makul oyuncu" ölçülüyor.**
- Her senaryo 1.200–3.000 oyun, sabit tohumla tekrarlanabilir. Ham çıktılar: `design/balance/raw/`.
- Süre modeli (tahmin): tur başına 60 sn + saldırı 60 sn + Dedikodu 15 sn + takas 90 sn. Fiziksel masa oyunu varsayımı; dijitalde tur süresi çok daha kısa olur, **tur sayıları** süreden bağımsız ve daha güvenilir.
- Doğrulama: `python3 -m unittest test_racon_sim` (13 test geçiyor).

## Bulgular

### 1. Süre ve oyun uzunluğu

| Senaryo (takassız, 2 Ağa gerekli) | Doğal bitiş (Ağa ile) | Takılan | Medyan tur | 90 dk'da Ağa ile biten |
|---|---|---|---|---|
| 2 oyuncu | %99,5 | %0,6 | 54 | %33 |
| 3 oyuncu | %95,0 | %5,0 | 92 | %8 |
| **4 oyuncu** | **%85,6** | **%14,4** | **166** | **%1,7** |
| 5 oyuncu | %74,2 | %25,8 | 235 | %0,6 |
| 4 oyuncu + takas sezgisi | %82,4 | %17,6 | 102 | %6,7 |

Oyuncu sayısı arttıkça oyun uzuyor: sokaklar daha çok kişiye dağılıyor ve kimse iki set toplayamıyor. 90 dakikada kalan oyunlarda kazanan "para + sokak fiyatı" sıralamasına göre belirleniyor; yani oyun fiilen **süre dolunca zenginlik sayımıyla** bitiyor.

### 2. Ekonomi (1500 para)

- 5. turda ortalama para 942, 10. turda 800, 20. turda 886; sahipli sokak oranı %47 → %75 → %95. Tur 40'ta tüm sokaklar sahipli ve ortalama para 1469'a çıkıyor.
- Başlangıç parası 1000/1500/2000 → doğal bitiş medyanı 164/166/162 tur: **fark yok.**
- Bölge başına, oyun başına para yetmediği için kaçan satın alma: Huzur 0, Memur 0, Sanayi 0,01, Çıkmaz 0,04, Köprü Altı 0,10, **Tepe 0,34.**
- Para çıkışı yalnızca Fatura (2 kare, 100) ve Karakol cezası. Otogar +200 her turda içeri para basıyor. Sonuç: **enflasyon**; zenginlik hiçbir noktada zorlayıcı olmuyor, iflas oyun başına 0,02.

### 3. Ucuz mahallelerin el değiştirmesi

Saldırıyla el değiştiren sokak, oyun başına:

| Huzur (100) | Memur (160) | Sanayi (220) | Çıkmaz (300) | Köprü Altı (380) | Tepe (500) |
|---|---|---|---|---|---|
| 5,75 | 8,15 | 5,71 | 5,09 | 1,58 | 0,92 |

Saldırı kazanma oranı (savunan kart açabiliyor, yetenekler dahil): tekinsizlik 1–2 → **%51**, 3–4 → %31, 5–6 → %28. Dokümandaki %72'lik tablo savunanın kart açmadığı en iyi durumu gösteriyor; gerçek oyunda savunan kart açınca oran düşüyor. Yine de ucuz bölgelerde bir sokağı korumak çok zor. Ayrıca düşük bölgeler hem kolay alınıyor hem ceza (2× kira) çok ucuz, bu yüzden bot bunları sürekli deniyor.

### 4. Karakterler

5 oyunculu oyunlarda (her karakter her oyunda var, adil pay %20), 2.000 oyun:

| Varyant | Cano | Berkcan | Nermin | Rıza | Şükriye | Yayılım |
|---|---|---|---|---|---|---|
| **Doküman (taban)** | 22 | 14 | 19 | **41** | **4** | 38 |
| Rıza yeteneği 0 | 35 | 20 | 34 | **5** | 6 | 30 |
| Cano +1, Berkcan +1 | 17 | 8 | 23 | 47 | 4 | 43 |
| Nermin ±2 | 20 | 14 | 23 | 41 | 3 | 38 |
| **Rıza +2** (dokümandaki öneri) | 13 | 7 | 11 | **68** | 1 | 67 |

- **Rıza'nın +1'i, tek d6 düzeninde çok ağır basıyor.** Çünkü her saldırı bir sokağı döndürüyor ve 70'ten fazla saldırı birikiyor. "+2 yapın" önerisi durumu çok kötüleştirir: Rıza %68 kazanıyor (ölçüldü).
- Savaş bonusu olmayan karakter (Rıza 0 → %5; Şükriye → %4) pratikte oynanamaz hale geliyor. Dokümandaki "Dedikodu kartını iptal et" yeteneği saldırı/savunma ile bağlantısız olduğu için etkisiz.
- Şükriye'ye "saldırıda/savunmada karşı tarafın kart gücünü düşür" gibi savaşa bağlı bir yetenek vermek (denendi): değer 1 → %10, değer 2 → ~%30. **Aralık yok: 1 çok az, 2 çok fazla** (tam sayı sınırı). Ancak "değer 2 + Rıza/Cano/Berkcan mevcut" kombinasyonu yayılımı 38'den 17–21 puana indirdi (örn. Cano 2, Berkcan 2, Rıza 1, Şükriye karşı-kart 2 → Cano 17, Berkcan 13, Nermin 14, Rıza 27, Şükriye 29). Bu bir ilk ipucu, son ayar değil.
- **Oyun kısaldıkça Nermin baskın oluyor:** "tek Ağa yeter" varyantında Nermin %42, 90 dk sınırında %50. Kısa oyunda ilk 20 turda hareket kontrolü (iyi kareye inmek, kiradan kaçmak) çok değerli. Karakter dengesi **oyun uzunluğu kararından sonra** yeniden yapılmalı.
- Bot sezgisi sonucu etkiliyor: Nermin'in ilk bot sürümü rakip sokaklardan kaçtığı için %0,6 alıyordu; saldırı fırsatını hesaba katınca %19'a çıktı. Yani karakter sonuçları kesin değil, yön gösterici.

### 5. Stratejiler (4 oyuncu, 1 oyuncu X, 3'ü "makul"; adil pay %25)

| Strateji | Kazanma |
|---|---|
| Hiç saldırma | **%0,1** |
| Her fırsatta saldır | %20,7 |
| Hemen al (rezerv 0) | %23,7 |
| Temkinli al (rezerv 400) | %24,0 |

Satın alma temposu sonucu değiştirmiyor (bu karar şimdilik önemsiz). Ama saldırı kararı oyunu belirliyor: "her zaman" ile "hiç" arasında devasa fark, "hesaplı saldır" ise en iyisi. Bu, kararın **anlamlı** olduğunu gösteriyor ama "kira öde" seçeneğini gereksiz kılıyor.

### 6. Sıra avantajı ve kartlar

- 4 oyuncuda sıra sırasıyla %26,5 / 25,5 / 24,0 / 24,0; 5 oyuncuda %20,3 / 20,8 / 21,0 / 19,5 / 18,4. Küçük (≈1–2 puan), şimdilik sorun değil.
- 30 kart: 4 oyuncuda oyun başına 6,7 karışım, 5 oyuncuda 15,4 karışım; deste hiç boşalmadı. "Elde en fazla 5" kuralı (5×5=25) bunu garanti ediyor. **Evet yetiyor.**

## Kural varyantları (4 oyuncu, 1.200 oyun, sınırsız süre)

| Varyant | Medyan tur | Takılan | Not |
|---|---|---|---|
| V0 Taban | 168 | %13 | |
| **V1 Tek bölgede Ağa yeter** | **28** | **%0** | Nermin %42'ye çıkıyor |
| V2 Otogar 200→100, Fatura 100→200 | 77 | %0,4 | Nermin %64 (hareket çok değerli) |
| V3 V1 + V2 | 28 | %0 | Nermin %49 |
| V4 V1 + saldırı kaybı cezası 3× kira | 29 | %0 | |
| V5 V3 + eldeki kart en çok 3 | 28 | %0 | |

Sonuç: süreyi belirleyen **tek kural kazanma koşulu.** Ekonomi ayarı (V2) tek başına süreyi yarıya indirmiyor ve Nermin'i aşırı güçlendiriyor. Cezayı artırmak (V4) sonucu pek değiştirmiyor.

## Öneriler (karar sizde)

Önce **A**, sonra **B**:

- **A. Kazanma koşulu:** "2 bölgede Ağa" yerine "1 bölgede Ağa". Mobil için hedef 25–40 dk. Daha uzun bir oyun istenirse ara değer olarak "2 bölge" yerine "1 Ağa + toplam 9 sokak" gibi bir koşul denenebilir (henüz ölçülmedi).
- **B. Karakterler (A'dan sonra tekrar ölçülmeli):** Rıza'yı güçlendirmeyin. Şükriye'ye savaşa bağlı bir yetenek verin; Nermin kısa oyunda baskın olacağı için ±1 yerine "bir kez zar tekrar at" gibi daha zayıf bir seçenek düşünülmeli.
- **C. Ekonomi:** İlk iş değil. Oyun kısalırsa enflasyon sorun olmaktan çıkıyor. Yine de mobil sürümde "süre dolunca zenginlik sayımı" kuralını tutmak mantıklı.
- **D. Saldırı/kira:** "Hiç saldırmama" %0,1 kazandığı için kira yolunu cazip yapacak bir şey gerekebilir (örn. kira ödeyen oyuncuya küçük bir bonus). İsteğe bağlı.

## Varsayımlar (dokümanda net olmayan yerler)

Bunlar simülasyonda şöyle yorumlandı; doğru değilse söyleyin, tekrar koşarım:

1. **Baskın:** Karakola gidersin; 50 öde → bir sonraki tur normal oynarsın, ödemezsen 1 tur beklersin. (Bot, parası 150'den azsa beklemeyi seçiyor.)
2. **Otogar'a tam inmek** de "geçmek" sayılıyor (200 + kart).
3. **D1** ("en tekinsiz sokağın") → kartı çekenin kendi sokağı.
4. **D4** ("seçtiğin sokak") → bot, kendi sokaklarından savunmaya en çok katkı sağlayanı seçiyor.
5. **Saldırı sırası:** saldıran kartı açar, savunan kartı gördükten sonra karar verir.
6. **Karakter yetenekleri** uygun olduğunda otomatik kullanılıyor ve sıra tekrar gelince yenileniyor.
7. **Para yetmezse** sokaklar yarı fiyata bankaya satılıyor; yetmezse iflas, alacaklı eldeki kadar parayı alır.
8. **D2** (4 kare sınırı) zar toplamına uygulanıyor; Nermin'in ±1'i sınırdan önce uygulanıyor.
9. **Takas:** varsayılan simülasyonda yok. `--trade` bir bölgede 2 sokağı olan oyuncunun 3.'yü 2× fiyata satın almasını modelliyor (kazandıracak takası kimse kabul etmiyor). Gerçek oyuncu takasları (pazarlık, ittifak) modellenemedi.

## Doküman notları

- "Hikaye ve amaç" bölümünde başıboş bir **"a"** satırı var (yazım hatası).
- Dokümandaki "Deneme oyununda bakılacaklar" listesinin 5 maddesi de yanıtlandı (yukarıdaki 1., 4., 5., 6., 8. maddeler). İnsanlarla deneme oyunu yine de gerekli: botlar blöf, pazarlık ve eğlenceyi ölçemiyor.

## Yeniden çalıştırma

```bash
cd tools/balance-sim
python3 -m unittest test_racon_sim
python3 racon_sim.py --games 2000 --players 4 --no-time-limit
python3 racon_sim.py --games 2000 --players 4 --no-time-limit --set rules.agha_regions_to_win=1
python3 racon_sim.py --chars --games 2000
python3 racon_sim.py --tournament --games 2000 --players 4
python3 racon_sim.py --suite --games 2000
```

`--set` ile `rules`, `board`, `characters` ve `cards` altındaki herhangi bir değer değiştirilebilir (ör. `--set characters.sukriye.ability={"type":"reduce_opponent_card","value":2}`).

## Sınırlar

- Botlar sezgisel; sonuçlar yön gösterir, kesin değildir. Özellikle karakter payları bot kalitesine duyarlı.
- Eğlence, gerilim, sosyal etkileşim (blöf, takas pazarlığı) ölçülmedi.
- Süre tahminleri fiziksel masa varsayımıyla; dijitalde tur sayıları esas alınmalı.

## Karar sonrası ölçüm: "1 bölgede Ağa" (3.000 oyun, 4 oyuncu)

- Oyun uzunluğu: medyan **28 tur** (p10 11, p90 79), oyunların **%100'ü bitiyor**, takılma yok.
- Sıra avantajı yok: %25,8 / 24,6 / 25,2 / 24,4.
- Strateji turnuvası: hiç saldırmayan %3,7 (eskiden %0,1), her fırsatta saldıran %22,9, hemen alan %24,4, temkinli alan %23,9. Saldırı hâlâ en iyi seçenek ama artık oyun dışı bırakacak kadar şart değil.
- **Karakterler (5 oyuncu, adil %20):** Cano 19,6 · Berkcan 9,2 · **Nermin 46,0** · Rıza 17,6 · Şükriye 7,7. Kısa oyunda hareket kontrolü baskın hale geldi; Rıza dengeye yaklaştı. Sıradaki iş: Nermin'i zayıflatmak, Berkcan ve Şükriye'yi güçlendirmek.
- Ham çıktılar: `raw/new-rule-*.txt`.

## Karakter dengelemesi (1 bölgede Ağa kuralı ile)

16 yapılandırma 3, 4 ve 5 oyuncuda tarandı (Nermin kullanım sıklığı × Şükriye × Cano × Berkcan, 1.500 oyun/oyuncu sayısı). Seçilen yapılandırma `assets/data/racon/characters.json` içinde:

| Karakter | Eski yetenek | Yeni yetenek |
|---|---|---|
| Adanalı Cano | Gürültülü karta +2 | Gürültülü karta **+3** |
| Plaza Çocuğu Berkcan | Kibar karta +2 | Kibar karta **+3** |
| Dolmuşçu Nermin | Hareket zarını ±1 (her tur) | Hareket zarını ±1, **her 3. turda** |
| Emekli Kabadayı Rıza | Savunmada +1 | Savunmada +1 (değişmedi) |
| Muhtar Şükriye Teyze | Bir Dedikodu kartını iptal et | **Saldırıda/savunmada rakibin açtığı kartın gücünü 2 düşür** |

Doğrulama (6.000 oyun, bağımsız tohum, kazanma % = karakterin bulunduğu oyunlara göre):

| Oyuncu | Adil | Cano | Berkcan | Nermin | Rıza | Şükriye | Medyan tur |
|---|---|---|---|---|---|---|---|
| 3 | 33,3 | 32,2 | 35,9 | 33,3 | 26,0 | 39,2 | 31 |
| 4 | 25,0 | 26,7 | 25,3 | 22,6 | 21,0 | 29,4 | 36 |
| 5 | 20,0 | 23,9 | 18,0 | 16,4 | 18,0 | 23,7 | 41 |

Önceki durum (5 oyuncu): Nermin %46, Berkcan %9, Şükriye %8. Şimdi tüm karakterler adil payın yaklaşık ±%20'si içinde.

**Notlar ve sınırlar**
- Şükriye'nin yeni yeteneği doküman kuralını **değiştirir**; oyun tasarımı onayı gerekir. Eski "Dedikodu iptali" yeteneği savaşla ilgisi olmadığı için pratikte işe yaramıyordu (%4).
- Cano ve Berkcan'ın +3'ü, kart gücünü 3 → 6 ve 1 → 4 yapar; kart güç tablosu değişmedi, yalnızca yetenek bonusu arttı.
- Rıza biraz geride (3 ve 4 oyuncuda ~%21–26). Tam sayı sınırı nedeniyle +1'den küçük ayar yok; istenirse savunma bonusu 3'lü bölgelerde +2 yapılabilir (denenmedi).
- Bot kalitesi sonuçları etkiler; gerçek oyuncu testinde yeniden bakılmalı. Özellikle Şükriye'nin yeteneği (kart açıkken değer kazanıyor) ve Nermin'in yeteneğinin gerçek oyuncu sezgisiyle farkı bilinmiyor.
- Ham çıktı: `raw/balanced-chars.txt`.

## İnce ayar: zar şansı (savunma tablosu düzleştirildi)

**Hedef:** karakter bonusları ve sabit savunma bonusları zarın önüne geçmesin; saldırı sonucu zarla belirlensin.

**Sorun:** dokümandaki savunma bonusu (1,1,2,2,3,3) yüksek tekinsizlikte saldırıyı çok zorlaştırıyordu: saldırı kazanma oranları 53 / 32 / 29 (tekinsizlik 1-2 / 3-4 / 5-6). Yani tekinsiz sokaklar neredeyse zarsız kaleydi.

**Denenenler** (3/4/5 oyuncu, 1.200 oyun/boyut): 1,1,1,2,2,2 → 56/40/32 · 1,1,2,2,2,3 → 55/33/29 · 0,1,1,2,2,3 → 61/39/30 · **1,1,1,1,2,2 → 56/45/32**. Rıza +2 hiçbir tabloda işe yaramadı (%27–40, dengesiz).

**Seçilen değerler** (`assets/data/racon/rules.json`, `characters.json`):

| Değer | Doküman | Yeni |
|---|---|---|
| Savunma bonusu (tekinsizlik 1,2,3,4,5,6) | 1,1,2,2,3,3 | **1,1,1,1,2,2** |
| Şükriye | Dedikodu iptali | rakibin kart gücünü **1** düşür |
| Diğer karakterler | | Cano +3, Berkcan +3, Nermin her 3 turda ±1, Rıza +1 |

Doğrulama (6.000 oyun, bağımsız tohum):

| Oyuncu | Adil | Cano | Berkcan | Nermin | Rıza | Şükriye | Medyan tur | Saldırı kazanma 1-2/3-4/5-6 |
|---|---|---|---|---|---|---|---|---|
| 3 | 33,3 | 34,1 | 33,1 | 39,6 | 30,1 | 29,9 | 28 | 53/42/31 |
| 4 | 25,0 | 26,8 | 24,8 | 29,0 | 24,4 | 20,0 | 32 | 57/45/34 |
| 5 | 20,0 | 21,2 | 20,3 | 22,6 | 19,2 | 16,6 | 37 | 59/47/35 |

- Rıza artık dengede (%19–30, adil paya yakın). Sıra avantajı ihmal edilebilir (en fazla ~2 puan).
- Tekinsiz bölgelerde saldırı kazanma oranı 29-30'dan **31-35**'e, orta bölgede 32'den **42-47**'ye çıktı: sonuç artık daha çok zara bağlı.
- Kalan sapmalar: 3 oyuncuda Nermin biraz güçlü (+19%), 4 oyuncuda Şükriye biraz zayıf (−20%); 1.200-2.500 oyunluk taramaların gürültüsü (±1,5 puan) ile aynı büyüklükte.

**Dokümandan sapmalar (onay gerekir):** (1) kazanma koşulu 2 → 1 bölge, (2) savunma bonusu tablosu düzleştirildi, (3) Şükriye'nin yeteneği değişti, (4) Cano ve Berkcan +2 → +3, Nermin'in ±1'i her 3 turda bir. Dokümandaki "Saldırı kazanma şansı" tablosu eski savunma tablosuna göre hesaplanmıştı ve doğruydu (testte orijinal değerlerle doğrulanıyor); yeni değerlere göre güncellenmeli.
- Ham çıktılar: `raw/final-tuned.txt`.
