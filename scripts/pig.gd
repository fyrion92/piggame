class_name Pig
extends RigidBody3D
## Ein Quietsche-Schwein als Physik-Objekt. Das Aussehen wird aus einfachen Formen gebaut.

const COLORS: Array[Color] = [
	Color("ff8fb3"), # Rosa
	Color("5fa8ff"), # Blau
	Color("ffd84a"), # Gelb
	Color("62d26f"), # Grün
]
const COLOR_NAMES: Array[String] = ["Rosa", "Blau", "Gelb", "Grün"]

var color_idx := 0


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.45
	return m


## Nur das Aussehen (ohne Physik). Wird auch fürs Regal benutzt. Schaut Richtung -Z.
static func build_visual(idx: int) -> Node3D:
	var root := Node3D.new()
	var skin := _mat(COLORS[idx])
	var snout_mat := _mat(COLORS[idx].lightened(0.35))
	var dark := _mat(Color(0.08, 0.08, 0.08))

	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.6
	body.mesh = sm
	body.material_override = skin
	body.scale = Vector3(1.0, 0.9, 1.2)
	root.add_child(body)

	var snout := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.1
	cm.bottom_radius = 0.1
	cm.height = 0.12
	snout.mesh = cm
	snout.material_override = snout_mat
	snout.rotation_degrees.x = 90.0
	snout.position = Vector3(0, -0.02, -0.38)
	root.add_child(snout)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.04
		em.height = 0.08
		eye.mesh = em
		eye.material_override = dark
		eye.position = Vector3(0.11 * side, 0.1, -0.3)
		root.add_child(eye)

		var ear := MeshInstance3D.new()
		var am := CylinderMesh.new()
		am.top_radius = 0.0
		am.bottom_radius = 0.08
		am.height = 0.16
		ear.mesh = am
		ear.material_override = skin
		ear.position = Vector3(0.15 * side, 0.2, -0.2)
		ear.rotation_degrees.z = -20.0 * side
		root.add_child(ear)

	return root


static func create(idx: int) -> Pig:
	var p := Pig.new()
	p.color_idx = idx
	p.add_child(build_visual(idx))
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
