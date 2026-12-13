class_name RaconStreets
extends RefCounted
## Sokak mulkiyeti, tekinsizlik, himaye jetonu, kira, Aga durumu ve savunma bonusu.

const NO_OWNER := -1

var _data: RaconData
var _board: RaconBoard
var _owner: Dictionary = {}         # sokak -> oyuncu id
var _tekinsizlik: Dictionary = {}   # sokak -> int
var _himaye: Dictionary = {}        # sokak -> true


func _init(data: RaconData, board: RaconBoard) -> void:
	_data = data
	_board = board
	for idx in board.street_indices():
		_owner[idx] = NO_OWNER
		_tekinsizlik[idx] = int(_region_info(idx)["tekinsizlik"])


func owner_of(street: int) -> int:
	return _owner[street]


func set_owner(street: int, player_id: int) -> void:
	_owner[street] = player_id
	if player_id == NO_OWNER:
		_himaye.erase(street)


func price(street: int) -> int:
	return int(_region_info(street)["price"])


func tekinsizlik(street: int) -> int:
	return _tekinsizlik[street]


## Tekinsizligi degistirir; kurallardaki alt/ust sinira kirpar. Fiyat ve kira degismez.
func change_tekinsizlik(street: int, delta: int) -> void:
	var lo: int = _data.rules["tekinsizlik_min"]
	var hi: int = _data.rules["tekinsizlik_max"]
	_tekinsizlik[street] = clampi(_tekinsizlik[street] + delta, lo, hi)


func has_himaye(street: int) -> bool:
	return _himaye.has(street)


func himaye_count() -> int:
	return _himaye.size()


func set_himaye(street: int, on: bool) -> void:
	if on:
		_himaye[street] = true
	else:
		_himaye.erase(street)


func streets_of(player_id: int) -> Array[int]:
	var result: Array[int] = []
	for street: int in _owner:
		if _owner[street] == player_id:
			result.append(street)
	return result


func owned_in_region(player_id: int, region: String) -> int:
	var count := 0
	for street in _board.streets_in_region(region):
		if _owner[street] == player_id:
			count += 1
	return count


func is_agha(player_id: int, region: String) -> bool:
	var streets := _board.streets_in_region(region)
	return not streets.is_empty() and owned_in_region(player_id, region) == streets.size()


func agha_regions(player_id: int) -> Array[String]:
	var result: Array[String] = []
	for region: String in _board.regions():
		if is_agha(player_id, region):
			result.append(region)
	return result


## Gecerli kira: sahibi bolgenin Agasi ise Aga kirasi, degilse normal kira.
func rent(street: int) -> int:
	var info := _region_info(street)
	var o: int = _owner[street]
	if o != NO_OWNER and is_agha(o, _board.region_of(street)):
		return int(info["agha_rent"])
	return int(info["rent"])


## Sokagin savunma bonusu: tekinsizlik tablosu + Aga bonusu + himaye jetonu.
## strip_street_bonus: Dedikodu D1 ("savunma bonusu alamaz") icin tablo ve Aga bonusunu kapatir.
func defense_bonus(street: int, strip_street_bonus: bool = false) -> int:
	var bonus := 0
	if not strip_street_bonus:
		bonus += int((_data.rules["defense_bonus_by_tekinsizlik"] as Dictionary)[str(_tekinsizlik[street])])
		var o: int = _owner[street]
		if o != NO_OWNER and is_agha(o, _board.region_of(street)):
			bonus += int(_data.rules["agha_defense_bonus"])
	if has_himaye(street):
		bonus += int(_data.rules["himaye_defense_bonus"])
	return bonus


## Oyuncunun sokak fiyatlari toplami (zenginlik hesabi icin).
func street_wealth(player_id: int) -> int:
	var total := 0
	for street in streets_of(player_id):
		total += price(street)
	return total


func _region_info(street: int) -> Dictionary:
	return (_data.board["regions"] as Dictionary)[_board.region_of(street)]
