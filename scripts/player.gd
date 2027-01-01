extends CharacterBody3D

## Third-person controller: free orbit camera, movement relative to it, sprint
## with stamina, swimming, and timed interactions.

const JOG := 4.6
const SPRINT := 7.6
const SWIM := 2.3
const ACCEL := 26.0
const JUMP := 5.2
const GRAVITY := 15.0
const WORLD_RADIUS := 150.0
const SWIM_DEPTH := 1.25
## Feet height while swimming, so the back breaks the surface.
const FLOAT_Y := -0.92

var stamina := 1.0
var enabled := false
var sensitivity := 0.0028
var invert_y := false

var _yaw := 0.0
var _pitch := -0.22
var _zoom := 4.6
var _exhausted := false
var _work: Interactable
var _work_t := 0.0
var _landed := 0.0
var _swimming := false
var _touch_move := Vector2.ZERO
var _axe: Node3D
var _stride := 0.0
## Set while the key that closed a window is still down, so it cannot reopen it.
var _await_release := false

@onready var rig: CharacterRig = $Rig
@onready var pivot: Node3D = $CameraPivot
@onready var arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var zone: Area3D = $InteractionZone
@onready var terrain: Node = $"../Terrain"


func _ready() -> void:
	add_to_group("player")
	rig.setup({"tunic": Color(0.20, 0.29, 0.36), "trim": Color(0.62, 0.48, 0.25), "hair": Color(0.36, 0.22, 0.12), "beard": 0.55, "fur": true})
	_axe = CharacterRig.make_axe()
	_axe.rotation_degrees = Vector3(0, 0, 0)
	rig.hold("hand_r", _axe)
	_axe.visible = false
	pivot.top_level = true
	arm.add_excluded_object(get_rid())
	position.y = terrain.get_height(position.x, position.z) + 0.1
	pivot.global_position = global_position + Vector3.UP * 1.55
	_update_camera(1.0)


func set_enabled(on: bool) -> void:
	enabled = on
	_await_release = on
	if not on:
		_cancel_work()


func get_yaw() -> float:
	return _yaw


func place(at: Vector3, yaw: float) -> void:
	global_position = at
	velocity = Vector3.ZERO
	_yaw = yaw
	rig.global_rotation.y = yaw
	pivot.global_position = at + Vector3.UP * 1.6


func touch_move(v: Vector2) -> void:
	_touch_move = v


func look(relative: Vector2) -> void:
	_yaw -= relative.x * sensitivity
	_pitch = clampf(_pitch - relative.y * sensitivity * (-1.0 if invert_y else 1.0), -1.2, 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	var motion := event as InputEventMouseMotion
	if motion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or motion.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		look(motion.relative)
	var button := event as InputEventMouseButton
	if button and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(_zoom - 0.5, 2.2)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(_zoom + 0.5, 9.0)


func _process(delta: float) -> void:
	_update_camera(delta)
	var hud := Interactable.hud(self)
	if not enabled:
		hud.set_prompt("")
		return
	var target: Interactable = _work if _work else zone.get_best(-rig.global_basis.z)
	hud.set_prompt(target.prompt_text if target else "", target == null or target.can_interact())
	hud.set_work(_work_t / _work.work_time if _work else -1.0)
	hud.set_stamina(stamina)
	if not Input.is_action_pressed("interact"):
		_await_release = false
	if _work:
		_tick_work(delta)
	elif not _await_release and target and target.can_interact() and not _swimming and is_on_floor() and (Input.is_action_just_pressed("interact") or (target.repeats and Input.is_action_pressed("interact"))):
		if target.work_time > 0.0:
			_start_work(target)
		else:
			target.interact(self)


func _start_work(target: Interactable) -> void:
	_work = target
	_work_t = 0.0
	if target.work_sound != "":
		Sound.play(target.work_sound, -4.0)
	_axe.visible = target.uses_axe
	rig.replay(target.work_clip, 1.25 if target.uses_axe else 1.0)


func _tick_work(delta: float) -> void:
	var to := (_work.global_position - global_position) * Vector3(1, 0, 1)
	if to.length() > 0.2:
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-14.0 * delta))
	_work_t += delta
	if _work_t < _work.work_time:
		return
	var done := _work
	done.interact(self)
	if done.repeats and done.can_interact() and Input.is_action_pressed("interact"):
		_start_work(done)
	else:
		_cancel_work()


func _cancel_work() -> void:
	_work = null
	_axe.visible = false
	Interactable.hud(self).set_work(-1.0)


