class_name RaconBoardView
extends Control
## Tahtayi cizer: 32 kare 9x9 cercevede, sahiplik, tekinsizlik, himaye, karakter piyonlari.
## Piyonlar zar kadar kareyi tek tek ziplayarak ve adim sayarak yurur; satin alma/ele gecirmede kare
## parlar; saldirida ortada iki kart acilir. Yalnizca gosterir, oyun durumunu degistirmez.
##
## Kullanim:
##   var view := RaconBoardView.new()
##   view.setup(game)
##   view.queue_walk(player_id, from_square, steps)   # "move" olayinda
##   if view.is_busy(): bekle                          # animasyon bitmeden oyunu ilerletme

signal square_tapped(index: int)

const GRID := 9
const STEP_TIME := 0.11      # bir kare atlama suresi (hiz carpanina bolunur)
const JUMP_TIME := 0.35      # dolmus / karakol gibi dogrudan gecis
const TOAST_TIME := 1.1
const DUEL_TIME := 2.4
const FLASH_TIME := 1.2
const REGION_COLORS := {
	"huzur": Color("8fd694"), "memur": Color("7fb3e6"), "sanayi": Color("b8a07e"),
	"cikmaz": Color("f2a65a"), "kopru": Color("b48ad9"), "tepe": Color("e0626b"),
}
## Okabe-Ito renk korlugu dostu palet; piyonlar ayrica karakter seklinden de ayirt edilir.
const PLAYER_COLORS: Array[Color] = [
	Color("e69f00"), Color("56b4e9"), Color("009e73"), Color("cc79a7"), Color("f0e442"),
]
const SPECIAL_LABELS := {
	"start": "OTOGAR", "dedikodu": "DEDİ-\nKODU", "fatura": "FATURA", "karakol": "KARAKOL",
	"kart": "KÜLTÜR\nKARTI", "dolmus": "DOLMUŞ", "cay": "ÇAY\nOCAĞI", "baskin": "BASKIN!",
}
const SLOTS: Array[Vector2] = [Vector2(0.3, 0.58), Vector2(0.7, 0.58), Vector2(0.5, 0.72), Vector2(0.3, 0.86),
	Vector2(0.7, 0.86)]

var game: RaconGame
var speed: float = 1.0
var highlight: int = -1
var last_dice: Array = []
var center_text: String = ""

var _shown: Array[int] = []          # her oyuncunun ekranda durdugu kare
var _queue: Array[Dictionary] = []   # {pid, path: Array[int], jump: bool}
var _anim: Dictionary = {}           # suren animasyon: {pid, path, idx, t, jump}
var _flashes: Dictionary = {}        # kare -> {t, color}
var _toast: Dictionary = {}          # {text, color, t}
var _duel: Dictionary = {}           # saldiri karti gosterimi


func setup(g: RaconGame) -> void:
	game = g
	_shown.clear()
	for p in game.players:
		_shown.append(p.position)


static func player_color(pid: int) -> Color:
	return PLAYER_COLORS[pid % PLAYER_COLORS.size()]


## Karenin 9x9 izgaradaki yeri. 0 sag altta, saat yonunun tersine.
static func cell_of(index: int) -> Vector2i:
	if index <= 8:
		return Vector2i(8 - index, 8)
	if index <= 16:
		return Vector2i(0, 16 - index)
	if index <= 24:
		return Vector2i(index - 16, 0)
	return Vector2i(8, index - 24)


## from karesinden steps kare ileri giderken basilan kareler (son kare dahil).
static func walk_path(from: int, steps: int, square_count: int) -> Array[int]:
	var path: Array[int] = []
	for k in range(1, steps + 1):
		path.append((from + k) % square_count)
	return path


# --------------------------------------------------------------------- animasyon kuyrugu

func queue_walk(pid: int, from: int, steps: int) -> void:
	if steps <= 0:
		return
	_queue.append({"pid": pid, "path": walk_path(from, steps, game.board.square_count), "jump": false})


func queue_jump(pid: int, to: int) -> void:
	var path: Array[int] = [to]
	_queue.append({"pid": pid, "path": path, "jump": true})


func flash(square: int, color: Color) -> void:
	_flashes[square] = {"t": FLASH_TIME, "color": color}


func toast(text: String, color: Color) -> void:
	_toast = {"text": text, "color": color, "t": TOAST_TIME}


## Saldiri kartlarini ortada gosterir. d: attack_result olayi + "attack_card".
func show_duel(d: Dictionary) -> void:
	_duel = d.duplicate()
	_duel["t"] = DUEL_TIME


func is_busy() -> bool:
	return not _anim.is_empty() or not _queue.is_empty() or not _duel.is_empty() or not _toast.is_empty()


## Ekrandaki piyonlari oyun durumuna esitle (animasyonsuz). Iflas gibi durumlar icin.
func sync_positions() -> void:
	if not _anim.is_empty() or not _queue.is_empty():
		return
	for p in game.players:
		_shown[p.id] = p.position


## Bekleyen gosterileri atla (oyuncu ekrana dokununca).
func skip_effects() -> void:
	_duel = {}
	_toast = {}


func _process(delta: float) -> void:
	if game == null:
		return
	var dirty := false
	var dt := delta * speed
	if _anim.is_empty() and not _queue.is_empty():
		_anim = _queue.pop_front()
		_anim["idx"] = 0
		_anim["t"] = 0.0
	if not _anim.is_empty():
		dirty = true
		var dur := JUMP_TIME if _anim["jump"] else STEP_TIME
		_anim["t"] = float(_anim["t"]) + dt / dur
		while float(_anim["t"]) >= 1.0:
			var path: Array[int] = _anim["path"]
			_shown[int(_anim["pid"])] = path[int(_anim["idx"])]
			_anim["idx"] = int(_anim["idx"]) + 1
			_anim["t"] = float(_anim["t"]) - 1.0
			if int(_anim["idx"]) >= path.size():
				_anim = {}
				break
	for sq: int in _flashes.keys():
		_flashes[sq]["t"] = float(_flashes[sq]["t"]) - delta
		if float(_flashes[sq]["t"]) <= 0.0:
			_flashes.erase(sq)
		dirty = true
	if not _toast.is_empty():
		_toast["t"] = float(_toast["t"]) - dt
		if float(_toast["t"]) <= 0.0:
			_toast = {}
		dirty = true
	if not _duel.is_empty():
		_duel["t"] = float(_duel["t"]) - dt
		if float(_duel["t"]) <= 0.0:
			_duel = {}
		dirty = true
	if dirty:
		queue_redraw()


# --------------------------------------------------------------------- yerlesim

func _board_rect() -> Rect2:
	var side := minf(size.x, size.y)
	return Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))


func square_rect(index: int) -> Rect2:
	var r := _board_rect()
	var c := r.size.x / GRID
	var cell := cell_of(index)
	return Rect2(r.position + Vector2(cell.x * c, cell.y * c), Vector2(c, c))


func _slot(square: int, pid: int) -> Vector2:
	var r := square_rect(square)
	return r.position + SLOTS[pid % SLOTS.size()] * r.size


func _gui_input(event: InputEvent) -> void:
	var pos := Vector2(-1, -1)
	var mb := event as InputEventMouseButton
	if mb and mb.pressed:
		pos = mb.position
	var st := event as InputEventScreenTouch
	if st and st.pressed:
		pos = st.position
	if pos.x < 0.0 or game == null:
		return
	if not _duel.is_empty() or not _toast.is_empty():
		skip_effects()
		accept_event()
		return
	for i in game.board.square_count:
		if square_rect(i).has_point(pos):
			square_tapped.emit(i)
			accept_event()
			return


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


# --------------------------------------------------------------------- cizim

func _draw() -> void:
	if game == null:
		return
	var br := _board_rect()
	if br.size.x < GRID * 10:
		return
	var font := get_theme_default_font()
	var c := br.size.x / GRID
	draw_rect(br, Color("2b2d42"))
	var fs := maxi(8, int(c * 0.15))
	for i in game.board.square_count:
		_draw_square(i, square_rect(i), font, fs, c)
	var inner := Rect2(br.position + Vector2(c, c), Vector2(c * 7, c * 7)).grow(-c * 0.15)
	if not _duel.is_empty():
		_draw_duel(inner, c, font)
	else:
		_draw_center(inner, c, font)
	_draw_pawns(c, font)
	if not _toast.is_empty():
		_draw_toast(inner, c, font)


