extends Control
## Hauptmenü: Spielen, Optionen, Beenden.

var main_box: VBoxContainer
var options: OptionsPanel


func _ready() -> void:
	theme = Ui.make_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color("f4a6c0")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_decor()

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	main_box = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 18)
	center.add_child(main_box)

	var title := Label.new()
	title.text = "QUIETSCHE-SCHWEINE\nSORTIERER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_outline_color", Color("7a2a4a"))
	title.add_theme_constant_override("outline_size", 16)
	main_box.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	main_box.add_child(gap)

	var play := Ui.button("Spielen")
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://main.tscn"))
	var opt := Ui.button("Optionen")
	opt.pressed.connect(_show_options.bind(true))
	var quit := Ui.button("Beenden")
	quit.pressed.connect(func() -> void: get_tree().quit())
	for b in [play, opt, quit]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		main_box.add_child(b)
	play.grab_focus()

	options = OptionsPanel.new()
	options.visible = false
	options.closed.connect(_show_options.bind(false))
	center.add_child(options)


func _show_options(on: bool) -> void:
	options.visible = on
	main_box.visible = not on


## Dekorative bunte Kreise (Schweine-Farben) im Hintergrund.
func _decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 14:
		var c := ColorRect.new()
		var d := rng.randf_range(80, 220)
		c.size = Vector2(d, d)
		c.color = Pig.COLORS[i % Pig.COLORS.size()]
		c.color.a = 0.25
		c.position = Vector2(rng.randf_range(0, 1200), rng.randf_range(0, 650))
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
