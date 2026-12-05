class_name Player
extends CharacterBody3D
## Ego-Perspektive: Laufen, Umschauen, Schweine aufheben und ins Regal legen.

signal hand_changed
signal hint_changed(text: String)

const SPEED := 6.0
const JUMP := 6.0
const GRAVITY := 20.0
const MOUSE_SENS := 0.003

var main: Node # wird von main.gd gesetzt
const START_CAPACITY := 8
var capacity := START_CAPACITY
var carried: Array = [] # Farb-Indizes der getragenen Schweine
var camera: Camera3D
var ray: RayCast3D
var pitch := 0.0
var _last_hint := ""
var _hl: ShelfSlot


func _ready() -> void:
	collision_mask = 1

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)

	camera = Camera3D.new()
	camera.position.y = 1.6
	camera.current = true
	camera.fov = Settings.fov
	add_child(camera)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -4.5)
	ray.enabled = true
	ray.add_exception(self)
	camera.add_child(ray)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	var x := int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A))
	var z := int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W))
	var dir := (transform.basis * Vector3(x, 0, z)).normalized()
	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	if is_on_floor():
		velocity.y = JUMP if Input.is_key_pressed(KEY_SPACE) else 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	# Hinweistext je nachdem, worauf man schaut
	var h := ""
	if ray.is_colliding():
		var c := ray.get_collider()
		if c is Pig:
			h = "%s aufheben" % Pig.type_name(c.type_id)
		elif c is ShelfSlot:
			h = "Ins Fach: %s  (%d/%d)" % [Pig.type_name(c.type_id), c.count, c.capacity]
		elif c.has_meta("hint"):
			h = c.get_meta("hint")
	var target: ShelfSlot = ray.get_collider() as ShelfSlot if ray.is_colliding() else null
	if target != _hl:
		if _hl != null and is_instance_valid(_hl):
			_hl.set_highlight(false)
		_hl = target
		if _hl != null:
			_hl.set_highlight(true)
	if h != _last_hint:
		_last_hint = h
		hint_changed.emit(h)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS * Settings.mouse_sens)
		var inv := -1.0 if Settings.invert_y else 1.0
		pitch = clampf(pitch - inv * event.relative.y * MOUSE_SENS * Settings.mouse_sens, -1.4, 1.4)
		camera.rotation.x = pitch
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			interact()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			interact()


func interact() -> void:
	ray.force_raycast_update()
	if not ray.is_colliding():
		return
	var c := ray.get_collider()
	if c is Pig:
		if carried.size() >= capacity:
			play(Sfx.buzz())
			main.toast("Hände voll!")
			return
		carried.append(c.type_id)
		play(Sfx.squeak(Pig.color_of(c.type_id)))
		main.pig_picked(c)
		c.queue_free()
		hand_changed.emit()
	elif c is ShelfSlot:
		main.deposit(c)
	elif c.has_meta("use_msg"):
		play(Sfx.buzz())
		main.toast(c.get_meta("use_msg"))


func play(stream: AudioStream) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = linear_to_db(maxf(Settings.sfx_volume, 0.0001))
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
