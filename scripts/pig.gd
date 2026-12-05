class_name Pig
extends RigidBody3D
## Ein Quietsche-Schwein als Physik-Objekt. Das Aussehen wird aus einfachen Formen gebaut.
## Sorte (type_id) = Farbe * ACC_COUNT + Zubehör  ->  10 Farben x 12 Zubehör = 120 Sorten.

const COLORS: Array[Color] = [
	Color("ff8fb3"), # Rosa
	Color("5fa8ff"), # Blau
	Color("ffd84a"), # Gelb
	Color("62d26f"), # Grün
	Color("ff9a45"), # Orange
	Color("b07cff"), # Lila
	Color("ff5a5a"), # Rot
	Color("45d9d0"), # Türkis
	Color("f2f2f2"), # Weiß
	Color("8d8d99"), # Grau
]
const COLOR_NAMES: Array[String] = [
	"Rosa", "Blau", "Gelb", "Grün", "Orange", "Lila", "Rot", "Türkis", "Weiß", "Grau"]
const ACC_NAMES: Array[String] = [
	"Ohne Zubehör", "Piratenhut", "Zylinder", "Krone", "Brille", "Schleife",
	"Partyhut", "Kochmütze", "Cowboyhut", "Sonnenbrille", "Zauberhut", "Fliege"]
const ACC_COUNT := 12
const TYPE_COUNT := 120

const MODEL_PATH := "res://assets/quaternius_farm_animals/Pig.obj"
const MODEL_SCALE := 0.085

static var _mats: Dictionary = {}
static var _model: Mesh
static var _model_checked := false

var type_id := 0


static func color_of(t: int) -> int:
	return t / ACC_COUNT


static func acc_of(t: int) -> int:
	return t % ACC_COUNT


## Wie viele Schweine dieser Sorte ins Fach passen (9 bis 12, pro Sorte fest).
static func capacity_of(t: int) -> int:
	return 9 + (t * 7 + 3) % 4


static func type_name(t: int) -> String:
	var c: String = COLOR_NAMES[color_of(t)]
	var a := acc_of(t)
	return "%s Schwein" % c if a == 0 else "%s Schwein · %s" % [c, ACC_NAMES[a]]


static func _mat(c: Color, rough := 0.45) -> StandardMaterial3D:
	var key := "%s_%s" % [c.to_html(), rough]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		_mats[key] = m
	return _mats[key]


static func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot
	parent.add_child(m)
	return m


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	return c


static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 16
	t.ring_segments = 8
	return t


static func _get_model() -> Mesh:
	if not _model_checked:
		_model_checked = true
		_model = Assets.mesh(MODEL_PATH)
	return _model