func _draw_square(i: int, rect: Rect2, font: Font, fs: int, c: float) -> void:
	var r := rect.grow(-1.5)
	var t := game.board.square_type(i)
	var text_col := Color("222222")
	if t == "street":
		var region := game.board.region_of(i)
		var owner_id := game.streets.owner_of(i)
		var fill := Color("f4f1e8")
		if owner_id != RaconStreets.NO_OWNER:
			fill = player_color(owner_id).lerp(Color.WHITE, 0.35)
		draw_rect(r, fill)
		var band := Rect2(r.position, Vector2(r.size.x, r.size.y * 0.24))
		draw_rect(band, REGION_COLORS.get(region, Color.GRAY))
		_draw_text(font, "T%d" % game.streets.tekinsizlik(i), band, fs, Color("1d1d1d"), HORIZONTAL_ALIGNMENT_LEFT)
		_draw_text(font, "%d" % game.streets.price(i), band, fs, Color("1d1d1d"), HORIZONTAL_ALIGNMENT_RIGHT)
		var name_top := band.end.y + fs * 0.1
		draw_multiline_string(font, Vector2(r.position.x + 2, name_top + fs), game.board.square_name(i), HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x - 4, fs, 2, text_col)
		if owner_id != RaconStreets.NO_OWNER:
			var col := player_color(owner_id)
			var agha := game.streets.is_agha(owner_id, region)
			draw_rect(r.grow(-1.0), Color("ffd23f") if agha else col.darkened(0.3), false, maxf(3.0, c * (0.08 if agha else 0.05)))
			# sahibin kucuk piyonu: kimin oldugu tek bakista belli
			var owner := game.players[owner_id]
			RaconPawnArt.draw(self, owner.character_id, r.position + Vector2(r.size.x * 0.8, r.size.y * 0.76), c * 0.13, col)
			if agha:
				_draw_text(font, "AĞA", Rect2(Vector2(r.position.x, r.end.y - fs * 1.3), Vector2(r.size.x * 0.6, fs * 1.2)),
						fs, Color("7a5c00"), HORIZONTAL_ALIGNMENT_LEFT)
		if game.streets.has_himaye(i):
			draw_circle(r.position + Vector2(r.size.x * 0.5, r.size.y * 0.12), r.size.x * 0.08, Color.WHITE)
	else:
		draw_rect(r, Color("dcd6c4"))
		var name: String = SPECIAL_LABELS.get(t, game.board.square_name(i))
		draw_multiline_string(font, Vector2(r.position.x + 2, r.position.y + fs * 1.2), name, HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x - 4, fs, 3, text_col)
	if _flashes.has(i):
		var f: Dictionary = _flashes[i]
		var a := float(f["t"]) / FLASH_TIME
		var pulse := 0.5 + 0.5 * sin(float(f["t"]) * 14.0)
		draw_rect(rect.grow(2.0 + pulse * 4.0), Color(f["color"], a), false, 4.0 + pulse * 4.0)
	if i == highlight:
		draw_rect(rect.grow(-1.0), Color.WHITE, false, 4.0)


func _draw_text(font: Font, text: String, rect: Rect2, fs: int, col: Color, align: HorizontalAlignment) -> void:
	var y := rect.position.y + (rect.size.y + fs * 0.7) * 0.5
	draw_string(font, Vector2(rect.position.x + 3, y), text, align, rect.size.x - 6, fs, col)


func _draw_center(inner: Rect2, c: float, font: Font) -> void:
	var title_fs := int(c * 0.75)
	draw_string(font, Vector2(inner.position.x, inner.position.y + title_fs), "RACON", HORIZONTAL_ALIGNMENT_CENTER,
			inner.size.x, title_fs, Color("edf2f4"))
	var sub_fs := int(c * 0.28)
	draw_string(font, Vector2(inner.position.x, inner.position.y + title_fs + sub_fs * 1.4), "Mahalle Senin mi?",
			HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, sub_fs, Color("8d99ae"))
	if last_dice.size() == 2:
		var ds := c * 1.1
		var gap := c * 0.3
		var x0 := inner.get_center().x - ds - gap * 0.5
		var y0 := inner.get_center().y - ds * 0.6
		for k in 2:
			_draw_die(Rect2(Vector2(x0 + k * (ds + gap), y0), Vector2(ds, ds)), int(last_dice[k]))
		if not _anim.is_empty() and not _anim["jump"]:
			var total: int = (_anim["path"] as Array).size()
			var done := int(_anim["idx"]) + 1
			var fs := int(c * 0.4)
			draw_string(font, Vector2(inner.position.x, y0 - fs * 0.4), "%d / %d" % [done, total], HORIZONTAL_ALIGNMENT_CENTER,
					inner.size.x, fs, Color("ffd23f"))
	if center_text != "":
		var fs := int(c * 0.26)
		draw_multiline_string(font, Vector2(inner.position.x, inner.get_center().y + c * 1.0 + fs), center_text,
				HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, fs, 4, Color("edf2f4"))


