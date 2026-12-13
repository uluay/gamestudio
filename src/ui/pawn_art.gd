class_name RaconPawnArt
extends RefCounted
## Karakter piyonlarini vektorle cizer (her boyutta net). Govde rengi oyuncunun rengidir,
## aksesuarlar karakteri anlatir:
##   Cano     - Adanali: kalin biyik, geriye taranmis sac, altin zincir (gurultulu)
##   Berkcan  - Plaza cocugu: yan ayrik sac, gozluk, kravat (kibar)
##   Nermin   - Dolmuscu: sari dolmusun sofor koltugunda
##   Riza     - Emekli kabadayi: kasket, kir biyik, baston
##   Sukriye  - Muhtar teyze: basortusu, gozluk, muhtar muhru
##
## Kullanim (bir CanvasItem'in _draw'i icinde):
##   RaconPawnArt.draw(self, "cano", Vector2(50, 50), 24.0, Color.ORANGE)

const SKIN := Color("f1c27d")
const OUTLINE := Color("1b1b1b")
const HAIR := Color("2a1b12")


## radius: piyonun yaklasik yaricapi (taban dahil yukseklik ~ 2.4 * radius).
static func draw(ci: CanvasItem, character_id: String, center: Vector2, radius: float, color: Color) -> void:
	var r := radius
	# taban golgesi ve oyuncu halkasi
	_ellipse(ci, center + Vector2(0, r * 0.95), Vector2(r * 1.0, r * 0.32), Color(0, 0, 0, 0.35))
	_ellipse(ci, center + Vector2(0, r * 0.88), Vector2(r * 0.9, r * 0.27), color.darkened(0.35))
	if character_id == "nermin":
		_draw_nermin(ci, center, r, color)
		return
	var head_c := center + Vector2(0, -r * 0.55)
	var head_r := r * 0.42
	_body(ci, center, r, color)
	match character_id:
		"cano":
			_head(ci, head_c, head_r)
			# dik, jöleli siyah sac
			var hair := PackedVector2Array([head_c + Vector2(-head_r * 0.95, -head_r * 0.1)])
			for k in 6:
				var x := -0.85 + k * 0.34
				hair.append(head_c + Vector2(head_r * x, -head_r * (1.45 if k % 2 == 0 else 0.95)))
			hair.append(head_c + Vector2(head_r * 0.95, -head_r * 0.1))
			hair.append(head_c + Vector2(0, -head_r * 0.55))
			ci.draw_polygon(hair, PackedColorArray([HAIR]))
			_eyes(ci, head_c, head_r)
			# kalin biyik
			var m := head_c + Vector2(0, head_r * 0.35)
			ci.draw_polygon(PackedVector2Array([m + Vector2(-head_r * 0.75, head_r * 0.2), m + Vector2(-head_r * 0.1, -head_r * 0.12),
				m + Vector2(head_r * 0.1, -head_r * 0.12), m + Vector2(head_r * 0.75, head_r * 0.2), m + Vector2(0, head_r * 0.08)]),
				PackedColorArray([HAIR]))
			# altin zincir
			ci.draw_arc(center + Vector2(0, -r * 0.12), r * 0.28, deg_to_rad(20), deg_to_rad(160), 12, Color("ffd23f"), maxf(1.5, r * 0.08))
			# davul (gurultulu kartlarin ustasi)
			var dr := Rect2(center + Vector2(r * 0.45, r * 0.05), Vector2(r * 0.55, r * 0.5))
			ci.draw_rect(dr, Color("c1121f"))
			ci.draw_rect(Rect2(dr.position, Vector2(dr.size.x, r * 0.08)), Color.WHITE)
			ci.draw_rect(Rect2(Vector2(dr.position.x, dr.end.y - r * 0.08), Vector2(dr.size.x, r * 0.08)), Color.WHITE)
			ci.draw_line(dr.position + Vector2(0, r * 0.08), dr.end - Vector2(0, r * 0.08), Color.WHITE, maxf(1.0, r * 0.04))
			ci.draw_line(dr.position + Vector2(dr.size.x, r * 0.08), Vector2(dr.position.x, dr.end.y - r * 0.08), Color.WHITE,
				maxf(1.0, r * 0.04))
			ci.draw_rect(dr, OUTLINE, false, maxf(1.0, r * 0.05))
		"berkcan":
			_head(ci, head_c, head_r)
			# yan ayrik sac
			ci.draw_polygon(PackedVector2Array([head_c + Vector2(-head_r * 0.95, -head_r * 0.1), head_c + Vector2(-head_r * 0.7, -head_r * 0.85),
				head_c + Vector2(head_r * 0.5, -head_r * 1.0), head_c + Vector2(head_r * 0.98, -head_r * 0.35),
				head_c + Vector2(-head_r * 0.2, -head_r * 0.45)]), PackedColorArray([Color("6b4423")]))
			# gozluk
			var gy := head_c.y + head_r * 0.05
			ci.draw_arc(Vector2(head_c.x - head_r * 0.38, gy), head_r * 0.27, 0, TAU, 14, OUTLINE, maxf(1.2, r * 0.06))
			ci.draw_arc(Vector2(head_c.x + head_r * 0.38, gy), head_r * 0.27, 0, TAU, 14, OUTLINE, maxf(1.2, r * 0.06))
			ci.draw_line(Vector2(head_c.x - head_r * 0.11, gy), Vector2(head_c.x + head_r * 0.11, gy), OUTLINE, maxf(1.0, r * 0.05))
			ci.draw_line(head_c + Vector2(-head_r * 0.2, head_r * 0.5), head_c + Vector2(head_r * 0.2, head_r * 0.5), OUTLINE, maxf(1.0, r * 0.05))
			# beyaz yaka ve kravat
			var n := center + Vector2(0, -r * 0.12)
			ci.draw_polygon(PackedVector2Array([n + Vector2(-r * 0.25, 0), n + Vector2(r * 0.25, 0), n + Vector2(0, r * 0.25)]),
				PackedColorArray([Color.WHITE]))
			ci.draw_polygon(PackedVector2Array([n + Vector2(-r * 0.07, r * 0.05), n + Vector2(r * 0.07, r * 0.05),
				n + Vector2(r * 0.1, r * 0.55), n + Vector2(0, r * 0.68), n + Vector2(-r * 0.1, r * 0.55)]), PackedColorArray([Color("1d3557")]))
		"riza":
			_head(ci, head_c, head_r)
			_eyes(ci, head_c, head_r)
			# kir, uclari kalkik biyik
			var m := head_c + Vector2(0, head_r * 0.42)
			ci.draw_polygon(PackedVector2Array([m + Vector2(-head_r * 0.8, -head_r * 0.2), m + Vector2(-head_r * 0.55, head_r * 0.12),
				m + Vector2(0, head_r * 0.02), m + Vector2(head_r * 0.55, head_r * 0.12), m + Vector2(head_r * 0.8, -head_r * 0.2),
				m + Vector2(head_r * 0.45, -head_r * 0.02), m + Vector2(0, -head_r * 0.12), m + Vector2(-head_r * 0.45, -head_r * 0.02)]),
				PackedColorArray([Color("e0e0e0")]))
			# kasket
			var cap := head_c + Vector2(0, -head_r * 0.45)
			ci.draw_polygon(PackedVector2Array([cap + Vector2(-head_r * 1.0, head_r * 0.15), cap + Vector2(-head_r * 0.8, -head_r * 0.5),
				cap + Vector2(head_r * 0.6, -head_r * 0.55), cap + Vector2(head_r * 1.0, head_r * 0.0), cap + Vector2(head_r * 1.35, head_r * 0.2)]),
				PackedColorArray([Color("5b4a3a")]))
			# baston
			var top := center + Vector2(r * 0.75, -r * 0.1)
			ci.draw_line(top, top + Vector2(r * 0.12, r * 1.0), Color("6b3e1f"), maxf(2.0, r * 0.12))
			ci.draw_arc(top + Vector2(-r * 0.12, 0), r * 0.13, PI, TAU, 8, Color("6b3e1f"), maxf(2.0, r * 0.12))
		"sukriye":
			# basortusu: basin arkasinda ve cenenin altinda
			var scarf := Color("9b2d5c")
			ci.draw_circle(head_c, head_r * 1.18, scarf)
			ci.draw_polygon(PackedVector2Array([head_c + Vector2(-head_r * 1.05, head_r * 0.2), head_c + Vector2(head_r * 1.05, head_r * 0.2),
				head_c + Vector2(0, head_r * 1.5)]), PackedColorArray([scarf]))
			ci.draw_circle(head_c + Vector2(0, head_r * 0.1), head_r * 0.78, SKIN)
			# beyaz puantiye
			for k in 5:
				var a := PI + k * PI / 4.0
				ci.draw_circle(head_c + Vector2(cos(a), sin(a)) * head_r * 1.0, maxf(1.0, head_r * 0.09), Color.WHITE)
			# yuvarlak gozluk
			var gy := head_c.y + head_r * 0.12
			ci.draw_arc(Vector2(head_c.x - head_r * 0.3, gy), head_r * 0.22, 0, TAU, 12, OUTLINE, maxf(1.0, r * 0.05))
			ci.draw_arc(Vector2(head_c.x + head_r * 0.3, gy), head_r * 0.22, 0, TAU, 12, OUTLINE, maxf(1.0, r * 0.05))
			# muhtar muhru (elinde)
			var st := center + Vector2(r * 0.7, r * 0.15)
			ci.draw_rect(Rect2(st + Vector2(-r * 0.08, -r * 0.35), Vector2(r * 0.16, r * 0.3)), Color("6b3e1f"))
			ci.draw_rect(Rect2(st + Vector2(-r * 0.2, -r * 0.05), Vector2(r * 0.4, r * 0.14)), Color("c1121f"))
		_:
			_head(ci, head_c, head_r)
			_eyes(ci, head_c, head_r)


