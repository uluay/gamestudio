extends GutTest
## Tohumlu ve onceden belirlenmis zarlar. Dosya/ag bagimliligi yok.


func test_dice_same_seed_yields_same_sequence() -> void:
	# Arrange
	var a := RaconDice.new(42)
	var b := RaconDice.new(42)
	# Act / Assert
	for i in 50:
		assert_eq(a.roll(), b.roll())


func test_dice_roll_stays_within_one_to_six() -> void:
	# Arrange
	var dice := RaconDice.new(7)
	# Act / Assert
	for i in 500:
		assert_between(dice.roll(), 1, 6)


func test_dice_roll_produces_every_face() -> void:
	# Arrange
	var dice := RaconDice.new(3)
	var seen := {}
	# Act
	for i in 200:
		seen[dice.roll()] = true
	# Assert
	assert_eq(seen.size(), 6)


func test_dice_scripted_returns_values_in_order() -> void:
	# Arrange
	var dice := RaconDice.scripted([4, 2, 6] as Array[int])
	# Act
	var first := dice.roll()
	var pair := dice.roll_pair()
	# Assert
	assert_eq(first, 4)
	assert_eq(pair, [2, 6] as Array[int])


func test_dice_shuffle_same_seed_is_deterministic_and_keeps_items() -> void:
	# Arrange
	var items_a: Array = range(10)
	var items_b: Array = range(10)
	# Act
	RaconDice.new(9).shuffle(items_a)
	RaconDice.new(9).shuffle(items_b)
	# Assert
	assert_eq(items_a, items_b)
	items_a.sort()
	assert_eq(items_a, range(10))
