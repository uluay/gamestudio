# GDD: Düşmanlar (Boynuz Birliği)

*Oluşturulma: 2026-12-13 · Durum: Taslak · Kaynak: Dört Pençe belgesi*

---

## 1. Genel Bakış

Boynuz Birliği'nin dört düşman tipi vardır: Öküz, Zürafa, Ayı, Gergedan. Her tip oyuncuyu **farklı bir şey yapmaya zorlar**, böylece tek tuşa basarak ilerlemek işe yaramaz. Her düşmanın okunabilir bir saldırı uyarısı ve bilinen bir karşı hamlesi vardır.

Birlik hiyerarşisi: Öküzler işçi ordusu, Zürafalar gözcüler, Ayılar paralı askerler, Gergedanlar komutanlardır.

## 2. Oyuncu Fantezisi

Oyuncu düşmanı okur, uyarıyı görür ve doğru hamleyle cezalandırır. Sürüyü savuşturmak, uzaktan gelen boyna dalmak, bloklayan ayının arkasına geçmek, zırhlı gergedanı duvara çarptırmak. Her tip kendi küçük bulmacasıdır.

## 3. Detaylı Kurallar

| Düşman | Davranış | Saldırı uyarısı | Karşı hamle | En etkili kahraman |
|---|---|---|---|---|
| **Öküz** | Sürü halinde gelir, düz hücum eder | Toynağıyla yeri eşeler | Yana kaçıp arkadan vur | Raya |
| **Zürafa** | Uzakta durur, boynunu topuz gibi savurur | Boynunu geriye yaylandırır | Zıplayarak içeri gir, bacaklara vur | Suna |
| **Ayı** | Yavaş, bloklar ve yakalar | İki kolunu açar | Arkasına geç veya fırlatılan eşyayla sersemlet | Miko |
| **Gergedan** | Zırhlı, önden hasar almaz | Başını eğer, burnundan duman çıkar | Duvara çarptır, sersemleyince saldır | Bao |

Ortak kurallar:

- Her saldırının **uyarı animasyonu** vardır (tablodaki ipucu). Uyarı, saldırı başlamadan oyuncunun tepki verebileceği kadar uzun olmalıdır. Süre **[TBD]**.
- "En etkili kahraman" bir zorunluluk değil, avantajdır. Her düşman her kahramanla yenilebilir olmalıdır.
- Gergedan önden hasar almaz. Hasar penceresi duvara/sütuna çarpıp sersemlediğinde açılır.
- Öküzler sürü halinde gelir; aynı anda sahnedeki sayı **[TBD]** ve oyuncu sayısına göre ölçeklenmelidir.

### Bölüm sonu: Yüzbaşı Kayaburun

Ayrıntılar `level-01-fener-gecesi.md` içindedir (zırhlı gergedan, yalnızca kendi hücumuyla sütuna çarptığında açık verir).

## 4. Formüller

Belgede sayısal değer yoktur. İskelet:

```
düşman_can        = can_taban(tip) * oyuncu_sayısı_çarpanı(n)
düşman_sayısı     = dalga_taban(dalga) * ölçek(n)        // n = 1 şimdilik; çevrimiçi eşli oyunda 1..4
çarpma_hasarı     = hız_hücum * çarpma_katsayısı(tip)    // duvar/sütun çarpması
sersemleme_süresi = taban_sersemleme(tip)
```

- Oyuncu sayısı ölçeklenmesi **[TBD]**. İlk sürümde n = 1. Çevrimiçi eşli oyun gelince 1-4 oyuncu aynı bölümü oynayabilmelidir.

## 5. Uç Durumlar

- Gergedan duvar/sütun olmayan açık alanda hücum ederse ne olur? (Mekan tasarımı her gergedan karşılaşmasında kullanılabilir duvar sağlamalı.)
- Ayı iki oyuncu tarafından aynı anda kuşatılırsa kimi yakalar?
- Zürafa ekran dışından saldırabilir mi? (Önerilen: hayır, uyarı görülebilir olmalı.)
- Fırlatılan düşman başka bir düşmana çarparsa hasar verir mi? (Bao/Suna etkileşimi, Rüzgar Perdesi.)
- Dört oyuncu aynı Öküz sürüsüne saldırırsa aşırı kolaylaşma / aşırı kalabalık.
- Düşman, oyuncu düşmüş (bayılmış) kahramanı hedef alır mı?
- Düşman oyuncuyu mu, botları mı hedefler? (Öneri: oyuncuya ağırlık verir ama botlara da saldırır, böylece bot ekibin gerçek üyesi gibi hissettirir.) **[TBD]**

## 6. Bağımlılıklar

- **Kahramanlar** (`heroes.md`): hasar, fırlatma, çekme, geri itme mekanikleri.
- **Yapay zeka sistemi:** sürü hücumu, mesafe koruma, blok ve yakalama, hedef seçimi (oyuncu ve 3 bot arasında).
- **Bölüm tasarımı:** duvar, sütun, nehir, fener direği gibi ortam nesneleri.
- **Animasyon:** her saldırı için okunabilir uyarı pozu.

## 7. Ayar Değerleri

| Parametre | Değer |
|---|---|
| Can (tip başına) | [TBD] |
| Hasar (tip başına) | [TBD] |
| Uyarı süresi (tip başına) | [TBD] |
| Sürü büyüklüğü (Öküz), oyuncu sayısı ölçeği | [TBD] |
| Zürafa tutuş mesafesi / Ayı blok yönü | [TBD] |
| Gergedan sersemleme süresi | [TBD] |

Tümü harici veri dosyasında tutulacaktır.

## 8. Kabul Kriterleri

- [ ] Dört düşman tipi tablodaki davranışı sergiler.
- [ ] Her saldırıdan önce görünür uyarı oynar. Uyarıdan sonra tabloda yazan karşı hamle işe yarar.
- [ ] Gergedan önden hasar almaz. Duvara çarpıp sersemleyince hasar alır.
- [ ] Yalnızca temel kombo tuşuna basarak Bölüm 1'in ilerlemesi zordur veya imkansızdır (tasarım hedefi, oyun testiyle doğrulanır).
- [ ] Her kahraman her düşman tipini yenebilir.
- [ ] Tek oyuncuda zorluk makul kalır (oyun testi). Çevrimiçi eşli oyun eklenince 1-4 oyuncuda yeniden test edilir.
