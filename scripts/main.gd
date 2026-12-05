extends Node3D
## Baut die komplette Szene per Code auf: Raum, Schweinegehege, Regal, Spieler und HUD.

const ZONE_CENTER := Vector3(0, 0, 6) # Mitte des Schweinegeheges
const SHELF_PITCH := 7.2 # Abstand der Regaleinheiten
const ROOM_X := 30.0
const ROOM_Z_BACK := -26.0
const ROOM_Z_FRONT := 16.0
const ROOM_H := 8.0

var money := 0
var base_value := 5
var value_mult := 1.0
var cap_cost := 25
var val_cost := 40

var player: Player
var loose: Array = [] # alle noch nicht aufgehobenen Schweine: {t, pos, rot, node}
var stream_timer := 0.0
var play_time := 0.0
var talents: Dictionary = {} # id -> Rang
var talent_layer: CanvasLayer
var talent_panel: TalentPanel
var talent_hint: Label
var autosave_timer := 0.0
var fps_timer := 0.0
var env: Environment
var sun: DirectionalLight3D
var lamp_lights: Array[OmniLight3D] = []
var fps_label: Label
var vig: ColorRect
var dof_quad: MeshInstance3D
var stream_in := 11.0
var shelf_rects: Array[Rect2] = []
var slots: Array[ShelfSlot] = []
var sets_done := 0
var placed := 0 # so viele Schweine stehen schon im Regal
var total_cap := 0 # Ziel: alle Fächer voll
var finished := false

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

	_build_dof()
	_build_hud()
	_build_talents()
	_build_pause_menu()
	_update_hud()

	if Settings.load_game and SaveGame.exists(Settings.slot):
		_load_game(SaveGame.read(Settings.slot))
	else:
		_scatter_pigs()
	_update_hud()
	Settings.changed.connect(_apply_graphics)
	_apply_graphics()


func _process(delta: float) -> void:
	if not finished:
		play_time += delta
	autosave_timer += delta
	if autosave_timer >= 90.0:
		autosave_timer = 0.0
		save_game()
	fps_timer += delta
	if fps_timer >= 0.5:
		fps_timer = 0.0
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	stream_timer += delta
	if stream_timer >= 0.3:
		stream_timer = 0.0
		_stream_pigs()


# ---------------------------------------------------------------- Welt

func _build_environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.96, 0.93, 0.9)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.95
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.88, 0.78)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 1.25
	sun.directional_shadow_max_distance = 90.0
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


const WALL_T := 0.4
const WALL_COLOR := Color("9bba74")
const WOOD := Color("8a5428")
const WOOD_DARK := Color("5e3819")
const SHELF_WOOD := Color("7a2d25")

var _flat_mats: Dictionary = {}


func _flat_mat(c: Color) -> Material:
	var key := c.to_html()
	if c == WOOD or c == WOOD_DARK or c == SHELF_WOOD or c == Color("a8662f"):
		return Style.wood(c)
	if c == WALL_COLOR:
		return Style.plaster(c)
	if not _flat_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.8
		_flat_mats[key] = m
	return _flat_mats[key]


## Holzdielenboden (256x256 px = 2 m x 2 m, Dielen 25 cm breit).
func _tile_texture() -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	# Holzdielen: 8 Bretter quer, je mit eigenem Farbton, Maserung und dunkler Fuge
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	var seam := Color("3a2210")
	for i in 8:
		var tone := rng.randf_range(0.82, 1.08)
		var base := Color("a9743f") * tone
		var off := rng.randi_range(0, 255)
		for y in 32:
			for x in 256:
				var g := noise.get_noise_2d((x + off) * 0.35, i * 40.0 + y * 3.0) * 0.12
				var c := Color(base.r + g, base.g + g * 0.8, base.b + g * 0.6)
				if y == 0:
					c = seam
				elif y == 1:
					c = c.darkened(0.25)
				# Stoßfuge
				if x == (off % 200) + 20 and y > 0:
					c = seam
				img.set_pixel(x, i * 32 + y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Ein Wandstück (mit Öffnungen) als Schicht aus Boxen. Lokal: x entlang der Wand, +z = Innenseite.
func _wbox(parent: Node3D, x0: float, x1: float, y0: float, y1: float, color: Color, z := 0.0,
		t := WALL_T, collide := true) -> Node3D:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return null
	var size := Vector3(x1 - x0, y1 - y0, t)
	var node: Node3D = StaticBody3D.new() if collide else Node3D.new()
	node.position = Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, z)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = _flat_mat(color)
	node.add_child(m)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		node.add_child(cs)
	parent.add_child(node)
	return node


func _wall_layer(root: Node3D, length: float, openings: Array, color: Color, z: float, t: float,
		collide: bool, h := ROOM_H) -> void:
	var x := -length / 2.0
	for o in openings:
		var l: float = o.x - o.w / 2.0
		var r: float = o.x + o.w / 2.0
		_wbox(root, x, l, 0.0, h, color, z, t, collide)
		_wbox(root, l, r, 0.0, minf(o.y0, h), color, z, t, collide)
		_wbox(root, l, r, o.y1, h, color, z, t, collide)
		x = r
	_wbox(root, x, length / 2.0, 0.0, h, color, z, t, collide)


