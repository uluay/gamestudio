class_name RaconDice
extends RefCounted
## Tohumlu zar. Ayni tohum ayni sonuclari uretir (cevrimici sunucu ve testler icin sart).
## Testlerde scripted() ile onceden belirlenmis zarlar verilebilir.

var _rng := RandomNumberGenerator.new()
var _sides: int
var _script: Array[int] = []


func _init(seed_value: int = 0, sides: int = 6) -> void:
	_sides = sides
	_rng.seed = seed_value


## Onceden belirlenmis degerleri sirayla veren zar (test icin). Deger bitince rastgeleye doner.
static func scripted(values: Array[int], sides: int = 6) -> RaconDice:
	var dice := RaconDice.new(0, sides)
	dice._script = values.duplicate()
	return dice


func roll() -> int:
	if not _script.is_empty():
		return _script.pop_front()
	return _rng.randi_range(1, _sides)


## Iki zar at; toplam degil, tek tek degerler doner.
func roll_pair() -> Array[int]:
	return [roll(), roll()]


## Fisher-Yates karistirma, ayni RNG'yi kullanir (deterministik).
func shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp
