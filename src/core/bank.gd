class_name RaconBank
extends RefCounted
## Odemeler, zorla satis (sokaklar yari fiyata bankaya) ve iflas.
## Saf mantik: sonuc bir sozluk olarak doner (sinyal yok), cevrimici sunucuda da calisir.

var _data: RaconData
var _streets: RaconStreets
var _board: RaconBoard


func _init(data: RaconData, board: RaconBoard, streets: RaconStreets) -> void:
	_data = data
	_board = board
	_streets = streets


## payer_id oyuncusundan amount tahsil eder; recipient_id -1 ise banka.
## Para yetmezse sokaklar yari fiyata satilir; yine yetmezse oyuncu elenir.
## Doner: {"paid": int, "sold": Array[int], "bankrupt": bool, "discarded": Array[String]}
func charge(players: Array[PlayerState], payer_id: int, amount: int, recipient_id: int = -1) -> Dictionary:
	var payer := players[payer_id]
	var sold: Array[int] = []
	var discarded: Array[String] = []
	if amount <= 0 or payer.eliminated:
		return {"paid": 0, "sold": sold, "bankrupt": false, "discarded": discarded}
	while payer.money < amount:
		var street := _pick_street_to_sell(payer_id)
		if street == -1:
			break
		_streets.set_owner(street, RaconStreets.NO_OWNER)
		payer.money += int(_streets.price(street) * float(_data.rules["sell_fraction"]))
		sold.append(street)
	var paid := mini(payer.money, amount)
	payer.money -= paid
	if recipient_id >= 0 and not players[recipient_id].eliminated:
		players[recipient_id].money += paid
	var bankrupt := paid < amount
	if bankrupt:
		payer.eliminated = true
		for street in _streets.streets_of(payer_id):
			_streets.set_owner(street, RaconStreets.NO_OWNER)
		discarded = payer.hand.duplicate()
		payer.hand.clear()
	return {"paid": paid, "sold": sold, "bankrupt": bankrupt, "discarded": discarded}


## Once en az tamamlanmis bolgenin sokagi, esitlikte en ucuzu.
func _pick_street_to_sell(player_id: int) -> int:
	var best := -1
	var best_owned := 0
	var best_price := 0
	for street in _streets.streets_of(player_id):
		var owned := _streets.owned_in_region(player_id, _board.region_of(street))
		var price := _streets.price(street)
		if best == -1 or owned < best_owned or (owned == best_owned and price < best_price):
			best = street
			best_owned = owned
			best_price = price
	return best
