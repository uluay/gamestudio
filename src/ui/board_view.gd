class_name RaconBoardView
extends Control
## Tahtayi cizer: 32 kare 9x9 cercevede, sahiplik, tekinsizlik, himaye ve piyonlar.
## Yalnizca gosterir; oyun durumunu degistirmez. Boyut, kontrolun boyutuna gore hesaplanir.
##
## Kullanim:
##   var view := RaconBoardView.new()
##   view.game = game
##   view.square_tapped.connect(_on_square_tapped)
##   view.queue_redraw()  # durum degisince

signal square_tapped(index: int)

const GRID := 9
const REGION_COLORS := {
	"huzur": Color("8fd694"), "memur": Color("7fb3e6"), "sanayi": Color("b8a07e"),
	"cikmaz": Color("f2a65a"), "kopru": Color("b48ad9"), "tepe": Color("e0626b"),
}
## Okabe-Ito renk korlugu dostu palet; piyonlarda bas harf de yazilir.
const PLAYER_COLORS: Array[Color] = [
	Color("e69f00"), Color("56b4e9"), Color("009e73"), Color("cc79a7"), Color("f0e442"),
]
const SPECIAL_LABELS := {
	"start": "OTOGAR", "dedikodu": "DEDİ-\nKODU", "fatura": "FATURA", "karakol": "KARAKOL",
	"kart": "KÜLTÜR\nKARTI", "dolmus": "DOLMUŞ", "cay": "ÇAY\nOCAĞI", "baskin": "BASKIN!",
}

var game: RaconGame
var highlight: int = -1
var last_dice: Array = []
var center_text: String = ""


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


func _board_rect() -> Rect2:
	var side := minf(size.x, size.y)
	return Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))


func square_rect(index: int) -> Rect2:
	var r := _board_rect()
	var c := r.size.x / GRID
	var cell := cell_of(index)
	return Rect2(r.position + Vector2(cell.x * c, cell.y * c), Vector2(c, c))


func _gui_input(event: InputEvent) -> void:
	var pos := Vector2(-1, -1)
	var mb := event as InputEventMouseButton
	if mb and mb.pressed:
		pos = mb.position
	var st := event as InputEventScreenTouch
	if st and st.pressed:
		pos = st.position
	if pos.x >= 0.0 and game:
		for i in game.board.square_count:
			if square_rect(i).has_point(pos):
				square_tapped.emit(i)
				accept_event()
				return


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var font := get_theme_default_font()
	var br := _board_rect()
	if br.size.x < GRID * 10:
		return
	var c := br.size.x / GRID
	draw_rect(br, Color("2b2d42"))
	var fs := maxi(8, int(c * 0.15))
	for i in game.board.square_count:
		_draw_square(i, square_rect(i), font, fs)
	_draw_center(br, c, font)
	_draw_tokens(c, font)


func _draw_square(i: int, rect: Rect2, font: Font, fs: int) -> void:
	var r := rect.grow(-1.5)
	var t := game.board.square_type(i)
	draw_rect(r, Color("f4f1e8"))
	var text_top := r.position.y + fs * 0.2
	if t == "street":
		var region := game.board.region_of(i)
		var band := Rect2(r.position, Vector2(r.size.x, r.size.y * 0.24))
		draw_rect(band, REGION_COLORS.get(region, Color.GRAY))
		var tek := game.streets.tekinsizlik(i)
		_draw_text(font, "T%d" % tek, band, fs, Color("1d1d1d"), HORIZONTAL_ALIGNMENT_LEFT)
		_draw_text(font, "%d" % game.streets.price(i), band, fs, Color("1d1d1d"), HORIZONTAL_ALIGNMENT_RIGHT)
		text_top = band.end.y + fs * 0.15
		var owner_id := game.streets.owner_of(i)
		if owner_id != RaconStreets.NO_OWNER:
			var col := player_color(owner_id)
			draw_rect(r.grow(-2.0), col, false, maxf(3.0, r.size.x * 0.06))
			var agha := game.streets.is_agha(owner_id, region)
			var tag := RaconEventText.player_name(game, owner_id).substr(0, 1) + (" AĞA" if agha else "")
			var tag_rect := Rect2(Vector2(r.position.x, r.end.y - fs * 1.4), Vector2(r.size.x, fs * 1.3))
			draw_rect(tag_rect.grow(-3.0), col)
			_draw_text(font, tag, tag_rect, fs, Color.BLACK, HORIZONTAL_ALIGNMENT_CENTER)
		if game.streets.has_himaye(i):
			draw_circle(r.position + Vector2(r.size.x * 0.5, r.size.y * 0.12), r.size.x * 0.08, Color.WHITE)
	else:
		draw_rect(r, Color("dcd6c4"))
	var name: String = SPECIAL_LABELS.get(t, game.board.square_name(i))
	var name_rect := Rect2(Vector2(r.position.x + 2, text_top), Vector2(r.size.x - 4, r.end.y - text_top))
	draw_multiline_string(font, name_rect.position + Vector2(0, fs), name, HORIZONTAL_ALIGNMENT_CENTER,
			name_rect.size.x, fs, 3, Color("222222"))
	if i == highlight:
		draw_rect(rect.grow(-1.0), Color.WHITE, false, 4.0)


func _draw_text(font: Font, text: String, rect: Rect2, fs: int, col: Color, align: HorizontalAlignment) -> void:
	var y := rect.position.y + (rect.size.y + fs * 0.7) * 0.5
	draw_string(font, Vector2(rect.position.x + 3, y), text, align, rect.size.x - 6, fs, col)


func _draw_center(br: Rect2, c: float, font: Font) -> void:
	var inner := Rect2(br.position + Vector2(c, c), Vector2(c * 7, c * 7)).grow(-c * 0.15)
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


func _draw_tokens(c: float, font: Font) -> void:
	var offsets: Array[Vector2] = [Vector2(0.3, 0.55), Vector2(0.7, 0.55), Vector2(0.3, 0.8), Vector2(0.7, 0.8),
		Vector2(0.5, 0.68)]
	for p in game.players:
		if p.eliminated:
			continue
		var r := square_rect(p.position)
		var center := r.position + offsets[p.id % offsets.size()] * r.size
		var rad := c * 0.15
		draw_circle(center, rad + 2.0, Color.BLACK)
		draw_circle(center, rad, player_color(p.id))
		var fs := int(rad * 1.3)
		draw_string(font, center + Vector2(-rad, fs * 0.35), RaconEventText.player_name(game, p.id).substr(0, 1),
				HORIZONTAL_ALIGNMENT_CENTER, rad * 2.0, fs, Color.BLACK)
