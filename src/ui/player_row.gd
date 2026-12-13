class_name RaconPlayerRow
extends Control
## Oyuncu paneli satiri: karakter piyonu, ad, para, kart sayisi ve bolge ilerlemesi.
## Bolge ilerlemesi: her bolge icin bolge renginde 3 kutu; oyuncunun sahip oldugu sokaklar dolu,
## Aga olunan bolge altin cerceveli. Tek _draw ile cizilir (her adimda dugum kurulmaz).
##
## Kullanim: var row := RaconPlayerRow.new(); row.game = game; row.pid = 0; row.queue_redraw()

var game: RaconGame
var pid: int = 0


func _init() -> void:
	custom_minimum_size = Vector2(0, 72)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if game == null:
		return
	var p := game.players[pid]
	var font := get_theme_default_font()
	var h := size.y
	var col := RaconBoardView.player_color(pid)
	var is_turn := pid == game.current and not game.is_over()
	draw_rect(Rect2(Vector2.ZERO, size), Color("3d405b") if is_turn else Color("26283b"))
	if is_turn:
		draw_rect(Rect2(Vector2.ZERO, Vector2(6, h)), col)
	var pawn_r := h * 0.3
	if p.eliminated:
		RaconPawnArt.draw(self, p.character_id, Vector2(h * 0.55, h * 0.42), pawn_r, Color("555555"))
	else:
		RaconPawnArt.draw(self, p.character_id, Vector2(h * 0.55, h * 0.42), pawn_r, col)
	var x := h * 1.1
	var fs := int(h * 0.32)
	var name := RaconEventText.player_name(game, pid) + ("" if p.is_bot else " (sen)")
	draw_string(font, Vector2(x, h * 0.42), name, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.3, fs, col.lerp(Color.WHITE, 0.25))
	var info := "İFLAS" if p.eliminated else "%s · %d kart" % [RaconEventText.money(p.money), p.hand.size()]
	draw_string(font, Vector2(x, h * 0.85), info, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.32, int(fs * 0.9), Color("edf2f4"))
	# bolge kutulari
	var regions: Array = game.board.regions()
	var gx := maxf(x + size.x * 0.32, size.x * 0.45)
	var avail := size.x - gx - 8
	var group_w := avail / regions.size()
	var box := minf(group_w / 3.6, h * 0.36)
	var y := (h - box) * 0.5
	for k in regions.size():
		var region: String = regions[k]
		var rc: Color = RaconBoardView.REGION_COLORS.get(region, Color.GRAY)
		var streets_in := game.board.streets_in_region(region)
		var agha := not p.eliminated and game.streets.is_agha(pid, region)
		for j in streets_in.size():
			var r := Rect2(Vector2(gx + k * group_w + j * box * 1.1, y), Vector2(box, box))
			var owned := game.streets.owner_of(streets_in[j]) == pid
			draw_rect(r, rc if owned else Color(rc, 0.1))
			draw_rect(r, Color.WHITE if owned else Color(rc, 0.6), false, 2.0 if owned else 1.0)
		if agha:
			var g := Rect2(Vector2(gx + k * group_w - 3, y - 3), Vector2(box * 3.2 + 6, box + 6))
			draw_rect(g, Color("ffd23f"), false, 3.0)