func _draw_die(r: Rect2, v: int) -> void:
	draw_rect(r, Color("edf2f4"))
	draw_rect(r, Color("8d99ae"), false, 2.0)
	var pips := {
		1: [Vector2(0.5, 0.5)],
		2: [Vector2(0.25, 0.25), Vector2(0.75, 0.75)],
		3: [Vector2(0.25, 0.25), Vector2(0.5, 0.5), Vector2(0.75, 0.75)],
		4: [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)],
		5: [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.5, 0.5), Vector2(0.25, 0.75), Vector2(0.75, 0.75)],
		6: [Vector2(0.25, 0.22), Vector2(0.75, 0.22), Vector2(0.25, 0.5), Vector2(0.75, 0.5),
			Vector2(0.25, 0.78), Vector2(0.75, 0.78)],
	}
	for p: Vector2 in pips.get(v, []):
		draw_circle(r.position + p * r.size, r.size.x * 0.09, Color("2b2d42"))


func _draw_pawns(c: float, font: Font) -> void:
	var moving := -1 if _anim.is_empty() else int(_anim["pid"])
	for p in game.players:
		if p.eliminated or p.id == moving:
			continue
		RaconPawnArt.draw(self, p.character_id, _slot(_shown[p.id], p.id), c * 0.2, player_color(p.id))
	if moving >= 0:
		var p := game.players[moving]
		var path: Array[int] = _anim["path"]
		var nxt := path[int(_anim["idx"])]
		var t := clampf(float(_anim["t"]), 0.0, 1.0)
		var pos := _slot(_shown[moving], moving).lerp(_slot(nxt, moving), t)
		var hop := sin(t * PI) * c * (0.9 if _anim["jump"] else 0.35)
		RaconPawnArt.draw(self, p.character_id, pos - Vector2(0, hop), c * 0.24, player_color(moving))
		if not _anim["jump"]:
			# adim sayaci piyonun ustunde
			var n := str(int(_anim["idx"]) + 1)
			var bubble := pos - Vector2(0, hop + c * 0.62)
			draw_circle(bubble, c * 0.17, Color("ffd23f"))
			draw_arc(bubble, c * 0.17, 0, TAU, 16, Color.BLACK, 2.0)
			var fs := int(c * 0.22)
			draw_string(font, bubble + Vector2(-c * 0.17, fs * 0.36), n, HORIZONTAL_ALIGNMENT_CENTER, c * 0.34, fs, Color.BLACK)


func _draw_toast(inner: Rect2, c: float, font: Font) -> void:
	var a := clampf(float(_toast["t"]) / 0.25, 0.0, 1.0)
	var fs := int(c * 0.36)
	var box := Rect2(Vector2(inner.position.x, inner.get_center().y - c * 0.55), Vector2(inner.size.x, c * 1.1))
	var col: Color = _toast["color"]
	draw_rect(box, Color(0.08, 0.08, 0.12, 0.9 * a))
	draw_rect(box, Color(col, a), false, 4.0)
	draw_multiline_string(font, Vector2(box.position.x + c * 0.2, box.position.y + box.size.y * 0.5 - fs * 0.15),
			String(_toast["text"]), HORIZONTAL_ALIGNMENT_CENTER, box.size.x - c * 0.4, fs, 2, Color(col.lerp(Color.WHITE, 0.4), a))


func _card_info(cid: String) -> Dictionary:
	for card: Dictionary in game.data.cards["kultur"]:
		if card["id"] == cid:
			return card
	return {}


