extends GutTest
## Tezatlik kurali: gurultulu dusuk tekinsizlikte, kibar yuksekte guclu.
## Sozlesme testi: kart gucu tablosu gonderilen rules.json'dan gelir.

var rules: Dictionary


func before_each() -> void:
	rules = RaconData.load_default().rules


func test_card_rules_loud_card_is_strong_at_low_tekinsizlik() -> void:
	# Arrange / Act / Assert
	for t in [1, 2, 3]:
		assert_eq(RaconCardRules.card_power(rules, "loud", t), 3)
	for t in [4, 5, 6]:
		assert_eq(RaconCardRules.card_power(rules, "loud", t), 1)


func test_card_rules_polite_card_is_strong_at_high_tekinsizlik() -> void:
	# Arrange / Act / Assert
	for t in [1, 2, 3]:
		assert_eq(RaconCardRules.card_power(rules, "polite", t), 1)
	for t in [4, 5, 6]:
		assert_eq(RaconCardRules.card_power(rules, "polite", t), 3)
