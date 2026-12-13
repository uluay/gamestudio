# Derleme, Çalıştırma ve Test

Motor: **Godot 4.6** (stable). Proje depo kökündedir (`project.godot`).

## Masaüstünde çalıştırma
```bash
godot --path .
```
Fare dokunma yerine geçer (`emulate_touch_from_mouse`). Klavye: oklar hareket, `J` saldır, `K` zıpla, `L` yakala, `U` özel, `R` yeniden başlat. Dash: sol/sağ oka hızlıca iki kez bas.

## Testler (başsız)
İlk kez ya da yeni `class_name` eklendiğinde projeyi içe aktar:
```bash
godot --headless --path . --import
```
Sonra:
```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit
```
Beklenen: `All tests passed` (şu an 60 test).

## Ekran görüntüsü / video (başsız ortam)
```bash
xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility \
  --write-movie /tmp/shots/f.png --fixed-fps 30 --quit-after 90
```

## Android'e kurulum (bu depoda henüz denenmedi)
Gerekenler, kendi bilgisayarında:
1. Godot 4.6 editörü + **Export Templates 4.6** (Editor → Manage Export Templates).
2. Android SDK (platform-tools, build-tools, platform 34 ya da güncel), JDK 17.
3. Editor Settings → Export → Android: SDK yolu ve JDK yolu, debug keystore.
4. `tools/export_presets.android.example.cfg` dosyasını depo köküne `export_presets.cfg` adıyla kopyala (bu ad `.gitignore`'da, çünkü imza bilgisi içerebilir). Project → Export → "Android Debug". Paket adı `com.example.dortpence` bir yer tutucudur, kendi paket adınla değiştir.
5. Telefonda geliştirici seçeneklerini ve USB hata ayıklamayı aç, "Remote Debug" ile çalıştır ya da APK'yı dışa aktarıp kur.

İlk cihaz testinde bakılacaklar: tuş boyutu ve yerleşimi, joystick ve dash hissi, Gergedan'ın adaleti, bir savaşın süresi, kare hızı (bkz. `production/sprints/sprint-01-mvp-first-playable.md`).
