class_name Pig
extends RigidBody3D
## Ein Quietsche-Schwein als Physik-Objekt. Das Aussehen wird aus einfachen Formen gebaut.
## Sorte (type_id) = Farbe * ACC_COUNT + Zubehör  ->  30 Familien x 12 Zubehör = 360 Sorten, zusammen genau 3600 Schweine.

const COLORS: Array[Color] = [
	Color("ff8fb3"), Color("5fa8ff"), Color("ffd84a"), Color("62d26f"), Color("ff9a45"), Color("b07cff"),
	Color("ff5a5a"), Color("45d9d0"), Color("f2f2f2"), Color("8d8d99"),
	Color("e0489a"), Color("8fd3ff"), Color("fff08a"), Color("3f8f4f"), Color("b5835a"), Color("3a3a42"),
	Color("ff7a6b"), Color("2f4fa8"), Color("ffc09a"), Color("d7b8ff"), Color("c6f04a"), Color("a02a4a"),
	Color("e8b84a"), Color("bfe8f5"),
	Color("7a1218"), Color("4fb0a0"), Color("c9ced6"), Color("2f6fd0"), Color("fff04a"), Color("2b2f4a"),
]
const COLOR_NAMES: Array[String] = [
	"Rosa", "Blau", "Gelb", "Grün", "Orange", "Lila", "Rot", "Türkis", "Weiß", "Grau",
	"Magenta", "Himmelblau", "Zitrone", "Moos", "Braun", "Schwarz",
	"Koralle", "Marine", "Pfirsich", "Flieder", "Limette", "Bordeaux", "Gold", "Eisblau",
	"Dämon", "Quappe", "Hexer", "Ritter", "Neon", "Gangster"]
const ACC_NAMES: Array[String] = [
	"Ohne Zubehör", "Piratenhut", "Zylinder", "Krone", "Brille", "Schleife",
	"Partyhut", "Kochmütze", "Cowboyhut", "Sonnenbrille", "Zauberhut", "Fliege"]
## Fellmuster-Art je Familie (Index in LOOK_NAMES).
const LOOK_NAMES: Array[String] = [
	"einfarbig", "gefleckt", "gestreift", "gepunktet", "getigert",
	"mit Sternen", "mit Herzen", "mit Söckchen", "kuhgefleckt", "gegürtelt"]
const PATTERN_KIND: Array[int] = [
	0, 1, 2, 3, 4, 5, 6, 7, 8, 9,
	2, 3, 6, 1, 8, 5, 7, 9, 3, 2, 1, 5, 6, 4,
	4, 3, 9, 5, 2, 5]
## Eigene Untertitel für die Spezial-Familien (Anspielungen), sonst das Fellmuster.
const FAMILY_SUB := {24: "Fürst der Unterwelt", 25: "Blubb-blubb!", 26: "Silber für Monster",
	27: "Für das Königreich!", 28: "Stadt der Zukunft", 29: "Fünf Sterne gesucht"}
const PATTERN_COLORS: Array[Color] = [
	Color("ff8fb3"), Color("ffffff"), Color("d99a14"), Color("c4f5a8"), Color("a8480e"),
	Color("ffe36a"), Color("ffffff"), Color("ffffff"), Color("2a2a2e"), Color("f0f0fa"),
	Color("ffffff"), Color("ffffff"), Color("ff7aa8"), Color("a6e08a"), Color("4a2e1a"), Color("ffd84a"),
	Color("ffffff"), Color("bcd0ff"), Color("ff8a2a"), Color("8f5fe0"), Color("5aa31e"), Color("ffd24a"),
	Color("e0303a"), Color("4f8fd8"),
	Color("2a0a0a"), Color("9be8d0"), Color("5a3a22"), Color("ffd24a"), Color("28f0ff"), Color("ffd24a"),
]
const BODY_C := Vector3(0, 0, 0.03)
const BODY_R := Vector3(0.30, 0.276, 0.315)
const ACC_COUNT := 12
const TYPE_COUNT := 360
const FAMILY_COUNT := 30

var type_id := 0
var entry: Dictionary # Eintrag in main.loose (Streaming)


static func color_of(t: int) -> int:
	return t / ACC_COUNT


static func acc_of(t: int) -> int:
	return t % ACC_COUNT


## Wie viele Schweine dieser Sorte ins Fach passen (9 bis 12, pro Sorte fest).
## Summe über je 10 Sorten = 100, also 360 Sorten = genau 3600 Schweine.
const CAPACITY_CYCLE: Array[int] = [9, 10, 11, 9, 10, 12, 9, 10, 11, 9]


static func family_sub(ci: int) -> String:
	return FAMILY_SUB.get(ci, LOOK_NAMES[PATTERN_KIND[ci]])


static func capacity_of(t: int) -> int:
	return CAPACITY_CYCLE[t % 10]


