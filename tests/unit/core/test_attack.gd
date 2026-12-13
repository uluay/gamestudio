extends GutTest
## Saldiri matematigi: saf fonksiyonlar, dosya bagimliligi yok.
## Dokumandaki "Saldiri kazanma sansi" tablosu ORIJINAL savunma bonuslariyla (1,1,2,2,3,3)
## dogrulanir; oyun verisi sonradan duzlestirildi.

const DOC_DEFENSE := {1: 1, 2: 1, 3: 2, 4: 2, 5: 3, 6: 3}


func test_attack_win_probability_suited_card_matches_document_table() -> void:
	# Arrange: uygun kart +3. Beklenen: 1-2 -> %72, 3-4 -> %58, 5-6 -> %42
	var expected := {1: 0.72, 2: 0.72, 3: 0.58, 4: 0.58, 5: 0.42, 6: 0.42}
	# Act / Assert
	for tek: int in expected:
		var p := RaconAttackResolver.attacker_win_probability(3, DOC_DEFENSE[tek])
		assert_almost_eq(p, expected[tek], 0.006, "tekinsizlik %d" % tek)


func test_attack_win_probability_unsuited_card_matches_document_table() -> void:
	# Arrange: uygun olmayan kart +1. Beklenen: 1-2 -> %42, 3-4 -> %28, 5-6 -> %17
	var expected := {1: 0.42, 2: 0.42, 3: 0.28, 4: 0.28, 5: 0.17, 6: 0.17}
	# Act / Assert
	for tek: int in expected:
		var p := RaconAttackResolver.attacker_win_probability(1, DOC_DEFENSE[tek])
		assert_almost_eq(p, expected[tek], 0.006, "tekinsizlik %d" % tek)


func test_attack_resolution_tie_goes_to_defender() -> void:
	# Arrange / Act
	var tie := RaconAttackResolver.attacker_wins(3, 3, 4, 4)
	var one_above := RaconAttackResolver.attacker_wins(3, 3, 4, 3)
	# Assert
	assert_false(tie)
	assert_true(one_above)


func test_attack_win_probability_equal_mods_is_fifteen_thirtysixths() -> void:
	# Arrange / Act
	var p := RaconAttackResolver.attacker_win_probability(0, 0)
	# Assert
	assert_almost_eq(p, 15.0 / 36.0, 0.0001)


func test_attack_p_greater_matches_python_simulator_values() -> void:
	# Arrange / Act: tools/balance-sim p_greater(-2) = 26/36
	var near := RaconAttackResolver.p_greater(-2)
	var impossible := RaconAttackResolver.p_greater(5)
	# Assert
	assert_almost_eq(near, 26.0 / 36.0, 0.0001)
	assert_almost_eq(impossible, 0.0, 0.0001)
