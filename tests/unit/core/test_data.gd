extends GutTest
## Veri yukleyici. NOT: bu dosya bilerek gonderilen oyun verisini (assets/data/racon) okur;
## amac, yayinlanan verinin kurallara uydugunu dogrulamaktir (sozlesme testi).

var data: RaconData


func before_each() -> void:
	data = RaconData.load_default()


func test_data_default_files_validate_without_errors() -> void:
	# Arrange: before_each verisi yukledi
	# Act
	var errors := data.validate()
	# Assert
	assert_eq(errors, [] as Array[String])


func test_data_component_counts_match_document() -> void:
	# Arrange / Act
	var squares := (data.board["squares"] as Array).size()
	var kultur := (data.cards["kultur"] as Array).size()
	var dedikodu := (data.cards["dedikodu"] as Array).size()
	# Assert
	assert_eq(squares, 32)
	assert_eq(kultur, 30)
	assert_eq(dedikodu, 20)
	assert_eq(data.characters.size(), 5)


func test_data_whole_numbers_load_as_int_and_fractions_as_float() -> void:
	# Arrange / Act
	var money: Variant = data.rules["start_money"]
	var fraction: Variant = data.rules["attack_win_pays_fraction"]
	# Assert
	assert_eq(typeof(money), TYPE_INT)
	assert_eq(money, 1500)
	assert_eq(typeof(fraction), TYPE_FLOAT)
	assert_eq(fraction, 0.5)


func test_data_comment_keys_are_dropped() -> void:
	# Arrange / Act / Assert
	assert_false(data.rules.has("_comment"))
	assert_false(data.characters.has("_comment"))


func test_data_balance_decisions_are_present() -> void:
	# Arrange
	var table: Dictionary = data.rules["defense_bonus_by_tekinsizlik"]
	# Act
	var bonuses: Array = []
	for t in range(1, 7):
		bonuses.append(table[str(t)])
	# Assert
	assert_eq(data.rules["agha_regions_to_win"], 1)
	assert_eq(bonuses, [1, 1, 1, 1, 2, 2])


func test_data_missing_directory_reports_errors() -> void:
	# Arrange / Act
	var empty := RaconData.load_from("res://does/not/exist")
	# Assert
	assert_gt(empty.validate().size(), 0)
