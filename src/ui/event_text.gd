class_name RaconEventText
extends RefCounted
## RaconGame olaylarini oyuncuya gosterilecek Turkce metne cevirir.
##
## Ornek: RaconEventText.describe(game, {"type": "buy", "player": 0, "street": 6, "price": 160})
##   -> "Cano, Gül Sokak'ı 160 TL'ye aldı."


static func player_name(game: RaconGame, pid: int) -> String:
	var p := game.players[pid]
	var c: Dictionary = game.data.characters[p.character_id]
	return String(c.get("short_name", short_name(String(c["name"]))))


## "Adanali Cano" -> "Cano": karakter adinin son kelimesi.
static func short_name(full: String) -> String:
	var parts := full.split(" ")
	return parts[parts.size() - 1]


static func money(v: int) -> String:
	return "%d TL" % v


## Olayi metne cevirir; gosterilmeyecek olaylar icin "" doner.
static func describe(game: RaconGame, e: Dictionary) -> String:
	var who := player_name(game, int(e["player"])) if e.has("player") else ""
	match String(e["type"]):
		"turn_start":
			return "— Sıra %s'da (tur %d) —" % [who, int(e["round"])]
		"skip_turn":
			return "%s bu turu bekliyor." % who
		"roll":
			var d: Array = e["dice"]
			return "%s zar attı: %d + %d = %d" % [who, d[0], d[1], int(e["total"])]
		"move_adjust":
			return "%s hareketini %+d ayarladı." % [who, int(e["delta"])]
		"move":
			return ""
		"otogar":
			var cards: Array = e["cards"]
			var extra := ""
			if not cards.is_empty():
				extra = " ve kart" if game.players[int(e["player"])].is_bot else " ve «%s»" % game.card_name(String(cards[0]))
			return "%s Otogar'dan geçti: +%s%s." % [who, money(int(e["money"])), extra]
		"land":
			var sq := int(e["square"])
			return "%s: %s" % [who, game.board.square_name(sq)]
		"to_karakol":
			return "Baskın! %s Karakol'a götürüldü." % who
		"karakol_paid":
			return ""
		"karakol_wait":
			return "%s bir tur bekleyecek." % who
		"dolmus":
			return "%s dolmuşla %s'a geçti." % [who, game.board.square_name(int(e["to"]))]
		"cannot_afford":
			return "%s'ın parası %s'a yetmiyor." % [who, game.board.square_name(int(e["street"]))]
		"buy":
			return "%s, %s'ı %s'ye aldı." % [who, game.board.square_name(int(e["street"])), money(int(e["price"]))]
		"pass":
			return "%s almadı." % who
		"rent":
			return "%s, %s'a %s kira ödedi." % [who, player_name(game, int(e["owner"])), money(int(e["amount"]))]
		"attack":
			return "%s, «%s» kartını açıp %s'na saldırdı! (+%d)" % [
				player_name(game, int(e["attacker"])), game.card_name(String(e["card"])),
				game.board.square_name(int(e["street"])), int(e["power"])]
		"attack_result":
			var a := player_name(game, int(e["attacker"]))
			var d := player_name(game, int(e["defender"]))
			var line := "Zarlar: %s %d+%d=%d · %s %d+%d=%d" % [
				a, int(e["attack_roll"]), int(e["attack_mod"]), int(e["attack_roll"]) + int(e["attack_mod"]),
				d, int(e["defense_roll"]), int(e["defense_mod"]), int(e["defense_roll"]) + int(e["defense_mod"])]
			var dc := String(e["defense_card"])
			var defense := "%s «%s» kartıyla savundu. " % [d, game.card_name(dc)] if dc != "" else "%s kart açmadı. " % d
			return defense + line + (" - %s kazandı!" % a if e["won"] else " - %s savundu!" % d)
		"capture":
			return "%s, %s sokağını %s'dan aldı; saldırı bedeli %s (kira değil)." % [who, game.board.square_name(int(e["street"])),
				player_name(game, int(e["from"])), money(int(e["paid"]))]
		"attack_penalty":
			return "%s saldırıyı kaybetti: %s ceza." % [who, money(int(e["amount"]))]
		"dedikodu":
			var card := game.dedikodu_card(String(e["card"]))
			return "Dedikodu (%s): «%s» %s" % [who, String(card.get("name", "")), String(card.get("text", ""))]
		"card_drawn":
			var cid := String(e.get("card", ""))
			if cid == "":
				return ""
			if game.players[int(e["player"])].is_bot:
				return "%s kart çekti." % who
			return "%s «%s» kartını çekti." % [who, game.card_name(cid)]
		"card_discarded":
			return "%s, %s kartını atmak zorunda kaldı." % [who, _card(game, String(e["card"]))]
		"tek_change":
			return "%s tekinsizliği %d oldu." % [game.board.square_name(int(e["street"])), int(e["value"])]
		"card_stolen":
			var stolen := "" if game.players[int(e["player"])].is_bot and game.players[int(e["from"])].is_bot \
					else " (%s)" % _card(game, String(e["card"]))
			return "%s, %s'dan kart çaldı%s." % [who, player_name(game, int(e["from"])), stolen]
		"himaye":
			return "%s, %s'a himaye koydu." % [who, game.board.square_name(int(e["street"]))]
		"forced_sale":
			return "%s, %s'ı bankaya sattı." % [who, game.board.square_name(int(e["street"]))]
		"bankrupt":
			return "%s iflas etti!" % who
		"game_over":
			return "OYUN BİTTİ: %s kazandı!" % player_name(game, int(e["winner"]))
		"payment":
			var to := int(e["to"])
			var target := "bankaya" if to < 0 else "%s'a" % player_name(game, to)
			return "%s %s %s ödedi (%s)." % [who, target, money(int(e["amount"])), REASON_NAMES.get(String(e["reason"]), "")]
		"bank_gain":
			return "%s bankadan %s aldı." % [who, money(int(e["amount"]))]
	return ""


