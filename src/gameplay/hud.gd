class_name Hud
extends CanvasLayer
## Minimal HUD: hero health, special cooldown, remaining enemies, result banner.

var _info: Label
var _banner: Label


func _ready() -> void:
	_info = Label.new()
	_info.position = Vector2(24.0, 16.0)
	_info.add_theme_font_size_override("font_size", 28)
	add_child(_info)
	_banner = Label.new()
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner.add_theme_font_size_override("font_size", 56)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	add_child(_banner)


## Refreshes the texts from the simulation state.
func update_from(sim: BattleSim) -> void:
	var alive: int = 0
	for e in sim.enemies:
		if not e.dead:
			alive += 1
	var h: Fighter = sim.heroes[0]
	_info.text = "Bao  CAN %d/%d   ÖZEL %s   DÜŞMAN %d" % [
		int(ceilf(h.hp)), int(h.max_hp),
		"hazır" if h.special_cd <= 0.0 else "%.1fs" % h.special_cd, alive]
	if sim.is_victory():
		_banner.text = "ZAFER\ndokun / R: yeniden"
		_banner.visible = true
	elif sim.is_defeat():
		_banner.text = "YENİLDİN\ndokun / R: yeniden"
		_banner.visible = true
	else:
		_banner.visible = false
