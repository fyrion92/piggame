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



## Sammelt Formen und fügt sie pro Farbe zu EINEM Mesh mit wenigen Flächen zusammen
## (viel schneller als jedes Teil einzeln zu zeichnen).
class Builder:
	var tools: Dictionary = {}
	var colors: Dictionary = {}

	func add(mesh: Mesh, pos: Vector3, color: Color, rot := Vector3.ZERO, scl := Vector3.ONE) -> void:
		var key := color.to_html()
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
			colors[key] = color
		var basis := Basis.from_euler(rot * (PI / 180.0)) * Basis.from_scale(scl)
		(tools[key] as SurfaceTool).append_from(mesh, 0, Transform3D(basis, pos))

	func build() -> ArrayMesh:
		var am := ArrayMesh.new()
		for key in tools:
			(tools[key] as SurfaceTool).commit(am)
			am.surface_set_material(am.get_surface_count() - 1, Style.toon(colors[key]))
		return am


static var _body_meshes: Dictionary = {}
static var _acc_meshes: Dictionary = {}

# Zubehör sitzt auf dem Kopf: Koordinaten sind für den Kopf bei (0, 0.2, -0.2) verschoben
const ACC_OFFSET := Vector3(0, 0.17, -0.065)


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 20
	c.rings = 1
	return c


static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 12
	return s


static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 16
	t.ring_segments = 8
	return t


## Der Körper: pummeliges Quietsche-Schwein mit großem Kopf, Augen, Schnauze, Ohren, Ringelschwanz.
static func _body_mesh(ci: int) -> ArrayMesh:
	if _body_meshes.has(ci):
		return _body_meshes[ci]
	var col: Color = COLORS[ci]
	var light := col.lightened(0.38)
	var blush := col.lerp(Color("ff4f86"), 0.55)
	var dark := Color(0.13, 0.1, 0.11)
	var hoof := Color(0.22, 0.16, 0.15)
	var b := Builder.new()
	var sph := _sph(1.0)

	# Körper, Bauchfleck, Kopf
	b.add(sph, Vector3(0, 0, 0.03), col, Vector3.ZERO, Vector3(0.30, 0.276, 0.315))
	b.add(sph, Vector3(0, -0.08, -0.2), light, Vector3.ZERO, Vector3(0.17, 0.16, 0.1))
	b.add(sph, Vector3(0, 0.2, -0.2), col, Vector3.ZERO, Vector3(0.252, 0.228, 0.24))

	# Beine mit Hufen
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.add(_cyl(0.065, 0.072, 0.12), Vector3(0.13 * sx, -0.225, 0.14 * sz + 0.03), col)
			b.add(_cyl(0.06, 0.066, 0.07), Vector3(0.13 * sx, -0.275, 0.14 * sz + 0.03), hoof)

	# Schnauze mit Nasenlöchern
	b.add(_cyl(0.1, 0.105, 0.1), Vector3(0, 0.15, -0.405), light, Vector3(90, 0, 0))
	b.add(_cyl(0.085, 0.09, 0.02), Vector3(0, 0.15, -0.458), light.lightened(0.15), Vector3(90, 0, 0))
	for sx in [-1.0, 1.0]:
		b.add(sph, Vector3(0.037 * sx, 0.152, -0.47), dark, Vector3.ZERO, Vector3(0.02, 0.028, 0.012))

	# Augen: Weiß, Pupille, Glanzpunkt; dazu Bäckchen
	for sx in [-1.0, 1.0]:
		b.add(sph, Vector3(0.1 * sx, 0.27, -0.395), Color.WHITE, Vector3.ZERO, Vector3(0.058, 0.07, 0.036))
		b.add(sph, Vector3(0.1 * sx, 0.272, -0.425), dark, Vector3.ZERO, Vector3(0.039, 0.048, 0.022))
		b.add(sph, Vector3(0.09 * sx, 0.292, -0.443), Color.WHITE, Vector3.ZERO, Vector3(0.015, 0.015, 0.008))
		b.add(sph, Vector3(0.17 * sx, 0.165, -0.372), blush, Vector3.ZERO, Vector3(0.052, 0.042, 0.022))

	# Schlappohren mit hellem Innenohr
	for sx in [-1.0, 1.0]:
		b.add(_cyl(0.0, 0.115, 0.21), Vector3(0.175 * sx, 0.385, -0.2), col, Vector3(-22, 0, -72.0 * sx))
		b.add(_cyl(0.0, 0.075, 0.15), Vector3(0.172 * sx, 0.378, -0.224), light, Vector3(-22, 0, -72.0 * sx))

	# Ringelschwanz
	b.add(_torus(0.012, 0.05), Vector3(0, 0.07, 0.365), col, Vector3(90, 0, 0))
	b.add(sph, Vector3(0, 0.02, 0.33), col, Vector3.ZERO, Vector3(0.04, 0.04, 0.04))

	var m := b.build()
	_body_meshes[ci] = m
	return m


static func _acc_mesh(acc: int) -> ArrayMesh:
	if _acc_meshes.has(acc):
		return _acc_meshes[acc]
	var b := Builder.new()
	_add_accessory(b, acc)
	var m := b.build()
	_acc_meshes[acc] = m
	return m


## Nur das Aussehen (ohne Physik). Wird auch fürs Regal benutzt. Schaut Richtung -Z.
static func build_visual(t: int) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _body_mesh(color_of(t))
	root.add_child(body)
	var a := acc_of(t)
	if a > 0:
		var am := MeshInstance3D.new()
		am.mesh = _acc_mesh(a)
		am.position = ACC_OFFSET
		root.add_child(am)
	return root


