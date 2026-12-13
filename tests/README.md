# Testler

Birim testleri **GUT** (Godot Unit Test) API'siyle yazılır (`extends GutTest`).

## GUT ile (önerilen, kendi makinenizde)

1. Godot 4.6 editöründe AssetLib → "GUT" → kur, ya da `addons/gut` klasörünü elle ekleyin.
2. Proje Ayarları → Eklentiler → GUT'u etkinleştirin.
3. Komut satırı:

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

## GUT olmadan (yedek koşucu)

GUT'a erişilemeyen ortamlarda (örn. bulut oturumu) `tools/gut-shim/` içindeki iki dosya
geçici olarak `addons/_shim/` altına kopyalanır. GUT kuruluyken bunu **yapmayın** (`GutTest` çakışır).

```bash
mkdir -p addons/_shim && cp tools/gut-shim/*.gd addons/_shim/
godot --headless --path . --import
godot --headless --path . -s res://addons/_shim/run_tests.gd
```

Bittikten sonra `addons/_shim` klasörünü silin (commit'e girmemeli).

Denge simülatörü (Python) testleri ayrıdır: `cd tools/balance-sim && python3 -m unittest test_racon_sim`.

## Bot oyunları (motor ↔ Python simülatörü)

```bash
godot --headless --path . -s res://tests/sim/bot_games.gd -- <oyun_sayisi> <oyuncu_sayisi>
```

Medyan tur ve karakter kazanma oranlarını basar; `design/balance/racon-balance-report.md` tablosuyla
karşılaştırın (3/4/5 oyuncu: 28/32/37 tur).
