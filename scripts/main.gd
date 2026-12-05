extends Node3D
## Baut die komplette Szene per Code auf: Raum, Schweinegehege, Regal, Spieler und HUD.

const MAX_PIGS := 30
const SPAWN_INTERVAL := 1.2
const ZONE_CENTER := Vector3(0, 0, 6) # Mitte des Schweinegeheges
const ACTIVE_TYPES := 6 # so viele Sorten sind gleichzeitig im Gehege
const ROTATE_INTERVAL := 45.0
const SHELF_PITCH := 5.9 # Abstand der Regaleinheiten
const ROOM_X := 18.0
const ROOM_Z_BACK := -26.0
const ROOM_Z_FRONT := 16.0
const ROOM_H := 8.0

var money := 0
var base_value := 5
var value_mult := 1.0
var cap_cost := 25
var val_cost := 40

var player: Player
var spawn_timer := 0.0
var rotate_timer := 0.0
var active_types: Array[int] = []
var slots: Array[ShelfSlot] = []
var sets_done := 0

var money_label: Label
var hand_label: Label
var hint_label: Label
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
	player.position = Vector3(0, 0.1, 12)
	add_child(player)
	player.hand_changed.connect(_update_hud)
	player.hint_changed.connect(func(t: String) -> void: hint_label.text = t)

	_build_hud()
	_build_pause_menu()
	_update_hud()

	while active_types.size() < ACTIVE_TYPES:
		_add_active_type()
	for i in 18:
		_spawn_pig(randf_range(1.0, 4.0))


func _process(delta: float) -> void:
	rotate_timer += delta
	if rotate_timer >= ROTATE_INTERVAL:
		rotate_timer = 0.0
		active_types.remove_at(randi() % active_types.size())
		_add_active_type()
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
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.92, 0.80)
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 0.22
	sun.light_color = Color(1.0, 0.93, 0.8)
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


