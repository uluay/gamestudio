# Game Concept: RACON — Mahalle Senin mi?

*Created: 2026-12-13*
*Status: Draft (oyun dokümanından türetildi)*
*Source: Oyun Dokümanı (docx), design/balance/racon-balance-report.md*

---

## Elevator Pitch

> Büyük Racon Bodrum'a emekli oldu, mahalleler sahipsiz kaldı. Zarı at, sokakları al,
> rakibin sokağına kira ödemek yerine "Kültür Şoku" saldırısı yap: davul zurna mı,
> glütensiz simit mi? Bir mahallenin üç sokağını toplayan Mahalle Ağası olur ve oyunu kazanır.

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Zar ve kart tabanlı mülk ele geçirme masa oyunu (dijital uyarlama) |
| **Platform** | Android — telefon ve tablet, dinamik ekran boyutu |
| **Engine** | Godot 4.6, GDScript, Compatibility renderer |
| **Player Count** | 2-5 (botlara karşı ve çevrimiçi çok oyunculu) |
| **Session Length** | Hedef 30-40 dk (medyan 28-37 tur, simülasyon) |
| **Audience** | Türkçe konuşan masa oyunu ve parti oyunu oyuncuları |
| **Tone** | Komik, mahalle kültürü ve kendi kendine dalga geçen Türk mizahı |

## Core Loop

1. Zar at ve ilerle → 2. Otogar'dan geçtiysen para ve kart al → 3. Karenin işlemini yap
(sokak al, kira öde veya Kültür Şoku saldırısı) → 4. Takas/satış → sıra sonraki oyuncuda.
Kazanma: bir bölgede Mahalle Ağası olan ilk oyuncu (karar: 2 yerine 1 bölge).

## Pillars (taslak, onay bekliyor)

1. **Zar şansı belirleyici:** bonuslar zarın önüne geçmez (saldırı kazanma ~%31-47, orta bölgede ~%45).
2. **Kültür çatışması komik:** her kart tezatlık kuralıyla (gürültülü ↔ kibar) hem mizah hem strateji.
3. **Kısa ve temiz oyun:** mobilde 30-40 dk, takılma yok.
4. **Herkes oynanabilir:** beş karakter dengeli (adil payın ±%20'si içinde).

## Dokümandan Sapmalar (onaylı / onay bekliyor)

| Değişiklik | Durum |
|---|---|
| Kazanma: 2 bölge → **1 bölgede Ağa** | Onaylandı (kullanıcı) |
| Savunma bonusu 1,1,2,2,3,3 → **1,1,1,1,2,2** | Denge raporunda; onay bekliyor |
| Şükriye: Dedikodu iptali → **rakibin kart gücünü 1 düşür** | Onay bekliyor |
| Cano/Berkcan +2 → +3; Nermin ±1 her 3. turda | Denge raporunda; onay bekliyor |

## Open Questions

- Çevrimiçi modda eşleşme biçimi (oda kodu, hızlı eşleşme, arkadaş daveti)
- Bot zorluk seviyeleri ve isimleri
- Monetizasyon (şu an belirlenmedi)
- Yerelleştirme kapsamı (yalnızca Türkçe mi, İngilizce de mi)
