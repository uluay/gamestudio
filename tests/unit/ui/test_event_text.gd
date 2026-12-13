extends GutTest
## Olaylarin oyuncunun agzindan anlatimi (tur ozeti): kim, neyi, neden kaybetti/kazandi.

var game: RaconGame


func before_each() -> void:
	var data := RaconData.load_default()
	game = RaconGame.new(data, {"characters": ["cano", "nermin"], "bots": [false, true], "seed": 1})


func test_event_text_capture_by_opponent_is_loss_for_defender() -> void:
	# Arrange
	var e := {"type": "attack_result", "attacker": 1, "defender": 0, "street": 6, "won": true,
		"attack_roll": 6, "defense_roll": 2, "attack_mod": 3, "defense_mod": 1, "defense_card": ""}
	# Act
	var line := RaconEventText.personal(game, e, 0)
	# Assert
	assert_eq(line["kind"], RaconEventText.LOSS)
	assert_true(String(line["text"]).contains("SENDEN ALDI"))
	assert_true(String(line["text"]).contains(game.board.square_name(6)))


func test_event_text_stolen_card_names_card_and_thief() -> void:
	# Arrange
	var e := {"type": "card_stolen", "player": 1, "from": 0, "card": "G1"}
	# Act
	var line := RaconEventText.personal(game, e, 0)
	# Assert
	assert_eq(line["kind"], RaconEventText.LOSS)
	assert_true(String(line["text"]).contains(game.card_name("G1")))
	assert_true(String(line["text"]).contains("Nermin"))


func test_event_text_discarded_card_is_named() -> void:
	# Arrange
	var e := {"type": "card_discarded", "player": 0, "card": "K3"}
	# Act
	var line := RaconEventText.personal(game, e, 0)
	# Assert
	assert_true(String(line["text"]).contains(game.card_name("K3")))


func test_event_text_attack_spends_attackers_card() -> void:
	# Arrange
	var e := {"type": "attack", "attacker": 0, "defender": 1, "street": 6, "card": "G2", "power": 6}
	# Act
	var line := RaconEventText.personal(game, e, 0)
	# Assert
	assert_eq(line["kind"], RaconEventText.LOSS)
	assert_true(String(line["text"]).contains("harcandı"))


func test_event_text_other_players_purchase_is_not_personal() -> void:
	# Arrange
	var e := {"type": "buy", "player": 1, "street": 6, "price": 160}
	# Act
	var line := RaconEventText.personal(game, e, 0)
	# Assert
	assert_true(line.is_empty())


func test_event_text_rent_received_is_gain() -> void:
	# Arrange
	var e := {"type": "rent", "player": 1, "owner": 0, "street": 6, "amount": 20}
	# Act
	var line := RaconEventText.personal(game, e, 0)
	# Assert
	assert_eq(line["kind"], RaconEventText.GAIN)


func test_event_text_rent_note_explains_street_taken_back() -> void:
	# Arrange: oyuncu 0 sokagi aldi, Nermin (1) 7. turda saldiriyla geri aldi
	game.streets.set_owner(6, 1)
	var taken := {6: {"by": 1, "from": 0, "round": 7}}
	# Act
	var note := RaconEventText.rent_note(game, taken, 6, 0)
	# Assert
	assert_true(note.contains("eskiden senindi"))
	assert_true(note.contains("Nermin"))
	assert_true(note.contains("7. turda"))


func test_event_text_rent_note_empty_when_owner_changed_again() -> void:
	# Arrange: kayittaki alan artik sahip degil (ornegin bankaya satildi, baskasi aldi)
	game.streets.set_owner(6, 0)
	var taken := {6: {"by": 1, "from": 0, "round": 7}}
	# Act
	var note := RaconEventText.rent_note(game, taken, 6, 0)
	# Assert
	assert_eq(note, "")


func test_event_text_capture_payment_is_not_called_rent() -> void:
	# Arrange
	var e := {"type": "capture", "player": 0, "from": 1, "street": 6, "paid": 80}
	# Act
	var line := RaconEventText.personal(game, e, 0)
	# Assert
	assert_true(String(line["text"]).contains("kira değil"))
	assert_true(String(line["text"]).contains("SENİN"))


func test_event_text_card_info_shows_power_per_street_type() -> void:
	# Arrange: oyuncu 0 Cano (Gurultulu kartlara +3), G1 Gurultulu
	var p := game.players[0]
	# Act
	var info := RaconEventText.card_info(game, p, "G1")
	# Assert
	var lines: Array = info["lines"]
	assert_eq(info["type_name"], "Gürültülü")
	assert_true(String(info["text"]) != "")
	assert_true(String(lines[0]).ends_with("+3"))
	assert_true(String(lines[1]).ends_with("+1"))
	assert_true(String(lines[2]).contains("+3 daha"))


func test_event_text_card_info_totals_power_on_current_street() -> void:
	# Arrange: Lojman Yolu (6) tekinsizlik 2; Cano + Gurultulu = 3 + 3
	var p := game.players[0]
	# Act
	var info := RaconEventText.card_info(game, p, "G1", 6)
	# Assert
	var joined := "\n".join(info["lines"] as Array)
	assert_true(joined.contains("toplam +6"))


func test_event_text_card_info_polite_card_has_no_cano_bonus() -> void:
	# Arrange
	var p := game.players[0]
	# Act
	var info := RaconEventText.card_info(game, p, "K1")
	# Assert
	var joined := "\n".join(info["lines"] as Array)
	assert_false(joined.contains("yeteneği"))
	assert_true(String((info["lines"] as Array)[0]).ends_with("+1"))


func test_event_text_square_info_baskin_sends_to_karakol_with_fine() -> void:
	# Arrange
	var i := game.board.first_of_type("baskin")
	# Act
	var info := RaconEventText.square_info(game, i)
	# Assert
	var joined := "\n".join(info["lines"] as Array)
	assert_true(joined.contains("Karakol"))
	assert_true(joined.contains(RaconEventText.money(int(game.data.rules["baskin_fine"]))))


func test_event_text_square_info_fatura_names_amount_from_rules() -> void:
	# Arrange
	var i := game.board.first_of_type("fatura")
	# Act
	var info := RaconEventText.square_info(game, i)
	# Assert
	assert_true(String((info["lines"] as Array)[0]).contains(RaconEventText.money(int(game.data.rules["fatura"]))))


func test_event_text_square_info_every_square_has_explanation() -> void:
	# Arrange / Act / Assert: tahtadaki her kare en az bir aciklama satiri verir
	for i in game.board.square_count:
		var info := RaconEventText.square_info(game, i)
		assert_false((info["lines"] as Array).is_empty(), "kare %d" % i)


func test_event_text_square_info_street_shows_owner_and_rent() -> void:
	# Arrange
	game.streets.set_owner(6, 1)
	# Act
	var info := RaconEventText.square_info(game, 6)
	# Assert
	var joined := "\n".join(info["lines"] as Array)
	assert_true(joined.contains("Sahibi: Nermin"))
	assert_true(joined.contains(RaconEventText.money(game.streets.rent(6))))
