# Systems Index: Dört Pençe

> **Status**: Draft (kullanıcı onaylı sistem listesi, bağımlılıklar ve öncelikler)
> **Created**: 2026-12-13
> **Last Updated**: 2026-12-13
> **Source Concept**: design/gdd/dort-psence-game-concept.md
> (Not: `design/gdd/game-concept.md` Live Wire adlı başka bir oyuna aittir.)

---

## Overview

Dört Pençe, Android için tek oyunculu 2.5D yana kaydırmalı beat 'em up'tır. Oyuncu bir kahraman seçer, istediği an ekipteki başka bir kahramana geçebilir, diğer üçü bot olarak savaşır. Çekirdek döngü: sürüyü oku, uyarıya karşılık ver, doğru kahramanla karşı hamleyi uygula, süper çubuğunu doldur. Girdi, simülasyondan ayrıdır ve oyuncu ile botlar aynı eylem arayüzünü kullanır, böylece çevrimiçi eşli oyun sonradan eklenebilir.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Girdi (dokunmatik) | Core | MVP | Implemented (cihazda test edilmedi) | design/gdd/touch-controls.md, hero-action-interface.md | — |
| 2 | Kahraman eylem arayüzü (inferred) | Core | MVP | Implemented | design/gdd/hero-action-interface.md | — |
| 3 | Veri yapılandırması (inferred) | Core | MVP | Implemented | design/gdd/data-config.md | — |
| 4 | 2.5D hareket alanı ve kamera (inferred) | Core | MVP | Implemented (sabit kamera) | design/gdd/mvp-combat-core.md 3.1 | — |
| 5 | Kayıt/ilerleme (inferred) | Persistence | Alpha | Not Started | — | — |
| 6 | Karakter hareketi (yürü, zıpla, dash) | Gameplay | MVP | Implemented | design/gdd/mvp-combat-core.md 3.2 | 2, 4 |
| 7 | Dövüş ve hasar | Gameplay | MVP | Implemented | design/gdd/mvp-combat-core.md 3.3 | 2, 3, 4, 6 |
| 8 | Yakala/fırlat/eşya | Gameplay | MVP | Implemented | design/gdd/mvp-combat-core.md 3.4 | 6, 7 |
| 9 | Özel hareketler | Gameplay | MVP | Implemented (yalnızca Bao) | design/gdd/mvp-combat-core.md 3.5 | 7, 3 |
| 10 | Süper saldırı ve ortak çubuk | Gameplay | Vertical Slice | Kısmen tasarlandı | design/gdd/heroes.md | 7, 9, 3 |
| 11 | Kahraman geçişi | Gameplay | Vertical Slice | Kısmen tasarlandı | design/gdd/heroes.md | 2, 13 |
| 12 | Düşman yapay zekası | Gameplay | MVP | Implemented (Öküz, Gergedan) | design/gdd/mvp-combat-core.md 3.6 | 2, 4, 6, 7 |
| 13 | Bot yoldaş yapay zekası | Gameplay | Vertical Slice | Kısmen tasarlandı | design/gdd/heroes.md | 2, 6, 7, 9 |
| 14 | Çevre etkileşimi (inferred) | Gameplay | MVP | Implemented (duvar çarpması) | design/gdd/mvp-combat-core.md 3.6 | 4, 7, 8 |
| 15 | Düşme/canlanma (inferred) | Gameplay | Vertical Slice | Not Started | — | 7, 11 |
| 16 | İkili hareketler | Gameplay | Vertical Slice | Kısmen tasarlandı | design/gdd/heroes.md | 6, 8, 9 |
| 17 | Boss sistemi | Gameplay | Vertical Slice | Kısmen tasarlandı | design/gdd/level-01-fener-gecesi.md | 7, 12, 14 |
| 18 | Bölüm/dalga akışı | Gameplay | Vertical Slice | Kısmen tasarlandı | design/gdd/level-01-fener-gecesi.md | 4, 12, 14, 17 |
| 19 | Sahne/diyalog | Narrative | Vertical Slice | Not Started | — | 4, 18 |
| 20 | Animasyon sistemi (inferred) | Core | MVP | Yer tutucu (renk/durum) | — | 6, 7 |
| 21 | HUD | UI | MVP | Minimum HUD | design/gdd/mvp-combat-core.md 3.7 | 7, 10, 11 |
| 22 | Menüler ve kahraman seçimi | UI | Vertical Slice | Not Started | — | 5, 11 |
| 23 | Ses (müzik/efekt) (inferred) | Audio | Alpha | Not Started | — | 7 |
| 24 | Vuruş hissi ve VFX (inferred) | Gameplay | Alpha | Not Started | — | 7, 20 |
| 25 | Öğretici | Meta | Vertical Slice | Kısmen tasarlandı | design/gdd/level-01-fener-gecesi.md | 1, 18 |
| 26 | Ayarlar ve erişilebilirlik (inferred) | Meta | Alpha | Not Started | — | 1, 5, 21 |
| 27 | Yerelleştirme (inferred) | Meta | Alpha | Not Started | — | 19, 21 |
| 28 | Çevrimiçi eşli oyun | Meta | Full Vision | Not Started | — | 2, 18 |