func _build_wall(pos: Vector3, rot_y: float, length: float, windows: Array, door_x := INF, facade := false) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)

	var openings: Array = []
	for wx in windows:
		openings.append({"x": wx, "w": 2.6, "y0": 1.5, "y1": 3.9})
	var doors: Array = []
	if door_x != INF:
		var d := {"x": door_x, "w": 2.4, "y0": 0.0, "y1": 3.6}
		openings.append(d)
		doors.append(d)
	openings.sort_custom(func(a, b) -> bool: return a.x < b.x)

	_wall_layer(root, length, openings, WALL_COLOR, 0.0, WALL_T, true)
	if facade: # Holzverkleidung außen
		_wall_layer(root, length, openings, WOOD, -0.26, 0.12, false)
	# Innen: Holzsockel und Balken oben
	_wall_layer(root, length, doors, WOOD, 0.26, 0.12, false, 1.3)
	if doors.is_empty():
		_wbox(root, -length / 2.0, length / 2.0, 1.3, 1.45, WOOD_DARK, 0.28, 0.16, false)
	_wbox(root, -length / 2.0, length / 2.0, 7.3, 7.8, WOOD, 0.28, 0.3, false)

	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.9, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	for w in windows:
		var x0: float = w - 1.3
		var x1: float = w + 1.3
		# Glasscheibe (blockiert den Spieler, wirft keinen Schatten)
		var pane := _wbox(root, x0 - 0.03, x1 + 0.03, 1.47, 3.93, Color.WHITE, 0.0, 0.04, true)
		var pm := pane.get_child(0) as MeshInstance3D
		pm.material_override = glass
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Rahmen, Sprossenkreuz (4 eckige Scheiben), Fensterbank
		_wbox(root, x0 - 0.1, x1 + 0.1, 3.88, 4.1, WOOD, 0.22, 0.2, false)
		_wbox(root, x0 - 0.1, x1 + 0.1, 1.4, 1.52, WOOD, 0.22, 0.2, false)
		_wbox(root, x0 - 0.095, x0 + 0.05, 1.5, 3.9, WOOD, 0.221, 0.2, false)
		_wbox(root, x1 - 0.05, x1 + 0.095, 1.5, 3.9, WOOD, 0.221, 0.2, false)
		_wbox(root, w - 0.05, w + 0.05, 1.48, 3.92, WOOD, 0.1, 0.1, false)
		_wbox(root, x0 - 0.02, x1 + 0.02, 2.65, 2.75, WOOD, 0.1, 0.1, false)
		_wbox(root, x0 - 0.3, x1 + 0.3, 1.38, 1.46, WOOD_DARK, 0.42, 0.5, true)

	for d in doors:
		var dx: float = d.x
		# Rahmen
		_wbox(root, dx - 1.35, dx - 1.2, 0.0, 3.85, WOOD_DARK, 0.22, 0.24, false)
		_wbox(root, dx + 1.2, dx + 1.35, 0.0, 3.85, WOOD_DARK, 0.22, 0.24, false)
		_wbox(root, dx - 1.35, dx + 1.35, 3.6, 3.85, WOOD_DARK, 0.22, 0.24, false)
		# Türblatt: verschlossen
		var slab := _wbox(root, dx - 1.2, dx + 1.2, 0.0, 3.6, Color("7a4720"), 0.04, 0.16, true) as StaticBody3D
		slab.set_meta("hint", "Verschlossen")
		slab.set_meta("use_msg", "Die Tür ist verschlossen.")
		for i in 4:
			_wbox(root, dx - 1.0 + i * 0.66, dx - 0.96 + i * 0.66, 0.1, 3.5, WOOD_DARK, 0.14, 0.03, false)
		_wbox(root, dx - 1.2, dx + 1.2, 1.7, 1.78, WOOD_DARK, 0.14, 0.03, false)
		var knob := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.18
		knob.mesh = sm
		knob.material_override = _flat_mat(Color("f2c200"))
		knob.position = Vector3(dx + 0.85, 1.6, 0.2)
		root.add_child(knob)


func _build_room() -> void:
	var cz := (ROOM_Z_BACK + ROOM_Z_FRONT) / 2.0
	var depth := ROOM_Z_FRONT - ROOM_Z_BACK
	var floor_body := _box(Vector3(0, -0.2, cz), Vector3(ROOM_X * 2, 0.4, depth), Color.WHITE)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_texture = _tile_texture()
	floor_mat.uv1_scale = Vector3(ROOM_X * 2 / 2.0, depth / 2.0, 1.0)
	floor_mat.roughness = 0.6
	(floor_body.get_child(0) as MeshInstance3D).material_override = floor_mat

	var wl := ROOM_X * 2 + WALL_T
	_build_wall(Vector3(0, 0, ROOM_Z_BACK), 0.0, wl, [])
	_build_wall(Vector3(0, 0, ROOM_Z_FRONT), PI, wl, [-25.0, -19.0, -13.0, -8.0, 8.0, 13.0, 19.0, 25.0], 0.0, true)
	_build_wall(Vector3(-ROOM_X, 0, cz), PI / 2.0, depth + WALL_T, [-14.0, -7.0, 0.0, 7.0, 14.0])
	_build_wall(Vector3(ROOM_X, 0, cz), -PI / 2.0, depth + WALL_T, [-14.0, -7.0, 0.0, 7.0, 14.0])

	_build_ceiling()
	_build_lamps()
	_build_props()

	_build_quotes()
	_build_outside()
	_build_fireflies()


