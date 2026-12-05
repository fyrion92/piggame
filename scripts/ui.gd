class_name Ui
extends RefCounted
## Gemeinsamer Look für Menüs (Theme per Code): dunkel, flach, goldener Akzent.

const ACCENT := Color("ffc933")
const GOLD := ACCENT
const BG_DARK := Color("0d0f1a")
const PANEL := Color(0.075, 0.085, 0.13, 0.96)
const TEXT_DIM := Color(1, 1, 1, 0.55)


static func box(bg: Color, radius := 10, border := Color(0, 0, 0, 0), bw := 0, ml := 24, mt := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(bw)
	s.border_color = border
	s.content_margin_left = ml
	s.content_margin_right = ml
	s.content_margin_top = mt
	s.content_margin_bottom = mt
	return s


## Eintrag mit Akzentbalken links (für Menüpunkte).
static func bar_box(bg: Color, bar: Color) -> StyleBoxFlat:
	var s := box(bg, 4, bar, 0, 28, 14)
	s.border_width_left = 6
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_font_size("font_size", "Label", 22)
	t.set_font_size("font_size", "Button", 24)
	t.set_font_size("font_size", "CheckButton", 22)
	t.set_color("font_color", "Label", Color.WHITE)

	# Normale Buttons (z. B. "Zurück"): flach, dezenter Rand, beim Hover Akzent
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", BG_DARK)
	t.set_color("font_pressed_color", "Button", BG_DARK)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_stylebox("normal", "Button", box(Color(1, 1, 1, 0.07), 10, Color(1, 1, 1, 0.14), 1))
	t.set_stylebox("hover", "Button", box(ACCENT, 10))
	t.set_stylebox("pressed", "Button", box(ACCENT.darkened(0.15), 10))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 10, ACCENT, 2))

	# Menüpunkte: links ausgerichtet, transparent, Akzentbalken bei Hover/Fokus
	t.set_type_variation("MenuItem", "Button")
	t.set_font_size("font_size", "MenuItem", 34)
	t.set_color("font_color", "MenuItem", Color(1, 1, 1, 0.75))
	t.set_color("font_hover_color", "MenuItem", Color.WHITE)
	t.set_color("font_focus_color", "MenuItem", Color.WHITE)
	t.set_color("font_pressed_color", "MenuItem", Color.WHITE)
	t.set_stylebox("normal", "MenuItem", bar_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	t.set_stylebox("hover", "MenuItem", bar_box(Color(1, 1, 1, 0.09), ACCENT))
	t.set_stylebox("pressed", "MenuItem", bar_box(Color(1, 1, 1, 0.16), ACCENT))
	t.set_stylebox("focus", "MenuItem", bar_box(Color(1, 1, 1, 0.09), ACCENT))

	# CheckButton: kein goldener Vollflächen-Hintergrund, nur der Schalter wird hell
	var plain := box(Color(1, 1, 1, 0.05), 8, Color(1, 1, 1, 0.1), 1, 14, 8)
	for st in ["normal", "pressed", "hover_pressed"]:
		t.set_stylebox(st, "CheckButton", plain)
	t.set_stylebox("hover", "CheckButton", box(Color(1, 1, 1, 0.1), 8, Color(1, 1, 1, 0.2), 1, 14, 8))
	t.set_stylebox("focus", "CheckButton", box(Color(0, 0, 0, 0), 8, ACCENT, 2, 14, 8))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "CheckButton", Color.WHITE)

	t.set_stylebox("panel", "PanelContainer", box(PANEL, 16, Color(1, 1, 1, 0.1), 1, 36, 30))

	# Slider
	var track := box(Color(1, 1, 1, 0.15), 4, Color(0, 0, 0, 0), 0, 0, 3)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, 4, Color(0, 0, 0, 0), 0, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT.lightened(0.2), 4, Color(0, 0, 0, 0), 0, 0, 3))
	return t


static func button(text: String, min_w := 320) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 56)
	return b


static func menu_item(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "MenuItem"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(380, 64)
	b.focus_mode = Control.FOCUS_ALL
	return b
