class_name CreditsPanel
extends PanelContainer
## Credits-Anzeige (Liste aus CreditsData).

signal closed


func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	add_child(col)

	var title := Label.new()
	title.text = "Credits"
	title.add_theme_font_size_override("font_size", 36)
	col.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 320)
	col.add_child(scroll)
	var body := Label.new()
	body.text = CreditsData.as_text()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 620
	body.add_theme_font_size_override("font_size", 20)
	scroll.add_child(body)

	var back := Ui.button("Zurück", 240)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: closed.emit())
	col.add_child(back)