## Holzdecke mit Oberlichtern (Glas + Sprossen): die Sonne fällt in Strahlen mit Schattenmuster herein.
func _build_ceiling() -> void:
	var cz := (ROOM_Z_BACK + ROOM_Z_FRONT) / 2.0
	var y := ROOM_H + 0.15
	var ceil_col := Color("b88a50")
	var cols := [[-22.5, -19.5], [-10.5, -7.5], [7.5, 10.5], [19.5, 22.5]] # x-Bereiche der Oberlichter
	var sky_z := [[-23.0, -17.0], [-13.0, -7.0], [-3.0, 3.0], [8.0, 14.0]]
	var x_prev := -ROOM_X - 0.2
	for c in cols:
		_ceiling_slab(x_prev, c[0], ROOM_Z_BACK - 0.2, ROOM_Z_FRONT + 0.2, y, ceil_col)
		x_prev = c[1]
	_ceiling_slab(x_prev, ROOM_X + 0.2, ROOM_Z_BACK - 0.2, ROOM_Z_FRONT + 0.2, y, ceil_col)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.92, 1.0, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	for c in cols:
		var z := ROOM_Z_BACK - 0.2
		for sz in sky_z:
			_ceiling_slab(c[0], c[1], z, sz[0], y, ceil_col)
			z = sz[1]
			# Glas
			var g := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(c[1] - c[0], 0.04, sz[1] - sz[0])
			g.mesh = gm
			g.material_override = glass
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.position = Vector3((c[0] + c[1]) / 2.0, y, (sz[0] + sz[1]) / 2.0)
			add_child(g)
			# Sprossenkreuz (wirft das Schattenmuster)
			_box(Vector3((c[0] + c[1]) / 2.0, y - 0.05, (sz[0] + sz[1]) / 2.0), Vector3(0.14, 0.14, sz[1] - sz[0]), WOOD, false)
			_box(Vector3((c[0] + c[1]) / 2.0, y - 0.05, (sz[0] + sz[1]) / 2.0), Vector3(c[1] - c[0], 0.14, 0.14), WOOD, false)
		_ceiling_slab(c[0], c[1], z, ROOM_Z_FRONT + 0.2, y, ceil_col)
	# Deckenbalken
	for i in 7:
		_box(Vector3(0, ROOM_H - 0.2, ROOM_Z_BACK + 3.0 + i * 6.5), Vector3(ROOM_X * 2, 0.4, 0.4), WOOD, false)


func _ceiling_slab(x0: float, x1: float, z0: float, z1: float, y: float, color: Color) -> void:
	if x1 - x0 < 0.01 or z1 - z0 < 0.01:
		return
	_box(Vector3((x0 + x1) / 2.0, y, (z0 + z1) / 2.0), Vector3(x1 - x0, 0.3, z1 - z0), color, false)


## Eastereggs: Holzschilder mit Anspielungen (ohne Namen zu nennen) an den Seitenwänden.
func _build_quotes() -> void:
	var quotes := [
		["Bleib ein Weilchen und hör zu.", "— ein weiser Mann"],
		["Der Kuchen ist eine Lüge.", "— irgendein Testlabor"],
		["Wach auf, Samurai!", "— eine Stadt aus Neon"],
		["Zug-Zug!", "— ein Grünhäutiger"],
		["Es ist gefährlich, allein zu gehen!", "— ein alter Mann in der Höhle"],
		["Mrglrglrgl!", "— ein Fischling"],
		["Münze für den Hexer!", "— jedes Dorf"],
		["Mission abgeschlossen. Respekt!", "— irgendwo am Strand"],
	]
	for i in quotes.size():
		var left: bool = i < 4
		var z := ROOM_Z_BACK + 9.0 + (i % 4) * 7.0
		var root := Node3D.new()
		root.position = Vector3(-ROOM_X + 0.4 if left else ROOM_X - 0.4, 5.6, z)
		root.rotation.y = PI / 2.0 if left else -PI / 2.0
		add_child(root)
		_part_in(root, Vector3(3.6, 1.0, 0.08), Vector3.ZERO, WOOD_DARK)
		_part_in(root, Vector3(3.4, 0.82, 0.1), Vector3(0, 0, 0.01), Color("f1e2b8"))
		var t := Label3D.new()
		t.text = quotes[i][0]
		t.font_size = 40
		t.pixel_size = 0.0052
		t.modulate = Color("3b2412")
		t.outline_size = 0
		t.double_sided = false
		t.position = Vector3(0, 0.1, 0.07)
		root.add_child(t)
		var u := Label3D.new()
		u.text = quotes[i][1]
		u.font_size = 28
		u.pixel_size = 0.0048
		u.modulate = Color("7a4a2a")
		u.outline_size = 0
		u.double_sided = false
		u.position = Vector3(0, -0.22, 0.07)
		root.add_child(u)


