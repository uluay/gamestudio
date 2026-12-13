# ADR-0001: Niyet (Intent) Tabanlı Girdi ve Kahraman Eylem Arayüzü

## Status
Proposed (kullanıcı incelemesi bekliyor)

## Date
2026-12-13

## Context

### Problem Statement
Oyunda bir kahramanı üç farklı kaynak yönetebilir: oyuncunun dokunmatik girdisi, yapay zeka botu ve ileride çevrimiçi bir oyuncu. Oyuncu savaş sırasında istediği an kahraman değiştirir, bu da bir kahramanın kontrol kaynağının çalışma anında değişmesi demektir. Girdi doğrudan kahraman koduna bağlanırsa geçiş, bot ve çevrimiçi oyun sonradan yeniden yazım gerektirir. Bu karar, o üç özelliğin hepsini mümkün kılan temel sözleşmeyi (sistem 2: Kahraman eylem arayüzü) şimdi belirler, çünkü Dövüş (7), Hareket (6), Bot AI (13), Geçiş (11) ve Girdi (1) sistemlerinin hepsi buna dayanır.

### Constraints
- Motor: Godot 4.6, GDScript (statik tipli), hedef Android orta segment.
- Tek cihaz, tek oyuncu. Eşli oyun yalnızca çevrimiçi ve sonraki aşamada.
- Aynı kahraman çevrimiçi oyunda birden çok oyuncu tarafından seçilebilir, bu yüzden oyuncu kimliği ve sayısı sabit kodlanamaz.
- Botlar süper saldırı kullanamaz (`heroes.md`, `touch-controls.md`).
- Eylemin ortasında kahraman değişirse eylem tamamlanır, kontrol bota geçer (onaylandı).
- Dash algılama kuralı `touch-controls.md`'de tanımlı (çift itiş, nötre dönüş, 250 ms).
- Gameplay değerleri harici veride tutulur (`coding-standards.md`).

### Requirements
- Simülasyon girdiyi yalnızca "niyet" olarak alır, `Input`, dokunma veya `Node` bilgisi içermez.
- Oyuncu, bot ve (gelecekte) ağ aynı arayüzü kullanır.
- Kahramanın kontrol kaynağı çalışma anında değiştirilebilir.
- Testler, simülasyonu yalnızca niyet dizileriyle sürebilir (başsız, görsel gerekmez).
- Sabit adımlı (fixed timestep) simülasyon: cihaz kare hızından bağımsız.

## Decision

Girdi, simülasyon ve sunum üç ayrı katmandır. Aralarındaki tek köprü **Intent** değeridir.

1. **`Intent`**: bir kahramanın bir simülasyon adımı için isteklerini taşıyan küçük, saf veri nesnesi (kahraman başına, adım başına).
2. **`IntentSource`**: bir kahraman için her adımda `Intent` üreten soyut sınıf. Gerçeklemeler: dokunmatik/klavye (oyuncu), bot, ileride ağ ve tekrar oynatma (test).
3. **`ControlAssignment`**: `hero_id → IntentSource` eşlemesi. Kahraman geçişi yalnızca bu eşlemeyi değiştirir.
4. **Simülasyon**: sabit adımlı, `step(intents: Dictionary)` alır (hero_id → Intent). Engine API'lerine (Input, Node, SceneTree) bağımlı değildir.
5. **Sunum**: sahne düğümleri simülasyon durumunu okuyup çizer. Durumu değiştirmez.

### Architecture Diagram

```
  Dokunma/Klavye ─► TouchIntentSource ─┐
  (joystick, tuşlar, dash algılama)    │
                                       │  ControlAssignment
  Bot AI ─────────► BotIntentSource ───┼─► hero_id → IntentSource
                                       │       │ (geçişte yeniden eşlenir)
  (gelecek) Ağ ───► NetworkIntentSource┤       ▼
  (test)  ────────► ReplayIntentSource ┘   her adım: intents[hero_id] = source.get_intent(hero_id, tick)
                                                │
                                                ▼
                                   ┌──────────────────────────┐
                                   │  Simülasyon (sabit adım)  │  ← Input/Node yok
                                   │  hero state machine,      │
                                   │  dövüş, düşman AI, çevre  │
                                   └────────────┬─────────────┘
                                                ▼ (salt okunur durum)
                                   Sunum: sahne, animasyon, HUD, ses
```

### Key Interfaces

