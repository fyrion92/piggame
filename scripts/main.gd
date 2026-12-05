extends Node3D
## Baut die komplette Szene per Code auf: Raum, Schweinegehege, Regal, Spieler und HUD.

const MAX_PIGS := 30
const SPAWN_INTERVAL := 1.2
const ZONE_CENTER := Vector3(7, 0, 0) # Mitte des Schweinegeheges

var money := 0
var base_value := 5
var value_mult := 1.0
var cap_cost := 25
var val_cost := 40

var player: Player
var spawn_timer := 0.0

var money_label: Label
var hand_label: Label
var hint_label: Label
var upgrade_label: Label
var toast_label: Label
var toast_tween: Tween


func _ready() -> void:
	randomize()
	_build_environment()
	_build_room()
	_build_pen()
	_build_shelf()

	player = Player.new()
	player.main = self
	player.position = Vector3(0, 0.1, 8)
	add_child(player)
	player.hand_changed.connect(_update_hud)
	player.hint_changed.connect(func(t: String) -> void: hint_label.text = t)

	_build_hud()
	_update_hud()

	for i in 18:
		_spawn_pig(randf_range(1.0, 4.0))


func _process(delta: float) -> void:
	spawn_timer += delta
	if spawn_timer >= SPAWN_INTERVAL:
		spawn_timer = 0.0
		if get_tree().get_nodes_in_group("pigs").size() < MAX_PIGS:
			_spawn_pig(5.0)


# ---------------------------------------------------------------- Welt

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)


func _box(pos: Vector3, size: Vector3, color: Color, collide := true) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	b.add_child(m)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		b.add_child(cs)
	add_child(b)
	return b


func _build_room() -> void:
	_box(Vector3(0, -0.2, 0), Vector3(24, 0.4, 24), Color("a8a0b8"))
	var wall := Color("c9a0a8")
	_box(Vector3(0, 3, -12), Vector3(24.4, 6, 0.4), wall)
	_box(Vector3(0, 3, 12), Vector3(24.4, 6, 0.4), wall)
	_box(Vector3(-12, 3, 0), Vector3(0.4, 6, 24), wall)
	_box(Vector3(12, 3, 0), Vector3(0.4, 6, 24), wall)


func _build_pen() -> void:
	var fence := Color("d9a441")
	var h := 1.0
	var r := 2.0
	_box(ZONE_CENTER + Vector3(-r, h / 2.0, 0), Vector3(0.2, h, r * 2 + 0.2), fence)
	_box(ZONE_CENTER + Vector3(r, h / 2.0, 0), Vector3(0.2, h, r * 2 + 0.2), fence)
	_box(ZONE_CENTER + Vector3(0, h / 2.0, -r), Vector3(r * 2 + 0.2, h, 0.2), fence)
	_box(ZONE_CENTER + Vector3(0, h / 2.0, r), Vector3(r * 2 + 0.2, h, 0.2), fence)
	# Schweine-Rutsche (nur Deko)
	_box(ZONE_CENTER + Vector3(0, 5.6, 0), Vector3(1.4, 0.3, 1.4), Color("f2c200"), false)


func _build_shelf() -> void:
	for i in 4:
		var slot := ShelfSlot.new()
		slot.position = Vector3((i - 1.5) * 1.35, ShelfSlot.SIZE.y / 2.0, -11.3)
		add_child(slot)
		slot.setup(i)


func _spawn_pig(height: float) -> void:
	var p := Pig.create(randi() % Pig.COLORS.size())
	p.position = ZONE_CENTER + Vector3(randf_range(-1.5, 1.5), height, randf_range(-1.5, 1.5))
	p.rotation.y = randf() * TAU
	add_child(p)


# ---------------------------------------------------------------- Spiellogik

func deposit(slot: ShelfSlot) -> void:
	var placed := 0
	var remaining: Array = []
	for idx in player.carried:
		if idx == slot.color_idx and slot.add_pig():
			placed += 1
		else:
			remaining.append(idx)
	if placed == 0:
		player.play(Sfx.buzz())
		if slot.is_full():
			toast("Fach voll!")
		else:
			toast("Kein %s-Schwein in der Hand" % Pig.COLOR_NAMES[slot.color_idx])
		return
	player.carried = remaining
	var gain := _pig_value() * placed
	money += gain
	player.play(Sfx.squeak(slot.color_idx))
	player.play(Sfx.cash())
	toast("+$%d" % gain)
	_update_hud()


func _pig_value() -> int:
	return int(round(base_value * value_mult))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			_buy_capacity()
		elif event.keycode == KEY_2:
			_buy_value()


func _buy_capacity() -> void:
	if money < cap_cost:
		player.play(Sfx.buzz())
		toast("Nicht genug Geld")
		return
	money -= cap_cost
	player.capacity += 2
	cap_cost = int(cap_cost * 1.7)
	player.play(Sfx.cash())
	toast("Mehr Platz in den Händen!")
	_update_hud()


func _buy_value() -> void:
	if money < val_cost:
		player.play(Sfx.buzz())
		toast("Nicht genug Geld")
		return
	money -= val_cost
	value_mult += 0.5
	val_cost = int(val_cost * 1.8)
	player.play(Sfx.cash())
	toast("Schweine sind mehr wert!")
	_update_hud()


# ---------------------------------------------------------------- HUD

func _label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	money_label = _label(44)
	money_label.add_theme_color_override("font_color", Color("7dff7d"))
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(money_label)
	money_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	money_label.offset_top = 10

	var cross := _label(32)
	cross.text = "+"
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	hint_label = _label(24)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(hint_label)
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint_label.offset_top = 80

	toast_label = _label(36)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	layer.add_child(toast_label)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_label.offset_top = -160

	hand_label = _label(28)
	hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(hand_label)
	hand_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hand_label.offset_top = -80
	hand_label.offset_bottom = -20

	upgrade_label = _label(22)
	upgrade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(upgrade_label)
	upgrade_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	upgrade_label.offset_left = -520
	upgrade_label.offset_right = -20
	upgrade_label.offset_top = 14

	var help := _label(18)
	help.text = "WASD laufen · Maus umsehen · Klick/E aufheben & ablegen\nLeertaste springen · 1/2 Upgrades · Esc Maus freigeben"
	layer.add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	help.offset_left = 20
	help.offset_top = -80
	help.offset_bottom = -20


func _update_hud() -> void:
	money_label.text = "$%d" % money
	var counts := ""
	for i in Pig.COLORS.size():
		var n: int = player.carried.count(i)
		if n > 0:
			counts += "  %s %d" % [Pig.COLOR_NAMES[i], n]
	hand_label.text = "Hand: %d / %d%s" % [player.carried.size(), player.capacity, counts]
	upgrade_label.text = "[1] Mehr Hände (+2)  –  $%d\n[2] Schwein-Wert +50%%  –  $%d\nWert pro Schwein: $%d" % [cap_cost, val_cost, _pig_value()]


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	if toast_tween:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(1.0)
	toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.5)
