# Sprint 01: MVP Birinci Oynanabilir

*Oluşturulma: 2026-12-13 · Hedef: Telefonda oynanan "Bao + 3 Öküz + 1 Gergedan" savaşı*

## Sprint Hedefi
Cihazda oynanıp "dövüş eğlenceli mi, tuşlar rahat mı?" sorusuna cevap verecek ilk oynanabilir sürüm.

## Yapıldı (bu oturumda)
| # | İş | Kanıt |
|---|---|---|
| 1 | Godot 4.6 projesi, dizin düzeni, GUT | `project.godot`, `addons/gut`, ADR-0002 |
| 2 | Niyet arayüzü, kontrol eşlemesi, dash algılama (sistem 1, 2) | `src/core/`, `tests/unit/test_dash_detector.gd`, `test_control_assignment.gd`, `test_touch_input.gd` |
| 3 | Veri yapılandırması (sistem 3) | `assets/data/*.json`, `test_game_data.gd` |
| 4 | Savaş simülasyonu: hareket, dövüş, yakala/fırlat, Göbek Darbesi, Öküz, Gergedan, duvar çarpması (sistemler 6, 7, 8, 9, 12, 14) | `src/core/battle_sim.gd`, `test_battle_sim.gd` |
| 5 | Kamera kuralı, dokunmatik yerleşim (sistem 4, 1) | `camera_rules.gd`, `touch_layout.gd`, testleri |
| 6 | Sunum: yer tutucu 3B arena, HUD, dokunmatik kontrol, ana sahne (sistem 21 minimum, 20 yer tutucu) | `src/gameplay/`, `src/ui/` |
| 7 | GDD: `mvp-combat-core`, `hero-action-interface`, `data-config` | `design/gdd/` |
| 8 | Android export şablonu (denenmedi) ve rehber | `tools/export_presets.android.example.cfg`, `docs/BUILD-AND-RUN.md` |

Test durumu: **60/60 geçiyor** (GUT 9.6.1, Godot 4.6 başsız).

## Kalan (senin makinende / cihazda)
| # | İş | Neden |
|---|---|---|
| A | Android export şablonlarını kur, APK üret, telefona yükle | Bu ortamda SDK/şablon yok, export denenemedi |
| B | Cihazda 15 dk el testi: joystick, dash, tuş boyutları, kamera, Gergedan adaleti, savaş süresi | Dokunmatik "his" masa başında ölçülemez |
| C | Şablondaki paket adını (`com.example.dortpence`) gerçek ada çevir | Yer tutucu |
| D | Orta segment cihazda kare hızı ölçümü (hedef 60 fps), sonucu ADR-0002'ye yaz | Performans bütçesi doğrulanmadı |

## Sonraki sprint adayları (Vertical Slice)
Bot AI (13), Kahraman geçişi (11), Süper ve ortak çubuk (10), Düşme/canlanma (15), Raya/Suna/Miko, diğer düşmanlar, boss (17), bölüm akışı (18), sahne/diyalog (19), kaydırmalı kamera, Tripo modellerinin içe aktarımı ve animasyon (20).

## Riskler
- Dokunmatik his, GDD'lerin tahminlerinden farklı çıkabilir (tuş boyutu, dash penceresi).
- Gergedan'dan şerit değiştirerek kaçmak çok kolay olabilir (hesap: 0,28 s yeter, uyarı 0,7 s).
- Yer tutucu sunumda okunabilirlik, modeller ve animasyon gelince yeniden değerlendirilecek.