static func _add_accessory(b: Builder, acc: int) -> void:
	var black := Color(0.1, 0.1, 0.12)
	var red := Color("d9363e")
	var gold := Color("f2c200")
	var white := Color("f4f4f4")
	var sph := _sph(1.0)
	match acc:
		1: # Piratenhut mit Totenkopf
			b.add(_box(0.46, 0.08, 0.24), Vector3(0, 0.27, -0.14), black)
			b.add(_box(0.3, 0.1, 0.2), Vector3(0, 0.34, -0.14), black)
			b.add(_box(0.32, 0.025, 0.205), Vector3(0, 0.30, -0.14), gold)
			b.add(sph, Vector3(0, 0.33, -0.255), white, Vector3.ZERO, Vector3(0.04, 0.04, 0.02))
			for sx in [-1.0, 1.0]:
				b.add(sph, Vector3(0.015 * sx, 0.335, -0.266), black, Vector3.ZERO, Vector3(0.009, 0.009, 0.006))
		2: # Zylinder
			b.add(_cyl(0.2, 0.2, 0.03), Vector3(0, 0.26, -0.14), black)
			b.add(_cyl(0.12, 0.12, 0.22), Vector3(0, 0.37, -0.14), black)
			b.add(_cyl(0.125, 0.125, 0.04), Vector3(0, 0.30, -0.14), red)
		3: # Krone mit Zacken und Edelstein
			b.add(_cyl(0.13, 0.11, 0.07), Vector3(0, 0.28, -0.14), gold)
			for x in [-0.08, 0.0, 0.08]:
				b.add(_cyl(0.0, 0.035, 0.09), Vector3(x, 0.35, -0.14), gold)
			b.add(sph, Vector3(0, 0.285, -0.258), red, Vector3.ZERO, Vector3(0.022, 0.022, 0.012))
		4: # Brille
			for sx in [-1.0, 1.0]:
				b.add(_torus(0.03, 0.058), Vector3(0.1 * sx, 0.1, -0.34), black, Vector3(90, 0, 0))
			b.add(_box(0.07, 0.012, 0.012), Vector3(0, 0.105, -0.34), black)
		5: # Schleife am Ohr
			var pink := Color("ff3f8e")
			b.add(sph, Vector3(0.17, 0.27, -0.1), pink, Vector3.ZERO, Vector3(0.04, 0.04, 0.04))
			for sx in [-1.0, 1.0]:
				b.add(_cyl(0.0, 0.075, 0.11), Vector3(0.17 + 0.06 * sx, 0.27, -0.1), pink, Vector3(0, 0, -90.0 * sx))
		6: # Partyhut mit Bommel und Streifen
			b.add(_cyl(0.0, 0.1, 0.26), Vector3(0, 0.39, -0.14), Color("9a4fe0"))
			b.add(_cyl(0.07, 0.078, 0.02), Vector3(0, 0.33, -0.14), Color("ffd84a"))
			b.add(sph, Vector3(0, 0.53, -0.14), Color("ffd84a"), Vector3.ZERO, Vector3(0.034, 0.034, 0.034))
		7: # Kochmütze
			b.add(_cyl(0.1, 0.1, 0.18), Vector3(0, 0.34, -0.14), white)
			b.add(sph, Vector3(0, 0.47, -0.14), white, Vector3.ZERO, Vector3(0.14, 0.11, 0.14))
			b.add(_cyl(0.103, 0.103, 0.03), Vector3(0, 0.27, -0.14), Color("dcdcdc"))
		8: # Cowboyhut
			var brown := Color("8a5a2b")
			b.add(_cyl(0.26, 0.26, 0.03), Vector3(0, 0.26, -0.14), brown)
			b.add(_cyl(0.11, 0.13, 0.13), Vector3(0, 0.33, -0.14), brown)
			b.add(_cyl(0.132, 0.132, 0.03), Vector3(0, 0.30, -0.14), Color("3b2512"))
		9: # Sonnenbrille
			for sx in [-1.0, 1.0]:
				b.add(_box(0.115, 0.075, 0.02), Vector3(0.1 * sx, 0.1, -0.34), black)
				b.add(_box(0.02, 0.012, 0.18), Vector3(0.165 * sx, 0.115, -0.25), black)
			b.add(_box(0.1, 0.015, 0.015), Vector3(0, 0.12, -0.34), black)
		10: # Zauberhut mit Stern
			var blue := Color("2c2a8f")
			b.add(_cyl(0.24, 0.24, 0.02), Vector3(0, 0.26, -0.14), blue)
			b.add(_cyl(0.0, 0.15, 0.36), Vector3(0, 0.44, -0.14), blue)
			b.add(_cyl(0.152, 0.158, 0.03), Vector3(0, 0.28, -0.14), Color("ffd84a"))
			b.add(sph, Vector3(0, 0.38, -0.245), Color("ffd84a"), Vector3.ZERO, Vector3(0.03, 0.03, 0.012))
		11: # Fliege
			b.add(sph, Vector3(0, -0.08, -0.4), red, Vector3.ZERO, Vector3(0.04, 0.04, 0.04))
			for sx in [-1.0, 1.0]:
				b.add(_cyl(0.0, 0.075, 0.11), Vector3(0.065 * sx, -0.08, -0.4), red, Vector3(0, 0, -90.0 * sx))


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