```gdscript
# Pure data; no engine types except Vector2.
class_name Intent
extends RefCounted
var move: Vector2 = Vector2.ZERO   # [-1..1] after deadzone/curve, length <= 1
var dash: int = 0                  # -1, 0, 1 (event: only the tick it triggers)
var attack: bool = false           # just-pressed edge
var jump: bool = false             # just-pressed edge
var grab: bool = false             # just-pressed edge (grab / pick up / throw)
var special: bool = false          # just-pressed edge
var super_attack: bool = false     # just-pressed edge (rejected for bot-controlled heroes)

class_name IntentSource
extends RefCounted
func get_intent(hero_id: int, tick: int) -> Intent:
	return Intent.new()            # override
func kind() -> StringName:         # &"player", &"bot", &"network", &"replay"
	return &"none"

# Simulation entry point
func step(intents: Dictionary) -> void   # {hero_id: Intent}, advances exactly one fixed tick
```

Kurallar:
- `hero_id` kahraman örneğinin kimliğidir (kahraman türü değil, sayı sabit değil). Aynı tür kahramandan birden fazla olabilir (renk paletli çevrimiçi oyun).
- Olay tipi alanlar (`dash`, `attack`, `jump`, `grab`, `special`, `super_attack`) yalnızca tetiklendikleri adımda dolu gelir. Basılı tutma durumu simülasyonda değil, kaynakta tutulur.
- **Dash algılama girdi katmanındadır** (`TouchIntentSource`): ham joystick zamanlaması cihaza bağlıdır, simülasyon yalnızca `dash = ±1` olayını görür.
- **Süper kısıtı simülasyonda uygulanır:** kaynağın `kind()` değeri `&"bot"` ise `super_attack` yok sayılır. Böylece bot kodunda hata olsa bile kural bozulmaz.
- **Geçiş:** `ControlAssignment` içinde oyuncunun kaynağı ile hedef kahramanın (bot) kaynağı yer değiştirir. Kahramanın durum makinesi (devam eden saldırı, havada atılış vb.) kesilmez, bir sonraki adımdan itibaren yeni kaynak niyet üretir. "Eylem bota devredilir" kuralı bu sayede ek kod olmadan sağlanır.
- **Sabit adım:** 60 Hz. Sunum, simülasyon adımları arasında görsel olarak enterpolasyon yapar. Rastgelelik simülasyona verilen **tohumlu** üreteçten gelir (`randf()` kullanılmaz), böylece aynı niyet dizisi aynı sonucu verir.

## Alternatives Considered

### Alternative 1: Kahraman betiği `Input`'u doğrudan okur
- **Description**: Godot'nun varsayılan yaklaşımı. `Input.is_action_pressed`, kahraman betiğinde.
- **Pros**: En hızlı yazılır, Godot örnekleriyle uyumlu.
- **Cons**: Bot ve ağ için ayrı bir kod yolu gerekir. Geçiş sırasında kahraman betiği iki kaynağı ayırmak zorunda kalır. Test için görsel/girdi simülasyonu gerekir.
- **Rejection Reason**: Üç temel özellik (geçiş, bot, çevrimiçi) tam olarak bu bağı kırmayı gerektiriyor. Sonradan ayrıştırmak, tüm kahraman koduna dokunmak demek.

### Alternative 2: Godot InputMap eylemleri, oyuncu başına cihaz
- **Description**: Her oyuncuya `InputMap` eylemleri ve aygıt kimliği atanır.
- **Pros**: Yerel çok oyunculu oyun için Godot'un yerleşik yolu.
- **Cons**: Botlar `InputMap`'e yazamaz (sahte `InputEvent` göndermek gerekir). Ağ girdisi için yine bir soyutlama şart. Proje yerel çok oyunculu değil.
- **Rejection Reason**: Çözdüğü problem (aynı cihazda çok oyuncu) bu oyunda yok. Soyutlama yine gerekecek.

### Alternative 3: Zaman damgalı komut kuyruğu / geri sarmalı (rollback) mimari
- **Description**: Tüm eylemler zaman damgalı komutlar olarak kaydedilir, ağda geri sarma ile tutarlılık sağlanır.
- **Pros**: Çevrimiçi için en sağlam.
- **Cons**: Şimdi gereksiz karmaşıklık. Çevrimiçi eşli oyunun ağ modeli (kilit adım mı, sunucu yetkili mi) henüz seçilmedi.
- **Rejection Reason**: Bu ADR'ın niyet arayüzü bunun üzerine kurulabilir. Ağ modeli çevrimiçi aşamasında ayrı bir ADR ile kararlaştırılacak.