func _update_camera(delta: float) -> void:
	pivot.global_position = pivot.global_position.lerp(global_position + Vector3.UP * (0.95 if _swimming else 1.6), 1.0 - exp(-16.0 * delta))
	pivot.rotation = Vector3(_pitch, _yaw, 0)
	arm.spring_length = lerpf(arm.spring_length, _zoom, 1.0 - exp(-9.0 * delta))
	var wide := 74.0 if Vector2(velocity.x, velocity.z).length() > JOG + 1.0 else 66.0
	camera.fov = lerpf(camera.fov, wide, 1.0 - exp(-5.0 * delta))
	# Keep the lens above the waves and the ground.
	var p := camera.global_position
	camera.global_position.y = maxf(p.y, maxf(terrain.get_height(p.x, p.z) + 0.25, 0.25))


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.2)
		if _touch_move != Vector2.ZERO:
			input = _touch_move
	if _work and input.length() > 0.3 and _work_t > 0.1:
		_cancel_work()
	if _work:
		input = Vector2.ZERO
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, _yaw)

	var on_dock := is_on_floor() and global_position.y > 0.3
	var was_swimming := _swimming
	_swimming = terrain.get_height(global_position.x, global_position.z) < -SWIM_DEPTH and global_position.y < FLOAT_Y + 0.35 and not on_dock

	if _swimming and not was_swimming:
		Sound.play("splash", -5.0)

	var sprinting := enabled and Input.is_action_pressed("sprint") and dir != Vector3.ZERO and not _exhausted and not _swimming
	stamina = clampf(stamina + delta * (-0.16 / (1 + Perks.tools["boots"]) if sprinting else 0.22), 0.0, 1.0)
	if stamina <= 0.0:
		_exhausted = true
	elif stamina > 0.3:
		_exhausted = false

	var speed := (SWIM if _swimming else (SPRINT if sprinting else JOG)) * Perks.speed()
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(dir * speed, ACCEL * delta * (1.0 if is_on_floor() or _swimming else 0.35))
	velocity.x = flat.x
	velocity.z = flat.z
	if _swimming:
		velocity.y = (FLOAT_Y - global_position.y) * 5.0
	else:
		velocity.y -= GRAVITY * delta
		if enabled and not _work and is_on_floor() and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP
			Sound.play("jump", -8.0)
	var was_air := not is_on_floor()
	var fall := velocity.y
	move_and_slide()
	if was_air and is_on_floor() and fall < -4.0:
		_landed = 0.18
		Sound.play("land", -5.0)
	_footsteps(delta)

	# Invisible edge of the world, and a safety net under it.
	var r := Vector2(global_position.x, global_position.z)
	if r.length() > WORLD_RADIUS:
		r = r.normalized() * WORLD_RADIUS
		global_position.x = r.x
		global_position.z = r.y
	var ground: float = terrain.get_height(global_position.x, global_position.z)
	if global_position.y < ground - 1.5:
		global_position.y = ground + 0.3
		velocity.y = 0.0

	if flat.length() > 0.4:
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-12.0 * delta))
	_animate(Vector2(get_real_velocity().x, get_real_velocity().z).length(), delta)


## One sound per stride length travelled; planks and ground differ.
func _footsteps(delta: float) -> void:
	var speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if speed < 0.6 or not (is_on_floor() or _swimming):
		_stride = 0.7
		return
	_stride += speed * delta
	if _swimming:
		if _stride > 2.0:
			_stride = 0.0
			Sound.play_any("swim", 3, -7.0)
	elif _stride > (1.25 if speed < JOG + 0.8 else 1.75):
		_stride = 0.0
		var on_planks: bool = global_position.y > terrain.get_height(global_position.x, global_position.z) + 0.25
		Sound.play_any("step_wood" if on_planks else "step_grass", 4, -6.0)


func _animate(speed: float, delta: float) -> void:
	_landed = maxf(_landed - delta, 0.0)
	# The swim clips pivot at the hips instead of the feet.
	rig.position.y = lerpf(rig.position.y, 0.84 if _swimming else 0.0, 1.0 - exp(-10.0 * delta))
	if _work:
		return
	if _swimming:
		rig.play("Swim_Fwd" if speed > 0.4 else "Swim_Idle")
	elif not is_on_floor():
		rig.play("Jump")
	elif _landed > 0.0 and speed < 1.0:
		rig.play("Jump_Land", 1.5)
	elif speed > JOG + 0.8:
		rig.play("Sprint", speed / SPRINT)
	elif speed > 2.4:
		rig.play("Jog_Fwd", speed / JOG)
	elif speed > 0.3:
		rig.play("Walk", maxf(speed / 1.6, 0.6))
	else:
		rig.play("Idle")