**Sistem 4 notu:** Kamera ve oyun alanı, sağdaki tuş şeridi (ekran genişliğinin en çok %22'si) kapatmayacak şekilde tasarlanacak. Bkz. `touch-controls.md` 3.6.

**MVP kapsamı (küçültülmüş):** tek kahraman (Bao), iki düşman tipi (Öküz + Gergedan), temel hareket, dövüş, yakala/fırlat, duvara çarptırma. Geçiş, botlar, süper, boss ve tam bölüm Vertical Slice'ta.

---

## Categories

| Category | Description |
|----------|-------------|
| **Core** | Eylem arayüzü, girdi, veri, kamera, animasyon |
| **Gameplay** | Hareket, dövüş, yetenekler, AI, bölüm akışı |
| **Persistence** | Kayıt, ayarlar |
| **UI** | HUD, menüler |
| **Audio** | Ses |
| **Narrative** | Sahne/diyalog |
| **Meta** | Öğretici, erişilebilirlik, yerelleştirme, çevrimiçi |

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Bao + Öküz + Gergedan ile "dövüş eğlenceli mi?" sorusuna cevap verir | İlk oynanabilir prototip | Önce tasarla |
| **Vertical Slice** | Bölüm 1 tam: 4 kahraman, geçiş, botlar, süper, boss, sahneler | Dikey dilim | İkinci |
| **Alpha** | Ses, vuruş hissi, ayarlar, yerelleştirme, kayıt | Alpha | Üçüncü |
| **Full Vision** | Çevrimiçi eşli oyun | Beta/yayın sonrası | İhtiyaç olunca |

---

## Dependency Map

### Foundation Layer (no dependencies)

1. Girdi (dokunmatik): tek girdi kaynağı, eylem akışı üretir
2. Kahraman eylem arayüzü: oyuncu ve botların ortak sözleşmesi, çevrimiçi hazırlığın temeli
3. Veri yapılandırması: tüm denge değerleri harici dosyada
4. 2.5D hareket alanı ve kamera: şeritler, derinlik, kamera kilidi
5. Kayıt/ilerleme

### Core Layer (depends on foundation)

1. Karakter hareketi: 2, 4
2. Dövüş ve hasar: 2, 3, 4, 6
3. Yakala/fırlat/eşya: 6, 7
4. Özel hareketler: 7, 3
5. Süper saldırı ve ortak çubuk: 7, 9, 3
6. Düşman yapay zekası: 2, 4, 6, 7
7. Bot yoldaş yapay zekası: 2, 6, 7, 9
8. Kahraman geçişi: 2, 13
9. Çevre etkileşimi: 4, 7, 8
10. Düşme/canlanma: 7, 11
11. Animasyon sistemi: 6, 7

### Feature Layer (depends on core)

1. İkili hareketler: 6, 8, 9
2. Boss sistemi: 7, 12, 14
3. Bölüm/dalga akışı: 4, 12, 14, 17
4. Sahne/diyalog: 4, 18

### Presentation Layer (depends on features)

1. HUD: 7, 10, 11
2. Menüler ve kahraman seçimi: 5, 11
3. Ses: 7
4. Vuruş hissi ve VFX: 7, 20

### Polish Layer (depends on everything)

1. Öğretici: 1, 18
2. Ayarlar ve erişilebilirlik: 1, 5, 21
3. Yerelleştirme: 19, 21
4. Çevrimiçi eşli oyun: 2, 18

---

## Recommended Design Order

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | 2 Kahraman eylem arayüzü | MVP | Foundation | lead-programmer, game-designer | M |
| 2 | 3 Veri yapılandırması | MVP | Foundation | systems-designer | S |
| 3 | 7 Dövüş ve hasar | MVP | Core | game-designer, systems-designer | L |
| 4 | 4 2.5D alan ve kamera | MVP | Foundation | game-designer, gameplay-programmer | M |
| 5 | 6 Karakter hareketi | MVP | Core | game-designer | M |
| 6 | 8 Yakala/fırlat/eşya | MVP | Core | game-designer | M |
| 7 | 12 Düşman yapay zekası | MVP | Core | ai-programmer, game-designer | L |
| 8 | 9 Özel hareketler | MVP | Core | systems-designer | M |
| 9 | 14 Çevre etkileşimi | MVP | Core | level-designer | M |
| 10 | 20 Animasyon sistemi | MVP | Core | technical-artist | M |
| 11 | 21 HUD | MVP | Presentation | ux-designer, ui-programmer | M |
| 12 | 13 Bot yoldaş AI | Vertical Slice | Core | ai-programmer | L |
| 13 | 11 Kahraman geçişi | Vertical Slice | Core | game-designer | M |
| 14 | 10 Süper ve ortak çubuk | Vertical Slice | Core | systems-designer | M |
| 15 | 15 Düşme/canlanma | Vertical Slice | Core | game-designer | S |
| 16 | 16 İkili hareketler | Vertical Slice | Feature | game-designer | M |
| 17 | 17 Boss sistemi | Vertical Slice | Feature | game-designer, ai-programmer | L |
| 18 | 18 Bölüm/dalga akışı | Vertical Slice | Feature | level-designer | M |
| 19 | 19 Sahne/diyalog | Vertical Slice | Feature | narrative-director, writer | M |
| 20 | 22 Menüler/kahraman seçimi | Vertical Slice | Presentation | ux-designer | M |
| 21 | 25 Öğretici | Vertical Slice | Polish | ux-designer, level-designer | M |
| 22+ | 5, 23, 24, 26, 27, 28 | Alpha / Full Vision | Çeşitli | ilgili uzmanlar | S-M |

Kısmen tasarlanmış sistemlerin (1, 6, 9-13, 16-18, 25) GDD'leri mevcut bölümleri `/design-system` ile 8 bölümlük standarda tamamlanacaktır (sayısal değerler, formüller, güvenli aralıklar, bağımlılıkların çift yönlülüğü).

---

## Circular Dependencies

- **Kahraman geçişi (11) <-> Bot yoldaş AI (13):** geçişte oyuncunun bıraktığı kahramanın eylemini bot devralır. Çözüm: ikisi de **Kahraman eylem arayüzü (2)** sözleşmesine dayanır. Geçiş yalnızca "bu kahramanın girdi kaynağını oyuncudan bota çevir" der, bot aynı arayüzü kullanır. 2 numaralı sistem önce tasarlanır.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| 2 Kahraman eylem arayüzü | Technical | Yanlış tasarlanırsa geçiş, bot ve çevrimiçi eşli oyun yeniden yazılır | İlk ADR ve erken prototip |
| 7 Dövüş ve hasar | Design/Technical | Tüm kahramanların hissini belirler, 4 kahramanın dengesi zor | MVP'de Bao + Öküz ile prototip |
| 1 / 6 Dokunmatik girdi ve dash | Design | Dokunmatik "his" masa başında test edilemez, kazara dash/yanlış basma | Cihazda prototip (`/prototype`) |
| 11 Kahraman geçişi | Design | "Saldır, geç, saldır" ile zayıf yanları atlatma | Geçiş bekleme süresi ve dokunulmazlık değerleri, oyun testi |
| 13 Bot yoldaş AI | Design/Scope | Oyuncuyu gölgelemeyen, rolüne uygun bot, 3 farklı davranış | Basit rol bazlı durum makinesi ile başla |
| Android performansı | Technical | 4 kahraman + sürüler + 2.5D, orta segment cihaz | Erken profil, düşük cihazda ölçüm |
| 12 Düşman AI (sürü) | Technical | Çok düşmanla AI maliyeti | Sürü sayısı sınırı, kümeleme |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 28 |
| Design docs started (kısmen) | 11 (1, 6, 9, 10, 11, 12, 13, 16, 17, 18, 25) + 8 MVP sistemi tam GDD (2, 3, 4, 6, 7, 8, 9, 12, 14, 21 min.) |
| Design docs reviewed | 0 |
| Design docs approved | 0 |
| MVP systems designed | 12/12 GDD yazıldı (cihazda doğrulanmadı) |
| MVP systems implemented | 11/12 (20 Animasyon yer tutucu) |
| Vertical Slice systems designed | 0/10 (kısmen: 10, 11, 13, 16, 17, 18, 25) |

---

## Next Steps

- [x] Sistem listesi, bağımlılıklar ve öncelikler onaylandı
- [ ] Sıradaki GDD: 2 Kahraman eylem arayüzü, sonra 3 ve 7 (`/design-system`)
- [ ] Mevcut kısmi GDD'leri 8 bölüm standardına tamamla ve `/design-review` çalıştır
- [ ] Yüksek riskli çekirdeği prototiple: Bao + Öküz, dokunmatik joystick, dash (`/prototype`)
- [ ] ADR: girdi akışı, eylem arayüzü, bot ve çevrimiçi hazırlık (`/architecture-decision`)
- [ ] `/gate-check pre-production`, MVP sistemleri tasarlanınca
