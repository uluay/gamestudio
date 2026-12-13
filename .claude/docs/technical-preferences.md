# Technical Preferences

## Engine & Language

- **Engine**: Godot 4.6 (bkz. `docs/engine-reference/godot/VERSION.md`)
- **Language**: GDScript, statik tipli (`var x: int`, `func f() -> void`)
- **Target Platform**: Android — telefon ve tablet, dinamik ekran boyutu
- **Rendering**: Compatibility (OpenGL ES 3.0) — geniş cihaz desteği, 2D tahta/kart arayüzü için yeterli
- **Physics**: Kullanılmıyor (2D arayüz tabanlı masa oyunu; zar sonucu kodla üretilir ve animasyonla gösterilir)
- **Display**: Stretch mode `canvas_items`, aspect `expand`; Control/Container + anchor ile yerleşim, çentik/kenar için güvenli alan (`DisplayServer.get_display_safe_area()`) kullanılır
- **Android Export**: OpenJDK 17, Android SDK Platform 35, Build-Tools 35.0.1, CMake 3.10.2.4988404, NDK r28b

## Naming Conventions

- **Classes**: PascalCase (`BoardController`)
- **Variables/Functions**: snake_case (`move_speed`)
- **Signals/Events**: snake_case, geçmiş zaman (`street_captured`)
- **Files**: snake_case, sınıf adıyla eşleşir (`board_controller.gd`)
- **Scenes/Prefabs**: PascalCase, kök düğüm adıyla eşleşir (`BoardController.tscn`)
- **Constants**: UPPER_SNAKE_CASE (`MAX_HAND_SIZE`)
- **Veri anahtarları (JSON)**: snake_case, ASCII (`agha_regions_to_win`)

## Performance Budgets

- **Target Framerate**: 60 fps
- **Frame Budget**: 16,6 ms
- **Draw Calls**: ≤ 150 (düşük seviye telefon)
- **Memory Ceiling**: 512 MB

## Testing

- **Framework**: GUT (Godot Unit Test)
- **Minimum Coverage**: Tüm oyun kuralları ve formüller (saldırı çözümü, kira, Ağa, iflas, kartlar)
- **Required Tests**: Denge formülleri, oyun sistemleri. Kural motoru, `tools/balance-sim/racon_sim.py` ile aynı sonuçları üretmeli (aynı JSON verisi, aynı kurallar; denge simülasyonu referans uygulamadır).
- **Denge simülasyonu**: `tools/balance-sim/` (Python, 13 test). Kural veya veri değişince çalıştırılır; rapor `design/balance/racon-balance-report.md`.

## Forbidden Patterns

- Kodda sabit oyun değeri (fiyat, kira, bonus, para): hepsi `assets/data/racon/*.json` içinde
- Tipsiz GDScript
- Gereksiz singleton/autoload: bağımlılık enjeksiyonu tercih edilir (testlenebilirlik)
- Sabit piksel yerleşimi: yalnızca anchor/container ile yerleşim

## Allowed Libraries / Addons

- GUT (test)

## Architecture Decisions Log

- Kural motoru verisi JSON (`assets/data/racon/`), oyun ve simülatör aynı dosyaları okur
- Kazanma koşulu 1 bölgede Ağa; savunma bonusu tablosu 1,1,1,1,2,2 (denge raporu)
- Resmi ADR'ler henüz yazılmadı: `/architecture-decision` ile oluşturulacak
