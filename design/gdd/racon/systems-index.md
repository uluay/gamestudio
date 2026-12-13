# Systems Index: RACON — Mahalle Senin mi?

> **Status**: Draft
> **Created**: 2026-12-13
> **Last Updated**: 2026-12-13
> **Source Concept**: design/gdd/racon/game-concept.md

---

## Overview

RACON, 2-5 kişilik, zar ve kart tabanlı bir mahalle ele geçirme masa oyunudur
(32 karelik tahta, 18 sokak). Çekirdek döngü: zar at, ilerle, karenin işlemini yap
(sokak al / kira öde / Kültür Şoku saldırısı yap), bir bölgenin üç sokağını toplayarak
Mahalle Ağası ol. Android'de (telefon + tablet, dinamik ekran) botlara karşı ve
çevrimiçi çok oyunculu oynanır. Sistemler üç gruba ayrılır: kural motoru (1-15),
oyuncu ve bağlantı katmanı (16, 17, 26-28) ve mobil sunum katmanı (18-25). Kural motoru,
`tools/balance-sim/racon_sim.py` ile aynı sonucu veren, çevrimiçi sunucuda da çalışabilecek
saf bir mantık katmanı olarak tasarlanmalıdır. Sayısal değerler `assets/data/racon/*.json`
ve `design/balance/racon-balance-report.md` içindedir.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Veri yükleyici (inferred) | Core | MVP | Kodlandı (GDD yok) | — | — |
| 2 | Zar ve rastgelelik | Core | MVP | Kodlandı (GDD yok) | — | — |
| 3 | Tahta ve hareket | Core | MVP | Kodlandı (GDD yok) | — | — |
| 4 | Para ve banka | Economy | MVP | Kodlandı (GDD yok) | — | 1 |
| 5 | Sokak mülkiyeti ve tekinsizlik | Gameplay | MVP | Kodlandı (GDD yok) | — | 1, 3, 4 |
| 6 | Mahalle Ağası | Gameplay | MVP | Kodlandı (GDD yok) | — | 5 |
| 7 | Kare etkileri | Gameplay | MVP | Kodlandı (GDD yok) | — | 3, 4, 5, 9, 11 |
| 8 | Tur akışı / durum makinesi | Core | MVP | Kodlandı (GDD yok) | — | 2, 3, 7, 10, 11, 15 |
| 9 | Kültür Şoku destesi ve el limiti | Gameplay | MVP | Kodlandı (GDD yok) | — | 1, 2 |
| 10 | Kültür Şoku saldırısı | Gameplay | MVP | Kodlandı (GDD yok) | — | 2, 4, 5, 6, 9, 12 |
| 11 | Dedikodu kartları | Gameplay | MVP | Kodlandı (GDD yok) | — | 1, 2, 3, 4, 5, 9 |
| 12 | Karakter yetenekleri | Gameplay | MVP | Kodlandı (GDD yok) | — | 1 |
| 13 | Takas ve satış | Economy | Vertical Slice | Ertelendi (1 Ağa kuralında takas oyunu bitiriyor) | — | 4, 5, 6 |
| 14 | Oyun kurulumu | Gameplay | MVP | Kodlandı (GDD yok) | — | 1, 2, 9, 12 |
| 15 | Kazanma ve oyun sonu | Gameplay | MVP | Kodlandı (GDD yok) | — | 4, 6 |
| 16 | Kaydet / devam et (inferred) | Persistence | Vertical Slice | Not Started | — | 8 |
| 17 | Yapay zekâ oyuncu (inferred) | Gameplay | MVP (basit), Vertical Slice (zorluk seviyeleri) | Kodlandı (GDD yok) | — | 4, 5, 8, 10 |
| 18 | Mobil arayüz çerçevesi (inferred) | UI | MVP | Kodlandı (GDD yok) | — | 1 |
| 19 | Tahta ve piyon görünümü (inferred) | UI | MVP | Kodlandı (GDD yok) | — | 3, 5, 18 |
| 20 | El, kart ve saldırı ekranı (inferred) | UI | MVP | Kodlandı (GDD yok) | — | 9, 10, 18 |
| 21 | HUD ve takas arayüzü (inferred) | UI | MVP (HUD), Vertical Slice (takas) | Kodlandı (GDD yok) | — | 4, 8, 13, 18 |
| 22 | Ana menü ve ayarlar (inferred) | UI | MVP (temel), Vertical Slice (erişilebilirlik) | Kodlandı (GDD yok) | — | 16, 18 |
| 23 | Ses ve müzik (inferred) | Audio | Alpha | Not Started | — | 8, 10 |
| 24 | Yerelleştirme (inferred) | Meta | Alpha | Not Started | — | 1, 18 |
| 25 | Öğretici (inferred) | Meta | Alpha | Not Started | — | 8, 18 |
| 26 | Çevrimiçi ağ katmanı (inferred) | Networking | Alpha | Not Started | — | 2, 8, 9, 16 |
| 27 | Lobi ve eşleşme (inferred) | Networking | Alpha | Not Started | — | 14, 26 |
| 28 | Bağlantı kopması ve yeniden bağlanma (inferred) | Networking | Alpha | Not Started | — | 16, 26 |

