class_name OptionsPanel
extends PanelContainer
## Optionen: Lautstärke, Mausempfindlichkeit, Sichtfeld, Vollbild. Wird von Hauptmenü und Pause genutzt.

signal closed


func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	add_child(col)

	var title := Label.new()
	title.text = "OPTIONEN"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Ui.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	_slider(col, "Lautstärke", 0.0, 1.0, 0.05, Settings.volume, func(v: float) -> void:
		Settings.volume = v
		Settings.apply(), func(v: float) -> String: return "%d %%" % roundi(v * 100.0))
	_slider(col, "Mausempfindlichkeit", 0.2, 3.0, 0.1, Settings.mouse_sens, func(v: float) -> void:
		Settings.mouse_sens = v, func(v: float) -> String: return "%.1fx" % v)
	_slider(col, "Sichtfeld", 60.0, 110.0, 1.0, Settings.fov, func(v: float) -> void:
		Settings.fov = v, func(v: float) -> String: return "%d°" % roundi(v))

	var fs := CheckButton.new()
	fs.text = "Vollbild"
	fs.button_pressed = Settings.fullscreen
	fs.toggled.connect(func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply())
	col.add_child(fs)

	var back := Ui.button("Zurück", 240)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void:
		Settings.save_settings()
		closed.emit())
	col.add_child(back)


func _slider(parent: Control, text: String, lo: float, hi: float, step: float, val: float,
		on_change: Callable, fmt: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var name_l := Label.new()
	name_l.text = text
	name_l.custom_minimum_size.x = 260
	row.add_child(name_l)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = val
	sl.custom_minimum_size = Vector2(280, 30)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sl)
	var val_l := Label.new()
	val_l.custom_minimum_size.x = 80
	val_l.text = fmt.call(val)
	row.add_child(val_l)
	sl.value_changed.connect(func(v: float) -> void:
		on_change.call(v)
		val_l.text = fmt.call(v))
