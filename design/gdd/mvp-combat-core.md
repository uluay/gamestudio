# GDD: MVP Dövüş Çekirdeği (sistemler 4, 6, 7, 8, 9, 12, 14, 21 minimum)

*Oluşturulma: 2026-12-13 · Durum: Taslak (uygulandı, cihazda test edilmedi) · Kaynaklar: `heroes.md`, `enemies.md`, `touch-controls.md`, `prototypes/touch-brawler/REPORT.md`*
*Uygulama: `src/core/battle_sim.gd`, değerler `assets/data/*.json`, testler `tests/unit/test_battle_sim.gd`.*

> Bu belge MVP kapsamını (Bao + Öküz + Gergedan) tanımlar. Tüm sayılar **prototipten türetilmiş başlangıç değerleridir**, cihazda oyun testiyle ayarlanacaktır. Hepsi `assets/data/` altındadır, kodda sabit değer yoktur.

---

## 1. Genel Bakış

Oyuncu, Bao ile tek bir savaş alanında üç Öküz ve bir Gergedan'la dövüşür. Çekirdek döngü: düşmanın saldırı uyarısını oku, doğru karşı hamleyi yap (Öküz: şerit değiştir ve arkadan vur; Gergedan: hücumundan kaç, duvara çarptır, sersemleyince vur), yakala/fırlat ve özel hareketle kalabalığı kontrol et. Savaş, girdiden bağımsız, sabit adımlı (60 Hz) bir simülasyonda çalışır (ADR-0001).

## 2. Oyuncu Fantezisi

Sakin ama ağır bir aşçı olarak sürüyü duvara yığmak: yavaş ama her vuruşu önemli. Bao'nun gücü (yakala/fırlat, duvara çarptırma) ile zayıf yanı (yavaş toparlanma) arasındaki gerilim, her kombonun bir bedeli olduğunu hissettirir.

## 3. Detaylı Kurallar

### 3.1 Savaş alanı ve kamera (sistem 4)
- Alan sol/sağ duvarlarla (`arena.left` 40, `arena.right` 740) ve derinlik şeritleriyle (`lane_top` 300, `lane_bottom` 500) sınırlıdır. Tüm savaşanlar bu sınırlara kenetlenir.
- Koordinatlar: **x** = alan boyunca, **y** = derinlik şeridi, **z** = zeminden yükseklik. Sahne bunları 3B'ye çevirir (x→X, y→Z, z→Y, ölçek 0,01).
- **Kamera:** ortografik, sabit (kilitli arena). Görünür genişlik, duvarlar + 0,3 m kenar boşluğu görünür alanın **%78**'ine sığacak şekilde hesaplanır (`CameraRules`). Sağ %22 dokunmatik tuşlara ayrılmıştır (`touch-controls.md` 3.6). Kaydırmalı (scroll) bölüm kamerası sonraki aşamadadır.

### 3.2 Hareket (sistem 6)
- Yürüme: `x += move.x * walk_speed * dt`, `y += move.y * depth_speed * dt`. Bao: `walk_speed 130`, `depth_speed 90`.
- Zıplama: yerdeyken `jump_velocity` (520) ile, yerçekimi 1500. Havadayken dash ve yakalama yapılamaz.
- **Dash:** girdi katmanı `dash = ±1` olayı verir (`touch-controls.md` 3.2). Bao dash'i `dash.speed 420` hızla `dash.duration 0,18 s` gider, ardından `dash.recovery 0,25 s` hareketsiz kalır. Dash dokunulmazlık vermez.
- Bakış yönü, `|move.x| > 0,1` iken hareket yönüne döner.