## Hängelampen mit Kabel und Schirm; einige davon strahlen wirklich (warmes Punktlicht).
func _build_lamps() -> void:
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("ffe9b0")
	lamp.emission_enabled = true
	lamp.emission = Color("ffd78a")
	lamp.emission_energy_multiplier = 1.8
	var shade := Style.wood(Color("5e3819"))
	for ix in 9:
		for iz in 5:
			var pos := Vector3((ix - 4) * 7.0, ROOM_H - 1.6, ROOM_Z_BACK + 6.0 + iz * 7.5)
			var cord := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.02
			cm.height = 1.6
			cord.mesh = cm
			cord.material_override = shade
			cord.position = pos + Vector3(0, 0.9, 0)
			cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(cord)
			var sh := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.12
			sm.bottom_radius = 0.45
			sm.height = 0.35
			sh.mesh = sm
			sh.material_override = shade
			sh.position = pos + Vector3(0, 0.12, 0)
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(sh)
			var bulb := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 0.2
			bm.height = 0.4
			bulb.mesh = bm
			bulb.material_override = lamp
			bulb.position = pos + Vector3(0, -0.08, 0)
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bulb)
			if ix % 2 == 0 and iz % 2 == 0:
				var o := OmniLight3D.new()
				o.light_color = Color(1.0, 0.82, 0.55)
				o.light_energy = 1.2
				o.omni_range = 13.0
				o.position = pos + Vector3(0, -0.4, 0)
				add_child(o)
				lamp_lights.append(o)


## Einrichtung: Läufer im Gang, Bäume in Pflanzkübeln, Kisten und Fässer.
func _build_props() -> void:
	# Läufer im Gang zwischen den Regalreihen
	var aisle_z := ROOM_Z_BACK + 3.9
	_box(Vector3(0, 0.015, aisle_z), Vector3(56.0, 0.03, 3.0), Color("8c2f39"), false)
	_box(Vector3(0, 0.02, aisle_z), Vector3(55.0, 0.03, 2.4), Color("a9414b"), false)
	_box(Vector3(0, 0.025, aisle_z), Vector3(55.0, 0.03, 0.12), Color("e2b54a"), false)
	_box(Vector3(0, 0.015, ROOM_Z_BACK + 17.1), Vector3(56.0, 0.03, 3.0), Color("8c2f39"), false)
	_box(Vector3(0, 0.02, ROOM_Z_BACK + 17.1), Vector3(55.0, 0.03, 2.4), Color("a9414b"), false)
	_box(Vector3(0, 0.025, ROOM_Z_BACK + 17.1), Vector3(55.0, 0.03, 0.12), Color("e2b54a"), false)
	# Rundläufer vor dem Gehege
	var rug := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 4.2
	rm.bottom_radius = 4.2
	rm.height = 0.03
	rug.mesh = rm
	rug.material_override = _flat_mat(Color("8c2f39"))
	rug.position = ZONE_CENTER + Vector3(0, 0.015, 0)
	add_child(rug)


	# Kisten und Fässer in den vorderen Ecken
	for sx in [-1.0, 1.0]:
		var base := Vector3(sx * 26.0, 0.0, 13.0)
		_box(base + Vector3(0, 0.5, 0), Vector3(1.1, 1.0, 1.1), WOOD)
		_box(base + Vector3(sx * -1.2, 0.5, 0.2), Vector3(1.0, 1.0, 1.0), WOOD_DARK)
		_box(base + Vector3(sx * -0.3, 1.5, 0.0), Vector3(0.9, 1.0, 0.9), WOOD)
		var barrel := StaticBody3D.new()
		barrel.position = base + Vector3(sx * -2.4, 0.0, -0.2)
		var bm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.45
		cm.bottom_radius = 0.45
		cm.height = 1.1
		bm.mesh = cm
		bm.material_override = _flat_mat(WOOD)
		bm.position.y = 0.55
		barrel.add_child(bm)
		for by in [0.25, 0.85]:
			var band := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.47
			bc.bottom_radius = 0.47
			bc.height = 0.06
			band.mesh = bc
			band.material_override = _flat_mat(Color("3a3a40"))
			band.position.y = by
			barrel.add_child(band)
		var bs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.45
		cyl.height = 1.1
		bs.shape = cyl
		bs.position.y = 0.55
		barrel.add_child(bs)
		add_child(barrel)


## Draußen: Wiese, Weg zur Tür und Herbstbäume (sichtbar durch die Fenster).
func _build_outside() -> void:
	_box(Vector3(0, -0.6, 0), Vector3(260, 0.4, 260), Color("7aa84e"), false)
	_box(Vector3(0, -0.38, ROOM_Z_FRONT + 8.0), Vector3(3.2, 0.04, 16.0), Color("a49a88"), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var leaf_cols := [Color("ff8a1f"), Color("ffb02e"), Color("e8561e"), Color("ffcf3a")]
	var trunk := _flat_mat(Color("6a4528"))
	var count := 0
	while count < 40:
		var pos := Vector2(rng.randf_range(-90, 90), rng.randf_range(-70, 70))
		# nicht im Laden und nicht auf dem Weg
		if absf(pos.x) < ROOM_X + 5.0 and pos.y > ROOM_Z_BACK - 5.0 and pos.y < ROOM_Z_FRONT + 4.0:
			continue
		if absf(pos.x) < 3.5 and pos.y > ROOM_Z_FRONT:
			continue
		count += 1
		var tree := Node3D.new()
		tree.position = Vector3(pos.x, -0.4, pos.y)
		add_child(tree)
		var h := rng.randf_range(3.5, 5.5)
		var tm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.38
		cm.height = h
		tm.mesh = cm
		tm.material_override = trunk
		tm.position.y = h / 2.0
		tree.add_child(tm)
		for i in 4:
			var lm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			var r := rng.randf_range(1.8, 2.8)
			sm.radius = r
			sm.height = r * 1.7
			lm.mesh = sm
			lm.material_override = _flat_mat(leaf_cols[rng.randi() % leaf_cols.size()])
			lm.position = Vector3(rng.randf_range(-1.3, 1.3), h + rng.randf_range(0.0, 1.8), rng.randf_range(-1.3, 1.3))
			tree.add_child(lm)


## Schwebende Glühwürmchen im Laden.
func _build_fireflies() -> void:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, 3.5, (ROOM_Z_BACK + ROOM_Z_FRONT) / 2.0)
	p.amount = 140
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(ROOM_X - 1.0, 3.0, (ROOM_Z_FRONT - ROOM_Z_BACK) / 2.0 - 1.0)
	p.gravity = Vector3.ZERO
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffe58a")
	sm.material = mat
	p.mesh = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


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


