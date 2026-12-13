class_name RaconBoard
extends RefCounted
## 32 karelik tahta: kare turleri, bolgeler, hareket ve sarma.

var _squares: Array = []
var _region_streets: Dictionary = {}  # bolge -> Array[int]

var square_count: int:
	get:
		return _squares.size()


func _init(board_data: Dictionary) -> void:
	_squares = board_data["squares"]
	for sq: Dictionary in _squares:
		if sq["type"] == "street":
			var region: String = sq["region"]
			if not _region_streets.has(region):
				var list: Array[int] = []
				_region_streets[region] = list
			(_region_streets[region] as Array[int]).append(int(sq["index"]))


func square_type(index: int) -> String:
	return _squares[index]["type"]


func square_name(index: int) -> String:
	return _squares[index]["name"]


func region_of(index: int) -> String:
	return _squares[index].get("region", "")


func streets_in_region(region: String) -> Array[int]:
	return _region_streets.get(region, [] as Array[int])


func regions() -> Array:
	return _region_streets.keys()


func street_indices() -> Array[int]:
	var result: Array[int] = []
	for sq: Dictionary in _squares:
		if sq["type"] == "street":
			result.append(int(sq["index"]))
	return result


## Ileri hareket. passed_start: Otogar'dan gecti ya da tam uzerine indi (Otogar parasi).
func advance(position: int, steps: int) -> Dictionary:
	var raw := position + steps
	return {"position": raw % square_count, "passed_start": raw >= square_count}


## Verilen konumdan ileri dogru (sararak) ilk kare indeksi; yoksa -1.
func next_of_type(position: int, type: String) -> int:
	for step in range(1, square_count + 1):
		var idx := (position + step) % square_count
		if square_type(idx) == type:
			return idx
	return -1


func first_of_type(type: String) -> int:
	for sq: Dictionary in _squares:
		if sq["type"] == type:
			return int(sq["index"])
	return -1
