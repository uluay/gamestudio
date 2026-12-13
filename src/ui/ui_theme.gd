class_name RaconTheme
extends RefCounted
## Uygulama temasi: buyuk dokunma hedefleri (>= 88 px @1080 genislik ~ 48 dp), okunur yazi.
##
## Kullanim: root_control.theme = RaconTheme.build(1.0)

const BG := Color("1f2133")
const PANEL := Color("2b2d42")
const ACCENT := Color("ef233c")
const TEXT := Color("edf2f4")
const MUTED := Color("8d99ae")


## text_scale: erisilebilirlik icin yazi olcegi (1.0 = varsayilan).
static func build(text_scale: float = 1.0) -> Theme:
	var t := Theme.new()
	t.default_font_size = int(34 * text_scale)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", MUTED)
	t.set_stylebox("normal", "Button", _box(Color("3d405b"), 14))
	t.set_stylebox("hover", "Button", _box(Color("4a4e6e"), 14))
	t.set_stylebox("pressed", "Button", _box(ACCENT.darkened(0.2), 14))
	t.set_stylebox("disabled", "Button", _box(Color("30324a"), 14))
	var focus := _box(Color(0, 0, 0, 0), 14)
	focus.border_color = Color.WHITE
	focus.set_border_width_all(4)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("panel", "PanelContainer", _box(PANEL, 18))
	t.set_stylebox("panel", "Panel", _box(PANEL, 18))
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font_size("normal_font_size", "RichTextLabel", int(28 * text_scale))
	t.set_stylebox("normal", "OptionButton", _box(Color("3d405b"), 14))
	t.set_stylebox("hover", "OptionButton", _box(Color("4a4e6e"), 14))
	t.set_stylebox("pressed", "OptionButton", _box(Color("4a4e6e"), 14))
	t.set_stylebox("focus", "OptionButton", focus)
	t.set_font_size("font_size", "PopupMenu", int(34 * text_scale))
	t.set_constant("separation", "VBoxContainer", 14)
	t.set_constant("separation", "HBoxContainer", 14)
	return t


static func _box(col: Color, pad: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = col
	b.set_corner_radius_all(16)
	b.content_margin_left = pad * 1.5
	b.content_margin_right = pad * 1.5
	b.content_margin_top = pad
	b.content_margin_bottom = pad
	return b


## Dokunma icin buyuk dugme.
static func big_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 88)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b