## Erzeugt eine Dielenboden-Textur per Code.
func _plank_texture() -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for row in 8:
		var tint := rng.randf_range(0.82, 1.08)
		var seam := rng.randi_range(20, 230)
		for y in 32:
			for x in 256:
				var g := rng.randf_range(0.96, 1.04) * tint
				var c := Color(0.62 * g, 0.40 * g, 0.21 * g)
				if y == 0 or y == 31 or abs(x - seam) < 1:
					c = c.darkened(0.35)
				img.set_pixel(x, row * 32 + y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_room() -> void:
	var cz := (ROOM_Z_BACK + ROOM_Z_FRONT) / 2.0
	var depth := ROOM_Z_FRONT - ROOM_Z_BACK
	var wood := Color("a8662f")
	var floor_body := _box(Vector3(0, -0.2, cz), Vector3(ROOM_X * 2, 0.4, depth), Color.WHITE)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_texture = _plank_texture()
	floor_mat.uv1_scale = Vector3(ROOM_X * 2 / 4.0, depth / 4.0, 1.0)
	floor_mat.roughness = 0.7
	(floor_body.get_child(0) as MeshInstance3D).material_override = floor_mat

	var wall := Color("ead7aa")
	_box(Vector3(0, ROOM_H / 2.0, ROOM_Z_BACK), Vector3(ROOM_X * 2 + 0.4, ROOM_H, 0.4), wall)
	_box(Vector3(0, ROOM_H / 2.0, ROOM_Z_FRONT), Vector3(ROOM_X * 2 + 0.4, ROOM_H, 0.4), wall)
	_box(Vector3(-ROOM_X, ROOM_H / 2.0, cz), Vector3(0.4, ROOM_H, depth + 0.4), wall)
	_box(Vector3(ROOM_X, ROOM_H / 2.0, cz), Vector3(0.4, ROOM_H, depth + 0.4), wall)
	# Holzsockel (Vertäfelung) an allen Wänden
	var wh := 1.3
	_box(Vector3(0, wh / 2.0, ROOM_Z_BACK + 0.25), Vector3(ROOM_X * 2, wh, 0.12), wood, false)
	_box(Vector3(0, wh / 2.0, ROOM_Z_FRONT - 0.25), Vector3(ROOM_X * 2, wh, 0.12), wood, false)
	_box(Vector3(-ROOM_X + 0.25, wh / 2.0, cz), Vector3(0.12, wh, depth), wood, false)
	_box(Vector3(ROOM_X - 0.25, wh / 2.0, cz), Vector3(0.12, wh, depth), wood, false)

	# Holzdecke mit Balken (wirft keinen Schatten, damit das Licht durchkommt)
	var ceiling := _box(Vector3(0, ROOM_H + 0.15, cz), Vector3(ROOM_X * 2, 0.3, depth), Color("c8a068"), false)
	var cmesh := ceiling.get_child(0) as MeshInstance3D
	cmesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(cmesh.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 7:
		var beam := _box(Vector3(0, ROOM_H - 0.2, ROOM_Z_BACK + 3.0 + i * 6.5), Vector3(ROOM_X * 2, 0.4, 0.4), Color("8a5428"), false)
		var bm := beam.get_child(0) as MeshInstance3D
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(bm.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Warme Hängelampen (nur leuchtende Körper)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("ffe9b0")
	lamp.emission_enabled = true
	lamp.emission = Color("ffd78a")
	lamp.emission_energy_multiplier = 1.6
	for ix in 5:
		for iz in 5:
			var l := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.5, 0.6, 0.5)
			l.mesh = lm
			l.material_override = lamp
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			l.position = Vector3((ix - 2) * 7.0, ROOM_H - 1.0, ROOM_Z_BACK + 6.0 + iz * 7.5)
			add_child(l)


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


## 10 Regaleinheiten (je eine Farbe) mit je 12 Fächern (4 x 3 = die 12 Zubehör-Varianten).
## Reihe 1 steht an der Rückwand, Reihe 2 als Insel davor und schaut zur Rückwand.
func _build_shelf() -> void:
	slots.resize(Pig.TYPE_COUNT)
	for u in Pig.COLOR_NAMES.size():
		var row := u / 5
		var col := u % 5
		var unit := Node3D.new()
		unit.position = Vector3((col - 2) * SHELF_PITCH, 0, ROOM_Z_BACK + 0.7 if row == 0 else ROOM_Z_BACK + 7.0)
		if row == 1:
			unit.rotation.y = PI
		add_child(unit)
		for lvl in 3:
			for c in 4:
				var acc := lvl * 4 + c
				var slot := ShelfSlot.new()
				slot.position = Vector3((c - 1.5) * ShelfSlot.SIZE.x, ShelfSlot.SIZE.y / 2.0 + lvl * ShelfSlot.SIZE.y, 0)
				unit.add_child(slot)
				var t := u * Pig.ACC_COUNT + acc
				slot.setup(t)
				slot.completed.connect(_on_slot_completed)
				slots[t] = slot
		# Holzpfosten und Querbalken
		var wood := Color("8a5428")
		for sx in [-2.75, 2.75]:
			_part_in(unit, Vector3(0.3, 3.7, 0.55), Vector3(sx, 1.85, 0.0), wood)
			_part_in(unit, Vector3(0.42, 0.18, 0.7), Vector3(sx, 3.1, 0.0), Color("6e4020"))
		_part_in(unit, Vector3(5.8, 0.16, 1.1), Vector3(0, 3.08, 0.0), wood)
		# Schild: Holzrahmen, cremefarbene Fläche, Schweine-Icon und Farbname
		_part_in(unit, Vector3(4.6, 0.95, 0.12), Vector3(0, 3.7, 0.4), wood)
		_part_in(unit, Vector3(4.4, 0.75, 0.14), Vector3(0, 3.7, 0.41), Color("f6ecd2"))
		var icon := Pig.build_visual(u * Pig.ACC_COUNT)
		icon.scale = Vector3.ONE * 0.8
		icon.rotation.y = PI
		icon.position = Vector3(-1.5, 3.7, 0.62)
		unit.add_child(icon)
		var txt := Label3D.new()
		txt.text = String(Pig.COLOR_NAMES[u])
		txt.font_size = 110
		txt.pixel_size = 0.0055
		txt.modulate = Color("3b2412")
		txt.outline_size = 0
		txt.position = Vector3(0.45, 3.7, 0.5)
		unit.add_child(txt)


func _part_in(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	m.position = pos
	parent.add_child(m)


func _add_active_type() -> void:
	var t := randi() % Pig.TYPE_COUNT
	while active_types.has(t):
		t = randi() % Pig.TYPE_COUNT
	active_types.append(t)


func _spawn_pig(height: float) -> void:
	var p := Pig.create(active_types[randi() % active_types.size()])
	p.position = ZONE_CENTER + Vector3(randf_range(-1.5, 1.5), height, randf_range(-1.5, 1.5))
	p.rotation.y = randf() * TAU
	add_child(p)


# ---------------------------------------------------------------- Spiellogik

func deposit(slot: ShelfSlot) -> void:
	var placed := 0
	var remaining: Array = []
	for idx in player.carried:
		if idx == slot.type_id and slot.add_pig():
			placed += 1
		else:
			remaining.append(idx)
	if placed == 0:
		player.play(Sfx.buzz())
		if slot.is_full():
			toast("Fach voll!")
		else:
			toast("Kein passendes Schwein in der Hand")
		return
	player.carried = remaining
	var gain := _pig_value() * placed
	money += gain
	player.play(Sfx.squeak(Pig.color_of(slot.type_id)))
	player.play(Sfx.cash())
	toast("+$%d" % gain)
	_update_hud()


## Satz komplett: Bonus, dann wird das Fach nach kurzer Zeit wieder geleert.
func _on_slot_completed(slot: ShelfSlot) -> void:
	var bonus := _pig_value() * slot.capacity * 2
	money += bonus
	sets_done += 1
	player.play(Sfx.cash())
	toast("Fach komplett! Bonus +$%d" % bonus)
	_update_hud()
	await get_tree().create_timer(2.0).timeout
	slot.clear()


func _pig_value() -> int:
	return int(round(base_value * value_mult))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_set_paused(not get_tree().paused)
		elif event.keycode == KEY_1:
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

const HUD_BG := Color(0.10, 0.09, 0.14, 0.78)
const HUD_GREEN := Color("7dff7d")
const HUD_GOLD := Color("ffc933")

var value_label: Label
var level_label: Label
var level_bar: ProgressBar
var hand_bar: ProgressBar
var hand_counts: HBoxContainer
var slot_panels: Array[PanelContainer] = []
var slot_costs: Array[Label] = []


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _style(bg: Color, radius: int, border := Color(0, 0, 0, 0), border_w := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border_w)
	s.border_color = border
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _panel(radius := 18, bg := HUD_BG, border := Color(1, 1, 1, 0.12), border_w := 2) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(bg, radius, border, border_w))
	return p


func _bar(fill: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.55), 6))
	b.add_theme_stylebox_override("fill", _style(fill, 6))
	return b


