class_name RaconData
extends RefCounted
## Oyun verisini JSON dosyalarindan yukler ve dogrular.
## Tum oyun sayilari (fiyat, kira, bonus, para) buradan gelir; kodda sabit deger yok.

const DATA_DIR := "res://assets/data/racon"
const FILE_IDS: PackedStringArray = ["rules", "board", "characters", "cards"]

var rules: Dictionary = {}
var board: Dictionary = {}
var characters: Dictionary = {}
var cards: Dictionary = {}


## Varsayilan klasorden yukler.
static func load_default() -> RaconData:
	return load_from(DATA_DIR)


## Verilen klasorden yukler. Dosya okunamazsa ilgili sozluk bos kalir; validate() hata bildirir.
static func load_from(dir: String) -> RaconData:
	var data := RaconData.new()
	for file_id in FILE_IDS:
		var parsed: Variant = _read_json("%s/%s.json" % [dir, file_id])
		if parsed is Dictionary:
			data.set(file_id, parsed)
	return data


## Veri tutarliligini kontrol eder. Bos dizi = gecerli.
func validate() -> Array[String]:
	var errors: Array[String] = []
	for file_id in FILE_IDS:
		if (get(file_id) as Dictionary).is_empty():
			errors.append("%s.json yuklenemedi veya bos" % file_id)
	if not errors.is_empty():
		return errors

	var squares: Array = board.get("squares", [])
	if squares.size() != 32:
		errors.append("tahta 32 kare olmali, %d var" % squares.size())
	var regions: Dictionary = board.get("regions", {})
	var per_region: Dictionary = {}
	for sq: Dictionary in squares:
		if sq.get("type", "") == "street":
			var region: String = sq.get("region", "")
			if not regions.has(region):
				errors.append("bilinmeyen bolge: %s" % region)
			per_region[region] = int(per_region.get(region, 0)) + 1
	for region: String in regions:
		if int(per_region.get(region, 0)) != 3:
			errors.append("%s bolgesinde 3 sokak olmali" % region)
	if (cards.get("kultur", []) as Array).size() != 30:
		errors.append("30 Kultur Soku karti olmali")
	if (cards.get("dedikodu", []) as Array).size() != 20:
		errors.append("20 Dedikodu karti olmali")
	if characters.size() != 5:
		errors.append("5 karakter olmali")
	var table: Dictionary = rules.get("defense_bonus_by_tekinsizlik", {})
	for tek in range(int(rules.get("tekinsizlik_min", 1)), int(rules.get("tekinsizlik_max", 6)) + 1):
		if not table.has(str(tek)):
			errors.append("savunma bonusu eksik: tekinsizlik %d" % tek)
	return errors


static func _read_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null  # sessiz: validate() eksik dosyayi bildirir
	return _normalize(JSON.parse_string(file.get_as_text()))


## JSON sayilari float gelir; tam sayilari int'e cevirir, "_" ile baslayan aciklama anahtarlarini atar.
static func _normalize(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			var f: float = value
			return int(f) if is_equal_approx(f, roundf(f)) else f
		TYPE_ARRAY:
			var out_array: Array = []
			for item: Variant in value:
				out_array.append(_normalize(item))
			return out_array
		TYPE_DICTIONARY:
			var out_dict: Dictionary = {}
			for key: Variant in value:
				if key is String and (key as String).begins_with("_"):
					continue
				out_dict[key] = _normalize(value[key])
			return out_dict
		_:
			return value
