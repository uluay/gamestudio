# GDD: Bölüm 1 — Fener Gecesi

*Oluşturulma: 2026-12-13 · Durum: Taslak · Kaynak: Dört Pençe belgesi*

---

## 1. Genel Bakış

Bölümün hedefi, **Fener Şenliği'ni basan birlikten önce çan kulesine ulaşmaktır.** Hedef süre **10-12 dakika**. Bölüm dört bölge ve bir bölüm sonu düşmanından oluşur. İlk bölge öğreticidir.

## 2. Oyuncu Fantezisi

Bir şenlik gecesini kurtarmak: kalabalık sokaklardan, çatılardan, taş köprüden geçip çanı son anda savunmak. Dövüşün temposunu öğrenmek, her bölgede yeni bir fikirle karşılaşmak ve sonunda Kayaburun'u kendi hücumuyla yenmek.

## 3. Detaylı Kurallar

### 3.1 Açılış (sahne)

Vadi üç aydır yağmur görmemiştir. Köylüler çanın bu gece çalınacağı şenliğe hazırlanır. Miko kalabalıkta bir öküz çavuşun kesesini aşırır ve içinden birliğin baskın planı çıkar. Tam o sırada çavuş, Bao'nun dükkanının duvarını yıkarak içeri dalar.

> Bao (önündeki yarım kaseye bakarak): "Bunu bitirmeme izin verecektiniz."

### 3.2 Bölgeler

| # | Bölge | Düşmanlar | Mekanik / amaç |
|---|---|---|---|
| 1 | **Erişte dükkanı ve pazar** (öğretici) | Öküz sürüleri | Temel kombo, fırlatma, yerden eşya alma. Raya, eski arena arkadaşlarını tanıyınca kavgaya katılır. |
| 2 | **Fener Sokağı** | Zürafalar | Zürafalar çatılardaki fenerleri söndürür ve yukarıdan saldırır. Yanan fener direkleri devrilerek silah olur. Suna gökten iner: *"Size barajı söylemiştim."* |
| 3 | **Taş Köprü** | Ayılar, ilk Gergedan er | Ayılar köprüyü tutar. Dar alanda düşmanları nehre atmak mümkündür. Köprünün sonunda ilk gergedan er **duvara çarptırma** mekaniğini öğretir. |
| 4 | **Çan Meydanı** | Öküz dalgaları, sonra boss | Öküzler çanı halatlarla indirmeye çalışır. Oyuncu dalgaları savuştururken **halatları korur**. Dalgalar bitince bölüm sonu düşmanı gelir. |

Kahraman katılımı: Bao ve Miko bölge 1'de oyundadır, Raya bölge 1 sonunda, Suna bölge 2'de katılır. Oyuncu bir kahramanı yönetir, diğer üçü bot olarak hikayedeki giriş noktalarında ekibe katılır (bkz. `heroes.md` 3.4). Oyuncu başta Raya ya da Suna'yı seçtiyse giriş sırasının nasıl çalışacağı **[TBD]**. Henüz katılmamış kahramana geçilemez.

### 3.3 Bölüm sonu: Yüzbaşı Kayaburun

Zırhlı bir gergedandır. **Yalnızca kendi hücumuyla bir sütuna çarptığında açık verir.**

| Aşama | Davranış | Oyuncunun yapması gereken |
|---|---|---|
| 1. **Zırh** | Meydanı baştan başa hücumla geçer. | Onu taş sütunlara yönlendirmek. **Üç çarpmada** zırhı dökülür. |
| 2. **Gürz** | Halata bağlı bir tokmağı savurur ve yardıma öküz çağırır. | Tokmak yere saplandığında saldırı fırsatı doğar. Çağrılan öküzlerle ilgilenmek. |
| 3. **Öfke** | Sütunlar yıkılmıştır. **Ardı ardına üç hücum** yapar. | Son hücumda çanın önüne çekilirse kafasını çana vurur ve sersemler. |

### 3.4 Kapanış (sahne)

