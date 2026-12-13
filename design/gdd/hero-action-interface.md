# GDD: Kahraman Eylem Arayüzü (sistem 2)

*Oluşturulma: 2026-12-13 · Durum: Taslak (uygulandı) · Mimari: `docs/architecture/adr-0001-intent-based-input-and-hero-action-interface.md`*
*Uygulama: `src/core/intent.gd`, `intent_source.gd`, `control_assignment.gd`, `scripted_intent_source.gd`, `dash_detector.gd`.*

---

## 1. Genel Bakış

Bir kahramanı yöneten her şey (oyuncu girdisi, bot, ileride çevrimiçi oyuncu, tekrar oynatma) her simülasyon adımında kahraman başına bir **Niyet (Intent)** üretir. Simülasyon yalnızca niyetleri görür. Hangi kaynağın kahramanı yönettiği `ControlAssignment` tablosunda tutulur ve çalışma anında değişebilir (kahraman geçişi).

## 2. Oyuncu Fantezisi

Oyuncu kahraman değiştirdiğinde hiçbir şey kopmaz: bırakılan kahraman başladığı hamleyi bitirir, sonra botun kararıyla devam eder. Oyuncu kendi kahramanıyla ekibin "hep aynı" savaşında olduğunu hisseder.

## 3. Detaylı Kurallar

### 3.1 Niyet alanları
| Alan | Tür | Anlam |
|---|---|---|
| `move` | Vector2 | Hareket isteği, uzunluk ≤ 1. Ölü bölge ve eğri kaynakta uygulanmıştır |
| `dash` | -1/0/1 | Dash tetiklendiği adımda ±1 |
| `attack`, `jump`, `grab`, `special`, `super_attack` | bool | Yalnızca tuşa basıldığı adımda (kenar) true |

### 3.2 Kurallar
- Kaynak, **adım başına bir kez** çağrılır: `get_intent(hero_id, tick)`. Döndürdüğü nesne bir sonraki çağrıya kadar geçerlidir (yeniden kullanılır).
- Basılı tutma durumu kaynakta tutulur. Dokunma kenar olayları adımlar arasında **kaybolmaz** (bir sonraki adıma kadar bekler).
- **Dash algılama girdi katmanındadır** (`DashDetector`): iki yatay itiş, aralarında nötre dönüş, 250 ms penceresi, eşik %80 (`touch-controls.md` 3.2).
- `ControlAssignment.swap(a, b)`: iki kahramanın kaynaklarını değiştirir. Kahramanın durum makinesine dokunulmaz.
- **Bot kaynaklarının `super_attack` isteği silinir** (`kind() == &"bot"`). Simülasyon MVP'de süperi hiç uygulamaz.
- Kaynağı olmayan kahraman boş niyet alır.
- Çoklu istek önceliği (aynı adımda): dash > zıpla > özel > yakala (hedef varsa) > saldır.

### 3.3 Kaynak türleri
`TouchIntentSource` (oyuncu, `&"player"`), `ScriptedIntentSource` (test/tekrar, tür ayarlanabilir). Bot AI (`&"bot"`) ve ağ (`&"network"`) sonraki aşamada.

## 4. Formüller

```
mag        = |joystick|                              (0..1)
dz         = joystick_deadzone_dp / joystick_radius_dp   (12 / 64 = 0,1875)
move       = normalize(joystick) * (mag - dz) / (1 - dz)   if mag > dz else 0
dash       = ±1 if iki_itiş AND aynı_yön AND nötre_dönüş AND (t2 - t1) <= window
```
**Örnek:** mag = 0,5, dz = 0,1875 → |move| = (0,5 − 0,1875) / (1 − 0,1875) = **0,385**. mag = 0,1 → move = 0. mag = 1 → |move| = 1.

## 5. Uç Durumlar

- Aynı adımda hem `attack` hem `grab`: hedef menzildeyse yakalar, değilse saldırır.
- İki tuşa aynı adımda basılırsa (dash+zıpla): önceliğe göre biri uygulanır, diğeri **o adım için** kaybolur (kenar olayı tekrarlanmaz).
- Kaynak değişirken (swap) aynı adımda iki kaynak çağrılırsa: her kahraman kendi **yeni** kaynağını bir kez çağırır, kaynaklar arası durum paylaşılmaz.
- `get_intent` null döndürürse davranış tanımsızdır (kaynaklar hiçbir zaman null döndürmemelidir).
- Bot kaynağı yanlışlıkla `super_attack = true` verirse `ControlAssignment` bunu siler.

## 6. Dependencies

- Yukarı: `touch-controls.md` (dash, tuşlar, deadzone değerleri), `heroes.md` (bot, geçiş, süper), `data-config.md` (`input.json`).
- Aşağı: `mvp-combat-core.md` (niyeti tüketir), Bot AI (13) ve Geçiş (11) bu arayüzü kullanacak, Çevrimiçi (28) ağ kaynağı ekleyecek.
- ADR-0001.

## 7. Tuning Knobs

| Değer (`input.json`) | Başlangıç | Güvenli aralık | Etki |
|---|---|---|---|
| `joystick_deadzone_dp` | 12 | 8-20 | İstemsiz hareket / duyarlılık |
| `joystick_radius_dp` | 64 | 48-80 | Tam hıza ulaşma mesafesi |
| `dash.push_threshold` | 0,8 | 0,6-0,95 | Kazara dash / dash kolaylığı |
| `dash.neutral` | 0,2 | 0,1-0,35 | Nötr sayılan bölge |
| `dash.window` | 0,25 s | 0,15-0,35 | İki itiş arası süre |

## 8. Acceptance Criteria

- [ ] Niyet alanları ve `reset()` çalışır, `ScriptedIntentSource` kareye göre niyet verir (`test_control_assignment.gd`).
- [ ] `swap` kaynakları değiştirir. Bot'un süper isteği silinir, oyuncununki geçer.
- [ ] Geçiş sırasında devam eden saldırı biter (`test_swapping_control_mid_attack_lets_the_action_finish`).
- [ ] `gather_into` aynı sözlüğü yeniden kullanır (tahsis yok).
- [ ] Dokunma → niyet yolu: tuş kenarı bir kez, joystick yönü, ölü bölge, iki parmak, çift itiş = tek dash, niyet nesnesi yeniden kullanılır (`test_touch_input.gd`).
- [ ] Dash algılama GDD örnekleriyle eşleşir, 10 test (`test_dash_detector.gd`).
- [ ] Aynı niyet dizisi iki çalıştırmada aynı durumu verir (`test_determinism.gd`).
- [ ] `src/core` motor girdi/düğüm API'sine ve global rastgeleliğe bağımlı değildir (`test_architecture.gd`).