## Fremdmodell (Quaternius, CC0): Haut in der Sortenfarbe, dunkle Teile (Hufe) bleiben dunkel.
static func _add_model(root: Node3D, model: Mesh, col: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = model
	mi.scale = Vector3.ONE * MODEL_SCALE
	mi.rotation.y = PI # das Modell schaut nach +Z, wir wollen -Z
	mi.position = Vector3(0, -0.28, 0.029)
	for i in model.get_surface_count():
		var base := model.surface_get_material(i) as BaseMaterial3D
		var dark := base != null and base.albedo_color.get_luminance() < 0.15
		mi.set_surface_override_material(i, _mat(Color(0.14, 0.11, 0.11) if dark else col))
	root.add_child(mi)


## Nur das Aussehen (ohne Physik). Wird auch fürs Regal benutzt. Schaut Richtung -Z.
static func build_visual(t: int) -> Node3D:
	var root := Node3D.new()
	var col: Color = COLORS[color_of(t)]
	var model := _get_model()
	if model != null:
		_add_model(root, model, col)
		# Zubehör ist für den Formen-Schwein gebaut: verkleinern und an den Kopf des Modells schieben
		var acc := Node3D.new()
		acc.scale = Vector3.ONE * 0.65
		acc.position = Vector3(0, -0.09, -0.17)
		root.add_child(acc)
		_add_accessory(acc, acc_of(t))
		return root
	var skin := _mat(col)
	var snout_mat := _mat(col.lightened(0.35))
	var dark := _mat(Color(0.08, 0.08, 0.08))

	var body := _part(root, _sph(0.3), skin, Vector3.ZERO)
	body.scale = Vector3(1.0, 0.9, 1.2)
	_part(root, _cyl(0.1, 0.1, 0.12), snout_mat, Vector3(0, -0.02, -0.38), Vector3(90, 0, 0))

	for side in [-1.0, 1.0]:
		_part(root, _sph(0.04), dark, Vector3(0.11 * side, 0.1, -0.3))
		_part(root, _cyl(0.0, 0.08, 0.16), skin, Vector3(0.15 * side, 0.2, -0.2), Vector3(0, 0, -20.0 * side))

	_add_accessory(root, acc_of(t))
	return root


static func _add_accessory(root: Node3D, acc: int) -> void:
	var black := _mat(Color(0.1, 0.1, 0.12))
	var red := _mat(Color("d9363e"))
	var gold := _mat(Color("f2c200"), 0.3)
	var white := _mat(Color("f4f4f4"))
	match acc:
		1: # Piratenhut
			_part(root, _box(0.46, 0.08, 0.24), black, Vector3(0, 0.27, -0.14))
			_part(root, _box(0.3, 0.1, 0.2), black, Vector3(0, 0.34, -0.14))
			_part(root, _sph(0.035), white, Vector3(0, 0.31, -0.27))
			_part(root, _box(0.32, 0.025, 0.205), gold, Vector3(0, 0.30, -0.14))
		2: # Zylinder
			_part(root, _cyl(0.2, 0.2, 0.03), black, Vector3(0, 0.26, -0.14))
			_part(root, _cyl(0.12, 0.12, 0.22), black, Vector3(0, 0.37, -0.14))
			_part(root, _cyl(0.125, 0.125, 0.04), red, Vector3(0, 0.30, -0.14))
		3: # Krone
			_part(root, _cyl(0.13, 0.11, 0.07), gold, Vector3(0, 0.28, -0.14))
			for x in [-0.08, 0.0, 0.08]:
				_part(root, _cyl(0.0, 0.035, 0.08), gold, Vector3(x, 0.35, -0.14))
		4: # Brille
			for side in [-1.0, 1.0]:
				_part(root, _torus(0.03, 0.055), black, Vector3(0.11 * side, 0.1, -0.33), Vector3(90, 0, 0))
			_part(root, _box(0.08, 0.012, 0.012), black, Vector3(0, 0.1, -0.33))
		5: # Schleife am Ohr
			var pink := _mat(Color("ff3f8e"))
			_part(root, _sph(0.035), pink, Vector3(0.16, 0.27, -0.1))
			for side in [-1.0, 1.0]:
				_part(root, _cyl(0.0, 0.07, 0.1), pink, Vector3(0.16 + 0.06 * side, 0.27, -0.1), Vector3(0, 0, -90.0 * side))
		6: # Partyhut
			_part(root, _cyl(0.0, 0.1, 0.26), _mat(Color("9a4fe0")), Vector3(0, 0.39, -0.14))
			_part(root, _sph(0.03), _mat(Color("ffd84a")), Vector3(0, 0.53, -0.14))
		7: # Kochmütze
			_part(root, _cyl(0.1, 0.1, 0.18), white, Vector3(0, 0.34, -0.14))
			var puff := _part(root, _sph(0.13), white, Vector3(0, 0.47, -0.14))
			puff.scale = Vector3(1.0, 0.8, 1.0)
		8: # Cowboyhut
			var brown := _mat(Color("8a5a2b"))
			_part(root, _cyl(0.26, 0.26, 0.03), brown, Vector3(0, 0.26, -0.14))
			_part(root, _cyl(0.11, 0.13, 0.13), brown, Vector3(0, 0.33, -0.14))
			_part(root, _cyl(0.132, 0.132, 0.03), _mat(Color("3b2512")), Vector3(0, 0.30, -0.14))
		9: # Sonnenbrille
			for side in [-1.0, 1.0]:
				_part(root, _box(0.11, 0.07, 0.02), black, Vector3(0.1 * side, 0.1, -0.335))
			_part(root, _box(0.1, 0.015, 0.015), black, Vector3(0, 0.115, -0.335))
		10: # Zauberhut
			var blue := _mat(Color("2c2a8f"))
			_part(root, _cyl(0.24, 0.24, 0.02), blue, Vector3(0, 0.26, -0.14))
			_part(root, _cyl(0.0, 0.15, 0.36), blue, Vector3(0, 0.44, -0.14))
			_part(root, _sph(0.03), _mat(Color("ffd84a")), Vector3(0, 0.38, -0.25))
		11: # Fliege
			_part(root, _sph(0.035), red, Vector3(0, -0.17, -0.3))
			for side in [-1.0, 1.0]:
				_part(root, _cyl(0.0, 0.07, 0.1), red, Vector3(0.06 * side, -0.17, -0.3), Vector3(0, 0, -90.0 * side))


static func create(t: int) -> Pig:
	var p := Pig.new()
	p.type_id = t
	p.add_child(build_visual(t))
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.3
	cs.shape = sh
	p.add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.25
	pm.friction = 0.8
	p.physics_material_override = pm
	p.mass = 1.0
	p.collision_layer = 2
	p.collision_mask = 3
	p.add_to_group("pigs")
	return p