## Aynı piyonun kucuk, sade hali: piyon ikonunun okunamayacak kadar kucuk oldugu yerler icin.
static func initial_disc(ci: CanvasItem, font: Font, letter: String, center: Vector2, radius: float, color: Color) -> void:
	ci.draw_circle(center, radius + 1.5, OUTLINE)
	ci.draw_circle(center, radius, color)
	var fs := maxi(6, int(radius * 1.3))
	ci.draw_string(font, center + Vector2(-radius, fs * 0.36), letter, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, fs, OUTLINE)


static func _body(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array([center + Vector2(-r * 0.42, -r * 0.2), center + Vector2(r * 0.42, -r * 0.2),
		center + Vector2(r * 0.7, r * 0.85), center + Vector2(-r * 0.7, r * 0.85)])
	ci.draw_polygon(pts, PackedColorArray([color]))
	pts.append(pts[0])
	ci.draw_polyline(pts, OUTLINE, maxf(1.0, r * 0.07))


static func _head(ci: CanvasItem, c: Vector2, hr: float) -> void:
	ci.draw_circle(c, hr + maxf(1.0, hr * 0.12), OUTLINE)
	ci.draw_circle(c, hr, SKIN)


static func _eyes(ci: CanvasItem, c: Vector2, hr: float) -> void:
	ci.draw_circle(c + Vector2(-hr * 0.35, -hr * 0.02), maxf(0.8, hr * 0.11), OUTLINE)
	ci.draw_circle(c + Vector2(hr * 0.35, -hr * 0.02), maxf(0.8, hr * 0.11), OUTLINE)


static func _ellipse(ci: CanvasItem, c: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	ci.draw_polygon(pts, PackedColorArray([color]))


static func _draw_nermin(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	# sari dolmus, yanda oyuncu renginde serit, on camda Nermin
	var body := Rect2(center + Vector2(-r * 0.95, -r * 0.55), Vector2(r * 1.9, r * 1.25))
	var pts := PackedVector2Array([body.position + Vector2(0, r * 0.2), body.position + Vector2(r * 0.25, 0),
		Vector2(body.end.x - r * 0.1, body.position.y), Vector2(body.end.x, body.position.y + r * 0.3),
		body.end, Vector2(body.position.x, body.end.y)])
	ci.draw_polygon(pts, PackedColorArray([Color("ffd23f")]))
	ci.draw_rect(Rect2(Vector2(body.position.x, body.position.y + r * 0.72), Vector2(body.size.x, r * 0.2)), color)
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, OUTLINE, maxf(1.0, r * 0.07))
	# yan camlar
	for k in 2:
		ci.draw_rect(Rect2(body.position + Vector2(r * (0.2 + k * 0.42), r * 0.15), Vector2(r * 0.34, r * 0.38)), Color("a8dadc"))
	# on cam ve sofor
	var win := Rect2(body.position + Vector2(r * 1.08, r * 0.12), Vector2(r * 0.72, r * 0.5))
	ci.draw_rect(win, Color("a8dadc"))
	var hc := win.get_center() + Vector2(0, r * 0.04)
	ci.draw_circle(hc + Vector2(-r * 0.12, -r * 0.02), r * 0.2, HAIR)  # topuz sac
	ci.draw_circle(hc, r * 0.17, SKIN)
	ci.draw_circle(hc + Vector2(r * 0.07, -r * 0.02), maxf(0.8, r * 0.035), OUTLINE)
	# tekerlekler
	for x in [body.position.x + r * 0.4, body.end.x - r * 0.4]:
		ci.draw_circle(Vector2(x, body.end.y), r * 0.22, OUTLINE)
		ci.draw_circle(Vector2(x, body.end.y), r * 0.1, Color("bbbbbb"))