## Runder Icon-Kreis mit Buchstaben/Symbol.
func _icon(text: String, color: Color, d := 40) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(d, d)
	var s := _style(color, d / 2, color.darkened(0.4), 3)
	s.content_margin_left = 0
	s.content_margin_right = 0
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", s)
	var l := _label(int(d * 0.6))
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 4)
	p.add_child(l)
	return p


## Setzt ein Control an einen Bildschirmrand/-ecke (ax, ay in 0..1) mit Abstand in Pixeln.
func _place(c: Control, ax: float, ay: float, ox := 0.0, oy := 0.0) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if ax >= 1.0 else (Control.GROW_DIRECTION_BOTH if ax > 0.0 else Control.GROW_DIRECTION_END)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay >= 1.0 else (Control.GROW_DIRECTION_BOTH if ay > 0.0 else Control.GROW_DIRECTION_END)
	c.offset_left = ox
	c.offset_right = ox
	c.offset_top = oy
	c.offset_bottom = oy


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	# Oben Mitte: Gesamtes Geld
	var top := _panel(26)
	layer.add_child(top)
	_place(top, 0.5, 0.0, 0, 14)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top.add_child(top_row)
	top_row.add_child(_icon("$", Color("3fcf4f")))
	money_label = _label(40)
	money_label.add_theme_color_override("font_color", HUD_GREEN)
	top_row.add_child(money_label)

	# Oben rechts: Wert pro Schwein + Level
	var tr := _panel(18)
	layer.add_child(tr)
	_place(tr, 1.0, 0.0, -20, 14)
	var tr_col := VBoxContainer.new()
	tr_col.add_theme_constant_override("separation", 2)
	tr.add_child(tr_col)
	value_label = _label(40)
	value_label.add_theme_color_override("font_color", HUD_GOLD)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr_col.add_child(value_label)
	var lvl_row := HBoxContainer.new()
	lvl_row.add_theme_constant_override("separation", 12)
	tr_col.add_child(lvl_row)
	level_label = _label(20)
	lvl_row.add_child(level_label)
	level_bar = _bar(HUD_GOLD, Vector2(110, 10))
	level_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lvl_row.add_child(level_bar)

	# Fadenkreuz: kleiner Punkt
	var cross := ColorRect.new()
	cross.color = Color(1, 1, 1, 0.9)
	cross.custom_minimum_size = Vector2(6, 6)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cross)
	_place(cross, 0.5, 0.5)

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

	# Unten Mitte: Handkapazität
	var hand := _panel(20)
	layer.add_child(hand)
	_place(hand, 0.5, 1.0, 0, -20)
	var hand_col := VBoxContainer.new()
	hand_col.add_theme_constant_override("separation", 4)
	hand.add_child(hand_col)
	var hand_row := HBoxContainer.new()
	hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_row.add_theme_constant_override("separation", 10)
	hand_col.add_child(hand_row)
	hand_row.add_child(_icon("S", Pig.COLORS[0], 30))
	hand_label = _label(28)
	hand_row.add_child(hand_label)
	hand_bar = _bar(Color("ffa84d"), Vector2(220, 10))
	hand_col.add_child(hand_bar)
	hand_counts = HBoxContainer.new()
	hand_counts.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_counts.add_theme_constant_override("separation", 10)
	hand_col.add_child(hand_counts)

	# Unten links: Hotbar mit Upgrade-Slots (Taste 1 / 2)
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 10)
	layer.add_child(bar_row)
	_place(bar_row, 0.0, 1.0, 20, -20)
	var slot_defs := [["1", "HÄNDE", "+2"], ["2", "WERT", "+50%"]]
	for d in slot_defs:
		var sp := _panel(14, HUD_BG, HUD_GOLD, 3)
		sp.custom_minimum_size = Vector2(92, 86)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		sp.add_child(col)
		var key := _label(16)
		key.text = d[0]
		col.add_child(key)
		var name_l := _label(18)
		name_l.text = "%s %s" % [d[1], d[2]]
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name_l)
		var cost := _label(20)
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(cost)
		bar_row.add_child(sp)
		slot_panels.append(sp)
		slot_costs.append(cost)


