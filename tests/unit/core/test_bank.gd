extends GutTest
## Odeme, zorla satis ve iflas. Sozlesme testi: gonderilen veriyi okur.

var board: RaconBoard
var streets: RaconStreets
var bank: RaconBank
var players: Array[PlayerState] = []


func before_each() -> void:
	var data := RaconData.load_default()
	board = RaconBoard.new(data.board)
	streets = RaconStreets.new(data, board)
	bank = RaconBank.new(data, board, streets)
	players = []
	for i in 3:
		var p := PlayerState.new(i, "cano")
		p.money = int(data.rules["start_money"])
		players.append(p)


func test_bank_player_payment_conserves_total_money() -> void:
	# Arrange
	var total := players[0].money + players[1].money
	# Act
	var r := bank.charge(players, 0, 123, 1)
	# Assert
	assert_eq(r["paid"], 123)
	assert_false(r["bankrupt"])
	assert_eq(players[0].money + players[1].money, total)


func test_bank_payment_to_bank_removes_money_from_payer() -> void:
	# Arrange / Act
	bank.charge(players, 0, 100)
	# Assert
	assert_eq(players[0].money, 1400)


func test_bank_shortfall_sells_street_to_bank_at_half_price() -> void:
	# Arrange
	players[0].money = 0
	var s: int = board.streets_in_region("tepe")[0]
	streets.set_owner(s, 0)
	# Act
	var r := bank.charge(players, 0, 200, 1)
	# Assert
	assert_eq(streets.owner_of(s), RaconStreets.NO_OWNER)
	assert_eq(r["sold"], [s] as Array[int])
	assert_eq(players[1].money, 1700)
	assert_eq(players[0].money, 50, "500'un yarisi 250 eksi 200")


func test_bank_shortfall_sells_least_complete_region_first() -> void:
	# Arrange
	players[0].money = 0
	for s in board.streets_in_region("huzur"):
		streets.set_owner(s, 0)
	var lone: int = board.streets_in_region("tepe")[0]
	streets.set_owner(lone, 0)
	# Act
	bank.charge(players, 0, 100)
	# Assert
	assert_eq(streets.owner_of(lone), RaconStreets.NO_OWNER)
	assert_eq(streets.agha_regions(0), ["huzur"] as Array[String])


func test_bank_assets_do_not_cover_debt_causes_bankruptcy() -> void:
	# Arrange
	players[0].money = 10
	players[0].hand = ["loud"] as Array[String]
	var s: int = board.streets_in_region("huzur")[0]
	streets.set_owner(s, 0)
	# Act
	var r := bank.charge(players, 0, 5000, 1)
	# Assert
	assert_true(r["bankrupt"])
	assert_true(players[0].eliminated)
	assert_eq(streets.owner_of(s), RaconStreets.NO_OWNER)
	assert_eq(players[0].hand.size(), 0)
	assert_eq(players[1].money, 1500 + 10 + 50, "elde kalan para ve satilan sokak alacakliya")


func test_bank_zero_charge_changes_nothing() -> void:
	# Arrange / Act
	var r := bank.charge(players, 0, 0)
	# Assert
	assert_eq(r["paid"], 0)
	assert_eq(players[0].money, 1500)
