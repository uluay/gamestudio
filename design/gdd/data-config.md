# GDD: Veri Yapılandırması (sistem 3)

*Oluşturulma: 2026-12-13 · Durum: Taslak (uygulandı)*
*Uygulama: `src/core/game_data.gd`, veriler `assets/data/*.json`, testler `tests/unit/test_game_data.gd`.*

---

## 1. Genel Bakış

Oyun değerlerinin (hız, hasar, süre, boyut) hiçbiri kodda yazılı değildir. Hepsi `assets/data/` altındaki JSON dosyalarında durur. `GameData` açılışta dosyaları yükler ve şemayı doğrular. Simülasyon, değerleri kurucusuna verilen sözlükten okur (bağımlılık enjeksiyonu), böylece testler istediği değerleri verebilir.

## 2. Oyuncu Fantezisi

Oyuncuya doğrudan görünmez. Tasarımcı için: tek bir sayıyı değiştirip oyunu yeniden başlatarak denemek. Dengeleme, kod derlemeden yapılır.

## 3. Detaylı Kurallar

| Dosya | İçerik |
|---|---|
| `combat.json` | Adım hızı, alan sınırları, yerçekimi, şerit toleransı, yakalama/fırlatma/duvar çarpması, kahraman sersemlemesi, temas ölçüleri |
| `heroes.json` | Kahraman tanımları (`bao`): can, hızlar, zıplama, dash, kombo aşamaları, toparlanma, hava saldırısı, özel hareket |
| `enemies.json` | Düşman tanımları (`ox`, `rhino`): can, zırh, hızlar, uyarı/hücum/toparlanma süreleri, hasarlar |
| `input.json` | Joystick yarıçap/ölü bölge (dp), dash algılama, tuş yerleşimi (dp), arayüz ölçeği |
| `encounter_mvp.json` | MVP karşılaşması: kahraman ve düşman başlangıç konumları |

Kurallar:
- Yeni kahraman/düşman eklemek = JSON'a girdi eklemek (aynı şema). Yeni bir alan gerekiyorsa şema (`GameData.validate`) ve testler güncellenir.
- Dosya adları `snake_case`, anahtarlar `snake_case`, süreler saniye, mesafeler simülasyon birimi (1 birim = 0,01 m), ekran değerleri dp.
- `_note` ile başlayan anahtarlar insan notudur, yok sayılır.
- Yükleme hatası (eksik dosya, bozuk JSON) `push_error` verir ve boş sözlük döner. Ana sahne bu durumda başlamaz ve hatayı kaydeder.

## 4. Formüller

Veri dosyalarının kendi formülü yoktur. Her değerin kaynağı formülü ilgili GDD'dedir (`mvp-combat-core.md` 4, `hero-action-interface.md` 4). Doğrulama kuralları:

```
geçerli(veri) = tüm FILES yüklendi AND her zorunlu anahtar var AND combo boş değil
                AND her spawn.kind ∈ enemies
```
**Örnek:** `combat.json`'dan `gravity` silinirse `validate` → `["combat.json: missing 'gravity'"]`.

## 5. Uç Durumlar

| Durum | Ne olur |
|---|---|
| Dosya yok | `push_error`, `load_all` boş sözlük döner, oyun başlamaz |
| Bozuk JSON | Aynı: `push_error`, boş sözlük |
| Zorunlu anahtar eksik | `validate` hata listesi döner, ana sahne hataları kaydeder ve başlamaz |
| Bilinmeyen düşman türü karşılaşmada | `validate` hatası |
| Boş `combo` dizisi | `validate` hatası |
| Sayı yerine metin | Tür doğrulaması yok (MVP). Simülasyon başlamadan hata verir. Şema türleri sonraki iterasyonda eklenecek |
| Aralık dışı değer (ör. negatif hız) | MVP'de doğrulanmaz. Güvenli aralıklar GDD'lerde, otomatik kontrol sonraya |

## 6. Dependencies

- Tüketenler: `mvp-combat-core.md` (combat/heroes/enemies), `hero-action-interface.md` ve `touch-controls.md` (input), Bölüm akışı (18) ve Düşman AI (12) için karşılaşma verisi.
- ADR-0001 (değerler koda gömülmez), `coding-standards.md` (veri odaklı kural).

## 7. Tuning Knobs

Bu sistem bir ayar kaynağıdır. Kendi ayarı yoktur. Değerlerin güvenli aralıkları ilgili GDD'lerin 7. bölümünde.

## 8. Acceptance Criteria

- [ ] Tüm veri dosyaları yüklenir ve `validate` boş döner (`test_all_data_files_load_and_validate`).
- [ ] Eksik anahtar ve bilinmeyen düşman türü hata olarak bildirilir (`test_validate_reports_*`).
- [ ] Eksik dizin boş sözlük döner (`test_missing_directory_returns_empty`).
- [ ] Simülasyon ve arayüz kodunda gameplay sayısı yoktur (kod incelemesi, `grep` ile tarama yapılabilir).