func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += "."
		out += s[i]
	return out


func _update_hud() -> void:
	money_label.text = _fmt(money)
	value_label.text = "$%d" % _pig_value()
	var upgrades := int(round((value_mult - 1.0) / 0.5)) + (player.capacity - Player.START_CAPACITY) / 2
	level_label.text = "LVL %d" % (1 + upgrades)
	var cheapest := mini(cap_cost, val_cost)
	level_bar.value = clampf(float(money) / cheapest, 0.0, 1.0) * 100.0

	hand_label.text = "%d / %d" % [player.carried.size(), player.capacity]
	hand_bar.value = float(player.carried.size()) / player.capacity * 100.0
	for c in hand_counts.get_children():
		c.queue_free()
	var seen: Array[int] = []
	for t in player.carried:
		if not seen.has(t):
			seen.append(t)
	seen.sort()
	for t in seen.slice(0, 8):
		var a := Pig.acc_of(t)
		var letter := "·" if a == 0 else String(Pig.ACC_NAMES[a]).left(1)
		hand_counts.add_child(_icon(letter, Pig.COLORS[Pig.color_of(t)], 26))
		var n := _label(18)
		n.text = "×%d" % player.carried.count(t)
		hand_counts.add_child(n)

	var costs := [cap_cost, val_cost]
	for i in 2:
		var ok: bool = money >= costs[i]
		slot_costs[i].text = "$%d" % costs[i]
		slot_costs[i].add_theme_color_override("font_color", HUD_GREEN if ok else Color("ff7070"))
		slot_panels[i].modulate = Color.WHITE if ok else Color(1, 1, 1, 0.6)


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	if toast_tween:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(1.0)
	toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.5)


# ---------------------------------------------------------------- Pause

var pause_layer: CanvasLayer
var pause_box: VBoxContainer
var pause_options: OptionsPanel


func _build_pause_menu() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Esc muss auch in der Pause ankommen
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 10
	pause_layer.visible = false
	add_child(pause_layer)

	var root := Control.new()
	root.theme = Ui.make_theme()
	pause_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.08, 0.75)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	pause_box = VBoxContainer.new()
	pause_box.add_theme_constant_override("separation", 16)
	center.add_child(pause_box)
	var title := Label.new()
	title.text = "PAUSE"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color.WHITE)
	pause_box.add_child(title)
	var resume := Ui.menu_item("Weiter")
	resume.pressed.connect(_set_paused.bind(false))
	var opt := Ui.menu_item("Optionen")
	opt.pressed.connect(_pause_options.bind(true))
	var menu := Ui.menu_item("Hauptmenü")
	menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu.tscn"))
	for b in [resume, opt, menu]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pause_box.add_child(b)

	pause_options = OptionsPanel.new()
	pause_options.visible = false
	pause_options.closed.connect(_pause_options.bind(false))
	center.add_child(pause_options)


func _pause_options(on: bool) -> void:
	pause_options.visible = on
	pause_box.visible = not on


func _set_paused(on: bool) -> void:
	get_tree().paused = on
	pause_layer.visible = on
	_pause_options(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	player.camera.fov = Settings.fov
	if on:
		pause_box.get_child(1).grab_focus()
