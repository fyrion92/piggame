class_name SavePanel
extends PanelContainer
## Auswahl von 3 Speicherständen: Laden, Neues Spiel, Löschen.

signal closed
signal chosen(slot: int, load_game: bool)

var _list: VBoxContainer
var _confirm := -1 # Slot, bei dem "Löschen" schon einmal geklickt wurde


func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	add_child(col)
	var title := Label.new()
	title.text = "Spielstand wählen"
	title.add_theme_font_size_override("font_size", 36)
	col.add_child(title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	col.add_child(_list)
	var back := Ui.button("Zurück", 240)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: closed.emit())
	col.add_child(back)
	refresh()


func refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for n in range(1, SaveGame.SLOTS + 1):
		_list.add_child(_card(n))


func _card(n: int) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.06), 12, Color(1, 1, 1, 0.14), 1, 22, 14))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	p.add_child(row)

	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 520
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	var head := Label.new()
	head.add_theme_font_size_override("font_size", 28)
	info.add_child(head)
	var sub := Label.new()
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Ui.TEXT_DIM)
	info.add_child(sub)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	bar.visible = false
	info.add_child(bar)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	btns.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(btns)

	if SaveGame.exists(n):
		var d := SaveGame.read(n)
		var placed := int(d.get("placed", 0))
		var total := int(d.get("total", 3600))
		head.text = "Spielstand %d  ·  %d / %d" % [n, placed, total]
		if d.get("finished", false):
			head.text += "  ✓"
		sub.text = "$%s  ·  Spielzeit %s  ·  %s" % [_money(int(d.get("money", 0))),
			SaveGame.fmt_time(float(d.get("play_time", 0.0))), SaveGame.fmt_date(int(d.get("saved_at", 0)))]
		bar.visible = true
		bar.max_value = maxf(total, 1)
		bar.value = placed
		var load_b := Ui.button("Laden", 140)
		load_b.pressed.connect(func() -> void: chosen.emit(n, true))
		btns.add_child(load_b)
		var del := Ui.button("Sicher?" if _confirm == n else "Löschen", 140)
		del.pressed.connect(func() -> void:
			if _confirm == n:
				SaveGame.delete(n)
				_confirm = -1
			else:
				_confirm = n
			refresh())
		btns.add_child(del)
	else:
		head.text = "Spielstand %d  ·  leer" % n
		sub.text = "Noch kein Fortschritt."
		var nb := Ui.button("Neues Spiel", 290)
		nb.pressed.connect(func() -> void: chosen.emit(n, false))
		btns.add_child(nb)
	return p


func _money(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += "."
		out += s[i]
	return out
