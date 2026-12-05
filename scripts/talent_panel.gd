class_name TalentPanel
extends Control
## Talentbaum-Ansicht: vier Äste mit Karten, Klick auf "Lernen" gibt einen Punkt aus.

signal closed

var main: Node
var _title_pts: Label
var _cols: HBoxContainer


func _ready() -> void:
	theme = Ui.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.08, 0.8)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 30)
	col.add_child(head)
	var title := Label.new()
	title.text = "Talente"
	title.add_theme_font_size_override("font_size", 40)
	head.add_child(title)
	_title_pts = Label.new()
	_title_pts.add_theme_font_size_override("font_size", 30)
	_title_pts.add_theme_color_override("font_color", Ui.ACCENT)
	_title_pts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title_pts)

	var info := Label.new()
	info.text = "Punkte gibt es für einsortierte Schweine (1 je %d) und fertige Fächer (1 je %d)." % [Talents.POINTS_PER_PIGS, Talents.POINTS_PER_SETS]
	info.add_theme_font_size_override("font_size", 18)
	info.add_theme_color_override("font_color", Ui.TEXT_DIM)
	col.add_child(info)

	_cols = HBoxContainer.new()
	_cols.add_theme_constant_override("separation", 14)
	col.add_child(_cols)

	var close := Ui.button("Schließen  (T)", 260)
	close.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(func() -> void: closed.emit())
	col.add_child(close)
	refresh()


func refresh() -> void:
	_title_pts.text = "Freie Punkte: %d" % main.talent_free()
	for c in _cols.get_children():
		c.queue_free()
	for b in Talents.BRANCHES.size():
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		v.custom_minimum_size.x = 250
		_cols.add_child(v)
		var h := Label.new()
		h.text = String(Talents.BRANCHES[b]).to_upper()
		h.add_theme_font_size_override("font_size", 20)
		h.add_theme_color_override("font_color", Ui.ACCENT)
		v.add_child(h)
		for d in Talents.DEFS:
			if d.branch == b:
				v.add_child(_card(d))


func _card(d: Dictionary) -> Control:
	var rank: int = main.talent_rank(d.id)
	var unlocked: bool = main.talent_unlocked(d.id)
	var maxed := rank >= int(d.max)
	var p := PanelContainer.new()
	var border := Ui.ACCENT if rank > 0 else Color(1, 1, 1, 0.14)
	p.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.06), 10, border, 1 if rank == 0 else 2, 14, 10))
	if not unlocked:
		p.modulate = Color(1, 1, 1, 0.45)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	var name_l := Label.new()
	name_l.text = "%s  %d/%d" % [d.name, rank, d.max]
	name_l.add_theme_font_size_override("font_size", 22)
	v.add_child(name_l)
	var desc := Label.new()
	desc.text = d.desc
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 220
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", Ui.TEXT_DIM)
	v.add_child(desc)
	if maxed:
		var m := Label.new()
		m.text = "Maximal ✓"
		m.add_theme_font_size_override("font_size", 18)
		m.add_theme_color_override("font_color", Color("7dff7d"))
		v.add_child(m)
	elif not unlocked:
		var r := Label.new()
		var parts: Array = []
		for k in d.req:
			parts.append("%s %d" % [Talents.def(k).name, d.req[k]])
		r.text = "Braucht: " + ", ".join(parts)
		r.add_theme_font_size_override("font_size", 16)
		r.add_theme_color_override("font_color", Color("ff9a7a"))
		v.add_child(r)
	else:
		var cost := Talents.next_cost(d.id, rank)
		var b := Button.new()
		b.text = "Lernen (%d)" % cost
		b.add_theme_font_size_override("font_size", 20)
		b.disabled = main.talent_free() < cost
		b.pressed.connect(func() -> void:
			main.talent_buy(d.id)
			refresh())
		v.add_child(b)
	return p
