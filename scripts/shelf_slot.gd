class_name ShelfSlot
extends StaticBody3D
## Ein Regalfach für eine Schweinefarbe.

const CAPACITY := 12
const SIZE := Vector3(1.3, 1.0, 1.0)

var color_idx := 0
var count := 0
var label: Label3D


func setup(idx: int) -> void:
	color_idx = idx

	# Kollisionsbox (auch das, was der Blick-Strahl trifft)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = SIZE
	cs.shape = bs
	add_child(cs)

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("8a5a2b")
	var back := StandardMaterial3D.new()
	back.albedo_color = Pig.COLORS[idx].darkened(0.35)

	# Rückwand, Boden, Decke, Seitenwände
	_part(Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, -SIZE.z / 2.0 + 0.025), back)
	_part(Vector3(SIZE.x, 0.05, SIZE.z), Vector3(0, -SIZE.y / 2.0 + 0.025, 0), wood)
	_part(Vector3(SIZE.x, 0.05, SIZE.z), Vector3(0, SIZE.y / 2.0 - 0.025, 0), wood)
	_part(Vector3(0.05, SIZE.y, SIZE.z), Vector3(-SIZE.x / 2.0 + 0.025, 0, 0), wood)
	_part(Vector3(0.05, SIZE.y, SIZE.z), Vector3(SIZE.x / 2.0 - 0.025, 0, 0), wood)

	label = Label3D.new()
	label.font_size = 56
	label.pixel_size = 0.006
	label.outline_size = 12
	label.modulate = Pig.COLORS[idx].lightened(0.2)
	label.position = Vector3(0, SIZE.y / 2.0 + 0.18, SIZE.z / 2.0)
	add_child(label)
	_update_label()


func _part(size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	add_child(m)


func is_full() -> bool:
	return count >= CAPACITY


## Legt ein Schwein ins Fach. Gibt false zurück, wenn das Fach voll ist.
func add_pig() -> bool:
	if is_full():
		return false
	var v := Pig.build_visual(color_idx)
	v.scale = Vector3.ONE * 0.5
	v.rotation.y = PI # Schweine schauen zum Spieler
	var col := count % 4
	var row := floori(count / 4.0)
	v.position = Vector3(-0.45 + col * 0.3, -SIZE.y / 2.0 + 0.17, -0.3 + row * 0.3)
	add_child(v)
	count += 1
	_update_label()
	return true


func _update_label() -> void:
	label.text = "%s  %d/%d" % [Pig.COLOR_NAMES[color_idx], count, CAPACITY]

