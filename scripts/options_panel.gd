class_name OptionsPanel
extends PanelContainer
## Optionen in drei Reitern (Spiel, Grafik, Audio). Wird von Hauptmenü und Pause genutzt.

signal closed

var _pages: Array[VBoxContainer] = []
var _tab_buttons: Array[Button] = []
var _col: VBoxContainer


func _ready() -> void:
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 16)
	add_child(_col)

	var title := Label.new()
	title.text = "Optionen"
	title.add_theme_font_size_override("font_size", 36)
	_col.add_child(title)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_col.add_child(tabs)
	var group := ButtonGroup.new()
	var names := ["Spiel", "Grafik", "Effekte", "Audio"]
	for i in names.size():
		var b := Ui.button(names[i], 150)
		b.toggle_mode = true
		b.button_group = group
		b.pressed.connect(_show_page.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 14)
		page.custom_minimum_size = Vector2(760, 330)
		_col.add_child(page)
		_pages.append(page)

	_build_game(_pages[0])
	_build_video(_pages[1])
	_build_effects(_pages[2])
	_build_audio(_pages[3])

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_col.add_child(row)
	var back := Ui.button("Zurück", 240)
	back.pressed.connect(func() -> void:
		Settings.save_settings()
		closed.emit())
	row.add_child(back)
	var reset := Ui.button("Standard", 200)
	reset.pressed.connect(func() -> void:
		Settings.reset_defaults()
		Settings.save_settings()
		_rebuild())
	row.add_child(reset)
	_show_page(0)


func _rebuild() -> void:
	for p in _pages:
		for c in p.get_children():
			c.queue_free()
	_build_game(_pages[0])
	_build_video(_pages[1])
	_build_effects(_pages[2])
	_build_audio(_pages[3])


func _show_page(i: int) -> void:
	for k in _pages.size():
		_pages[k].visible = k == i
		_tab_buttons[k].set_pressed_no_signal(k == i)


func _build_game(p: Control) -> void:
	_slider(p, "Mausempfindlichkeit", 0.2, 3.0, 0.1, Settings.mouse_sens, func(v: float) -> void:
		Settings.mouse_sens = v, func(v: float) -> String: return "%.1fx" % v)
	_toggle(p, "Maus-Y invertieren", Settings.invert_y, func(on: bool) -> void: Settings.invert_y = on)
	_slider(p, "Sichtfeld", 60.0, 110.0, 1.0, Settings.fov, func(v: float) -> void:
		Settings.fov = v
		Settings.changed.emit(), func(v: float) -> String: return "%d°" % roundi(v))
	_toggle(p, "FPS anzeigen", Settings.show_fps, func(on: bool) -> void:
		Settings.show_fps = on
		Settings.changed.emit())


func _build_video(p: Control) -> void:
	_toggle(p, "Vollbild", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply())
	_toggle(p, "VSync", Settings.vsync, func(on: bool) -> void:
		Settings.vsync = on
		Settings.apply())
	_choice(p, "Qualität", ["Niedrig", "Mittel", "Hoch"], Settings.quality, func(i: int) -> void:
		Settings.quality = i
		Settings.changed.emit())
	_choice(p, "Kantenglättung", ["Aus", "2x", "4x"], Settings.msaa, func(i: int) -> void:
		Settings.msaa = i
		Settings.apply())
	_toggle(p, "Schatten", Settings.shadows, func(on: bool) -> void:
		Settings.shadows = on
		Settings.changed.emit())
	_slider(p, "Helligkeit", 0.7, 1.4, 0.05, Settings.brightness, func(v: float) -> void:
		Settings.brightness = v
		Settings.changed.emit(), func(v: float) -> String: return "%d %%" % roundi(v * 100.0))


func _build_effects(p: Control) -> void:
	_toggle(p, "Comic-Umrisse an den Schweinen", Settings.outlines, func(on: bool) -> void:
		Settings.outlines = on
		Settings.changed.emit())
	_toggle(p, "Tiefenunschärfe (Ferne unscharf)", Settings.dof, func(on: bool) -> void:
		Settings.dof = on
		Settings.changed.emit())
	_toggle(p, "Vignette (dunkle Bildränder)", Settings.vignette, func(on: bool) -> void:
		Settings.vignette = on
		Settings.changed.emit())
	var hint := Label.new()
	hint.text = "Alle Effekte kosten etwas Leistung und lassen sich hier ausschalten."
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Ui.TEXT_DIM)
	p.add_child(hint)


func _build_audio(p: Control) -> void:
	_slider(p, "Gesamtlautstärke", 0.0, 1.0, 0.05, Settings.volume, func(v: float) -> void:
		Settings.volume = v
		Settings.apply(), func(v: float) -> String: return "%d %%" % roundi(v * 100.0))
	_slider(p, "Effekte (Quietschen, Kasse)", 0.0, 1.0, 0.05, Settings.sfx_volume, func(v: float) -> void:
		Settings.sfx_volume = v, func(v: float) -> String: return "%d %%" % roundi(v * 100.0))


func _toggle(parent: Control, text: String, val: bool, on_change: Callable) -> void:
	var cb := CheckButton.new()
	cb.text = text
	cb.button_pressed = val
	cb.toggled.connect(on_change)
	parent.add_child(cb)


func _choice(parent: Control, text: String, options: Array, val: int, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var name_l := Label.new()
	name_l.text = text
	name_l.custom_minimum_size.x = 260
	row.add_child(name_l)
	var group := ButtonGroup.new()
	for i in options.size():
		var b := Button.new()
		b.text = options[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(110, 40)
		b.add_theme_font_size_override("font_size", 20)
		b.button_pressed = i == val
		b.pressed.connect(on_change.bind(i))
		row.add_child(b)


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
	sl.custom_minimum_size = Vector2(300, 30)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sl)
	var val_l := Label.new()
	val_l.custom_minimum_size.x = 80
	val_l.text = fmt.call(val)
	row.add_child(val_l)
	sl.value_changed.connect(func(v: float) -> void:
		on_change.call(v)
		val_l.text = fmt.call(v))