func _draw_card(r: Rect2, cid: String, power: int, who: String, col: Color, font: Font, c: float) -> void:
	var info := _card_info(cid)
	var loud := String(info.get("type", "")) == "loud"
	var bg := Color("3d405b")
	if not info.is_empty():
		bg = Color("8c2f39") if loud else Color("2f6f8c")
	draw_rect(r, bg)
	draw_rect(r, col, false, 5.0)
	var fs := int(c * 0.24)
	draw_string(font, r.position + Vector2(0, fs * 1.3), who, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, col.lerp(Color.WHITE, 0.3))
	var name := String(info.get("name", "Kart açmadı"))
	draw_multiline_string(font, r.position + Vector2(c * 0.1, fs * 3.0), name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - c * 0.2,
			int(fs * 1.05), 3, Color.WHITE)
	if not info.is_empty():
		draw_multiline_string(font, r.position + Vector2(c * 0.12, r.size.y * 0.47), String(info.get("text", "")),
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x - c * 0.24, int(fs * 0.72), 3, Color(1, 1, 1, 0.75))
		draw_string(font, r.position + Vector2(0, r.size.y * 0.8), "GÜRÜLTÜLÜ" if loud else "KİBAR", HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x, int(fs * 0.85), Color("edf2f4"))
	draw_string(font, r.position + Vector2(0, r.size.y - fs * 0.5), "toplam bonus +%d" % power, HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x, int(fs * 0.85), Color("ffd23f"))


func _draw_duel(inner: Rect2, c: float, font: Font) -> void:
	var a := int(_duel["attacker"])
	var d := int(_duel["defender"])
	var fs := int(c * 0.3)
	draw_string(font, Vector2(inner.position.x, inner.position.y + fs * 1.1),
			"KÜLTÜR ŞOKU: %s" % game.board.square_name(int(_duel["street"])), HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, fs,
			Color("edf2f4"))
	var cw := inner.size.x * 0.42
	var ch := inner.size.y * 0.5
	var top := inner.position.y + fs * 1.8
	var left := Rect2(Vector2(inner.position.x + inner.size.x * 0.04, top), Vector2(cw, ch))
	var right := Rect2(Vector2(inner.end.x - inner.size.x * 0.04 - cw, top), Vector2(cw, ch))
	_draw_card(left, String(_duel.get("attack_card", "")), int(_duel["attack_mod"]), RaconEventText.player_name(game, a),
			player_color(a), font, c)
	_draw_card(right, String(_duel.get("defense_card", "")), int(_duel["defense_mod"]), RaconEventText.player_name(game, d),
			player_color(d), font, c)
	draw_string(font, Vector2(inner.position.x, top + ch * 0.5), "VS", HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, fs, Color("ef233c"))
	var ds := c * 0.7
	var dy := top + ch + c * 0.2
	_draw_die(Rect2(Vector2(left.get_center().x - ds * 0.5, dy), Vector2(ds, ds)), int(_duel["attack_roll"]))
	_draw_die(Rect2(Vector2(right.get_center().x - ds * 0.5, dy), Vector2(ds, ds)), int(_duel["defense_roll"]))
	var at := int(_duel["attack_roll"]) + int(_duel["attack_mod"])
	var dt := int(_duel["defense_roll"]) + int(_duel["defense_mod"])
	draw_string(font, Vector2(left.position.x, dy + ds + fs * 1.1), "= %d" % at, HORIZONTAL_ALIGNMENT_CENTER, left.size.x, fs,
			Color.WHITE)
	draw_string(font, Vector2(right.position.x, dy + ds + fs * 1.1), "= %d" % dt, HORIZONTAL_ALIGNMENT_CENTER, right.size.x, fs,
			Color.WHITE)
	draw_string(font, Vector2(inner.position.x, dy + ds + fs * 2.3), "Açılan kartlar elden gider.", HORIZONTAL_ALIGNMENT_CENTER,
			inner.size.x, int(fs * 0.75), Color("8d99ae"))
	var won: bool = _duel["won"]
	var winner := a if won else d
	var msg := ("%s SOKAĞI ALDI!" if won else "%s SAVUNDU!") % RaconEventText.player_name(game, winner).to_upper()
	draw_string(font, Vector2(inner.position.x, inner.end.y - fs * 0.3), msg, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x,
			int(fs * 1.2), player_color(winner))
