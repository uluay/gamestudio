## Prototype Report: touch-brawler (Bao vs Öküz + Gergedan)

### Hypothesis
Dokunmatik şema (yüzen joystick, Saldır/Zıpla/Yakala, çift-itme dash) ile Bao, Öküz sürüsünü ve Gergedan'ı okunabilir ve adil biçimde yenebilir. Girdiyi "niyet" sözlüğü olarak ayırmak çalışır.

### Approach
Godot 4.6 (başsız, test için), GDScript, sahte 2.5D (2D şerit + yükseklik). ~400 satır, tek oturum. Kısayollar: sabit değerler kodda, çizim dikdörtgen, özel hareket/süper/bot/geçiş yok, Gergedan yalnızca duvara çarpınca hasar alıyor (GDD'deki "arkadan vur" ayrımı yok), gerçek 3D yok, ses yok.
Test: 18 otomatik kontrol (`test.gd`), 1 görüntü (xvfb ile render, tuş yerleşimi gözlemi).
**Yapılmayan:** telefonda dokunmatik oynama. "His" sorusu cevapsız kaldı.

### Result
- 18/18 otomatik kontrol geçti (ilk çalıştırmada 1 başarısız: test ölçüm hatası, sim değil. Gergedan sersemlik sonrası tekrar hücum edip kahramana vuruyordu).
- **Dash algılama GDD ile birebir:** 220 ms'de dash, 400 ms'de yok, zıt yön yok, nötr dönüş olmadan yok, %80 eşiğin altında yok, dikey yok, joystick'i basılı tutmak kazara dash yapmıyor, üçüncü itiş yeniden tetiklemiyor.
- **Dash maliyeti:** 77 px mesafe, 0.45 s kilit (0.18 hareket + 0.25 toparlanma).
- **Kombo:** 8+8+14 = 30 hasar. Tam kombo kilidi: 0.30×3 + 0.45 = 1.35 s, son vuruştan sonra toparlanma 0.47 s (Bao'nun zayıf yanı ölçülebilir).
- **Yakala/fırlat:** Duvara fırlatma 15 hasar + 1,5 s sersemleme. Fırlatılan Öküz yoldaki Öküz'e 10 hasar veriyor.
- **Gergedan:** Önden kombo 0 hasar (clank). Hücum çizgisinden şerit değiştirerek kaçınma çalıştı (0 hasar). Duvara çarpınca 2,0 s sersemledi, sersemlik içinde 3'lü kombo hasar verdi (Gergedan 80 → 40). Şeritte durursa 20 hasar yiyor.
- Sim maliyeti: 1 kahraman + 9 düşman için 13-17 µs/adım (konteyner CPU'su, cihaz değeri değil).

### Metrics
- Frame time: ölçülemedi (cihaz yok). Render 0,67 ms/kare (yazılım, 960×540, basit çizim), anlamlı değil.
- Feel assessment: **yapılmadı**.
- Iteration count: 2 (1 test düzeltmesi)

### Recommendation: PROCEED (koşullu)

Kurallar ve mimari fikri sağlam çıktı: dash kuralı tutarlı, kombo/yakala/duvar çarpması zinciri okunabilir ve Gergedan "duvara çarptır, sersemleyince vur" döngüsü çalışıyor. Girdi/simülasyon ayrımı (niyet sözlüğü) testi kolaylaştırdı ve bot/çevrimiçi hazırlığıyla uyumlu. **Ancak asıl soru ("telefonda iyi hissettiriyor mu?") cevapsız.** Üretime geçmeden önce bir telefonda 10-15 dakikalık el testi şart.

### If Proceeding
Üretim için sıfırdan yazılacak, bu kod taşınmayacak.
- **Yerleşim sorunu (görüntüde gözlendi, prototipte düzeltildi):** Tuşlar küçültüldü (Saldır 44 px yarıçap, diğerleri 32) ve arena sağ duvarı x=740'a çekildi (görünür alanın %78'i). İkinci görüntüde tuşlar arena dışında kalıyor. Gerçek cihazda dp boyutları ve ölçek ayrıca doğrulanmalı. Aşağıdaki ilk gözlem: Sağ alttaki tuş kümesi oyun alanının sağ ~%25'ini kaplıyor. Sağ duvardaki çarpma, tuşların altında kalıyor, Gergedan tuşların arkasına giriyor. Kamera kahramanı ekran merkezinin soluna kilitlemeli ya da olay alanı tuşlardan uzak tutulmalı. `touch-controls.md` ve kamera GDD'sine (sistem 4) eklenecek.
- **Vuruş menzili ve savurma:** Vuruş menzili 70 px, savurma 80 px. Hedef ilk vuruştan sonra uzaklaşınca 3. vuruş boşa gidebilir. Kahraman adım atmalı ya da savurma azaltılmalı. Dövüş GDD'sinde (7) karar verilmeli.
- **Gergedan kolay mı?** Şerit değiştirerek kaçınma çok kolay (0,28 s yeter). Hücum kilit mantığı: kilit şerit genişliği, kilit hız ve uyarı süresi ayarlanmalı. Oyun testi şart.
- **Sersemlik penceresi:** 2,0 s içinde 3'lü kombo + yürüyüş sığıyor ama sıkı (1,35 s kombo). Pencere ve Bao toparlanması birlikte dengelenmeli.
- **Süper/geçiş/bot yok:** Vertical Slice'ta.

### If Pivoting
Gerek yok.

### If Killing
Gerek yok.

### Lessons Learned
- Sayısal ayar değerleri (kombo süreleri, dash mesafesi, hücum hızları) GDD'lerde henüz yok. Bu prototipin değerleri başlangıç noktası olabilir, kesin değil.
- Dash'te "nötre dönüş" şartı kritik: onsuz joystick sürekli itiş kazara dash yapar.
- Tuşlar ve joystick eş zamanlı dokunma gerektiriyor, bu testte yalnızca niyet düzeyinde doğrulandı (gerçek çoklu dokunma cihazda denenmeli).
- Sistem 2 için (Kahraman eylem arayüzü) ilk şekil: `{move, dash, attack, jump, grab}` niyet sözlüğü yeterli göründü. Özel/süper/geçiş eklenince genişler.
