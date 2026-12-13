# Oyun Konsepti: Dört Pençe

*Oluşturulma: 2026-12-13*
*Durum: Taslak*
*Kaynak: "Dört Pençe: karakter planı ve 1. bölüm" belgesi (@mert)*

> Not: `design/gdd/game-concept.md` başka bir oyunun (Live Wire) konseptidir ve bu belgeyle ilgisi yoktur.

---

## Tek Cümlelik Tanıtım

> Dört yabancı, vadinin yağmurunu çağıran Gök Çanı'nı Boynuz Birliği'nden geri almak için güçlerini birleştirir.

## Temel Kimlik

| Alan | Detay |
| ---- | ---- |
| **Tür** | 2.5D yana kaydırmalı beat 'em up |
| **Platform** | Android |
| **Kahraman seçimi** | Klasik beat 'em up gibi bölüm başında seçilir. Oyun sırasında istenen an ekipteki başka kahramana geçilebilir (bırakılan kahraman bot olur). |
| **Oyuncu sayısı** | **Tek cihaz, tek oyuncu.** İlk sürüm tek oyunculu, dokunmatik kontrollüdür. 2-4 kişilik eşli oyun yalnızca **çevrimiçi** olarak, sonraki aşamada eklenecek (her oyuncu kendi cihazında). Çevrimiçi eşli oyunda aynı kahraman birden çok oyuncu tarafından seçilebilir, renk paletiyle ayırt edilir. Yerel (aynı cihazda) eşli oyun yok. |
| **Ton** | Renkli, mizahlı dövüş filmi |
| **Sanat tarzı** | Elle boyanmış görünümlü, sade şekilli stilize çizgi film. Karakterler Tripo ile üretilir, Blender'da iskeletlenir. |
| **Bölüm süresi** | Bölüm 1 için hedef 10-12 dakika |
| **Kapsam (ilk dilim)** | Bölüm 1 "Fener Gecesi": 4 bölge + boss, 4 kahraman, 4 düşman tipi |

## Dünya ve Çatışma

- Vadi üç aydır yağmur görmemiştir. Yağmuru Gök Çanı çağırır.
- **Boynuz Birliği**'ni gergedan savaş lordu **Demirboynuz** yönetir. Nehrin yukarısına dev bir baraj kurmaktadır ve suyu vadiye parayla satacaktır. Çan çalınırsa yağmur yağar ve barajın değeri kalmaz. Bu yüzden çanı susturmak ister.
- Birlik hiyerarşisi: **Öküzler** işçi ordusu, **Zürafalar** gözcüler, **Ayılar** paralı askerler, **Gergedanlar** komutanlar.

## Oyun Sütunları

1. **Her kahramanın farklı bir oyun tarzı var.** Bao tutar, Raya saldırır, Suna havadan kontrol eder, Miko şaşırtır.
2. **Her düşman farklı bir cevap ister.** Tek tuşa basarak ilerlemek işe yaramaz. Oyuncu ihtiyaca göre kahramanını değiştirir.
3. **Birlikte oynamak ödüllendirilir.** İkili hareketler kahramanları birbirine bağlar.
4. **Renkli ve komik.** Zorluk ve ton dövüş filmi tadındadır, ağır değildir.

## Kahraman Özeti

| Kahraman | Hayvan | Oyun tarzı | Ana renk |
| ---- | ---- | ---- | ---- |
| Bao | Panda | Tutar | Yeşil |
| Raya | Kaplan | Saldırır | Kırmızı |
| Suna | Turna | Havadan kontrol eder | Beyaz ve mavi |
| Miko | Maymun | Şaşırtır | Turuncu |

Ayrıntılar: `heroes.md`, `enemies.md`, `level-01-fener-gecesi.md`.

## Teknik Kısıtlar (konseptten doğan)

- **Tek cihaz, tek oyuncu.** Girdi birincil olarak dokunmatiktir (sanal joystick + tuşlar). Bluetooth kontrolcü desteği isteğe bağlı, **[TBD]**. Aynı cihazda birden fazla oyuncu desteklenmez.
- **Üç yapay zeka yoldaşı.** Aynı anda sahnede 4 kahraman ve düşman sürüleri olur; bot AI ve performans bütçesi buna göre planlanmalı. Bot, ileride çevrimiçi eşli oyunda boş koltuğu doldurmak için de kullanılabilir (aynı AI, farklı kontrolcü).
- **Çevrimiçi eşli oyun sonra gelecek.** Bu yüzden başından itibaren: girdi (input) ile simülasyon ayrılmalı, oyun durumu oyuncu başına girdi akışından sürülmeli, oyuncu sayısı ve oyuncu kimliği sabit kodlanmamalı. Ağ kodu şimdi yazılmaz, ama mimari buna engel olmamalı.
- **Android performansı.** Hedef kare hızı, bellek tavanı ve en düşük cihaz sınıfı belirlenmeli (4 kahraman + düşman sürüleri + 2.5D).

## Açık Sorular

| # | Soru | Durum |
| ---- | ---- | ---- |
| 1 | ~~Tek cihazda 2-4 oyuncu girdisi~~ | **Kapandı:** tek cihaz = tek oyuncu. Eşli oyun yalnızca çevrimiçi. |
| 2 | ~~Dokunmatik şema~~ | **Taslak yazıldı:** `touch-controls.md` (yüzen joystick, saldır/zıpla/yakala, özel, süper, üstte 4 portre ile geçiş). Boyut ve süreler onay bekliyor. |
| 3 | ~~Diğer kahramanlar?~~ | **Kapandı:** oyuncu bir kahramanı yönetir, diğer üçü **bot (yapay zeka yoldaşı)** olarak ekipte yer alır. Bot davranışı ve oyuncunun kahraman seçimi için bkz. `heroes.md` 3.5. |
| 4 | Motor: Godot 4.6 referans olarak repoda var ama henüz seçilmedi. | Açık, `/setup-engine` |
| 5 | Para kazanma modeli (ücretli, reklam, uygulama içi satın alma)? | Açık |
| 6 | Süper saldırı nasıl dolar? | **Kısmen kapandı:** ekip ortak çubuğu, botlar süper kullanamaz. Dolum kaynağı ve hızı açık. |
| 7 | Çevrimiçi eşli oyun hangi aşamada (ilk sürüm sonrası mı)? | Açık |
