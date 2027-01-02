extends Node3D

## The hero at the steering oar: looks around and steers, nothing else.

var enabled := false
var sensitivity := 0.0028
var invert_y := false
var seated := false
var sneaking := false
var _yaw := 0.0
var _pitch := -0.12
var _touch := 0.0
## True while the sheet is in hand; the word on the phone button hangs on it.
var hauling := false
var _shake := 0.0
var rig := CharacterRig.new()
var pivot := Node3D.new()
var camera := Camera3D.new()


func _ready() -> void:
	add_to_group("player")
	add_child(rig)
	dress()
	add_child(pivot)
	pivot.position = Vector3(0, 1.55, 0)
	pivot.add_child(camera)
	camera.position = Vector3(1.5, 0.75, 3.3)
	camera.far = 900.0
	camera.fov = 66.0


func dress() -> void:
	rig.setup(Hero.outfit())
	rig.scale = Hero.build()
	rig.play("Idle_Torch")


func set_enabled(on: bool) -> void:
	enabled = on


func is_alive() -> bool:
	return true


func face(_at: Vector3) -> void:
	pass


func get_yaw() -> float:
	return _yaw


func touch_move(v: Vector2) -> void:
	_touch = v.x


func look(relative: Vector2) -> void:
	_yaw = clampf(_yaw - relative.x * sensitivity, -2.4, 2.4)
	_pitch = clampf(_pitch - relative.y * sensitivity * (-1.0 if invert_y else 1.0), -0.6, 0.4)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * Hero.shaking)


func steer() -> float:
	if not enabled:
		return 0.0
	return clampf(Input.get_axis("move_left", "move_right") + _touch, -1.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)


func _process(delta: float) -> void:
	hauling = enabled and Input.is_action_pressed("interact")
	pivot.rotation = Vector3(_pitch, _yaw, 0)
	_shake = move_toward(_shake, 0.0, delta * 1.8)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.1
	camera.v_offset = randf_range(-1, 1) * _shake * 0.1
	rig.rotation.y = lerpf(rig.rotation.y, -steer() * 0.35, 1.0 - exp(-5.0 * delta))
	Interactable.hud(self).set_prompt("")
