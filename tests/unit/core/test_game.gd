extends GutTest
## Oyun akisi (RaconGame): tur, satin alma, kira, saldiri, kareler, Dedikodu, kazanma, iflas.
## Sozlesme testi: gonderilen JSON verisini okur. Zarlar RaconDice.scripted ile belirlenir.

var data: RaconData


func before_each() -> void:
	data = RaconData.load_default()


## Iki insan oyunculu oyun; zarlar sirayla verilen degerler. Eller bos baslar.
func _make_game(dice_values: Array[int], chars: Array = ["nermin", "nermin"]) -> RaconGame:
	var game := RaconGame.new(data, {"characters": chars, "bots": [], "seed": 1})
	game.dice = RaconDice.scripted(dice_values)
	for p in game.players:
		p.hand.clear()
	return game


## pending olana veya oyun bitene kadar ilerler; tum olaylari toplar.
func _run_until_pending(game: RaconGame, max_steps: int = 50) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for _i in max_steps:
		if not game.pending.is_empty() or game.is_over():
			break
		all.append_array(game.advance())
	return all


func _types(events: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for e in events:
		out.append(String(e["type"]))
	return out


func test_game_setup_deals_start_hand_and_money() -> void:
	# Arrange / Act
	var game := RaconGame.new(data, {"characters": ["cano", "riza", "sukriye"], "bots": [], "seed": 5})
	# Assert
	for p in game.players:
		assert_eq(p.hand.size(), int(data.rules["start_hand"]))
		assert_eq(p.money, int(data.rules["start_money"]))
	assert_eq(game.kultur_deck.size(), 30 - 3 * int(data.rules["start_hand"]))


func test_game_same_seed_gives_same_bot_game() -> void:
	# Arrange
	var setup := {"characters": ["cano", "berkcan", "nermin", "riza"], "bots": [true, true, true, true], "seed": 42}
	var g1 := RaconGame.new(data, setup)
	var g2 := RaconGame.new(data, setup)
	# Act
	while not g1.is_over():
		g1.advance()
	while not g2.is_over():
		g2.advance()
	# Assert
	assert_eq(g1.winner, g2.winner)
	assert_eq(g1.round_number, g2.round_number)


func test_game_buy_unowned_street_transfers_ownership() -> void:
	# Arrange: 0 -> 6 (Memur, 160)
	var game := _make_game([3, 3])
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	assert_eq(game.pending["kind"], "buy")
	# Act
	var events := game.submit("buy")
	# Assert
	assert_eq(game.streets.owner_of(6), 0)
	assert_eq(game.players[0].money, 1500 - 160)
	assert_true(_types(events).has("buy"))


func test_game_pass_on_street_keeps_it_unowned() -> void:
	# Arrange
	var game := _make_game([3, 3])
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	# Act
	game.submit("pass")
	# Assert
	assert_eq(game.streets.owner_of(6), RaconStreets.NO_OWNER)
	assert_eq(game.players[0].money, 1500)


func test_game_rent_moves_money_to_owner() -> void:
	# Arrange
	var game := _make_game([3, 3])
	game.streets.set_owner(6, 1)
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	assert_eq(game.pending["kind"], "rent_or_attack")
	# Act
	game.submit("rent")
	# Assert
	assert_eq(game.players[0].money, 1500 - 20)
	assert_eq(game.players[1].money, 1500 + 20)


func test_game_attack_option_needs_card() -> void:
	# Arrange
	var game := _make_game([3, 3])
	game.streets.set_owner(6, 1)
	_run_until_pending(game)
	game.submit("roll")
	# Act
	_run_until_pending(game)
	# Assert
	assert_eq(game.pending["options"].size(), 1, "kartsiz oyuncu yalniz kira odeyebilir")


func test_game_attack_win_captures_and_pays_half_price() -> void:
	# Arrange: hareket 3+3, saldiri zari 6, savunma zari 1
	var game := _make_game([3, 3, 6, 1])
	game.streets.set_owner(6, 1)
	game.players[0].hand.append("G1")
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	game.submit("attack_loud")
	assert_eq(game.pending["kind"], "defend")
	assert_eq(game.pending["player"], 1)
	# Act
	var events := game.submit("none")
	# Assert
	assert_eq(game.streets.owner_of(6), 0)
	assert_eq(game.players[0].money, 1500 - 80)
	assert_eq(game.players[1].money, 1500 + 80)
	assert_true(game.players[0].hand.is_empty(), "saldiri karti harcanir")
	assert_true(_types(events).has("capture"))


func test_game_attack_loss_pays_double_rent() -> void:
	# Arrange: saldiri 1 + 3 = 4, savunma 6 + 1 = 7
	var game := _make_game([3, 3, 1, 6])
	game.streets.set_owner(6, 1)
	game.players[0].hand.append("G1")
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	game.submit("attack_loud")
	# Act
	game.submit("none")
	# Assert
	assert_eq(game.streets.owner_of(6), 1)
	assert_eq(game.players[0].money, 1500 - 40)
	assert_eq(game.players[1].money, 1500 + 40)


func test_game_attack_tie_goes_to_defender() -> void:
	# Arrange: saldiri 2 + 3 = 5, savunma 4 + 1 = 5
	var game := _make_game([3, 3, 2, 4])
	game.streets.set_owner(6, 1)
	game.players[0].hand.append("G1")
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	game.submit("attack_loud")
	# Act
	game.submit("none")
	# Assert
	assert_eq(game.streets.owner_of(6), 1)


func test_game_defender_card_adds_power_and_is_spent() -> void:
	# Arrange: saldiri 5 + 3 = 8, savunma 3 + 1 + 3 (gurultulu, tek 2) = 7 -> saldiran kazanir
	var game := _make_game([3, 3, 5, 3])
	game.streets.set_owner(6, 1)
	game.players[0].hand.append("G1")
	game.players[1].hand.append("G2")
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	game.submit("attack_loud")
	# Act
	var events := game.submit("loud")
	# Assert
	var result: Dictionary = {}
	for e in events:
		if e["type"] == "attack_result":
			result = e
	assert_eq(result["defense_mod"], 4)
	assert_true(result["won"])
	assert_true(game.players[1].hand.is_empty())


func test_game_cano_loud_bonus_applies_once_per_cycle() -> void:
	# Arrange
	var game := _make_game([], ["cano", "riza"])
	var p := game.players[0]
	# Act
	var first := game.card_power(p, "loud", 2, true)
	var second := game.card_power(p, "loud", 2, true)
	# Assert
	assert_eq(first, 3 + 3)
	assert_eq(second, 3)


func test_game_riza_defense_bonus_adds_one() -> void:
	# Arrange
	var game := _make_game([], ["cano", "riza"])
	game.streets.set_owner(6, 1)
	# Act
	var base := game.defense_base(game.players[1], 6)
	# Assert
	assert_eq(base, 1 + 1)


func test_game_sukriye_cuts_attacker_card_power() -> void:
	# Arrange: saldiran Cano (+3 bonus), savunan Sukriye (-1)
	var game := _make_game([3, 3, 6, 1], ["cano", "sukriye"])
	game.streets.set_owner(6, 1)
	game.players[0].hand.append("G1")
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	# Act
	game.submit("attack_loud")
	# Assert
	assert_eq(game.pending["context"]["attack_power"], 3 + 3 - 1)


func test_game_one_agha_region_wins() -> void:
	# Arrange: oyuncu 0 Memur'un 2 sokagina sahip, 9'a iner (4+5)
	var game := _make_game([4, 5])
	game.streets.set_owner(6, 0)
	game.streets.set_owner(7, 0)
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	# Act
	var events := game.submit("buy")
	# Assert
	assert_true(game.is_over())
	assert_eq(game.winner, 0)
	assert_eq(game.win_reason, "agha")
	assert_true(_types(events).has("game_over"))


func test_game_passing_start_gives_money_and_card() -> void:
	# Arrange: 28 + 5 -> 1 (Otogar gecilir)
	var game := _make_game([2, 3])
	game.players[0].position = 28
	_run_until_pending(game)
	# Act
	var events := game.submit("roll")
	events.append_array(_run_until_pending(game))
	# Assert
	assert_eq(game.players[0].position, 1)
	assert_eq(game.players[0].money, 1500 + 200)
	assert_eq(game.players[0].hand.size(), 1)
	assert_true(_types(events).has("otogar"))


func test_game_fatura_charges_bank() -> void:
	# Arrange: 0 -> 5 (Fatura)
	var game := _make_game([2, 3])
	_run_until_pending(game)
	game.submit("roll")
	# Act
	_run_until_pending(game)
	# Assert
	assert_eq(game.players[0].money, 1500 - 100)


func test_game_baskin_sends_to_karakol_and_wait_skips_turn() -> void:
	# Arrange: 18 -> 24 (Baskin)
	var game := _make_game([3, 3])
	game.players[0].position = 18
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	assert_eq(game.pending["kind"], "karakol")
	# Act
	game.submit("wait")
	# Assert
	assert_eq(game.players[0].position, 8)
	assert_true(game.players[0].skip_next_turn)
	assert_eq(game.players[0].money, 1500)


func test_game_karakol_pay_charges_fine() -> void:
	# Arrange
	var game := _make_game([3, 3])
	game.players[0].position = 18
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	# Act
	game.submit("pay")
	# Assert
	assert_eq(game.players[0].money, 1500 - 50)
	assert_false(game.players[0].skip_next_turn)


func test_game_turn_passes_to_next_player_and_counts_rounds() -> void:
	# Arrange: oyuncu 0 -> Fatura (5), oyuncu 1 -> Fatura (5)
	var game := _make_game([2, 3, 2, 3])
	_run_until_pending(game)
	game.submit("roll")
	_run_until_pending(game)
	assert_eq(game.current, 1)
	assert_eq(game.round_number, 1)
	game.submit("roll")
	# Act
	_run_until_pending(game)
	# Assert
	assert_eq(game.current, 0)
	assert_eq(game.round_number, 2)


func test_game_bankruptcy_leaves_last_player_winner() -> void:
	# Arrange: oyuncu 0'in 50 parasi var, Fatura (100) oder
	var game := _make_game([2, 3])
	game.players[0].money = 50
	_run_until_pending(game)
	game.submit("roll")
	# Act
	var events := _run_until_pending(game)
	# Assert
	assert_true(game.players[0].eliminated)
	assert_true(game.is_over())
	assert_eq(game.winner, 1)
	assert_eq(game.win_reason, "last")
	assert_true(_types(events).has("bankrupt"))


func test_game_nermin_gets_move_adjust_every_third_turn() -> void:
	# Arrange
	var game := _make_game([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	var seen := 0
	# Act: oyuncu 0 icin 3 tur
	for _turn in 6:
		_run_until_pending(game)
		if game.pending.is_empty():
			break
		game.submit("roll")
		_run_until_pending(game)
		if not game.pending.is_empty() and game.pending["kind"] == "move_adjust":
			seen += 1
			assert_eq(game.pending["player"], 0)
			assert_eq(game.players[0].turns_taken, 3)
			break
		while not game.pending.is_empty() and game.pending["kind"] != "roll":
			game.submit(game.pending["options"][0]["id"])
			_run_until_pending(game)
	# Assert
	assert_eq(seen, 1)


func test_game_dedikodu_bank_gain_pays_player() -> void:
	# Arrange: 0 -> 2 (Dedikodu), destenin basi D5 (+100)
	var game := _make_game([1, 1])
	var d5 := game.dedikodu_card("D5")
	game.dedikodu_deck.erase(d5)
	game.dedikodu_deck.push_front(d5)
	_run_until_pending(game)
	game.submit("roll")
	# Act
	_run_until_pending(game)
	# Assert
	assert_eq(game.players[0].money, 1500 + 100)
	assert_eq(game.dedikodu_deck.back()["id"], "D5", "cekilen kart destenin altina gider")


func test_game_dedikodu_collect_from_each_takes_from_opponents() -> void:
	# Arrange
	var game := _make_game([1, 1])
	var d := game.dedikodu_card("D12")
	game.dedikodu_deck.erase(d)
	game.dedikodu_deck.push_front(d)
	_run_until_pending(game)
	game.submit("roll")
	# Act
	_run_until_pending(game)
	# Assert
	assert_eq(game.players[0].money, 1500 + 30)
	assert_eq(game.players[1].money, 1500 - 30)


func test_game_dedikodu_no_attack_removes_attack_option() -> void:
	# Arrange
	var game := _make_game([])
	var p := game.players[0]
	p.hand.append("G1")
	# Act
	game.effects.append({"type": "no_attack", "owner": 0})
	# Assert
	assert_false(game.attack_allowed(p))


func test_game_invalid_submit_is_ignored() -> void:
	# Arrange
	var game := _make_game([3, 3])
	_run_until_pending(game)
	# Act
	game.submit("hile")
	# Assert
	assert_eq(game.pending["kind"], "roll")


func test_game_bots_finish_many_games_without_errors() -> void:
	# Arrange
	var finished := 0
	# Act
	for s in 20:
		var game := RaconGame.new(data, {"characters": ["cano", "berkcan", "nermin", "riza", "sukriye"],
			"bots": [true, true, true, true, true], "seed": 100 + s})
		var steps := 0
		while not game.is_over() and steps < 20000:
			game.advance()
			steps += 1
		if game.is_over() and game.win_reason == "agha" or game.win_reason == "last":
			finished += 1
	# Assert
	assert_eq(finished, 20)


func test_game_attack_option_names_card_to_be_played() -> void:
	# Arrange
	var game := _make_game([3, 3])
	game.streets.set_owner(6, 1)
	game.players[0].hand.append("G1")
	_run_until_pending(game)
	game.submit("roll")
	# Act
	_run_until_pending(game)
	# Assert
	var label := String(game.pending["options"][1]["label"])
	assert_true(label.contains(game.card_name("G1")), "saldiri dugmesi acilacak kartin adini gostermeli")


func test_game_fatura_emits_payment_event() -> void:
	# Arrange: 0 -> 5 (Fatura)
	var game := _make_game([2, 3])
	_run_until_pending(game)
	game.submit("roll")
	# Act
	var events := _run_until_pending(game)
	# Assert
	var found := false
	for e in events:
		if e["type"] == "payment" and e["reason"] == "fatura" and int(e["amount"]) == 100:
			found = true
	assert_true(found, "Fatura odemesi olay olarak bildirilmeli")
