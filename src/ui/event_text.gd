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
			return "%s cezayı ödedi." % who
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
			return "%s sokağı ele geçirdi, %s ödedi." % [who, money(int(e["paid"]))]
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
			return "%s bir kart attı." % who
		"tek_change":
			return "%s tekinsizliği %d oldu." % [game.board.square_name(int(e["street"])), int(e["value"])]
		"card_stolen":
			return "%s, %s'dan kart çaldı." % [who, player_name(game, int(e["from"]))]
		"himaye":
			return "%s, %s'a himaye koydu." % [who, game.board.square_name(int(e["street"]))]
		"forced_sale":
			return "%s, %s'ı bankaya sattı." % [who, game.board.square_name(int(e["street"]))]
		"bankrupt":
			return "%s iflas etti!" % who
		"game_over":
			return "OYUN BİTTİ: %s kazandı!" % player_name(game, int(e["winner"]))
	return ""