---

## Categories

| Category | Description | Systems |
|----------|-------------|---------|
| **Core** | Her şeyin dayandığı temel | 1, 2, 3, 8 |
| **Gameplay** | Oyunu oyun yapan kurallar | 5, 6, 7, 9, 10, 11, 12, 14, 15, 17 |
| **Economy** | Para ve mülk akışı | 4, 13 |
| **Persistence** | Kayıt ve süreklilik | 16 |
| **UI** | Oyuncuya görünen ekranlar | 18-22 |
| **Audio** | Ses ve müzik | 23 |
| **Meta** | Oyun döngüsü dışı sistemler | 24, 25 |
| **Networking** | Çevrimiçi çok oyunculu | 26, 27, 28 |

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Botlara karşı tam bir oyunu oynamak için gerekli | İlk oynanabilir sürüm | Design FIRST |
| **Vertical Slice** | Kaydet/devam, takas, bot zorlukları, erişilebilirlik | Demo | Design SECOND |
| **Alpha** | Çevrimiçi, ses, yerelleştirme, öğretici | Alpha | Design THIRD |
| **Full Vision** | Cila ve ek içerik | Beta / Yayın | As needed |

---

## Dependency Map

### Foundation Layer (no dependencies)

1. Veri yükleyici — tüm kurallar ve sayılar JSON'dan gelir
2. Zar ve rastgelelik — tohumlu RNG; simülatör ve sunucu aynı sonucu üretmeli
3. Tahta ve hareket — 32 kare, Otogar geçişi, taşıma komutları (Karakol, Dolmuş)
4. Para ve banka — ödeme, zorla satış, iflas (1'e bağlı)

### Core Layer (depends on foundation)

1. Sokak mülkiyeti ve tekinsizlik — depends on: 1, 3, 4
2. Mahalle Ağası — depends on: 5
3. Kültür Şoku destesi — depends on: 1, 2

### Feature Layer (depends on core)

1. Karakter yetenekleri — depends on: 1 (değiştirici sağlayıcı arayüzü; 3, 10, 11 tüketir)
2. Kültür Şoku saldırısı — depends on: 2, 4, 5, 6, 9, 12
3. Dedikodu kartları — depends on: 1, 2, 3, 4, 5, 9
4. Kare etkileri — depends on: 3, 4, 5, 9, 11
5. Kazanma ve oyun sonu — depends on: 4, 6
6. Tur akışı — depends on: 2, 3, 7, 10, 11, 15
7. Oyun kurulumu — depends on: 1, 2, 9, 12
8. Yapay zekâ oyuncu — depends on: 4, 5, 8, 10
9. Takas ve satış — depends on: 4, 5, 6
10. Kaydet / devam et — depends on: 8
11. Çevrimiçi ağ katmanı — depends on: 2, 8, 9, 16
12. Lobi ve eşleşme — depends on: 14, 26
13. Bağlantı kopması ve yeniden bağlanma — depends on: 16, 26

### Presentation Layer (depends on features)

1. Mobil arayüz çerçevesi — depends on: 1
2. Tahta ve piyon görünümü — depends on: 3, 5, 18
3. El, kart ve saldırı ekranı — depends on: 9, 10, 18
4. HUD ve takas arayüzü — depends on: 4, 8, 13, 18
5. Ana menü ve ayarlar — depends on: 16, 18

### Polish Layer (depends on everything)

1. Ses ve müzik — depends on: 8, 10
2. Yerelleştirme — depends on: 1, 18
3. Öğretici — depends on: 8, 18

---

## Recommended Design Order

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | Veri yükleyici | MVP | Foundation | technical-director, game-designer | S |
| 2 | Zar ve rastgelelik | MVP | Foundation | systems-designer | S |
| 3 | Tahta ve hareket | MVP | Foundation | game-designer | M |
| 4 | Para ve banka | MVP | Foundation | economy-designer | S |
| 5 | Sokak mülkiyeti ve tekinsizlik | MVP | Core | systems-designer | M |
| 6 | Mahalle Ağası | MVP | Core | game-designer | S |
| 7 | Kültür Şoku destesi | MVP | Core | game-designer | S |
| 8 | Karakter yetenekleri | MVP | Feature | systems-designer | M |
| 9 | Kültür Şoku saldırısı | MVP | Feature | systems-designer | L |
| 10 | Dedikodu kartları | MVP | Feature | game-designer | M |
| 11 | Kare etkileri | MVP | Feature | game-designer | S |
| 12 | Kazanma ve oyun sonu | MVP | Feature | game-designer | S |
| 13 | Tur akışı / durum makinesi | MVP | Feature | lead-programmer, game-designer | L |
| 14 | Oyun kurulumu | MVP | Feature | game-designer | S |
| 15 | Yapay zekâ oyuncu | MVP | Feature | ai-programmer | L |
| 16 | Mobil arayüz çerçevesi | MVP | Presentation | ux-designer | M |
| 17 | Tahta ve piyon görünümü | MVP | Presentation | ux-designer, art-director | M |
| 18 | El, kart ve saldırı ekranı | MVP | Presentation | ux-designer | M |
| 19 | HUD ve takas arayüzü | MVP / VS | Presentation | ux-designer | M |
| 20 | Ana menü ve ayarlar | MVP / VS | Presentation | ux-designer, accessibility-specialist | S |
| 21 | Takas ve satış | Vertical Slice | Feature | economy-designer | M |
| 22 | Kaydet / devam et | Vertical Slice | Feature | lead-programmer | M |
| 23 | Çevrimiçi ağ katmanı | Alpha | Feature | network-programmer | L |
| 24 | Lobi ve eşleşme | Alpha | Feature | network-programmer | M |
| 25 | Bağlantı kopması ve yeniden bağlanma | Alpha | Feature | network-programmer | M |
| 26 | Ses ve müzik | Alpha | Polish | audio-director | S |
| 27 | Yerelleştirme | Alpha | Polish | localization-lead | S |
| 28 | Öğretici | Alpha | Polish | ux-designer | M |

---

## Circular Dependencies

- **Saldırı (10) ↔ Karakter yetenekleri (12):** saldırı bonusu yeteneklerden gelir,
  yetenekler saldırıyı değiştirir. Çözüm: yetenekler "değiştirici sağlayıcı" arayüzü
  olarak tasarlanır (bkz. Nermin: zar, Cano/Berkcan: kart, Rıza: savunma, Şükriye:
  rakip kartı); 10 ile birlikte yazılır.
- **Kare etkileri (7) ↔ Dedikodu (11):** Dedikodu karesi kart çeker, kartlar oyuncuyu
  Karakol/Dolmuş'a taşır. Çözüm: taşıma komutları Tahta'da (3); 7 ve 11 bu komutları çağırır.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| Kural motoru paylaşımı (8, 26) | Technical | Aynı kurallar botla oynarken istemcide, çevrimiçide sunucuda çalışmalı ve simülatörle aynı sonucu vermeli | MVP öncesi ADR; saf mantık katmanı; simülatörle parite testleri |
| Çevrimiçi ağ katmanı (26-28) | Technical / Scope | Gizli kart eli, sunucu otoritesi, kopma durumları kapsamı büyütür | Alpha'ya ertelendi; MVP'de komut/olay modeliyle hazırlık |
| Yapay zekâ oyuncu (17) | Design | Simülatör botu sezgisel; telefonda eğlenceli zorluk ve hızlı sıra gerekir | Önce basit bot, oyun testiyle seviyele; simülatör botu temel |
| Saldırı (10) | Design | Dengeyi en çok etkileyen sistem; zar şansı ile bonuslar arasındaki denge | Denge raporu değerleri; her değişiklikten sonra simülatör |
| Karakter yetenekleri (12) | Design | Şükriye'nin yeni yeteneği dokümandan sapma, onay bekliyor | GDD'de açıkça onaylatılır |
| Mobil arayüz (18) | Technical | Çok farklı ekran boyutu/oranı, çentik, yön | Anchor/container, güvenli alan, gerçek cihaz testi |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 28 |
| Design docs started | 0 |
| Design docs reviewed | 0 |
| Design docs approved | 0 |
| MVP systems designed | 0/20 |
| Vertical Slice systems designed | 0/2 (+ 17, 21, 22 için ek parçalar) |

---

## Next Steps

> **2026-12-13:** MVP kuralları, bot ve temel mobil arayüz kodlandı (`src/core`, `src/ui`), GDD'ler
> henüz yazılmadı. Çalıştırma: `docs/racon-calistirma.md`.

- [ ] Bu sistem listesini onayla
- [ ] MVP sistemlerini sırayla tasarla (`/design-system [sistem]`)
- [ ] Her GDD için `/design-review` çalıştır
- [ ] Kural motoru paylaşımı için ADR yaz (`/architecture-decision`)
- [ ] MVP GDD'leri bitince `/gate-check pre-production`
- [ ] En riskli sistemi erken prototiple (`/prototype`)