Çan bir kez çalar ve ilk damlalar düşer. Ama Kayaburun'un kafa darbesi çanı çatlatmıştır ve yağmur hemen kesilir. Çanı onaracak usta, barajın ardındaki **maden kasabasında tutsaktır.** Uzakta Demirboynuz'un silueti görünür. Dört kahraman birbirine pek güvenmeden yola çıkar. Bao yanına erişte almayı unutmaz.

**Sıradaki bölüm:** Maden Yolu.

## 4. Formüller

```
bölüm_süresi_hedef = 10..12 dk
bölge_süresi       ≈ bölge_ağırlık * bölüm_süresi_hedef   // ağırlıklar [TBD]
boss_zırh_eşiği    = 3 sütun çarpması (Aşama 1)
boss_son_hücum     = 3 ardışık hücum (Aşama 3)
```

Bölge başına dalga sayısı, düşman sayıları ve süre dağılımı **[TBD]**.

## 5. Uç Durumlar

- Çan Meydanı: halat korumada halatlar kopar/iner ve oyuncu başarısız olursa ne olur? (Hemen yenilgi mi, boss zorlaşır mı?) **[TBD]**
- Kayaburun sütunlara çarpmadan hücum eder ve oyuncular onu sütunlara yönlendiremezse (ör. oyuncu sayısı 1)?
- Aşama 3: sütunlar yıkıkken çan konumu tek. Çevrimiçi eşli oyunda birden fazla oyuncu aynı anda çanın önüne geçerse? (Sonraki aşama.)
- Oyuncu uygulamayı arka plana alır ya da arama gelirse: oyun otomatik duraklar, devam edince kaldığı yerden sürer.
- Oyuncu seçiminde Raya/Suna'yı seçmeyen takımlar için hikaye katılımı (karakter tanıtım sahneleri).
- Yeni kahramanların ortada "katılması" öğretici akışı, 4 kişiyle başlayan oyunda atlanır mı? **[TBD]**
- Çevrimiçi eşli oyun gelince bölüm süresi 1 ve 4 oyuncuda aynı kalmalı mı? (Sonraki aşama.)

## 6. Bağımlılıklar

- `heroes.md` (kahraman yetenekleri, ikili hareketler)
- `enemies.md` (Öküz, Zürafa, Ayı, Gergedan)
- Mekan nesneleri: yanan fener direkleri (silah), nehir (atılan düşman), köprü (dar alan), taş sütunlar, çan halatları
- Sahne/diyalog sistemi (açılış, kapanış, kısa replikler)
- Sonraki bölüm: Maden Yolu (kapsam dışı)

## 7. Ayar Değerleri

| Parametre | Değer |
|---|---|
| Hedef süre | 10-12 dk |
| Boss zırh çarpma sayısı | 3 |
| Boss Öfke aşaması hücum sayısı | 3 |
| Dalga sayıları, düşman sayıları | [TBD] |
| Boss canı, hasar, çağırılan öküz sayısı | [TBD] |
| Halat sağlığı (Çan Meydanı) | [TBD] |

## 8. Kabul Kriterleri

- [ ] Dört bölge sırayla oynanır ve her biri tablodaki düşman ve mekaniği içerir.
- [ ] Öğretici bölümü oyuncuya temel kombo, fırlatma ve yerden eşya almayı öğretir.
- [ ] Fener direkleri silah olarak kullanılabilir. Köprüde düşmanlar nehre atılabilir.
- [ ] İlk gergedan er duvara çarptırma mekaniğini öğretir.
- [ ] Çan Meydanı'nda halat koruma çalışır.
- [ ] Kayaburun'un üç aşaması tarif edildiği gibi oynanır ve yalnızca sütun/çan çarpmasıyla açık verir.
- [ ] Ortalama oyun süresi 10-12 dakikadır (oyun testi).
- [ ] Açılış ve kapanış sahneleri oynar. Bölüm sonunda Maden Yolu'na geçiş yapılır.