## Sokagin el degistirme kaydi (taken: sokak -> {"by", "from", "round"}) payer'in eskiden sahip oldugu ve
## saldiriyla kaybettigi bir sokakta kira odedigini gosteriyorsa aciklama doner; yoksa "".
## Ornek: rent_note(game, {5: {"by": 2, "from": 0, "round": 7}}, 5, 0)
##   -> "Bu sokak eskiden senindi; Nermin 7. turda saldırıyla senden geri aldı."
static func rent_note(game: RaconGame, taken: Dictionary, street: int, payer: int) -> String:
	if not taken.has(street):
		return ""
	var t: Dictionary = taken[street]
	if int(t["from"]) != payer or int(t["by"]) != game.streets.owner_of(street):
		return ""
	return "Bu sokak eskiden senindi; %s %d. turda saldırıyla senden geri aldı." % [
		player_name(game, int(t["by"])), int(t["round"])]


## Kultur Soku karti bilgi penceresinin icerigi. street >= 0 ise o sokaktaki gucu de hesaplar.
## Donen: {"name", "type_name", "text", "lines": Array[String]}.
## Ornek: card_info(game, game.players[0], "G1", 6)["lines"][0] -> "Sakin sokaklarda (tekinsizlik 1-3): +3"
static func card_info(game: RaconGame, p: PlayerState, cid: String, street: int = -1) -> Dictionary:
	var ctype := game.card_type(cid)
	var flavour := ""
	for card: Dictionary in game.data.cards["kultur"]:
		if String(card["id"]) == cid:
			flavour = String(card.get("text", ""))
	var rules := game.data.rules
	var low_max := int(rules["card_power_low_max_tekinsizlik"])
	var t_max := int(rules["tekinsizlik_max"])
	var lines: Array[String] = [
		"Sakin sokaklarda (tekinsizlik %d-%d): +%d" % [int(rules["tekinsizlik_min"]), low_max,
			RaconCardRules.card_power(rules, ctype, low_max)],
		"Tekinsiz sokaklarda (tekinsizlik %d-%d): +%d" % [low_max + 1, t_max, RaconCardRules.card_power(rules, ctype, t_max)],
	]
	var ab := game.character_ability(p)
	if ab["type"] == "card_bonus" and ab["card_type"] == ctype:
		lines.append("%s yeteneği: bu türde +%d daha (her turda bir kez; %s)." % [player_name(game, p.id), int(ab["value"]),
			"şu an kullanılabilir" if not p.ability_used else "bu tur kullanıldı"])
	if street >= 0:
		var tek := game.streets.tekinsizlik(street)
		lines.append("Şu anki sokak %s (tekinsizlik %d): toplam +%d" % [game.board.square_name(street), tek,
			game.card_power(p, ctype, tek)])
	lines.append("Saldırırken ya da savunurken açılır; açılınca elden gider.")
	return {"name": game.card_name(cid), "type_name": "Gürültülü" if ctype == "loud" else "Kibar",
		"text": flavour, "lines": lines}


