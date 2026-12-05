class_name Ui
extends RefCounted
## Gemeinsamer Look für Menüs (Theme per Code).

const GOLD := Color("ffc933")


static func box(bg: Color, radius := 14, border := Color(1, 1, 1, 0.15), bw := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(bw)
	s.border_color = border
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.set_font_size("font_size", "Label", 24)
	t.set_font_size("font_size", "Button", 28)
	t.set_font_size("font_size", "CheckButton", 24)
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.BLACK)
	t.set_color("font_pressed_color", "Button", Color.BLACK)
	t.set_stylebox("normal", "Button", box(Color(0.12, 0.11, 0.2, 0.92)))
	t.set_stylebox("hover", "Button", box(GOLD, 14, Color.WHITE, 2))
	t.set_stylebox("pressed", "Button", box(GOLD.darkened(0.2), 14, Color.WHITE, 2))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 14, GOLD, 3))
	t.set_stylebox("panel", "PanelContainer", box(Color(0.08, 0.07, 0.14, 0.94), 22, GOLD, 3))
	return t


static func button(text: String, min_w := 320) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 60)
	return b
