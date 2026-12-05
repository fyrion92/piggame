class_name ShelfSlot
extends StaticBody3D
## Ein Regalfach für genau eine Schweinesorte (Farbe + Zubehör).
## Fächer sind vorbestückt; fehlende Schweine zeigt beim Anvisieren eine grüne Silhouette.

signal completed(slot: ShelfSlot)

const SIZE := Vector3(1.5, 0.85, 1.3)
const BOARD := Color("8e3429")
const BACK := Color("5c1f1a")
const PIG_SCALE := 0.6
const COLS := 4

var type_id := 0
var capacity := 10
var count := 0
var label: Label3D
var mm_body: MultiMeshInstance3D
var mm_acc: MultiMeshInstance3D
var ghost: Node3D


func setup(t: int) -> void:
	type_id = t
	capacity = Pig.capacity_of(t)

	# Kollisionsbox (auch das, was der Blick-Strahl trifft)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = SIZE
	cs.shape = bs
	add_child(cs)

	var wood := Style.wood(BOARD)
	var back := Style.wood(BACK.lerp(Pig.COLORS[Pig.color_of(t)], 0.12))

	# Rückwand (eigene Tönung) und ein gemeinsames, zusammengefasstes Gerüst (Boden, Decke, Seiten, Leiste)
	_part(Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, -SIZE.z / 2.0 + 0.025), back, 60.0)
	var fm := MeshInstance3D.new()
	fm.mesh = _frame_mesh()
	fm.material_override = wood
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fm.visibility_range_end = 60.0
	add_child(fm)

	# Gelbes, schräges Preisschild an der Kante
	var tag := Node3D.new()
	tag.position = Vector3(0, -SIZE.y / 2.0 + 0.05, SIZE.z / 2.0 + 0.03)
	tag.rotation_degrees.x = -25.0
	add_child(tag)
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.05, 0.13, 0.02)
	plate.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("f2c53a")
	plate.material_override = pmat
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.visibility_range_end = 16.0
	tag.add_child(plate)
	label = Label3D.new()
	label.font_size = 30
	label.pixel_size = 0.0031
	label.outline_size = 0
	label.modulate = Color("2a2008")
	label.visibility_range_end = 14.0
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.position = Vector3(0, 0, 0.016)
	tag.add_child(label)
	_update_label()


static var _frame: ArrayMesh


static func _frame_mesh() -> ArrayMesh:
	if _frame != null:
		return _frame
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := [
		[Vector3(SIZE.x, 0.06, SIZE.z), Vector3(0, -SIZE.y / 2.0 + 0.03, 0)],
		[Vector3(SIZE.x, 0.06, SIZE.z), Vector3(0, SIZE.y / 2.0 - 0.03, 0)],
		[Vector3(0.06, SIZE.y, SIZE.z), Vector3(-SIZE.x / 2.0 + 0.03, 0, 0)],
		[Vector3(0.06, SIZE.y, SIZE.z), Vector3(SIZE.x / 2.0 - 0.03, 0, 0)],
		[Vector3(SIZE.x, 0.1, 0.05), Vector3(0, -SIZE.y / 2.0 + 0.05, SIZE.z / 2.0 - 0.025)],
	]
	for e in parts:
		var bm := BoxMesh.new()
		bm.size = e[0]
		st.append_from(bm, 0, Transform3D(Basis.IDENTITY, e[1]))
	_frame = st.commit()
	return _frame


func _part(size: Vector3, pos: Vector3, mat: Material, vis_end := 0.0) -> void:
	var m := MeshInstance3D.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = vis_end
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	add_child(m)


func is_full() -> bool:
	return count >= capacity


## Position des i-ten Schweins: vorne zuerst, hinten höher gestaffelt.
func _pos_for(i: int) -> Vector3:
	var col := i % COLS
	var row := i / COLS
	var x := (col - (COLS - 1) / 2.0) * (SIZE.x - 0.16) / COLS
	return Vector3(x, -SIZE.y / 2.0 + 0.245 + row * 0.03, SIZE.z / 2.0 - 0.36 - row * 0.28)


func _make_visual() -> Node3D:
	var v := Pig.build_visual(type_id)
	v.scale = Vector3.ONE * PIG_SCALE
	v.rotation.y = PI # Schweine schauen zum Spieler
	return v


## Alle Schweine eines Fachs werden als MultiMesh gezeichnet (je 1 Aufruf für Körper und Zubehör).
func _ensure_multimesh() -> void:
	if mm_body != null:
		return
	mm_body = _make_mm(Pig.body_mesh_for(type_id), Vector3.ZERO)
	if Pig.acc_of(type_id) > 0:
		mm_acc = _make_mm(Pig.acc_mesh_for(type_id), Pig.ACC_OFFSET)


func _make_mm(mesh: Mesh, offset: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = capacity
	for i in capacity:
		var basis := Basis.from_euler(Vector3(0, PI, 0)) * Basis.from_scale(Vector3.ONE * PIG_SCALE)
		mm.set_instance_transform(i, Transform3D(basis, _pos_for(i) + basis * offset))
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_end = 24.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _show_count() -> void:
	_ensure_multimesh()
	mm_body.multimesh.visible_instance_count = count
	if mm_acc != null:
		mm_acc.multimesh.visible_instance_count = count


func _spawn_one() -> void:
	count += 1
	_show_count()


## Legt ein Schwein ins Fach. Gibt false zurück, wenn das Fach voll ist.
func add_pig() -> bool:
	if is_full():
		return false
	_spawn_one()
	_update_label()
	_refresh_ghost()
	if is_full():
		completed.emit(self)
	return true


## Vorbestücken ohne Bonus-Signal.
func stock(n: int) -> void:
	for i in mini(n, capacity - count):
		_spawn_one()
	_update_label()
	_refresh_ghost()


## Entfernt Schweine.
func remove_pigs(n: int) -> void:
	count -= mini(n, count)
	_show_count()
	_update_label()
	_refresh_ghost()


## Leert das Fach komplett.
func clear() -> void:
	remove_pigs(count)


## Grüne Silhouette für den nächsten freien Platz, solange man das Fach anschaut.
func set_highlight(on: bool) -> void:
	if ghost != null:
		ghost.queue_free()
		ghost = null
	_highlight = on
	if on and not is_full():
		ghost = _make_visual()
		ghost.position = _pos_for(count)
		_ghostify(ghost)
		add_child(ghost)


var _highlight := false


func _refresh_ghost() -> void:
	if _highlight:
		set_highlight(true)


func _ghostify(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		mi.material_override = Style.ghost()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_ghostify(c)


func _update_label() -> void:
	var a := Pig.acc_of(type_id)
	var nm := "Normal" if a == 0 else String(Pig.ACC_NAMES[a])
	label.text = "%s  %d/%d" % [nm, count, capacity]
