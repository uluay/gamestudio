class_name RaconCardRules
extends RefCounted
## Kultur Soku karti gucu: tezatlik kurali (gurultulu dusuk tekinsizlikte, kibar yuksekte guclu).


## card_type: "loud" veya "polite".
static func card_power(rules: Dictionary, card_type: String, tekinsizlik: int) -> int:
	var low: bool = tekinsizlik <= int(rules["card_power_low_max_tekinsizlik"])
	return int((rules["card_power"] as Dictionary)[card_type]["low" if low else "high"])