## Consequences

### Positive
- Geçiş, bot ve çevrimiçi aynı sözleşmeyi kullanır, ek simülasyon kodu gerekmez.
- Simülasyon başsız test edilebilir (prototipte 18 otomatik kontrol, görsel olmadan).
- Dash gibi cihaza bağlı girdi mantığı simülasyondan izole kalır.
- Aynı niyet dizisi aynı sonucu verir: tekrar oynatma testleri ve hata yeniden üretme mümkün.

### Negative
- Küçük ek yük: her adım için niyet nesneleri, kaynak soyutlaması.
- Geliştiriciler `Input`'u doğrudan kullanamaz, kural disiplini gerektirir.
- Sabit adım + enterpolasyon, doğrudan `_process` hareketinden biraz daha karmaşıktır.

### Risks
- **Girdi gecikmesi:** Sabit adım, niyetin bir sonraki adıma kadar beklemesine yol açabilir. Mitigasyon: 60 Hz (≈16,7 ms) adım, dokunma olayı bir sonraki adımda işlenir. Cihazda gecikme ölçülmeli.
- **Niyet çok dar kalabilir** (ör. yeni bir eylem eklenince). Mitigasyon: yeni alan eklemek geriye dönük uyumludur. Ağ biçimi donmadan önce gözden geçirilir.
- **Dash kuralı oyun testinde değişebilir** (pencere, eşik). Mitigasyon: değerler harici veride, algılama tek yerde.
- **Çevrimiçi model belirsiz:** niyet tabanlı olması hem kilit adım hem sunucu yetkili modeller için uygundur, ama tohumlu rastgelelik ve sabit adım şartı disiplin ister.

## Performance Implications
- **CPU**: Prototipte 10 varlık için ~13-17 µs/adım (konteyner CPU, cihaz değeri değil). 4 kahraman × 60 Hz = 240 niyet/s, ihmal edilebilir. Niyet nesneleri havuzlanabilir veya yeniden kullanılabilir (GC baskısını önlemek için).
- **Memory**: ihmal edilebilir (adım başına 4 küçük nesne).
- **Load Time**: etkisi yok.
- **Network**: Çevrimiçi aşamada ağ üzerinden gidecek veri `Intent` boyutundadır (birkaç bayt/adım/oyuncu). Detay çevrimiçi ADR'ında.

## Migration Plan
Üretim kodu henüz yok. `prototypes/touch-brawler` kodu taşınmaz, sıfırdan yazılır. Prototipin niyet sözlüğü (`move, dash, attack, jump, grab`) bu arayüzün ilk hali olarak kullanıldı, `special` ve `super_attack` eklendi.

## Validation Criteria
- Simülasyon dizinindeki (`src/core/`) hiçbir dosya `Input`, `Node`, `SceneTree` veya `get_viewport` içermez (otomatik kaynak taraması testi).
- Aynı niyet dizisi iki ayrı çalıştırmada aynı simülasyon durumunu üretir (tekrar oynatma testi).
- Bir kahramanın kaynağı oyuncudan bota çevrildiğinde, devam eden eylem tamamlanır ve sonraki adımlarda bot niyeti uygulanır (birim testi).
- `kind() == &"bot"` kaynaklı `super_attack` niyeti reddedilir (birim testi).
- Aynı niyetleri veren oyuncu kaynağı ile bot kaynağı simülasyonda aynı sonucu verir (eşitlik testi).
- Dokunmatik dash algılama `touch-controls.md` örnekleriyle uyumlu (prototipte 9 test, üretimde yeniden yazılır).
- Cihaz ölçümü: dokunma olayından ekrana yansıyan hareket gecikmesi **[TBD hedef, cihazda ölçülecek]**.

## Related Decisions
- İleride: ADR-0002 Sabit adımlı simülasyon ve enterpolasyonlu sunum ayrıntıları, ADR-000X Çevrimiçi ağ modeli.
- Tasarım: `design/gdd/systems-index.md` (sistem 1, 2, 6, 7, 11, 13, 28), `design/gdd/heroes.md` (3.4 Bot yoldaşlar ve geçiş), `design/gdd/touch-controls.md` (dash, geçiş, süper).
- Kanıt: `prototypes/touch-brawler/REPORT.md`