## Tahtadaki bir karenin bilgi penceresi icerigi: ne ise yaradigi, sokaksa fiyat/kira/savunma/sahip.
## Degerler kurallardan (rules.json, board.json) okunur. Donen: {"name", "kind", "lines": Array[String]}.
## Ornek: square_info(game, 5) -> {"name": "Fatura", "kind": "Özel kare", "lines": ["Durursan bankaya 100 TL ödersin.", ...]}
static func square_info(game: RaconGame, i: int) -> Dictionary:
	var r := game.data.rules
	var lines: Array[String] = []
	var kind := "Özel kare"
	match game.board.square_type(i):
		"start":
			lines.append("Başlangıç karesi. Üstünden geçince ya da üstüne gelince bankadan %s ve %d Kültür Şoku kartı alırsın." % [
				money(int(r["otogar_bonus_money"])), int(r["otogar_bonus_cards"])])
			lines.append("Elin doluysa (%d kart) kart verilmez, para yine gelir." % int(r["hand_cap"]))
		"fatura":
			lines.append("Durursan bankaya %s fatura ödersin." % money(int(r["fatura"])))
			lines.append("Paran yetmezse sokak satman gerekir; o da yetmezse iflas edersin.")
		"baskin":
			lines.append("Polis baskını! Durursan doğrudan Karakol'a gönderilirsin (Otogar'dan geçmezsin, para ve kart almazsın).")
			lines.append("Karakol'da seçim: %s ceza öde ve oynamaya devam et, ya da ödemeden 1 tur bekle." % money(int(r["baskin_fine"])))
		"karakol":
			lines.append("Zarla buraya gelirsen sadece ziyarettesin, bir şey olmaz.")
			lines.append("Baskın karesinden ya da bir Dedikodu kartıyla gönderilirsen: %s ceza öde ya da 1 tur bekle." % money(int(r["baskin_fine"])))
		"dedikodu":
			lines.append("Durursan 1 Dedikodu kartı çekilir ve hemen uygulanır (para, kart, hareket, tekinsizlik gibi).")
			lines.append("Destede %d Dedikodu kartı var; iyisi de kötüsü de çıkabilir. Elde tutulmaz." % (game.data.cards["dedikodu"] as Array).size())
		"kart":
			lines.append("Durursan 1 Kültür Şoku kartı çekersin (elin doluysa, %d kart, çekemezsin)." % int(r["hand_cap"]))
			lines.append("Bu kartlarla saldırır ya da savunursun.")
		"dolmus":
			lines.append("Durursan %s ödeyip diğer Dolmuş Durağı'na geçebilirsin; istemezsen kalırsın." % money(int(r["dolmus_fee"])))
			lines.append("Geçtiğin durakta bir şey olmaz, sıra biter.")
		"cay":
			lines.append("Dinlenme yeri: durursan bir şey olmaz.")
		"street":
			kind = "Sokak · %s" % String((game.data.board["regions"] as Dictionary)[game.board.region_of(i)]["name"])
			var o := game.streets.owner_of(i)
			lines.append("Sahibi: %s" % ("yok (satılık)" if o == RaconStreets.NO_OWNER else player_name(game, o)))
			lines.append("Tekinsizlik %d · fiyat %s · kira %s" % [game.streets.tekinsizlik(i), money(game.streets.price(i)),
				money(game.streets.rent(i))])
			lines.append("Savunma bonusu: +%d%s" % [game.streets.defense_bonus(i),
				" (himaye jetonu var)" if game.streets.has_himaye(i) else ""])
			var reg := game.board.region_of(i)
			var info: Dictionary = (game.data.board["regions"] as Dictionary)[reg]
			lines.append("Bölgenin %d sokağı tek kişinin olursa Ağa olur: kira %s, savunma +%d. Bir bölgede Ağa olan oyunu kazanır." % [
				game.board.streets_in_region(reg).size(), money(int(info["agha_rent"])), int(r["agha_defense_bonus"])])
			lines.append("Başkasının sokağına gelirsen: kira öde ya da kart açıp saldır. Kazanırsan fiyatın yarısını öder, sokağı alırsın; kaybedersen kiranın %d katı ceza." % int(r["attack_loss_rent_multiplier"]))
	return {"name": game.board.square_name(i), "kind": kind, "lines": lines}