## 24 Regaleinheiten (je eine Farb-/Muster-Familie) mit je 12 Fächern (4 x 3 = die 12 Zubehör-Varianten).
## 4 Reihen (8, 8, 7, 7 Einheiten), paarweise einander zugewandt (Gänge), mit Querwegen dazwischen; das Gehege bleibt frei.
func _build_shelf() -> void:
	slots.resize(Pig.TYPE_COUNT)
	var row_z := [ROOM_Z_BACK + 0.85, ROOM_Z_BACK + 7.0, ROOM_Z_BACK + 14.0, ROOM_Z_BACK + 20.15]
	var row_sizes := [8, 8, 7, 7]
	var u_in_row := 0
	var row := 0
	for u in Pig.FAMILY_COUNT:
		if u_in_row >= row_sizes[row]:
			row += 1
			u_in_row = 0
		var col := u_in_row
		u_in_row += 1
		var unit := Node3D.new()
		unit.position = Vector3((col - (row_sizes[row] - 1) / 2.0) * SHELF_PITCH, 0, row_z[row])
		shelf_rects.append(Rect2(unit.position.x - 3.6, unit.position.z - 1.4, 7.2, 2.8))
		if row % 2 == 1:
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
		# Holzpfosten und Querbalken (dunkelrotes Holz wie die Fächer)
		var top := 3.0 * ShelfSlot.SIZE.y
		var pw := ShelfSlot.SIZE.x * 2.0 + 0.1
		for sx in [-pw, pw]:
			_part_in(unit, Vector3(0.3, top + 0.9, ShelfSlot.SIZE.z + 0.1), Vector3(sx, (top + 0.9) / 2.0, 0.0), SHELF_WOOD)
			_part_in(unit, Vector3(0.42, 0.18, ShelfSlot.SIZE.z + 0.25), Vector3(sx, top + 0.12, 0.0), WOOD_DARK)
		_part_in(unit, Vector3(pw * 2.0 + 0.3, 0.16, ShelfSlot.SIZE.z + 0.2), Vector3(0, top + 0.1, 0.0), SHELF_WOOD)
		# Schild: Holzrahmen, cremefarbene Fläche, Schweine-Icon und Farbname
		var sy := top + 0.75
		var sz := ShelfSlot.SIZE.z / 2.0 + 0.08
		_part_in(unit, Vector3(4.6, 0.95, 0.12), Vector3(0, sy, sz), SHELF_WOOD)
		_part_in(unit, Vector3(4.4, 0.75, 0.1), Vector3(0, sy, sz + 0.03), Color("f6ecd2"))
		var icon := Pig.build_visual(u * Pig.ACC_COUNT)
		icon.scale = Vector3.ONE * 0.9
		icon.rotation.y = PI
		icon.position = Vector3(-1.55, sy - 0.22, sz + 0.3) # ganz hinter dem Schild verborgen, wenn man von hinten schaut
		unit.add_child(icon)
		var txt := Label3D.new()
		txt.text = String(Pig.COLOR_NAMES[u])
		txt.font_size = 86
		txt.pixel_size = 0.0055
		txt.modulate = Color("3b2412")
		txt.outline_size = 0
		txt.double_sided = false
		txt.position = Vector3(0.45, sy + 0.14, sz + 0.12)
		unit.add_child(txt)
		var sub := Label3D.new()
		sub.text = Pig.family_sub(u)
		sub.font_size = 44
		sub.pixel_size = 0.0055
		sub.modulate = Color("7a4a2a")
		sub.outline_size = 0
		sub.double_sided = false
		sub.position = Vector3(0.45, sy - 0.22, sz + 0.12)
		unit.add_child(sub)