### 3.3 Dövüş ve hasar (sistem 7)
- **Kombo:** Saldır'a basınca 1. vuruş başlar. Vuruş `hit_time` (0,10 s) anında isabet eder. Aşama süresi (0,30 s) dolmadan tekrar basılmışsa sonraki aşamaya geçer (en çok 3). Hasarlar 8 / 8 / 14, 3. vuruşun savurması büyüktür (260).
- Zincir bitince toparlanma: aşama sonu 0,30 s, tam kombo sonu **0,45 s** (Bao'nun zayıf yanı). Toparlanırken girdi kabul edilmez.
- **Vuruş testi:** düşman, kahramanın önünde `dx = (e.x − h.x) × yön ∈ (−10, reach)` ve `|e.y − h.y| ≤ lane_tolerance (28)` ise isabet alır.
- **Hava saldırısı:** havadayken Saldır, zıplama başına bir kez 10 hasar verir.
- **Hasar alma (düşman):** `hp -= hasar`. Ölünce `dead`. Zırhlı düşman (Gergedan) `stun > 0` değilken hiç hasar almaz ve `clank` olayı üretilir.
- **Hasar alma (kahraman):** düşmanın hücum temasında `contact_damage` kadar, ardından 0,4 s sersemler ve 260 savrulur. Sersemlerken tekrar vurulmaz. Can 0 olunca ölür, tüm kahramanlar ölürse yenilgi.
- Zafer: tüm düşmanlar ölü ve en az bir kahraman hayatta.

### 3.4 Yakala / fırlat / eşya (sistem 8)
- **Yakala** (`grab` olayı): önde, `grab.reach` (60) içinde ve aynı şeritte en yakın düşmanı tutar. Zırhlı düşman yalnızca sersemken (`stun > 0,3`) tutulabilir. Yakalama ve Saldır aynı anda basılırsa hedef varsa **yakalama kazanır**, hedef yoksa saldırı başlar.
- Tutarken Saldır veya Yakala = **fırlat**: düşman bakış yönünde 420 hızla 0,8 s uçar. Yoldaki başka düşmana 10 hasar verir (her çift için bir kez). Duvara çarparsa **duvar çarpması** (3.6).
- En çok 3 s tutulur, sonra bırakılır. Tutarken vurulan kahraman düşmanı bırakır.
- Yerden eşya alma ve eşyayla vurma MVP'de yoktur (Vertical Slice).

### 3.5 Özel hareket: Göbek Darbesi (sistem 9)
- `special` olayı, yerdeyken ve bekleme süresi dolmuşken başlar: 0,20 s hazırlık, sonra yarıçap 90 içindeki tüm düşmanlara (şerit farkı dahil, Öklid uzaklığı) 6 hasar ve 200 savurma, ardından 0,50 s toparlanma. Bekleme süresi 6 s.
- Zırhlı düşman `stun > 0` değilse etkilenmez (`clank`).

### 3.6 Düşman yapay zekası ve çevre (sistemler 12, 14)
Öküz ve Gergedan aynı "hücumcu" davranışını farklı parametrelerle kullanır (`enemies.json`):
1. **Idle:** en yakın canlı kahramana bakar, şeridini `depth_speed` ile ona yaklaştırır. `aggro_range` dışındaysa yürür. İçindeyse ve `cooldown` dolmuşsa uyarıya geçer.
2. **Uyarı (telegraph):** `telegraph` süresince durur (Öküz 0,5 s: yeri eşeler; Gergedan 0,7 s: baş eğme). Hücum şeridi **bu anda kilitlenir** (`lock.y`).
3. **Hücum (charge):** kilitli yönde ve şeritte `charge_speed` ile `charge_duration` kadar düz koşar. Kahramanla temas ederse bir kez `contact_damage` verir.
4. **Duvara çarpma:** Öküz `wall_recover` (0,7 s) durup toparlanır. Gergedan **sersemler** (`wall_stun` 2,0 s) ve `wall_self_damage` (10) hasar alır.
5. **Toparlanma:** `recover` (Öküz 0,6 s, Gergedan 0,9 s), sonra `cooldown` ve tekrar idle.
- **Duvar çarpması (fırlatma):** fırlatılan düşman duvara çarparsa `wall_slam.damage` (15) hasar alır ve `stun_default` (1,5 s, Gergedan 2,0 s) sersemler.

### 3.7 Minimum HUD (sistem 21)
Üstte: Bao canı (sayı), özel hareket durumu (hazır/saniye), kalan düşman. Düşman canı başlarının üstünde ince bir çubuk. Bitişte "ZAFER"/"YENİLDİN" ve dokunma ya da R ile yeniden başlatma. Portre şeridi, ortak süper çubuğu ve geçiş Vertical Slice'tadır.

## 4. Formüller

| Değişken | Anlam | Aralık |
|---|---|---|
| `dt` | 1 / `tick_rate` | 1/60 s |
| `walk_speed`, `depth_speed` | yürüme hızları | 50-200 |
| `kb` | savurma hızı | 0-400 |

```
Yürüme (x)        : Δx = move.x * walk_speed * dt
Zıplama tepe      : h_max = jump_velocity² / (2 * gravity)
Havada kalma      : t_hava = 2 * jump_velocity / gravity
Dash mesafesi     : d_dash = dash.speed * dash.duration
Dash kilidi       : t_dash = dash.duration + dash.recovery
Savurma kayması   : Δx ≈ kb * dt * Σ(0,9^n, n < hurt_time/dt)
Kombo hasarı      : D = Σ combo[i].damage
Kombo kilidi      : T = Σ combo[i].duration + recovery_after_combo
Hücum mesafesi    : d_hücum = charge_speed * charge_duration
Kaçınma süresi    : t_kaçış = (overlap.lane + ε) / depth_speed
Gergedan cezası   : pencere = wall_stun - t_konumlanma - T_kombo
```

**Örnek hesaplar** (başlangıç değerleri):
- Zıplama tepe = 520² / (2 × 1500) = **90,1** birim; havada kalma = 2 × 520 / 1500 = **0,69 s**.
- Dash mesafesi = 420 × 0,18 = **75,6** birim; kilit = 0,18 + 0,25 = **0,43 s**.
- Tam kombo hasarı = 8 + 8 + 14 = **30** (Öküz canı 40: bir kombo yetmez, 8+8+14+8+8 = 5 vuruşta ölür). Kombo kilidi = 0,30 × 3 + 0,45 = **1,35 s**.
- Öküz hücum mesafesi = 300 × 0,9 = **270**; Gergedan = 360 × 1,6 = **576** (alan genişliği 700).
- Şerit değiştirerek kaçış: (24 + 1) / 90 = **0,28 s**, Gergedan uyarısı 0,7 s olduğundan kaçış rahat yetişir (zorluk ayarı gerekebilir).
- Gergedan cezası penceresi: 2,0 s sersemlik − yürüme ≈ 0,8 s − 1. vuruştan sonraki kombo (0,9 s) → pencere sıkı ama yeterli. İlk 3'lü kombo ~0,7 s'de bitiren oyuncu cezayı tamamlar.
- Savurma kayması (kb 80, 0,3 s): 80 × 0,0167 × 8,5 ≈ **11,3** birim, sonraki vuruş menzil (70) içinde kalır.

## 5. Uç Durumlar

| Durum | Ne olur |
|---|---|
| Hasar anında hedef hem vuruş hem özel menzilinde | Her biri bağımsız hasar verir (özel + kombo toplanabilir). |
| Zırhlı düşmana özel hareket | `clank`, hasar yok. Sersemken hasar alır. |
| Tutulan Gergedan'ın sersemliği biterken | Gergedan kurtulur (`idle`), Bao 0,2 s toparlanır. |
| Fırlatılan düşman ölü düşmana çarpar | Ölü düşmanlar çarpışmadan hariç tutulur. |
| Fırlatılan düşman, çarptığı düşmanla aynı karede duvara çarparsa | İkisi de kendi kuralıyla hasar alır, sıra dizisi `enemies` sırasıdır. |
| Kahraman havadayken düşman teması | Yükseklik 30'u aşarsa temas sayılmaz (zıplayarak hücumdan kaçınma). |
| Kahraman hücum sırasında vurulur (sersemleme) | Devam eden kombo kesilir, `S_HIT`'e geçer. |
| Hücum şeridi kilitliyken kahraman şerit değiştirir | Düşman kilitli şeritte koşmaya devam eder, ıskalar. |
| Tüm kahramanlar ölü | Simülasyon `is_defeat` verir, düşmanlar idle'a döner (hedef yok). |
| `aggro_range` dışında ama uyarıdaki düşman | Uyarı tamamlanır, hücum kilitli yönde gider. |
| Tick başına birden çok girdi (dash+zıpla+saldır) | Öncelik: dash > zıpla > özel > yakala (hedef varsa) > saldır. |
| Giriş yok (null niyet) | Boş niyet kullanılır, kahraman durur. |
| Süper saldırı niyeti | MVP'de etkisizdir. Bot kaynaklarında zaten silinir. |

## 6. Dependencies

- **Girdi:** `hero-action-interface.md` (niyet sözleşmesi), `touch-controls.md` (dokunmatik şema, dash kuralı, %22 şerit).
- **Veri:** `data-config.md` (tüm değerlerin kaynağı).
- **Karşılıklı:** `heroes.md` (Bao zayıf yanı, özel hareket), `enemies.md` (Öküz, Gergedan uyarı ve karşı hamleleri), `level-01-fener-gecesi.md` (ilk karşılaşmaların ve duvar çarptırmanın öğretildiği bölgeler), `systems-index.md` (sistem 4, 6, 7, 8, 9, 12, 14, 21).
- **Mimari:** ADR-0001 (niyet ve sabit adım), ADR-0002 (proje düzeni).
- **Sonraki sistemler bu belgeye dayanır:** Bot AI (13), Geçiş (11), Süper (10), Boss (17), Bölüm akışı (18).

## 7. Tuning Knobs

Tüm değerler `assets/data/` altında. "Güvenli aralık" oyun testi öncesi **önerilen** sınırlardır.

| Değer (dosya) | Başlangıç | Güvenli aralık | Etkilediği oyun yönü |
|---|---|---|---|
| `heroes.bao.walk_speed` | 130 | 100-180 | Bao'nun "yavaş" hissi |
| `heroes.bao.depth_speed` | 90 | 60-130 | Şerit değiştirerek kaçınma kolaylığı |
| `heroes.bao.dash.speed/duration/recovery` | 420 / 0,18 / 0,25 | 300-600 / 0,12-0,3 / 0,15-0,5 | Kaçış gücü ve bedeli |
| `heroes.bao.combo[i].damage` | 8 / 8 / 14 | ±%30 | Öldürme hızı |
| `heroes.bao.recovery_after_combo` | 0,45 | 0,3-0,7 | Bao'nun zayıf yanı |
| `heroes.bao.special.cooldown` | 6,0 | 3-12 | Kalabalık kontrolü sıklığı |
| `heroes.bao.special.radius` | 90 | 60-130 | Özel hareketin kapsamı |
| `combat.lane_tolerance` | 28 | 20-40 | Vuruş isabet kolaylığı (şerit) |
| `combat.grab.reach` | 60 | 40-80 | Yakalama kolaylığı |
| `combat.wall_slam.damage` | 15 | 8-25 | Duvara çarptırmanın değeri |
| `combat.thrown.collision_damage` | 10 | 5-20 | Bowling etkisi |
| `enemies.ox.telegraph` | 0,5 | 0,3-0,8 | Öküz okunabilirliği |
| `enemies.ox.charge_speed` | 300 | 200-400 | Öküz tehdidi |
| `enemies.rhino.telegraph` | 0,7 | 0,5-1,0 | Gergedan kaçınma adaleti |
| `enemies.rhino.wall_stun` | 2,0 | 1,5-3,0 | Ceza penceresi |
| `enemies.rhino.contact_damage` | 20 | 12-30 | Gergedan'ın cezası |
| `enemies.*.max_hp` | 40 / 80 | ±%40 | Savaş uzunluğu |

## 8. Acceptance Criteria

Otomatik testler (`tests/unit/test_battle_sim.gd` ve diğerleri). Hepsi geçmeli:
- [ ] 3'lü kombo 30 hasar verir, tam kombo sonrası ≥ 0,4 s toparlanma (`test_three_hit_combo_deals_30_and_locks_bao_for_recovery`).
- [ ] Başka şeritteki düşmana vuruş isabet etmez (`test_attack_misses_target_in_other_lane`).
- [ ] Yakala + fırlat duvara 15 hasar ve sersemleme verir (`test_grab_and_throw_into_wall_slams_and_stuns`), fırlatılan düşman diğerine 10 hasar verir (`test_thrown_ox_hits_next_ox`).
- [ ] Gergedan'a önden vuruş 0 hasar (`clank`), sersemlemeden yakalanamaz.
- [ ] Gergedan şeritte duran kahramana 20 hasar verir. Şerit değiştirince hasar yok, duvara çarpınca sersemler, ceza kombosu hasar verir (`test_rhino_dodge_by_lane_then_wall_stun_then_punish`).
- [ ] Dash ~76 birim gider, 0,38 s'den uzun kilitler, havada çalışmaz.
- [ ] Göbek Darbesi yarıçaptaki tüm düşmanlara 6 hasar verir, dışarıdakini etkilemez, bekleme süresindeyken tekrar çalışmaz.
- [ ] Yakala+Saldır aynı anda: hedef varsa tutar, yoksa saldırır.
- [ ] Tutarken vurulan kahraman düşmanı bırakır. Son düşman ölünce zafer, kahraman ölünce yenilgi.
- [ ] Aynı niyet dizisi aynı sonucu verir (`test_determinism.gd`).
- [ ] Simülasyon dosyaları motor girdisine/düğümlere bağımlı değildir (`test_architecture.gd`).
- [ ] Sahne açılır, 4 düşman görünür, tuşlar sağ %22 şeridinde, duvarlar sol %78'de (ekran görüntüsü karşılaştırması).

Cihazda elle doğrulanacak (henüz yapılmadı): joystick ve dash hissi, tuş büyüklüğü, Gergedan adaleti, bir savaşın süresi (hedef 60-90 s), orta segment Android'de 60 fps.
