# Racon'u çalıştırma

## Bilgisayarda (en hızlı)

1. Godot 4.6'yı indirin: https://godotengine.org/download
2. Godot'u açın, **İçe Aktar** → bu deponun kök klasöründeki `project.godot`.
3. **F5** (Oynat). Telefon görünümü için pencereyi dikey yapın; yatay yapınca tahta sola geçer.

Komut satırından:

```bash
godot --path .
```

## Tarayıcıda

```bash
godot --headless --path . --export-release "Web" build/web/index.html
```

`build/web` klasörünü bir yerel sunucuyla açın (`python3 -m http.server -d build/web`).
Tek iş parçacıklı (threads kapalı) şablon kullanıldığı için özel COOP/COEP başlığı gerekmez.

Claude artifact olarak yayınlamak için (sunucu `.pck` sunmuyor ve 32 MiB dosya sınırı var):

```bash
python3 tools/web-export/package_web.py build/web build/web-artifact
```

`export_presets.cfg` git'e girmez (Android anahtar yolları içerir). Web ön ayarı için
Godot'da **Proje → Dışa Aktar → Ekle → Web**, "Thread Support" kapalı, çıkış `build/web/index.html`.

## Android (telefon / tablet)

Gereken: OpenJDK 17, Android SDK Platform 35, Build-Tools 35.0.1, NDK r28b, Godot 4.6 export şablonları.

1. Godot → **Editör Ayarları → Dışa Aktar → Android**: Java SDK ve Android SDK yollarını girin.
2. **Proje → Dışa Aktar → Ekle → Android**. Hata ayıklama anahtarı otomatik oluşur.
3. USB hata ayıklaması açık telefonu bağlayın, sağ üstteki Android simgesiyle doğrudan çalıştırın
   ya da **Projeyi Dışa Aktar** ile `.apk` alın.

### Komut satırından APK (Gradle'sız)

Gradle derlemesi gerekmez; Godot'un hazır `android_release.apk` şablonu yeterlidir. Tam SDK
yerine yalnızca `apksigner` ve `zipalign` (Ubuntu: `apt install apksigner zipalign adb`) yeter:
bunları `build-tools/35.0.1/` altına bağlayan bir klasörü Editör Ayarları'nda Android SDK yolu
olarak verin. Android ön ayarında `gradle_build/use_gradle_build=false`, `package/signed=true`,
mimariler `arm64-v8a` + `armeabi-v7a`. Anahtar ortam değişkenleriyle verilir:

```bash
GODOT_ANDROID_KEYSTORE_RELEASE_PATH=racon-release.keystore \
GODOT_ANDROID_KEYSTORE_RELEASE_USER=racon \
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=... \
godot --headless --path . --export-release "Android" build/android/racon.apk
```

Güncellemelerin eski sürümün üstüne kurulabilmesi için hep aynı anahtar deposu kullanılmalı.
Anahtar deposu depoya konmaz.

Ekran: `canvas_items` + `expand`, yön sensöre göre (dikey/yatay). Çentik için güvenli alan
`src/ui/main.gd` içinde uygulanır.

## Testler ve denge kontrolü

- Birim testleri: `tests/README.md`
- Bot oyunları (Python simülatörüyle karşılaştırma):

```bash
godot --headless --path . -s res://tests/sim/bot_games.gd -- 3000 4
```

  Beklenen (4 oyuncu): medyan ~32 tur, karakterler adil payın ±%20'si içinde
  (`design/balance/racon-balance-report.md`).

## Bilinen eksikler

- Çevrimiçi çok oyunculu yok (sunucu altyapısı gerekiyor). Kural motoru (`RaconGame`) saf mantık,
  seçimler `submit(id)` ile veriliyor; sunucuda aynı sınıf koşturulabilir.
- Takas yok: 1 bölgede Ağa kuralında sette eksik sokağı satan oyuncu rakibi anında kazandırır,
  mantıklı oyuncu hiç satmaz (denge raporu).
- Metinler henüz yerelleştirme sistemine (`tr()`) bağlı değil; yalnızca Türkçe.
- Ses, öğretici, kaydet/devam et yok.
