extends GutTest
## Tahta: kare turleri, hareket ve sarma. Sozlesme testi: gonderilen tahta verisini okur.

var board: RaconBoard


func before_each() -> void:
	board = RaconBoard.new(RaconData.load_default().board)


func test_board_layout_has_expected_corners_and_counts() -> void:
	# Arrange / Act
	var streets := board.street_indices().size()
	# Assert
	assert_eq(board.square_count, 32)
	assert_eq(streets, 18)
	assert_eq(board.square_type(0), "start")
	assert_eq(board.square_type(8), "karakol")
	assert_eq(board.square_type(16), "cay")
	assert_eq(board.square_type(24), "baskin")


func test_board_every_region_has_three_streets() -> void:
	# Arrange / Act
	var regions := board.regions()
	# Assert
	assert_eq(regions.size(), 6)
	for region: String in regions:
		assert_eq(board.streets_in_region(region).size(), 3, region)


func test_board_advance_without_wrap_does_not_pass_start() -> void:
	# Arrange / Act
	var r := board.advance(10, 7)
	# Assert
	assert_eq(r["position"], 17)
	assert_false(r["passed_start"])


func test_board_advance_past_end_wraps_and_passes_start() -> void:
	# Arrange / Act
	var r := board.advance(30, 5)
	# Assert
	assert_eq(r["position"], 3)
	assert_true(r["passed_start"])


func test_board_advance_landing_on_start_counts_as_passing() -> void:
	# Arrange / Act
	var r := board.advance(28, 4)
	# Assert
	assert_eq(r["position"], 0)
	assert_true(r["passed_start"])


func test_board_next_dolmus_moves_forward_and_wraps() -> void:
	# Arrange / Act
	var from_five := board.next_of_type(5, "dolmus")
	var from_eleven := board.next_of_type(11, "dolmus")
	var from_twenty_seven := board.next_of_type(27, "dolmus")
	# Assert
	assert_eq(from_five, 11)
	assert_eq(from_eleven, 27)
	assert_eq(from_twenty_seven, 11)


func test_board_first_of_type_unknown_returns_minus_one() -> void:
	# Arrange / Act / Assert
	assert_eq(board.first_of_type("karakol"), 8)
	assert_eq(board.first_of_type("yok"), -1)
