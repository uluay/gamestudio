extends GutTest
## Sokak mulkiyeti, kira, Aga ve savunma bonusu. Sozlesme testi: gonderilen veriyi okur.

var board: RaconBoard
var streets: RaconStreets


func before_each() -> void:
	var data := RaconData.load_default()
	board = RaconBoard.new(data.board)
	streets = RaconStreets.new(data, board)


func _own_region(region: String, player_id: int) -> void:
	for s in board.streets_in_region(region):
		streets.set_owner(s, player_id)


func test_streets_new_game_starts_unowned_with_region_values() -> void:
	# Arrange
	var tepe: int = board.streets_in_region("tepe")[0]
	# Act / Assert
	assert_eq(streets.owner_of(tepe), RaconStreets.NO_OWNER)
	assert_eq(streets.tekinsizlik(tepe), 6)
	assert_eq(streets.price(tepe), 500)


func test_streets_agha_requires_all_three_streets() -> void:
	# Arrange
	var hs := board.streets_in_region("huzur")
	streets.set_owner(hs[0], 0)
	streets.set_owner(hs[1], 0)
	streets.set_owner(hs[2], 1)
	# Act
	var before := streets.agha_regions(0)
	streets.set_owner(hs[2], 0)
	var after := streets.agha_regions(0)
	# Assert
	assert_eq(before, [] as Array[String])
	assert_eq(after, ["huzur"] as Array[String])


func test_streets_agha_doubles_rent() -> void:
	# Arrange
	var hs := board.streets_in_region("huzur")
	streets.set_owner(hs[0], 0)
	streets.set_owner(hs[1], 0)
	var rent_without_agha := streets.rent(hs[0])
	# Act
	streets.set_owner(hs[2], 0)
	# Assert
	assert_eq(rent_without_agha, 10)
	assert_eq(streets.rent(hs[0]), 20)


func test_streets_losing_one_street_ends_agha_and_rent_bonus() -> void:
	# Arrange
	_own_region("sanayi", 0)
	var sanayi := board.streets_in_region("sanayi")
	assert_eq(streets.rent(sanayi[0]), 70)
	# Act
	streets.set_owner(sanayi[0], 1)
	# Assert
	assert_eq(streets.rent(sanayi[1]), 35)
	assert_eq(streets.agha_regions(0).size(), 0)


func test_streets_defense_bonus_follows_data_table_per_tekinsizlik() -> void:
	# Arrange
	var s: int = board.streets_in_region("huzur")[0]
	var expected := {1: 1, 2: 1, 3: 1, 4: 1, 5: 2, 6: 2}
	# Act / Assert
	for t: int in expected:
		streets.change_tekinsizlik(s, t - streets.tekinsizlik(s))
		assert_eq(streets.defense_bonus(s), expected[t], "tekinsizlik %d" % t)


func test_streets_agha_and_himaye_add_to_defense_and_d1_strips_street_bonus() -> void:
	# Arrange
	_own_region("huzur", 0)
	var s: int = board.streets_in_region("huzur")[0]
	# Act
	var with_agha := streets.defense_bonus(s)
	streets.set_himaye(s, true)
	var with_himaye := streets.defense_bonus(s)
	var stripped := streets.defense_bonus(s, true)
	# Assert
	assert_eq(with_agha, 2, "tablo 1 + Aga 1")
	assert_eq(with_himaye, 4, "himaye +2")
	assert_eq(stripped, 2, "D1: tablo ve Aga kapali, himaye kalir")


func test_streets_tekinsizlik_change_is_clamped_to_one_through_six() -> void:
	# Arrange
	var s: int = board.streets_in_region("huzur")[0]
	# Act
	streets.change_tekinsizlik(s, -5)
	var low := streets.tekinsizlik(s)
	streets.change_tekinsizlik(s, 99)
	var high := streets.tekinsizlik(s)
	# Assert
	assert_eq(low, 1)
	assert_eq(high, 6)


func test_streets_tekinsizlik_change_keeps_price_and_rent() -> void:
	# Arrange
	var s: int = board.streets_in_region("huzur")[0]
	streets.set_owner(s, 0)
	# Act
	streets.change_tekinsizlik(s, 3)
	# Assert
	assert_eq(streets.price(s), 100)
	assert_eq(streets.rent(s), 10)


func test_streets_releasing_street_removes_himaye_token() -> void:
	# Arrange
	var s: int = board.streets_in_region("huzur")[0]
	streets.set_owner(s, 0)
	streets.set_himaye(s, true)
	# Act
	streets.set_owner(s, RaconStreets.NO_OWNER)
	# Assert
	assert_false(streets.has_himaye(s))


func test_streets_wealth_sums_owned_street_prices() -> void:
	# Arrange
	streets.set_owner(board.streets_in_region("huzur")[0], 0)
	streets.set_owner(board.streets_in_region("tepe")[0], 0)
	# Act
	var wealth := streets.street_wealth(0)
	# Assert
	assert_eq(wealth, 600)
