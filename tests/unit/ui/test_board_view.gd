extends GutTest
## Tahta gorunumunun saf yardimcilari: kare yerlesimi ve yurume yolu.


func test_board_view_cell_of_corners_match_layout() -> void:
	# Arrange / Act / Assert: Otogar sag altta, Karakol sol altta, Cay Ocagi sol ustte, Baskin sag ustte
	assert_eq(RaconBoardView.cell_of(0), Vector2i(8, 8))
	assert_eq(RaconBoardView.cell_of(8), Vector2i(0, 8))
	assert_eq(RaconBoardView.cell_of(16), Vector2i(0, 0))
	assert_eq(RaconBoardView.cell_of(24), Vector2i(8, 0))


func test_board_view_cell_of_all_squares_unique_on_ring() -> void:
	# Arrange
	var seen := {}
	# Act
	for i in 32:
		seen[RaconBoardView.cell_of(i)] = true
	# Assert
	assert_eq(seen.size(), 32)
	for cell: Vector2i in seen:
		assert_true(cell.x == 0 or cell.x == 8 or cell.y == 0 or cell.y == 8, "kare cerceve uzerinde olmali")


func test_board_view_walk_path_visits_every_square_in_order() -> void:
	# Arrange / Act
	var path := RaconBoardView.walk_path(3, 5, 32)
	# Assert
	assert_eq(path, [4, 5, 6, 7, 8] as Array[int])


func test_board_view_walk_path_wraps_past_start() -> void:
	# Arrange / Act
	var path := RaconBoardView.walk_path(30, 4, 32)
	# Assert
	assert_eq(path, [31, 0, 1, 2] as Array[int])
