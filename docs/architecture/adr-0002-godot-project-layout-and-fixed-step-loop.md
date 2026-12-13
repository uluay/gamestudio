# ADR-0002: Godot Proje Düzeni, Sabit Adımlı Döngü ve Yer Tutucu 3B Sunum

## Status
Proposed (kullanıcı incelemesi bekliyor)

## Date
2026-12-13

## Context

### Problem Statement
ADR-0001 niyet tabanlı girdi ve girdiden bağımsız simülasyonu belirledi. Bunu somut bir Godot 4.6 projesine çevirmek için dizin düzeni, simülasyonun ana döngüye bağlanması, sunum katmanı ve kamera kararları gerekiyor. MVP'nin (Bao + Öküz + Gergedan) üretim kodu bu kararlara göre yazıldı.

### Constraints
- `CLAUDE.md` dizin yapısı: `src/`, `assets/`, `design/`, `docs/`, `tests/`, `tools/`, `prototypes/`, `production/`.
- Godot `project.godot`'un bulunduğu klasör `res://` köküdür. `src/` ve `assets/` aynı kökün altında olmalı.
- Android orta segment hedefi, yatay ekran, dokunmatik.
- Eşli oyun için simülasyon deterministik olmalı (ADR-0001).
- Tasarım gereği sağ %22 dokunmatik tuşlara ayrılır (`touch-controls.md` 3.6).

### Requirements
- Üretim kodu `prototypes/` ile karışmaz.
- Tek komutla başsız test.
- Simülasyon ve sunum bağımsız ilerleyebilir (sunum 3B modellerle sonra değişecek).

## Decision

1. **Godot projesi depo kökündedir** (`project.godot`). `res://src`, `res://assets`, `res://tests`, `res://addons`. Godot'un taramasından hariç tutulacak klasörlere (`design`, `docs`, `production`, `prototypes`, `tools`) `.gdignore` konur (`.claude` nokta ile başladığı için zaten dışlanır).
2. **Katmanlı kaynak düzeni:**
   - `src/core/`: saf mantık (niyet, kaynaklar, simülasyon, veri, kamera/ekran matematiği). `Input`, `Node`, `get_tree`, `randf` kullanamaz. Test ile zorlanır (`test_architecture.gd`).
   - `src/ui/`: ekran yerleşimi (saf matematik: `TouchLayout`, `UiMetrics`) ve dokunma kontrolü düğümü (`TouchControls`).
   - `src/gameplay/`: motor bağımlı yapıştırıcı: ana sahne, `TouchIntentSource`, `ArenaView`, `Hud`.
   - Bağımlılık yönü: `gameplay → ui → core`. `core` kimseye bağımlı değildir.
