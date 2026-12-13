class_name RaconPawnIcon
extends Control
## Tek bir karakter piyonunu gosteren kucuk kontrol (menu, paneller).
##
## Kullanim: var icon := RaconPawnIcon.new(); icon.character_id = "riza"; icon.color = Color.GREEN

var character_id: String = "":
	set(v):
		character_id = v
		queue_redraw()
var color: Color = Color.WHITE:
	set(v):
		color = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(88, 88)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.36
	RaconPawnArt.draw(self, character_id, size * 0.5 - Vector2(0, r * 0.1), r, color)
