# Prototype: touch-brawler

**Status:** in-progress (mantık doğrulandı, cihazda his testi YAPILMADI)

## Hypothesis
Yüzen joystick + Saldır/Zıpla/Yakala tuşları + joystick'i iki kez itme (dash) ile Bao, Öküz sürüsünü ve zırhlı Gergedan'ı (duvara çarptırarak) okunabilir ve adil biçimde yenebilir. Girdi, simülasyondan "niyet" (intent) sözlüğüyle ayrıldığında hem test edilebilir hem de bot/çevrimiçi için uygun kalır.

## How to run
Godot 4.6 gerekir.

- Mantık testleri (başsız): `godot --headless --path prototypes/touch-brawler --script test.gd`
- Oynamak (masaüstü): `godot --path prototypes/touch-brawler`. Fare = dokunma. Klavye: oklar hareket, J saldır, K zıpla, L yakala, R yeniden başlat. Dash: sol/sağ oka hızlıca iki kez bas (ya da joystick'i iki kez it).
- Telefon: Android export şablonları ve SDK gerekir, bu oturumda kurulmadı.

## Files
`sim.gd` (simülasyon, girdi yok), `dash_detector.gd`, `main.gd` (dokunmatik/klavye girdi + çizim), `test.gd` (otomatik testler), `REPORT.md`.

## Findings
Bkz. `REPORT.md`. Bu prototip üretim koduna taşınmaz, sıfırdan yazılır.
