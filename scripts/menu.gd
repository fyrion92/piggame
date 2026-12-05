extends Control
## Hauptmenü im modernen Stil: dunkler Verlauf, links ausgerichtete Einträge, schwebende Farbflächen.

const VERSION_TEXT := "v0.1  ·  Godot 4.7"

var main_box: Control
var options: OptionsPanel
var credits: CreditsPanel
var saves: SavePanel
var content: Control


func _ready() -> void:
	theme = Ui.make_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_background()

	content = MarginContainer.new()
	content.add_theme_constant_override("margin_left", 120)
	content.add_theme_constant_override("margin_right", 120)
	content.add_theme_constant_override("margin_top", 60)
	content.add_theme_constant_override("margin_bottom", 40)
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	main_box = _build_main()
	content.add_child(main_box)

	options = OptionsPanel.new()
	options.visible = false
	options.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	options.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	options.closed.connect(_show_options.bind(false))
	content.add_child(options)

	saves = SavePanel.new()
	saves.visible = false
	saves.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	saves.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	saves.closed.connect(_show_saves.bind(false))
	saves.chosen.connect(func(n: int, load_game: bool) -> void:
		Settings.slot = n
		Settings.load_game = load_game
		get_tree().change_scene_to_file("res://main.tscn"))
	content.add_child(saves)

	credits = CreditsPanel.new()
	credits.visible = false
	credits.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	credits.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	credits.closed.connect(_show_credits.bind(false))
	content.add_child(credits)

	var ver := Label.new()
	ver.text = VERSION_TEXT
	ver.add_theme_font_size_override("font_size", 16)
	ver.add_theme_color_override("font_color", Ui.TEXT_DIM)
	add_child(ver)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ver.offset_left = 120
	ver.offset_top = -40
	ver.offset_bottom = -12


func _build_main() -> Control:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)

	var tag := Label.new()
	tag.text = "SORTIER-IDLE-SPIEL"
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_color", Ui.ACCENT)
	v.add_child(tag)

	var title := Label.new()
	title.text = "Quietsche-\nSchweine"
	title.add_theme_font_size_override("font_size", 92)
	title.add_theme_constant_override("line_spacing", -14)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "Aufheben. Sortieren. Upgraden."
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", Ui.TEXT_DIM)
	v.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size.y = 40
	v.add_child(gap)

	var play := Ui.menu_item("Spielen")
	play.pressed.connect(_show_saves.bind(true))
	var opt := Ui.menu_item("Optionen")
	opt.pressed.connect(_show_options.bind(true))
	var cred := Ui.menu_item("Credits")
	cred.pressed.connect(_show_credits.bind(true))
	var quit := Ui.menu_item("Beenden")
	quit.pressed.connect(func() -> void: get_tree().quit())
	for b in [play, opt, cred, quit]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(b)
	play.grab_focus.call_deferred()
	return v


func _show_saves(on: bool) -> void:
	if on:
		saves.refresh()
	saves.visible = on
	main_box.visible = not on
	if not on:
		main_box.get_child(main_box.get_child_count() - 4).grab_focus()


func _show_credits(on: bool) -> void:
	credits.visible = on
	main_box.visible = not on
	if not on:
		main_box.get_child(main_box.get_child_count() - 2).grab_focus()


func _show_options(on: bool) -> void:
	options.visible = on
	main_box.visible = not on
	if not on:
		main_box.get_child(main_box.get_child_count() - 2).grab_focus()


func _background() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color("0b0d18"))
	grad.set_color(1, Color("2a1740"))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.1, 0.0)
	gt.fill_to = Vector2(0.9, 1.0)
	var bg := TextureRect.new()
	bg.texture = gt
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Weiche, langsam schwebende Farbflächen in den Schweine-Farben (rechte Bildhälfte)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 6:
		var d := rng.randf_range(260, 480)
		var c := Panel.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size = Vector2(d, d)
		var col: Color = Pig.COLORS[i % Pig.COLORS.size()]
		col.a = 0.16
		c.add_theme_stylebox_override("panel", Ui.box(col, int(d / 2)))
		var start := Vector2(rng.randf_range(560, 1100), rng.randf_range(-40, 480))
		c.position = start
		add_child(c)
		var tw := create_tween().set_loops()
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var off := Vector2(rng.randf_range(-70, 70), rng.randf_range(-60, 60))
		var dur := rng.randf_range(4.0, 7.0)
		tw.tween_property(c, "position", start + off, dur)
		tw.tween_property(c, "position", start, dur)
