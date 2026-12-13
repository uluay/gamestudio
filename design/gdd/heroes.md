# GDD: Kahramanlar (Bao, Raya, Suna, Miko)

*Oluşturulma: 2026-12-13 · Durum: Taslak · Kaynak: Dört Pençe belgesi*

---

## 1. Genel Bakış

Oyunda dört oynanabilir kahraman vardır. Her biri tek bir fikir etrafında kurulmuştur: **Bao tutar, Raya saldırır, Suna havadan kontrol eder, Miko şaşırtır.** Her kahramanın bir silahı, bir özel hareketi, bir süper saldırısı ve bilinçli bir zayıf yanı vardır. Kahramanlar ikili hareketlerle birbirini tamamlar. İlk sürümde oyun tek oyunculudur (tek cihaz, tek oyuncu). Eşli oyun (2-4 kişi) yalnızca çevrimiçi olarak sonra eklenecektir.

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
- Özel hareket ve süper saldırı ayrı eylemlerdir. Özel hareket için kaynak/bekleme süresi ve süper saldırı doldurma kuralı **[TBD]**.
- Zayıf yan bir ceza değil, denge bedelidir. Her kahramanın zayıf yanı tasarımda görünür olmalıdır (ör. Bao'nun toparlanma süresi, Raya'nın saldırı sonrası açık kalma penceresi).

### 3.3 Karakter geçmişleri

- **Bao:** Çan kulesinin dibinde erişte dükkanı işletir. Sakin ve iştahlıdır, kavgayı sevmez. Ustası çanın son bekçisiydi, bu görev artık ona kalmıştır.
- **Raya:** Birliğin eski arena dövüşçüsüdür. Öfkeli ve gururludur. Demirboynuz için dövüşmeyi bıraktığı için aranmaktadır.
- **Suna:** Nehir tapınağının gezgin habercisidir. Titiz ve alaycıdır. Barajı ilk o görmüştür ama kimseyi inandıramamıştır.
- **Miko:** Pazarın yankesicisidir. Geveze ve çıkarcıdır. Ekibe, çaldığı kesenin içinden birliğin baskın planı çıkınca katılır.

### 3.4 İkili hareketler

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
- Dört oyuncu aynı kahramanı seçebilir mi? (Önerilen varsayılan: hayır, her kahraman bir kez.)
- Bir oyuncu düşerse (can biter) ekip nasıl devam eder: canlanma kuralı **[TBD]**.
- Raya'nın Kaplan Atılışı bir duvara veya kenara çarparsa?
- Miko'nun Kanca Çekişi bir gergedana (zırhlı, önden hasar almaz) uygulanabilir mi? Çekilen düşman sersemler mi?
- Dost ateşi: kahramanlar birbirine hasar verir mi? (Eşli oyunda kritik karar.) **[TBD]**

## 6. Bağımlılıklar

- **Düşmanlar** (`enemies.md`): her kahramanın en etkili olduğu düşman tipi vardır.
- **Girdi sistemi:** tek oyuncu, dokunmatik (isteğe bağlı kontrolcü).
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
| Zayıf yan süreleri (Bao toparlanma, Raya açık kalma) | Zayıf yan | [TBD] |

Tüm değerler harici veri dosyasında tutulacaktır (kodda sabit değer yok).

## 8. Kabul Kriterleri

- [ ] Dört kahramanın hepsi seçilebilir ve oynanabilir. Her birinin temel kombo, fırlatma, özel hareket ve süper saldırısı çalışır.
- [ ] Güç/Hız/Dayanıklılık/Menzil sıralaması oyunda ölçülebilir olarak tablodaki sıralamayla uyuşur (ör. Bao en yavaş, Miko en hızlı; Suna en uzun menzilli).
- [ ] Her zayıf yan oyunda gözlemlenebilir (Bao toparlanma süresi, Raya saldırı sonrası açık kalma penceresi, Suna ve Miko'nun düşük can/hasarı).
- [ ] Bao-Miko ve Suna-Raya ikili hareketleri tetiklenir. Rüzgarlı atılış mesafesi tek atılışın 2 katıdır (test ile doğrulanır).
- [ ] Tek oyuncu, dokunmatik kontrolle tüm kahraman eylemlerini (kombo, fırlatma, özel hareket, süper saldırı) kullanabilir.
- [ ] Oyuncu girdisi simülasyondan ayrıdır (çevrimiçi desteğe engel olmaz).
