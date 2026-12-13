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
