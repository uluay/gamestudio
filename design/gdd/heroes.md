# GDD: Kahramanlar (Bao, Raya, Suna, Miko)

*Oluşturulma: 2026-12-13 · Durum: Taslak · Kaynak: Dört Pençe belgesi*

---

## 1. Genel Bakış

Oyunda dört oynanabilir kahraman vardır. Her biri tek bir fikir etrafında kurulmuştur: **Bao tutar, Raya saldırır, Suna havadan kontrol eder, Miko şaşırtır.** Her kahramanın bir silahı, bir özel hareketi, bir süper saldırısı ve bilinçli bir zayıf yanı vardır. Kahramanlar ikili hareketlerle birbirini tamamlar. İlk sürümde oyun tek oyunculudur (tek cihaz, tek oyuncu): oyuncu bir kahramanı yönetir, diğer üçü bot olarak ekibe eşlik eder. Oyuncu kahramanını başta seçer (klasik beat 'em up gibi) ve oyun sırasında istediği an yönettiği kahramanı değiştirebilir. Eşli oyun (2-4 kişi) yalnızca çevrimiçi olarak sonra eklenecektir.

## 2. Oyuncu Fantezisi

- **Bao:** Sakin, iştahlı bir aşçının, kimse onu itmeden ağır ve vazgeçilmez bir duvar olması. Düşmanı kapıp fırlatmak.
- **Raya:** Öfkeli, hızlı, gururlu bir dövüşçü gibi sürüyü yarıp geçmek. Riski ve bedeli bilerek saldırmak.
- **Suna:** Sahaya havadan hükmetmek. Düşmanları uzakta tutmak, eşyaları geri yollamak.
- **Miko:** Çevik bir hilebaz gibi kimsenin beklemediği yerden çıkmak. Düşmanı kendi yanına çekmek, arkadaşları silah gibi kullanmak.

## 3. Detaylı Kurallar

### 3.1 Kahraman tablosu

| | Bao (panda) | Raya (kaplan) | Suna (turna) | Miko (maymun) |
|---|---|---|---|---|
| Rol | Tank, tutup fırlatma | Yakın dövüş, hızlı hasar | Hava kontrolü, uzun menzil | Çeviklik, hileci |
| Güç (1-5) | 5 | 4 | 2 | 2 |
| Hız (1-5) | 2 | 4 | 4 | 5 |
| Dayanıklılık (1-5) | 5 | 3 | 2 | 2 |
| Menzil (1-5) | 2 | 2 | 5 | 4 |
| Silah | Demir kazan kapağı | Pençeler | İki yelpaze | Kancalı ip |
| Özel hareket | **Göbek Darbesi:** çevresindekileri sektirir | **Kaplan Atılışı:** sıradaki düşmanları yarıp geçer | **Rüzgar Perdesi:** düşmanları geri iter, fırlatılanları geri yollar | **Kanca Çekişi:** uzaktaki düşmanı yanına çeker |
| Süper saldırı | Deprem Yuvarlanışı | Yüz Pençe | Bin Tüy Fırtınası | Kopya Sürüsü |
| Zayıf yanı | Yavaş toparlanır | Saldırı sonrası açık kalır | Az can | Vuruşları hafif |

### 3.2 Tüm kahramanlar için ortak kurallar

- Temel kombo, fırlatma ve yerden eşya alma tüm kahramanlarda vardır (Bölüm 1 öğreticisi bunları öğretir).
- **Dash:** tüm kahramanlar sol/sağ yönde dash yapabilir (joystick'i aynı yöne iki kez itmek, bkz. `touch-controls.md` 3.2). Mesafe, bekleme süresi ve dokunulmazlık kahramana göre ayarlanabilir **[TBD]**. Dash, zayıf yanları (Bao'nun toparlanması vb.) atlatmak için bedelsiz olmamalıdır.
- Özel hareket ve süper saldırı ayrı eylemlerdir. Özel hareket kahramana özel kısa bekleme süresiyle çalışır **[TBD süre]**. Süper saldırı **ekip ortak çubuğundan** harcanır, doldurma kuralı **[TBD]**. **Botlar süper saldırı kullanamaz** (yalnızca oyuncunun yönettiği kahraman kullanır).
- Zayıf yan bir ceza değil, denge bedelidir. Her kahramanın zayıf yanı tasarımda görünür olmalıdır (ör. Bao'nun toparlanma süresi, Raya'nın saldırı sonrası açık kalma penceresi).

### 3.3 Karakter geçmişleri

- **Bao:** Çan kulesinin dibinde erişte dükkanı işletir. Sakin ve iştahlıdır, kavgayı sevmez. Ustası çanın son bekçisiydi, bu görev artık ona kalmıştır.
- **Raya:** Birliğin eski arena dövüşçüsüdür. Öfkeli ve gururludur. Demirboynuz için dövüşmeyi bıraktığı için aranmaktadır.
- **Suna:** Nehir tapınağının gezgin habercisidir. Titiz ve alaycıdır. Barajı ilk o görmüştür ama kimseyi inandıramamıştır.
- **Miko:** Pazarın yankesicisidir. Geveze ve çıkarcıdır. Ekibe, çaldığı kesenin içinden birliğin baskın planı çıkınca katılır.

### 3.4 Bot yoldaşlar

- Oyuncu bir kahramanı yönetir. Diğer üç kahraman **yapay zeka botu** olarak ekipte savaşır.
- Her bot kendi kahramanının rolüne göre davranır: Bao yakın durur ve tutup fırlatır, Raya sürüye dalar, Suna uzaktan ve havadan destek verir, Miko uzak düşmanı çekip kaçar.
- Botlar oyuncunun yerini kapmamalı: düşmanları öldürmede aşırı baskın olmamalı ve oyuncuyu hedef için ezmemeli. Bot hasar ve etkinlik çarpanı **[TBD]**.
- Botlar oyuncuyla ikili hareketleri yapabilir (ör. Bao botu oyuncu Miko'yu fırlatır ya da oyuncu Bao botu, bot Miko'yu fırlatır). Başlatma kuralı **[TBD]**.
- Bölüm 1'de Raya ve Suna hikayede sonradan katılır, bot olarak da o noktada ekibe girer. Henüz katılmamış kahramana geçilemez (kilitli görünür).

#### Kahraman seçimi ve anlık geçiş

- **Başlangıç seçimi:** Oyuncu, bölüme başlamadan önce dört kahramandan birini seçer.
- **Anlık geçiş:** Oyuncu savaş sırasında istediği an, ekipteki başka bir kahramana geçip onu yönetebilir. Yönetilen kahraman oyuncunun kontrolüne girer, bırakılan kahraman bot olur. Geçiş girdisi (kahraman portresine dokunma, kaydırma vb.) **[TBD]**.
- Geçiş sırasında kahramanın can, özel hareket bekleme süresi ve konumu korunur. Her kahramanın durumu ayrı tutulur. **Süper saldırı çubuğu ekip için ortaktır**, geçişte etkilenmez (bkz. `touch-controls.md` 3.5).
- Geçiş kuralları (bekleme süresi, saldırı sırasında geçiş serbest mi, geçişte kısa dokunulmazlık) **[TBD]**. Amaç: geçişi serbest tutmak ama "saldır, geç, saldır" ile zayıf yanları (Bao'nun toparlanması, Raya'nın saldırı sonrası açıklığı) bedelsiz atlatmayı engellemek.

#### Çok oyunculu (çevrimiçi, gelecek)

- Çevrimiçi eşli oyunda **birden çok oyuncu aynı kahramanı aynı anda seçebilir.** Ayırt etmek için kahraman başına **alternatif renk paleti** (palette swap) kullanılır. Oyuncu sayısı kadar palet gerekir, örnek: 4 oyuncu = en az 4 palet. Palet sayısı ve seçimi **[TBD]**.
- Tek oyunculu modda her kahraman bir kez bulunur (oyuncu + 3 bot).

### 3.5 İkili hareketler

| Hareket | Kahramanlar | Etki |
|---|---|---|
| Top fırlatışı | Bao + Miko | Bao, Miko'yu top gibi fırlatır |
| Rüzgarlı atılış | Suna + Raya | Suna'nın rüzgarı Raya'nın atılışını **iki kat** uzatır |

Diğer çiftler için ikili hareketler **[TBD]**. Başlatma girdisi (hangi tuş, hangi mesafe) **[TBD]**.

## 4. Formüller

Belgede hasar, can ve hız formülü **tanımlı değildir**. Aşağıdaki iskelet, sayısal değerler belirlenirken doldurulacaktır.

```
hasar        = taban_hasar(kahraman, saldırı) * güç_çarpanı(Güç) * düşman_direnç(tip, yön)
yürüme_hızı  = hız_taban * hız_çarpanı(Hız)
azami_can    = can_taban * dayanıklılık_çarpanı(Dayanıklılık)
saldırı_menzili = menzil_taban * menzil_çarpanı(Menzil)
```

- Değişkenler: Güç, Hız, Dayanıklılık, Menzil (1-5 tamsayı). Çarpan eğrileri **[TBD]**.
- Kesin kural (belgeden): Rüzgarlı atılış mesafesi = Raya Kaplan Atılışı mesafesi × 2.

## 5. Uç Durumlar

- Suna'nın Rüzgar Perdesi, fırlatılan bir **düşmanı** mı, **eşyayı** mı, yoksa her ikisini mi geri yollar? Kesinleştirilmeli.
- Bao, Miko'yu fırlatırken Miko'nun Kanca Çekişi ya da süper saldırısı sürüyorsa ne olur?
- Oyuncunun seçtiği kahramanın botu olur mu? (Hayır: tek oyunculuda her kahraman bir kez, oyuncunun yönettiği hariç üçü bot.)
- Oyuncu bir kahramanı mid-combo, tutarken ya da süper saldırı sırasında bırakırsa ne olur? Eylem biter, kontrol bota geçer. **Onaylandı.**
- Düşmüş (canı bitmiş) bir kahramana geçilemez. Oyuncunun yönettiği kahraman düşerse hayatta kalan en yakın kahramana otomatik geçilir. Hepsi düşerse oyun biter.
- Bot, oyuncunun az önce bıraktığı kahramanın ortasında kalan bir eylemi (ör. havada atılış) devralır: evet, eylemi tamamlar.
- Bot düşerse (can biter) ne olur? Oyuncu onu canlandırabilir mi? **[TBD]**
- Bot, oyuncunun hedeflediği düşmanı kapar ya da fırlatılan düşmana çarparsa dost ateşi var mı?
- Bir oyuncu düşerse (can biter) ekip nasıl devam eder: canlanma kuralı **[TBD]**.
- Raya'nın Kaplan Atılışı bir duvara veya kenara çarparsa?
- Miko'nun Kanca Çekişi bir gergedana (zırhlı, önden hasar almaz) uygulanabilir mi? Çekilen düşman sersemler mi?
- Dost ateşi: kahramanlar birbirine hasar verir mi? (Eşli oyunda kritik karar.) **[TBD]**

## 6. Bağımlılıklar

- **Düşmanlar** (`enemies.md`): her kahramanın en etkili olduğu düşman tipi vardır.
- **Girdi sistemi** (`touch-controls.md`): tek oyuncu, dokunmatik (isteğe bağlı kontrolcü).
- **Yapay zeka sistemi:** bot yoldaşlar (kahramana özel roller, oyuncuyla uyum, performans).
- **Bölüm 1** (`level-01-fener-gecesi.md`): öğretici, dalgalar, boss.
- **Animasyon / iskelet:** T-pose'dan iskelet kurulumu (Tripo üretimi, Blender).
- **Çevrimiçi eşli oyun (gelecek):** kahraman durumu oyuncu girdisinden türetilebilir olmalı.

## 7. Ayar Değerleri

| Parametre | Kaynak | Değer |
|---|---|---|
| Güç / Hız / Dayanıklılık / Menzil (her kahraman) | Tablo 3.1 | 1-5 |
| Rüzgarlı atılış menzil çarpanı | İkili hareket | 2.0 |
| Çarpan eğrileri, can, hız, menzil taban değerleri | - | [TBD] |
| Özel hareket bekleme / kaynak maliyeti | - | [TBD] |
| Süper saldırı doldurma hızı | - | [TBD] |
| Geçiş bekleme süresi, geçiş dokunulmazlığı (etkisi: zayıf yanların atlatılması, akıcılık) | Kahraman geçişi | [TBD] |
| Renk paleti sayısı (kahraman başına) | Çevrimiçi eşli oyun | [TBD], en az 4 |
| Zayıf yan süreleri (Bao toparlanma, Raya açık kalma) | Zayıf yan | [TBD] |

Tüm değerler harici veri dosyasında tutulacaktır (kodda sabit değer yok).

## 8. Kabul Kriterleri

- [ ] Dört kahramanın hepsi seçilebilir ve oynanabilir. Her birinin temel kombo, fırlatma, özel hareket ve süper saldırısı çalışır.
- [ ] Güç/Hız/Dayanıklılık/Menzil sıralaması oyunda ölçülebilir olarak tablodaki sıralamayla uyuşur (ör. Bao en yavaş, Miko en hızlı; Suna en uzun menzilli).
- [ ] Her zayıf yan oyunda gözlemlenebilir (Bao toparlanma süresi, Raya saldırı sonrası açık kalma penceresi, Suna ve Miko'nun düşük can/hasarı).
- [ ] Bao-Miko ve Suna-Raya ikili hareketleri tetiklenir. Rüzgarlı atılış mesafesi tek atılışın 2 katıdır (test ile doğrulanır).
- [ ] Oyuncu bölüm başında dört kahramandan birini seçer.
- [ ] Oyuncu savaş sırasında istediği an katılmış başka bir kahramana geçer. Bırakılan kahraman bot olur. Her kahramanın canı ve özel hareket bekleme süresi geçişte korunur. Ortak süper çubuk geçişten etkilenmez.
- [ ] Henüz katılmamış kahramana geçilemez. Düşmüş kahramana geçilemez.
- [ ] (Çevrimiçi eşli oyun eklenince) Aynı kahramanı seçen iki oyuncu farklı renk paletiyle ayırt edilir.
- [ ] Oyuncu bir kahraman seçip yönetir. Diğer üç kahraman bot olarak aynı sahnede savaşır ve her biri rolüne uygun davranır (Bao yakın/tutma, Suna uzak/hava vb.).
- [ ] Bot, oyuncuyu çevresinde sıkıştırmaz ve oyuncunun yarısından fazla öldürmeyi yapmaz (oyun testiyle doğrulanır, eşik [TBD]).
- [ ] Tek oyuncu, dokunmatik kontrolle tüm kahraman eylemlerini (kombo, fırlatma, özel hareket, süper saldırı) kullanabilir.
- [ ] Oyuncu girdisi simülasyondan ayrıdır (çevrimiçi desteğe engel olmaz).
