class_name TalentPanel
extends Control
## Talentbaum als Grafik: vier Stränge von unten (Start) nach oben, dazu Seitenäste links und rechts.

signal closed

const COL_W := 280.0
const TIER_H := 70.0
const NODE := 58.0
const SIDE_X := 100.0
const TREE_W := COL_W * 4.0
const TREE_H := 440.0

var main: Node
var _pts: Label
var _detail: Label
var _tree: Control
var _lines: Control
var _buttons: Dictionary = {} # id -> Button


func _ready() -> void:
	theme = Ui.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.08, 0.82)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 30)
	col.add_child(head)
	var title := Label.new()
	title.text = "Talente"
	title.add_theme_font_size_override("font_size", 38)
	head.add_child(title)
	_pts = Label.new()
	_pts.add_theme_font_size_override("font_size", 28)
	_pts.add_theme_color_override("font_color", Ui.ACCENT)
	_pts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_pts)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var close := Ui.button("Schließen (T)", 220)
	close.custom_minimum_size.y = 46
	close.pressed.connect(func() -> void: closed.emit())
	head.add_child(close)

	_tree = Control.new()
	_tree.custom_minimum_size = Vector2(TREE_W, TREE_H + 40)
	col.add_child(_tree)
	_lines = Control.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lines.draw.connect(_draw_lines)
	_tree.add_child(_lines)

	for b in Talents.BRANCHES.size():
		var h := Label.new()
		h.text = String(Talents.BRANCHES[b]).to_upper()
		h.add_theme_font_size_override("font_size", 22)
		h.add_theme_color_override("font_color", Talents.COLORS[b])
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.position = Vector2(b * COL_W, 0)
		h.size = Vector2(COL_W, 30)
		_tree.add_child(h)
	for n in Talents.nodes():
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(NODE, NODE)
		btn.size = Vector2(NODE, NODE)
		btn.position = _pos(n) - Vector2(NODE, NODE) / 2.0
		btn.add_theme_font_size_override("font_size", 17)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_entered.connect(_hover.bind(n))
		btn.pressed.connect(func() -> void:
			main.talent_buy(n.id)
			refresh())
		_tree.add_child(btn)
		_buttons[n.id] = btn

	_detail = Label.new()
	_detail.custom_minimum_size.y = 48
	_detail.add_theme_font_size_override("font_size", 22)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_detail)
	refresh()


## Mittelpunkt eines Knotens im Baum (Stufe 0 unten, oberste Stufe oben).
func _pos(n: Dictionary) -> Vector2:
	var x: float = n.branch * COL_W + COL_W / 2.0 + n.side * SIDE_X
	var y: float = 40.0 + TREE_H - 50.0 - n.tier * TIER_H
	return Vector2(x, y)


func _hover(n: Dictionary) -> void:
	var state := ""
	if main.talent_has(n.id):
		state = "  ·  gelernt ✓"
	elif not main.talent_unlocked(n.id):
		var p := Talents.node(n.parent)
		state = "  ·  braucht: %s" % p.name
	else:
		state = "  ·  Kosten: %d Punkt%s" % [n.cost, "" if n.cost == 1 else "e"]
	_detail.text = "%s – %s%s" % [n.name, Talents.desc(n), state]


func refresh() -> void:
	_pts.text = "Freie Punkte: %d" % main.talent_free()
	for n in Talents.nodes():
		var btn: Button = _buttons[n.id]
		var col: Color = Talents.COLORS[n.branch]
		var has: bool = main.talent_has(n.id)
		var open: bool = main.talent_unlocked(n.id) and not has
		btn.text = Talents.short(n)
		var bg := col if has else (Color(col, 0.22) if open else Color(1, 1, 1, 0.05))
		var border := Color.WHITE if has else (col if open else Color(1, 1, 1, 0.12))
		var sb := Ui.box(bg, int(NODE / 2.0), border, 3 if open or has else 1, 4, 4)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(st, sb)
		var fc := Color("14101c") if has else (Color.WHITE if open else Color(1, 1, 1, 0.4))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
			btn.add_theme_color_override(c, fc)
		btn.disabled = has or not open or main.talent_free() < n.cost
		if open and main.talent_free() >= n.cost:
			btn.modulate = Color.WHITE
		else:
			btn.modulate = Color(1, 1, 1, 1.0 if has else 0.75)
	_lines.queue_redraw()
	if _detail.text == "":
		_detail.text = "Fahre über einen Knoten für Details. Von unten nach oben lernen."


func _draw_lines() -> void:
	for n in Talents.nodes():
		if n.parent == "":
			continue
		var p := Talents.node(n.parent)
		var on: bool = main.talent_has(n.id)
		var col: Color = Talents.COLORS[n.branch]
		_lines.draw_line(_pos(n), _pos(p), Color(col, 0.95) if on else Color(1, 1, 1, 0.18), 5.0 if n.side == 0 else 3.0, true)
