class_name ShelfSlot
extends StaticBody3D
## Ein Regalfach für genau eine Schweinesorte (Farbe + Zubehör).

signal completed(slot: ShelfSlot)

const SIZE := Vector3(1.3, 1.0, 1.0)

var type_id := 0
var capacity := 10
var count := 0
var label: Label3D
var visuals: Array[Node3D] = []


func setup(t: int) -> void:
	type_id = t
	capacity = Pig.capacity_of(t)
	var col: Color = Pig.COLORS[Pig.color_of(t)]

	# Kollisionsbox (auch das, was der Blick-Strahl trifft)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = SIZE
	cs.shape = bs
	add_child(cs)

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("b0702f")
	var back := StandardMaterial3D.new()
	back.albedo_color = Color("7a4a22").lerp(col, 0.18)

	# Rückwand, Boden, Decke, Seitenwände
	_part(Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, -SIZE.z / 2.0 + 0.025), back)
	_part(Vector3(SIZE.x, 0.05, SIZE.z), Vector3(0, -SIZE.y / 2.0 + 0.025, 0), wood)
	_part(Vector3(SIZE.x, 0.05, SIZE.z), Vector3(0, SIZE.y / 2.0 - 0.025, 0), wood)
	_part(Vector3(0.05, SIZE.y, SIZE.z), Vector3(-SIZE.x / 2.0 + 0.025, 0, 0), wood)
	_part(Vector3(0.05, SIZE.y, SIZE.z), Vector3(SIZE.x / 2.0 - 0.025, 0, 0), wood)

	# Vorschau: so sieht die Sorte aus, die hierher gehört
	var preview := Pig.build_visual(t)
	preview.scale = Vector3.ONE * 0.4
	preview.rotation.y = PI
	preview.position = Vector3(0, 0.3, -0.35)
	add_child(preview)

	# Grünes Preisschild an der Regalkante
	var tag := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.05, 0.15, 0.02)
	tag.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("86d66e")
	tag.material_override = tmat
	tag.position = Vector3(0, -SIZE.y / 2.0 + 0.1, SIZE.z / 2.0 + 0.01)
	add_child(tag)

	label = Label3D.new()
	label.font_size = 36
	label.pixel_size = 0.0034
	label.outline_size = 0
	label.modulate = Color("1f3a16")
	label.position = Vector3(0, -SIZE.y / 2.0 + 0.1, SIZE.z / 2.0 + 0.025)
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
	return count >= capacity


## Legt ein Schwein ins Fach. Gibt false zurück, wenn das Fach voll ist.
func add_pig() -> bool:
	if is_full():
		return false
	var v := Pig.build_visual(type_id)
	v.scale = Vector3.ONE * 0.42
	v.rotation.y = PI # Schweine schauen zum Spieler
	var col := count % 4
	var row := floori(count / 4.0)
	v.position = Vector3(-0.45 + col * 0.3, -SIZE.y / 2.0 + 0.16, -0.34 + row * 0.34)
	add_child(v)
	visuals.append(v)
	count += 1
	_update_label()
	if is_full():
		completed.emit(self)
	return true


## Leert das Fach (nach einem abgeschlossenen Satz).
func clear() -> void:
	for v in visuals:
		v.queue_free()
	visuals.clear()
	count = 0
	_update_label()


func _update_label() -> void:
	var a := Pig.acc_of(type_id)
	var nm := "Normal" if a == 0 else String(Pig.ACC_NAMES[a])
	label.text = "%s  %d/%d" % [nm, count, capacity]