static func type_name(t: int) -> String:
	var ci := color_of(t)
	var look := "%s %s" % [COLOR_NAMES[ci], family_sub(ci)]
	var a := acc_of(t)
	return look if a == 0 else "%s · %s" % [look, ACC_NAMES[a]]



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

	func add_t(mesh: Mesh, xf: Transform3D, color: Color) -> void:
		var key := color.to_html()
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
			colors[key] = color
		(tools[key] as SurfaceTool).append_from(mesh, 0, xf)

	## Ein einziges Mesh mit Vertexfarben (1 Zeichenaufruf pro Schwein-Teil).
	func build() -> ArrayMesh:
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for key in tools:
			var arr: Array = (tools[key] as SurfaceTool).commit_to_arrays()
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var base := verts.size()
			var lin: Color = (colors[key] as Color).srgb_to_linear()
			verts.append_array(v)
			norms.append_array(n)
			for i in v.size():
				cols.append(lin)
			var ix = arr[Mesh.ARRAY_INDEX]
			if ix != null and (ix as PackedInt32Array).size() > 0:
				for i in (ix as PackedInt32Array):
					idx.append(base + i)
			else:
				for i in v.size():
					idx.append(base + i)
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = verts
		out[Mesh.ARRAY_NORMAL] = norms
		out[Mesh.ARRAY_COLOR] = cols
		out[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		am.surface_set_material(0, Style.toon_vc())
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

	_add_pattern(b, ci, col)
	_add_extra(b, ci)

	var m := b.build()
	_body_meshes[ci] = m
	return m



## Punkt auf der Körperoberfläche (Ellipsoid) in Richtung d samt Normale.
static func _surface(c: Vector3, r: Vector3, d: Vector3) -> Array:
	var dn := d.normalized()
	var k := sqrt(pow(dn.x / r.x, 2) + pow(dn.y / r.y, 2) + pow(dn.z / r.z, 2))
	var p := c + dn / k
	var n := Vector3((p.x - c.x) / (r.x * r.x), (p.y - c.y) / (r.y * r.y), (p.z - c.z) / (r.z * r.z)).normalized()
	return [p, n]


static func _surf_basis(n: Vector3) -> Basis:
	var up := Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT
	return Basis.looking_at(-n, up) # +Z zeigt entlang der Normale


## Flacher runder Fleck auf der Haut.
static func _patch(b: Builder, d: Vector3, w: float, color: Color, c := BODY_C, r := BODY_R, h := 0.018) -> void:
	var sn := _surface(c, r, d)
	var basis: Basis = _surf_basis(sn[1]) * Basis.from_scale(Vector3(w, w, h))
	b.add_t(_sph(1.0), Transform3D(basis, sn[0] - sn[1] * 0.004), color)


## Ring (Streifen) um den Körper, dz = Abstand von der Körpermitte entlang der Länge.
static func _ring(b: Builder, dz: float, thick: float, color: Color) -> void:
	var f := sqrt(maxf(1.0 - pow(dz / BODY_R.z, 2), 0.02))
	b.add(_sph(1.0), Vector3(0, 0, BODY_C.z + dz), color, Vector3.ZERO,
		Vector3(BODY_R.x * f + 0.007, BODY_R.y * f + 0.007, thick))


static func _star(b: Builder, d: Vector3, w: float, color: Color) -> void:
	var sn := _surface(BODY_C, BODY_R, d)
	var base: Basis = _surf_basis(sn[1])
	for i in 4:
		var rot := Basis.from_euler(Vector3(0, 0, i * PI / 4.0))
		var xf := Transform3D(base * rot * Basis.from_scale(Vector3(w, w * 0.2, 0.014)), sn[0])
		b.add_t(_box(1.0, 1.0, 1.0), xf, color)


static func _heart(b: Builder, d: Vector3, w: float, color: Color) -> void:
	var sn := _surface(BODY_C, BODY_R, d)
	var base: Basis = _surf_basis(sn[1])
	for sx in [-1.0, 1.0]:
		var xf := Transform3D(base * Basis.from_scale(Vector3(w * 0.5, w * 0.5, 0.014)),
			sn[0] + base * Vector3(0.5 * w * sx, 0.3 * w, 0))
		b.add_t(_sph(1.0), xf, color)
	var dia := Transform3D(base * Basis.from_euler(Vector3(0, 0, PI / 4.0)) * Basis.from_scale(Vector3(w * 0.78, w * 0.78, 0.014)),
		sn[0] + base * Vector3(0, -0.1 * w, 0))
	b.add_t(_box(1.0, 1.0, 1.0), dia, color)


## Fellmuster je Farbe: gefleckt, gestreift, gepunktet, getigert, Sterne, Herzen, Söckchen, Kuh, Gürtel.
static func _add_pattern(b: Builder, ci: int, col: Color) -> void:
	var pc: Color = PATTERN_COLORS[ci]
	match PATTERN_KIND[ci]:
		1: # Blau gefleckt
			for e in [[0.8, 0.6, 0.2, 0.085], [-0.7, 0.7, -0.2, 0.07], [0.95, -0.1, 0.5, 0.065],
					[-0.95, 0.15, 0.55, 0.075], [0.0, 1.0, 0.35, 0.08], [0.45, 0.85, -0.7, 0.06], [-0.4, 0.5, -0.9, 0.055]]:
				_patch(b, Vector3(e[0], e[1], e[2]), e[3], pc)
		2: # Gelb gestreift
			for dz in [-0.07, 0.03, 0.13, 0.23]:
				_ring(b, dz, 0.022, pc)
		3: # Grün gepunktet
			for e in [[0.9, 0.3, 0.1], [-0.9, 0.3, 0.1], [0.7, 0.8, -0.4], [-0.7, 0.8, -0.4], [0.0, 1.0, 0.5],
					[0.95, -0.2, 0.6], [-0.95, -0.2, 0.6], [0.5, 0.7, 0.8], [-0.5, 0.7, 0.8], [0.0, 0.5, -1.0]]:
				_patch(b, Vector3(e[0], e[1], e[2]), 0.038, pc)
		4: # Orange getigert
			for dz in [-0.1, 0.0, 0.1, 0.2]:
				_ring(b, dz, 0.012, pc)
		5: # Lila mit Sternen
			for e in [[0.9, 0.3, 0.2, 0.09], [-0.9, 0.3, 0.1, 0.085], [0.3, 1.0, -0.1, 0.09], [-0.3, 0.9, 0.5, 0.075], [0.8, -0.1, 0.8, 0.075]]:
				_star(b, Vector3(e[0], e[1], e[2]), e[3], pc)
		6: # Rot mit Herzen
			for e in [[0.95, 0.3, 0.2, 0.075], [-0.95, 0.3, 0.1, 0.07], [0.2, 1.0, 0.2, 0.07], [-0.5, 0.6, 0.9, 0.055]]:
				_heart(b, Vector3(e[0], e[1], e[2]), e[3], pc)
		7: # Türkis mit Söckchen und Blesse
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					b.add(_cyl(0.074, 0.078, 0.075), Vector3(0.13 * sx, -0.245, 0.14 * sz + 0.03), pc)
			b.add(_sph(1.0), Vector3(0, 0.335, -0.37), pc, Vector3(-22, 0, 0), Vector3(0.032, 0.06, 0.014))
		8: # Weiß: Kuh-Flecken
			for e in [[0.9, 0.5, 0.3, 0.11], [-0.8, 0.6, -0.3, 0.1], [0.3, 1.0, -0.6, 0.085], [-0.95, -0.1, 0.6, 0.085],
					[0.6, 0.1, 1.0, 0.075]]:
				_patch(b, Vector3(e[0], e[1], e[2]), e[3], pc)
			_patch(b, Vector3(-0.9, 0.35, -0.2), 0.075, pc, Vector3(0, 0.2, -0.2), Vector3(0.252, 0.228, 0.24))
		9: # Grau: heller Gürtel (wie Hampshire)
			_ring(b, 0.0, 0.075, pc)
			for sx in [-1.0, 1.0]:
				b.add(_cyl(0.068, 0.074, 0.06), Vector3(0.13 * sx, -0.215, -0.11), pc)


## Besonderheiten der Spezial-Familien (Hörner, Flosse, Hauer, Visier).
static func _add_extra(b: Builder, ci: int) -> void:
	match ci:
		24: # Schweinblo: Hörner
			for sx in [-1.0, 1.0]:
				b.add(_cyl(0.0, 0.05, 0.17), Vector3(0.1 * sx, 0.47, -0.27), Color("2a0a0a"), Vector3(-10, 0, -22.0 * sx))
		25: # Murloc: Rückenflosse
			var fin := Color("e0a040")
			for e in [[-0.3, 0.16], [-0.2, 0.22], [-0.1, 0.17]]:
				b.add(_cyl(0.0, 0.05, e[1]), Vector3(0, 0.43 + e[1] / 2.0, e[0]), fin, Vector3.ZERO, Vector3(0.3, 1, 1))
		26: # Hexer: weißes Haar mit Zopf
			var hair := Color("f4f4f8")
			b.add(_sph(1.0), Vector3(0, 0.4, -0.15), hair, Vector3.ZERO, Vector3(0.2, 0.09, 0.17))
			b.add(_cyl(0.025, 0.04, 0.22), Vector3(0, 0.3, 0.0), hair, Vector3(-60, 0, 0))
		29: # Gangster: dunkle Sonnenbrille
			b.add(_box(0.36, 0.07, 0.03), Vector3(0, 0.275, -0.445), Color("0a0a0a"))
		28: # Cyber: leuchtendes Visier
			b.add(_box(0.36, 0.06, 0.03), Vector3(0, 0.275, -0.445), Color("28f0ff"))


static func _acc_mesh(acc: int) -> ArrayMesh:
	if _acc_meshes.has(acc):
		return _acc_meshes[acc]
	var b := Builder.new()
	_add_accessory(b, acc)
	var m := b.build()
	_acc_meshes[acc] = m
	return m


static func body_mesh_for(t: int) -> ArrayMesh:
	return _body_mesh(color_of(t))


static func acc_mesh_for(t: int) -> ArrayMesh:
	return _acc_mesh(acc_of(t))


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
	var vis := build_visual(t)
	vis.scale = Vector3.ONE * randf_range(0.92, 1.08) # kleine Größenunterschiede
	p.add_child(vis)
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