const REASON_NAMES := {"fatura": "Fatura", "karakol": "Karakol cezası", "dolmus": "Dolmuş", "dedikodu": "Dedikodu"}
const GAIN := "gain"
const LOSS := "loss"
const INFO := "info"


static func _card(game: RaconGame, cid: String) -> String:
	return "«%s»" % game.card_name(cid)


static func _line(text: String, kind: String) -> Dictionary:
	return {"text": text, "kind": kind}


## Olayin h oyuncusunu nasil etkiledigini onun agzindan anlatir ("Nermin Emekli Parki'ni senden aldi").
## Donen: {"text", "kind": "gain"/"loss"/"info"}; h'yi ilgilendirmiyorsa {}.
static func personal(game: RaconGame, e: Dictionary, h: int) -> Dictionary:
	var pid := int(e.get("player", -1))
	var me := pid == h
	var sq_name := game.board.square_name(int(e["street"])) if e.has("street") else ""
	match String(e["type"]):
		"buy":
			if me:
				return _line("%s sokağını satın aldın (−%s)." % [sq_name, money(int(e["price"]))], GAIN)
		"rent":
			if me:
				return _line("%s sokağında %s'a kira ödedin (−%s)." % [sq_name, player_name(game, int(e["owner"])),
					money(int(e["amount"]))], LOSS)
			if int(e["owner"]) == h:
				return _line("%s, %s sokağın için kira ödedi (+%s)." % [player_name(game, pid), sq_name, money(int(e["amount"]))], GAIN)
		"attack":
			if int(e["attacker"]) == h:
				return _line("%s kartını %s saldırısında açtın; kart harcandı." % [_card(game, String(e["card"])),
					game.board.square_name(int(e["street"]))], LOSS)
		"attack_result":
			var a := int(e["attacker"])
			var d := int(e["defender"])
			var street := game.board.square_name(int(e["street"]))
			if d == h:
				var dc := String(e["defense_card"])
				var spent := " Savunmada %s kartını harcadın." % _card(game, dc) if dc != "" else ""
				if e["won"]:
					return _line("%s saldırıyla %s sokağını SENDEN ALDI (zar %d+%d karşı %d+%d).%s" % [player_name(game, a), street,
						int(e["attack_roll"]), int(e["attack_mod"]), int(e["defense_roll"]), int(e["defense_mod"]), spent], LOSS)
				return _line("%s'ın %s saldırısını püskürttün (zar %d+%d karşı %d+%d).%s" % [player_name(game, a), street,
					int(e["defense_roll"]), int(e["defense_mod"]), int(e["attack_roll"]), int(e["attack_mod"]), spent], GAIN)
			if a == h:
				if e["won"]:
					return _line("Saldırıyı kazandın: %s artık senin." % street, GAIN)
				return _line("%s saldırısını kaybettin." % street, LOSS)
		"capture":
			if me:
				return _line("%s artık SENİN. Saldırıyı kazanan, fiyatın yarısını eski sahibine öder: %s'a %s saldırı bedeli (kira değil)." % [
					sq_name, player_name(game, int(e["from"])), money(int(e["paid"]))], INFO)
			if int(e["from"]) == h:
				return _line("%s, %s sokağını aldığı için sana saldırı bedeli ödedi (+%s)." % [player_name(game, pid), sq_name, money(int(e["paid"]))], GAIN)
		"attack_penalty":
			if me:
				return _line("Saldırı cezası: %s'a %s ödedin." % [player_name(game, int(e["owner"])), money(int(e["amount"]))], LOSS)
			if int(e["owner"]) == h:
				return _line("%s saldırıyı kaybedip sana ceza ödedi (+%s)." % [player_name(game, pid), money(int(e["amount"]))], GAIN)
		"otogar":
			if me:
				var cards: Array = e["cards"]
				if cards.is_empty():
					return _line("Otogar'dan geçtin: +%s (elin dolu olduğu için kart alamadın)." % money(int(e["money"])), GAIN)
				return _line("Otogar'dan geçtin: +%s ve %s kartı." % [money(int(e["money"])), _card(game, String(cards[0]))], GAIN)
		"card_drawn":
			if me:
				if e.get("hand_full", false):
					return _line("Elin dolu (en fazla %d kart): yeni kart alamadın." % int(game.data.rules["hand_cap"]), INFO)
				return _line("%s kartını çektin." % _card(game, String(e["card"])), GAIN)
		"card_discarded":
			if me:
				return _line("Dedikodu yüzünden %s kartın atıldı (rastgele seçildi)." % _card(game, String(e["card"])), LOSS)
		"card_stolen":
			if me:
				return _line("%s'dan %s kartını çaldın." % [player_name(game, int(e["from"])), _card(game, String(e["card"]))], GAIN)
			if int(e["from"]) == h:
				return _line("%s Dedikodu ile %s kartını SENDEN ÇALDI." % [player_name(game, pid), _card(game, String(e["card"]))], LOSS)
		"dedikodu":
			if me:
				var card := game.dedikodu_card(String(e["card"]))
				return _line("Dedikodu: «%s» %s" % [String(card.get("name", "")), String(card.get("text", ""))], INFO)
		"payment":
			var reason := String(REASON_NAMES.get(String(e["reason"]), ""))
			if me:
				var target := "bankaya" if int(e["to"]) < 0 else "%s'a" % player_name(game, int(e["to"]))
				return _line("%s: %s %s ödedin." % [reason, target, money(int(e["amount"]))], LOSS)
			if int(e["to"]) == h:
				return _line("%s: %s sana %s ödedi." % [reason, player_name(game, pid), money(int(e["amount"]))], GAIN)
		"bank_gain":
			if me:
				return _line("Bankadan %s aldın." % money(int(e["amount"])), GAIN)
		"forced_sale":
			if me:
				return _line("Borcunu ödemek için %s bankaya yarı fiyata satıldı (+%s)." % [sq_name, money(int(e.get("amount", 0)))], LOSS)
		"to_karakol":
			if me:
				return _line("Baskın! Karakol'a götürüldün.", INFO)
		"karakol_wait":
			if me:
				return _line("Karakol'da bir tur bekleyeceksin.", INFO)
		"skip_turn":
			if me:
				return _line("Bu turu bekledin.", INFO)
		"tek_change":
			if game.streets.owner_of(int(e["street"])) == h:
				return _line("%s sokağının tekinsizliği %d oldu." % [sq_name, int(e["value"])], INFO)
		"himaye":
			if me:
				return _line("%s sokağına himaye koydun (+savunma)." % sq_name, GAIN)
		"bankrupt":
			if me:
				return _line("İflas ettin.", LOSS)
	return {}