func _part_in(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = _flat_mat(color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	parent.add_child(m)


## Alle Schweine (genau so viele, wie in die Fächer passen) liegen zufällig im Laden verteilt, bei jedem Spiel anders.
## Nur die in der Nähe des Spielers werden wirklich als Objekte erzeugt.
func _scatter_pigs() -> void:
	total_cap = 0
	for t in Pig.TYPE_COUNT:
		for i in Pig.capacity_of(t):
			var pos := Vector3.ZERO
			for tries in 40:
				pos = Vector3(randf_range(-ROOM_X + 1.2, ROOM_X - 1.2), 0.3, randf_range(ROOM_Z_BACK + 1.2, ROOM_Z_FRONT - 1.2))
				var ok := true
				for r in shelf_rects:
					if r.grow(0.5).has_point(Vector2(pos.x, pos.z)):
						ok = false
						break
				if ok and Vector2(pos.x - ZONE_CENTER.x, pos.z - ZONE_CENTER.z).length() < 2.5:
					ok = false
				if ok:
					break
			loose.append({"t": t, "pos": pos, "rot": randf() * TAU, "node": null})
		total_cap += Pig.capacity_of(t)


const STREAM_OUT := 14.0
const STREAM_BATCH := 60 # höchstens so viele neue Schweine pro Durchlauf (gegen Ruckler)


func _stream_pigs() -> void:
	var pp := player.global_position
	var made := 0
	for e in loose:
		var d := Vector2(e.pos.x - pp.x, e.pos.z - pp.z).length()
		var n = e.node
		if n != null and not is_instance_valid(n):
			e.node = null
			n = null
		if n == null and d < stream_in and made < STREAM_BATCH:
			made += 1
			var p := Pig.create(e.t)
			p.freeze = true
			p.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			p.collision_mask = 0
			p.position = e.pos
			p.rotation.y = e.rot
			p.entry = e
			add_child(p)
			e.node = p
		elif n != null and d > STREAM_OUT:
			n.queue_free()
			e.node = null


## Vom Spieler aufgehoben: aus der Liste nehmen.
func pig_picked(p: Pig) -> void:
	loose.erase(p.entry)


# ---------------------------------------------------------------- Spiellogik

func deposit(slot: ShelfSlot) -> void:
	var placed_now := 0
	var remaining: Array = []
	for idx in player.carried:
		if idx == slot.type_id and slot.add_pig():
			placed_now += 1
		else:
			remaining.append(idx)
	if placed_now == 0:
		player.play(Sfx.buzz())
		if slot.is_full():
			toast("Fach voll!")
		else:
			toast("Kein passendes Schwein in der Hand")
		return
	player.carried = remaining
	placed += placed_now
	var gain := _pig_value() * placed_now
	var lucky := randf() < 0.01 * talent_total("lucky")
	if lucky:
		gain *= 5
	money += gain
	player.play(Sfx.squeak(Pig.color_of(slot.type_id)))
	player.play(Sfx.cash())
	toast(("Glückstreffer! ×5  +$%d" if lucky else "+$%d") % gain)
	_update_hud()
	if placed >= total_cap and not finished:
		_finale()


## Satz komplett: Bonus, dann wird das Fach nach kurzer Zeit wieder geleert.
func _on_slot_completed(slot: ShelfSlot) -> void:
	var bonus := int(_pig_value() * slot.capacity * 2 * (1.0 + 0.01 * talent_total("bonus")))
	money += bonus
	sets_done += 1
	player.play(Sfx.cash())
	toast("Fach komplett! Bonus +$%d" % bonus)
	_update_hud()


func _pig_value() -> int:
	return int(round(base_value * value_mult * (1.0 + 0.01 * talent_total("value"))))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if end_layer != null and is_instance_valid(end_layer):
				return
			if talent_layer != null and talent_layer.visible:
				_set_talents(false)
				return
			_set_paused(not get_tree().paused)
		elif event.keycode == KEY_T and not get_tree().paused:
			_set_talents(true)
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
var progress_label: Label
var progress_bar: ProgressBar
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

	# Zarte Vignette: dunkelt die Bildränder leicht ab und lenkt den Blick zur Mitte
	vig = ColorRect.new()
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Shader.new()
	vs.code = """
shader_type canvas_item;
void fragment() {
	vec2 d = UV - 0.5;
	float v = smoothstep(0.35, 0.85, length(d * vec2(1.0, 0.85)));
	COLOR = vec4(0.05, 0.02, 0.0, v * 0.38);
}
"""
	var vm := ShaderMaterial.new()
	vm.shader = vs
	vig.material = vm
	layer.add_child(vig)
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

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

	# Oben links: Fortschritt (einsortierte Schweine / alle Plätze)
	var tl := _panel(18)
	layer.add_child(tl)
	_place(tl, 0.0, 0.0, 20, 14)
	var tl_col := VBoxContainer.new()
	tl_col.add_theme_constant_override("separation", 4)
	tl.add_child(tl_col)
	var tl_row := HBoxContainer.new()
	tl_row.add_theme_constant_override("separation", 10)
	tl_col.add_child(tl_row)
	tl_row.add_child(_icon("S", Pig.COLORS[0], 34))
	progress_label = _label(30)
	tl_row.add_child(progress_label)
	progress_bar = _bar(Color("ff8fb3"), Vector2(220, 10))
	tl_col.add_child(progress_bar)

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

	fps_label = _label(18)
	fps_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	layer.add_child(fps_label)
	_place(fps_label, 1.0, 1.0, -16, -12)

	# Unten links über der Hotbar: Hinweis auf den Talentbaum
	talent_hint = _label(20)
	layer.add_child(talent_hint)
	_place(talent_hint, 0.0, 1.0, 24, -118)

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
	progress_label.text = "%s / %s" % [_fmt(placed), _fmt(total_cap)]
	progress_bar.value = float(placed) / maxf(total_cap, 1) * 100.0
	value_label.text = "$%d" % _pig_value()
	var upgrades := int(round((value_mult - 1.0) / 0.5)) + (player.capacity - Player.START_CAPACITY) / 2
	level_label.text = "LVL %d" % (1 + upgrades)
	var cheapest := mini(cap_cost, val_cost)
	level_bar.value = clampf(float(money) / cheapest, 0.0, 1.0) * 100.0

	hand_label.text = "%d / %d" % [player.carried.size(), player.max_carry()]
	hand_bar.value = float(player.carried.size()) / player.max_carry() * 100.0
	talent_hint.text = "TALENTE  +%d" % talent_free() if talent_free() > 0 else "TALENTE"
	talent_hint.add_theme_color_override("font_color", Ui.ACCENT if talent_free() > 0 else Color(1, 1, 1, 0.7))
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


# ---------------------------------------------------------------- Talente

func talent_has(id: String) -> bool:
	return talents.has(id)


## Summe eines Effekts über alle gelernten Talente.
func talent_total(key: String) -> int:
	var sum := 0
	for id in talents:
		var n := Talents.node(id)
		if not n.is_empty() and n.key == key:
			sum += int(n.val)
	return sum


func talent_earned() -> int:
	return Talents.START_POINTS + placed / Talents.POINTS_PER_PIGS + sets_done / Talents.POINTS_PER_SETS


func talent_spent() -> int:
	var sum := 0
	for id in talents:
		sum += int(Talents.node(id).get("cost", 0))
	return sum


func talent_free() -> int:
	return talent_earned() - talent_spent()


func talent_unlocked(id: String) -> bool:
	var n := Talents.node(id)
	return not n.is_empty() and (n.parent == "" or talents.has(n.parent))


func talent_buy(id: String) -> void:
	var n := Talents.node(id)
	if n.is_empty() or talents.has(id) or not talent_unlocked(id) or talent_free() < int(n.cost):
		return
	talents[id] = true
	player.play(Sfx.cash())
	_apply_talents()
	_update_hud()


func _apply_talents() -> void:
	player.talent_carry = talent_total("carry")
	player.reach = 4.5 + talent_total("reach")
	player.apply_reach()
	player.grab_extra = talent_total("grab")
	player.speed_mult = 1.0 + 0.01 * talent_total("speed")
	player.jump_mult = 1.0 + 0.01 * talent_total("jump")
	player.can_sprint = talent_total("sprint") > 0


func _build_talents() -> void:
	talent_layer = CanvasLayer.new()
	talent_layer.layer = 9
	talent_layer.visible = false
	add_child(talent_layer)
	talent_panel = TalentPanel.new()
	talent_panel.main = self
	talent_panel.closed.connect(_set_talents.bind(false))
	talent_layer.add_child(talent_panel)


func _set_talents(on: bool) -> void:
	if on:
		talent_panel.refresh()
	talent_layer.visible = on
	get_tree().paused = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


# ---------------------------------------------------------------- Grafik-Optionen und Speichern

## Tiefenunschärfe: ein bildfüllendes Dreieck vor der Kamera liest Bild und Tiefe und verwischt die Ferne.
## Funktioniert in beiden Renderern (Kompatibilität und Forward+).
func _build_dof() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform bool compat = true;
uniform float focus = 14.0;
uniform float range = 34.0;
uniform float strength = 3.5;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	float d = texture(depth_tex, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, compat ? d * 2.0 - 1.0 : d);
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float dist = -v.z / v.w;
	float coc = clamp((dist - focus) / range, 0.0, 1.0);
	vec2 px = vec2(1.0) / vec2(textureSize(screen_tex, 0));
	vec3 acc = texture(screen_tex, SCREEN_UV).rgb;
	float w = 1.0;
	for (int i = 1; i <= 12; i++) {
		float a = float(i) * 2.399963;
		float r = sqrt(float(i) / 12.0) * strength * coc;
		vec2 o = vec2(cos(a), sin(a)) * r * px;
		acc += texture(screen_tex, SCREEN_UV + o).rgb;
		w += 1.0;
	}
	ALBEDO = acc / w;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("compat", RenderingServer.get_current_rendering_method() != "forward_plus")
	mat.render_priority = -128 # zuerst im Transparenz-Durchgang, damit Beschriftungen und Glas darüber liegen
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	dof_quad = MeshInstance3D.new()
	dof_quad.mesh = qm
	dof_quad.material_override = mat
	dof_quad.extra_cull_margin = 16384.0
	dof_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.camera.add_child(dof_quad)


## Wendet Qualität, Schatten und Helligkeit aus den Optionen an.
func _apply_graphics() -> void:
	var q := Settings.quality
	sun.shadow_enabled = Settings.shadows
	env.glow_enabled = q >= 1
	env.adjustment_brightness = Settings.brightness
	stream_in = [8.0, 11.0, 13.0][q]
	for i in lamp_lights.size():
		lamp_lights[i].visible = q >= 2 or (q == 1 and i % 3 != 2) or (q == 0 and i % 3 == 0)
	# Nur im Forward+-Renderer vorhanden (im Kompatibilitätsmodus werden diese Felder ignoriert)
	var fancy := RenderingServer.get_current_rendering_method() == "forward_plus" and q >= 1
	env.ssao_enabled = fancy
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.0
	env.ssil_enabled = fancy and q >= 2
	env.ssr_enabled = false
	if player != null:
		player.camera.fov = Settings.fov
	Style.set_outlines(Settings.outlines)
	if dof_quad != null:
		dof_quad.visible = Settings.dof
	if vig != null:
		vig.visible = Settings.vignette
	if fps_label != null:
		fps_label.visible = Settings.show_fps


func save_game() -> bool:
	if player == null:
		return false
	var counts: Array = []
	for sl in slots:
		counts.append(sl.count)
	var flat: Array = []
	for e in loose:
		flat.append_array([e.t, snappedf(e.pos.x, 0.01), snappedf(e.pos.z, 0.01), snappedf(e.rot, 0.01)])
	var d := {
		"version": 1, "saved_at": int(Time.get_unix_time_from_system()), "play_time": play_time,
		"money": money, "value_mult": value_mult, "cap_cost": cap_cost, "val_cost": val_cost,
		"capacity": player.capacity, "carried": player.carried, "placed": placed, "total": total_cap,
		"sets_done": sets_done, "talents": talents, "finished": finished, "slot_counts": counts, "loose": flat,
		"pos": [player.position.x, player.position.y, player.position.z, player.rotation.y, player.pitch],
	}
	return SaveGame.write(Settings.slot, d)


func _load_game(d: Dictionary) -> void:
	money = int(d.get("money", 0))
	value_mult = float(d.get("value_mult", 1.0))
	cap_cost = int(d.get("cap_cost", 25))
	val_cost = int(d.get("val_cost", 40))
	player.capacity = int(d.get("capacity", Player.START_CAPACITY))
	player.carried = []
	for t in d.get("carried", []):
		player.carried.append(int(t))
	sets_done = int(d.get("sets_done", 0))
	talents = {}
	var td: Dictionary = d.get("talents", {})
	for k in td:
		if not Talents.node(k).is_empty(): # alte Talent-IDs werden verworfen (Punkte kommen zurück)
			talents[k] = true
	finished = bool(d.get("finished", false))
	play_time = float(d.get("play_time", 0.0))
	var counts: Array = d.get("slot_counts", [])
	placed = 0
	total_cap = 0
	for i in slots.size():
		if i < counts.size():
			slots[i].stock(int(counts[i]))
		placed += slots[i].count
		total_cap += slots[i].capacity
	var flat: Array = d.get("loose", [])
	for i in range(0, flat.size() - 3, 4):
		loose.append({"t": int(flat[i]), "pos": Vector3(flat[i + 1], 0.3, flat[i + 2]), "rot": float(flat[i + 3]), "node": null})
	var pp: Array = d.get("pos", [])
	if pp.size() >= 5:
		player.position = Vector3(pp[0], pp[1], pp[2])
		player.rotation.y = pp[3]
		player.pitch = pp[4]
		player.camera.rotation.x = player.pitch
	_apply_talents()
	player.hand_changed.emit()


# ---------------------------------------------------------------- Finale

var end_layer: CanvasLayer


func _finale() -> void:
	finished = true
	save_game()
	player.play(Sfx.cash())
	end_layer = CanvasLayer.new()
	end_layer.layer = 11
	add_child(end_layer)
	var root := Control.new()
	root.theme = Ui.make_theme()
	end_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.7)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var conf := CPUParticles2D.new()
	conf.position = Vector2(get_viewport().get_visible_rect().size.x / 2.0, -20)
	conf.amount = 160
	conf.lifetime = 5.0
	conf.preprocess = 4.0
	conf.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	conf.emission_rect_extents = Vector2(get_viewport().get_visible_rect().size.x / 2.0, 4)
	conf.direction = Vector2(0, 1)
	conf.spread = 20.0
	conf.gravity = Vector2(0, 120)
	conf.initial_velocity_min = 80.0
	conf.initial_velocity_max = 200.0
	conf.angular_velocity_min = -180.0
	conf.angular_velocity_max = 180.0
	conf.scale_amount_min = 5.0
	conf.scale_amount_max = 10.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	ramp.colors = PackedColorArray([Color("ff8fb3"), Color("ffd84a"), Color("62d26f"), Color("5fa8ff"), Color("b07cff")])
	conf.color_initial_ramp = ramp
	root.add_child(conf)
	var center := CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var title := Label.new()
	title.text = "GESCHAFFT!"
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", HUD_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Alle %s Schweine sind einsortiert.\nDer Laden ist perfekt aufgeräumt!\nGeld: $%s" % [_fmt(total_cap), _fmt(money)]
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_color", Color.WHITE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var keep := Ui.menu_item("Weiter bummeln")
	keep.pressed.connect(func() -> void:
		get_tree().paused = false
		end_layer.queue_free()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	var menu := Ui.menu_item("Hauptmenü")
	menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu.tscn"))
	for b in [keep, menu]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(b)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	keep.grab_focus()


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
	var save_b := Ui.menu_item("Speichern")
	save_b.pressed.connect(func() -> void:
		save_b.text = "Gespeichert ✓" if save_game() else "Speichern fehlgeschlagen"
		await get_tree().create_timer(1.5).timeout
		save_b.text = "Speichern")
	var opt := Ui.menu_item("Optionen")
	opt.pressed.connect(_pause_options.bind(true))
	var menu := Ui.menu_item("Speichern & Hauptmenü")
	menu.pressed.connect(func() -> void:
		save_game()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu.tscn"))
	for b in [resume, save_b, opt, menu]:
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