3. **Veri:** `assets/data/*.json`, `GameData` ile yüklenir ve doğrulanır. Simülasyon veriyi kurucudan alır.
4. **Döngü:** Ana sahne `_process` içinde zaman biriktirir ve simülasyonu `1/tick_rate` (60 Hz) adımlarla ilerletir. Kare başına en çok 5 adım (takılma sonrası "ölüm sarmalı" önlemi). Fizik motorunun (`_physics_process`) kendi adımına bağlanmaz, çünkü savaş Godot fiziğini kullanmıyor.
5. **Sunum:** 3B sahne (`ArenaView`), simülasyon durumunu okur: x→X, derinlik y→Z, yükseklik z→Y, ölçek 0,01. Şimdilik kutu ve silindirlerden yer tutucular. Tripo modelleri gelince yalnızca `ArenaView` içindeki görünüm oluşturma değişir.
6. **Kamera:** ortografik, `keep_aspect = KEEP_WIDTH`. Görünür genişlik `CameraRules.visible_width_for_arena` ile arena ve kenar boşluğunun görünür alanın **%78**'ine sığacağı biçimde hesaplanır. Böylece her en-boy oranında arena sol %78'de kalır. Dikey görünür alan en-boy oranına göre değişir (21:9'da daha az).
7. **Test:** GUT 9.6.1 (`addons/gut/`), `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`. (9.7.x, Godot 4.6'da derlenmeyen API'ler kullandığı için seçilmedi.)
8. **Oluşturma:** Android için export ön ayarı şablonu `tools/export_presets.android.example.cfg` (Android, arm64-v8a). Gerçek `export_presets.cfg` `.gitignore`'dadır (imza bilgisi içerebilir), mobil render için `gl_compatibility` (özellik etiketi `mobile`), masaüstü testte `mobile` yöntemi.

## Alternatives Considered

### Alternative 1: Godot projesi `src/` altında
- **Pros**: Depo kökü temiz kalır.
- **Cons**: `assets/` ve `tests/` `res://` dışında kalır, yollar bozulur. Eklentiler (`addons/`) de `res://` köküne gider.
- **Rejection Reason**: Dizin yapısıyla çelişir ya da `assets/`'i `src/` içine taşımayı gerektirir.

### Alternative 2: Simülasyonu `_physics_process`'te çalıştırmak
- **Pros**: Godot'nun yerleşik sabit adımı, enterpolasyon desteği.
- **Cons**: Simülasyon adımı motor ayarına bağlanır, test ve ağ için yine soyutlama gerekir. Mobil kare takılmalarında fizik adımı davranışı karışabilir.
- **Rejection Reason**: Saf bir birikim döngüsü daha basit ve testlenebilir. Sunum enterpolasyonu sonradan eklenebilir.

### Alternative 3: Önce 2B sunum, 3B'ye sonra geçiş
- **Pros**: Daha az kod şimdi.
- **Cons**: Kamera kuralının (sağ %22) ve 3B modellerle çalışma düzeninin doğrulanması ertelenir.
- **Rejection Reason**: Yer tutucu 3B maliyeti küçüktü (~200 satır), kamera kuralını gerçek projeksiyonla doğruladı.

## Consequences

### Positive
- Katmanlar testle zorlanıyor, simülasyon başsız çalışıyor (60 test, 0,5 s).
- Görsel değişim (modeller, animasyon) simülasyonu etkilemez.
- Kamera kuralı her ekran oranında geçerli.

### Negative
- `.gdignore` klasörleri editörde görünmez (tasarım belgeleri editörde açılmaz, normal editörle açılır).
- Depo kökünde Godot dosyaları (`project.godot`, `.godot/`) görünür.
- `_process` döngüsü, sunum enterpolasyonu yokken düşük kare hızında hareketi basamaklı gösterir.

### Risks
- **Enterpolasyon yok:** 60 Hz'in altında kare hızında görüntü titrek olabilir. Mitigasyon: cihazda ölçülür, gerekirse `ArenaView` önceki/şimdiki durum arasında enterpolasyon yapar.
- **Ortografik kamera + derinlik şeritleri:** dikey olarak sıkışık görünebilir. Mitigasyon: kamera eğimi ve konumu cihazda ayarlanır, sim sayıları aynı kalır.
- **Android export denenmedi:** Export şablonu elle yazıldı, şablon ve SDK yok. Mitigasyon: `docs/BUILD-AND-RUN.md` adımları, ilk dışa aktarmada düzeltilecek.
- **GUT sürümü:** 4.6'ya uyumlu en yeni 9.6.1 seçildi, motor güncellenince yeniden doğrulanmalı.

## Performance Implications
- **CPU**: Simülasyon adımı ~13-17 µs (10 varlık, konteyner CPU'su). Sunum: 10 küçük kutu. Cihazda ölçülmeli.
- **Memory**: ihmal edilebilir (yer tutucu mesh'ler). Modeller gelince bütçe belirlenecek.
- **Load Time**: JSON dosyaları küçük, ihmal edilebilir.
- **Network**: -

## Migration Plan
Yok (yeni proje). `prototypes/touch-brawler` taşınmadı, kural ve değerler gözden geçirilerek yeniden yazıldı.

## Validation Criteria
- `godot --headless ... gut_cmdln.gd` tüm testleri geçer.
- Ana sahne başsız ve xvfb altında hatasız açılır, ekran görüntüsünde arena sol %78'de, tuşlar sağ şeritte.
- Cihazda: 60 fps, giriş gecikmesi, kamera görünümü (bu adım henüz yapılmadı).

## Related Decisions
- ADR-0001 (niyet tabanlı girdi)
- `design/gdd/mvp-combat-core.md`, `hero-action-interface.md`, `data-config.md`, `touch-controls.md`
