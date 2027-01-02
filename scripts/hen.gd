class_name Hen
extends Node3D

## A hen, the cock or a chick: struts, scratches, pecks, and runs from boots.

var cock := false
var chick := false
## Where it keeps to, and how far it strays.
var home := Vector2.ZERO
var roam := 2.6
## Keeps out of these, as (x, z, radius).
var walls: Array = []
var _terrain: Node
var _body := Node3D.new()
var _neck := Node3D.new()
var _legs: Array[Node3D] = []
var _to := Vector2.ZERO
var _rest := 1.0
var _t := 0.0
var _gait := 0.0
var _speed := 0.0
var _call := 6.0
var _bones: Skeleton3D
var _joint: Dictionary = {}
var _hips := Vector3.ZERO
var _bow := 0.0


func setup(terrain: Node, at: Vector2, tone: int) -> void:
	_terrain = terrain
	home = at
	_t = randf() * 20.0
	_call = randf_range(3.0, 16.0)
	var start := at + Vector2.from_angle(randf() * TAU) * randf() * roam
	for w: Vector3 in walls:
		if start.distance_to(Vector2(w.x, w.y)) < w.z:
			start = at
	_to = start
	position = Vector3(start.x, terrain.get_height(start.x, start.y), start.y)
	rotation.y = randf() * TAU
	_build(tone)
	scale = Vector3.ONE * (0.42 if chick else 1.0)


func _build(tone: int) -> void:
	if not chick:
		_model(tone)
		return
	var back: Color = [Color(0.50, 0.25, 0.10), Color(0.30, 0.22, 0.17), Color(0.74, 0.66, 0.54), Color(0.58, 0.40, 0.20)][tone % 4]
	var belly := back.lerp(Color(0.85, 0.70, 0.48), 0.45)
	if cock:
		back = Color(0.48, 0.14, 0.05)
		belly = Color(0.07, 0.10, 0.09)
	if chick:
		back = Color(0.90, 0.74, 0.34)
		belly = Color(0.97, 0.88, 0.56)
	add_child(_body)
	_body.position.y = 0.19
	# Round breast forward (-Z), rising to the tail.
	var trunk := [[Vector3(0, 0.06, -0.150), 0.006, 0.006], [Vector3(0, 0.055, -0.135), 0.048, 0.052], [Vector3(0, 0.045, -0.085), 0.083, 0.092],
		[Vector3(0, 0.045, -0.01), 0.096, 0.100], [Vector3(0, 0.065, 0.07), 0.080, 0.080], [Vector3(0, 0.105, 0.13), 0.046, 0.050], [Vector3(0, 0.14, 0.165), 0.008, 0.01]]
	_body.add_child(Coat.loft(trunk, back, belly, 14))
	_body.add_child(Predator._shag(trunk.slice(1, 6), 70 if chick else 150, 0.03 if chick else 0.055, back, belly, Vector3(0, 0.12, 1), 0.2))
	var kit := MeshKit.new()
	if not chick:
		for s: float in [-1.0, 1.0]:
			_body.add_child(Coat.loft([[Vector3(s * 0.088, 0.075, -0.085), 0.004, 0.01], [Vector3(s * 0.100, 0.066, -0.05), 0.013, 0.045], [Vector3(s * 0.102, 0.066, 0.03), 0.013, 0.050], [Vector3(s * 0.088, 0.088, 0.11), 0.009, 0.026], [Vector3(s * 0.074, 0.105, 0.155), 0.002, 0.004]], back.darkened(0.22), back, 8))
		# Tail fan: sickles for the cock.
		var dark := Mats.flat(Color(0.05, 0.10, 0.09) if cock else back.darkened(0.45), 0.55)
		for i in 7:
			var side := (i - 3.0) * 0.018
			var high := (0.20 if cock else 0.11) * (1.0 - absf(i - 3.0) * 0.1)
			var far := 0.17 if cock else 0.07
			kit.tube(dark, [Vector3(side * 0.5, 0.10, 0.12), Vector3(side, 0.10 + high * 0.8, 0.15 + far * 0.25), Vector3(side * 1.5, 0.10 + high, 0.15 + far * 0.6), Vector3(side * 1.9, 0.10 + high * (0.55 if cock else 1.05), 0.15 + far)], [0.018, 0.020, 0.015, 0.003], 5)
	if kit._tools.size() > 0:
		_body.add_child(Mats.instance(kit.commit()))
	_neck.position = Vector3(0, 0.085, -0.095)
	_body.add_child(_neck)
	var throat := Color(0.80, 0.42, 0.10) if cock else back.lightened(0.08)
	var column := [[Vector3(0, -0.045, 0.035), 0.050, 0.055], [Vector3(0, 0.0, 0.01), 0.052, 0.055], [Vector3(0, 0.06, -0.02), 0.034, 0.037], [Vector3(0, 0.115, -0.035), 0.026, 0.029]]
	_neck.add_child(Coat.loft(column, throat, throat.darkened(0.1), 10))
	if not chick:
		_neck.add_child(Predator._shag(column, 60, 0.045, throat, throat, Vector3(0, -1, 0.3), 0.15))
	_neck.add_child(Coat.loft([[Vector3(0, 0.128, 0.0), 0.004, 0.004], [Vector3(0, 0.130, -0.012), 0.024, 0.026], [Vector3(0, 0.132, -0.040), 0.028, 0.029], [Vector3(0, 0.128, -0.066), 0.018, 0.019], [Vector3(0, 0.126, -0.078), 0.007, 0.008]], throat, throat, 10))
	var face := MeshKit.new()
	face.tube(Mats.flat(Color(0.72, 0.52, 0.20), 0.5), [Vector3(0, 0.126, -0.068), Vector3(0, 0.121, -0.090), Vector3(0, 0.113, -0.104)], [0.011, 0.007, 0.001], 6)
	for s: float in [-1.0, 1.0]:
		face.tube(Mats.flat(Color(0.03, 0.02, 0.02), 0.15), [Vector3(s * 0.021, 0.137, -0.050), Vector3(s * 0.027, 0.137, -0.051), Vector3(s * 0.028, 0.137, -0.051)], [0.006, 0.005, 0.001], 8)
	if not chick:
		var red := Mats.flat(Color(0.70, 0.06, 0.05), 0.55)
		var tall := 1.7 if cock else 1.0
		for i in 4:
			var z := -0.068 + i * 0.017
			face.tube(red, [Vector3(0, 0.148, z), Vector3(0, 0.148 + (0.022 - absf(i - 1.5) * 0.004) * tall, z + 0.004)], [0.010, 0.003], 6)
		for s: float in [-1.0, 1.0]:
			face.tube(red, [Vector3(s * 0.007, 0.112, -0.072), Vector3(s * 0.009, 0.112 - 0.018 * tall, -0.070), Vector3(s * 0.009, 0.112 - 0.024 * tall, -0.069)], [0.005, 0.008, 0.002], 6)
	_neck.add_child(Mats.instance(face.commit()))
	for s: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(s * 0.042, 0.0, 0.005)
		_body.add_child(leg)
		leg.add_child(Coat.loft([[Vector3(0, 0.03, 0), 0.030, 0.034], [Vector3(0, -0.02, 0.004), 0.026, 0.030], [Vector3(0, -0.055, 0.008), 0.011, 0.012]], belly.darkened(0.1), belly.darkened(0.1), 8))
		var shank := MeshKit.new()
		var skin := Mats.flat(Color(0.70, 0.50, 0.20), 0.6)
		shank.tube(skin, [Vector3(0, -0.05, 0.008), Vector3(0, -0.182, 0)], [0.0085, 0.0075], 6)
		for a: float in [-0.5, 0.0, 0.5, PI]:
			shank.tube(skin, [Vector3(0, -0.180, 0), Vector3(-sin(a) * 0.05, -0.185, -cos(a) * (0.055 if a < 3.0 else 0.03))], [0.008, 0.003], 5)
		leg.add_child(Mats.instance(shank.commit(), false))
		_legs.append(leg)


## The grown birds come from the pictures; only the chicks are sewn here.
func _model(tone: int) -> void:
	var skin := Beast.hide_of("rooster" if cock else "hen", Color.WHITE if cock else [Color.WHITE, Color(0.62, 0.55, 0.52), Color(1.35, 1.35, 1.40), Color(1.15, 0.98, 0.80)][tone % 4])
	add_child(skin)
	_bones = skin.find_children("*", "Skeleton3D", true, false)[0]
	for b: String in ["body", "neck_a", "neck_b", "head", "leg_0", "leg_1"]:
		_joint[b] = _bones.find_bone(b)
	_hips = _bones.get_bone_rest(_joint["leg_0"]).origin * Vector3(0, 1, 1)


func _turn(bone: String, x: float) -> void:
	_bones.set_bone_pose_rotation(_joint[bone], Quaternion(Vector3.RIGHT, x))


## The whole bird tips over its hips to reach the ground, legs staying put.
func _pose(go: float, peck: float, delta: float) -> void:
	_bow = lerpf(_bow, peck, 1.0 - exp(-16.0 * delta))
	var tip := -_bow * 0.85
	_turn("body", tip)
	_bones.set_bone_pose_position(_joint["body"], _hips - Quaternion(Vector3.RIGHT, tip) * _hips + Vector3.UP * absf(cos(_gait)) * 0.008 * go)
	_turn("leg_0", sin(_gait) * 0.6 * go - tip)
	_turn("leg_1", -sin(_gait) * 0.6 * go - tip)
	var nod := sin(_gait * 2.0) * 0.16 * go
	_turn("neck_a", -_bow * 0.55 - nod)
	_turn("neck_b", -_bow * 0.45)
	_turn("head", -_bow * 0.40 + nod)


var _owed := 0.0
var _skips := randi() % 6


func _process(delta: float) -> void:
	_owed += delta
	_skips += 1
	if _skips < Heed.every(global_position, get_viewport().get_camera_3d()):
		return
	delta = minf(_owed, 0.4)
	_owed = 0.0
	_skips = 0
	_t += delta
	_call -= delta
	var here := Vector2(position.x, position.z)
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if _call <= 0.0:
		_call = randf_range(9.0, 26.0)
		var dawn := GameClock.time_of_day > 0.24 and GameClock.time_of_day < 0.34
		if GameClock.get_period() != "night" or dawn:
			Sound.play_at("crow" if cock and (dawn or randf() < 0.25) else "chick" if chick else "cluck%d" % (randi() % 2), global_position, -4.0 if not cock else -1.0)
	var pace := 0.45
	if hero:
		var off := here - Vector2(hero.global_position.x, hero.global_position.z)
		# Boots running at them send them off; a quiet walker may come close.
		if off.length() < (2.0 if hero.velocity.length() > 3.0 else 0.75) and not Indoors.holds(hero.global_position):
			_rest = 0.0
			_to = _keep_in(here + off.normalized() * 1.8)
			pace = 2.6
	var moving := _rest <= 0.0 and here.distance_to(_to) > 0.08
	if moving:
		var d := here.direction_to(_to)
		_speed = move_toward(_speed, pace, delta * 9.0)
		var next := here + d * minf(_speed * delta, here.distance_to(_to))
		for w: Vector3 in walls:
			var out := next - Vector2(w.x, w.y)
			if out.length() < w.z:
				next = Vector2(w.x, w.y) + out.normalized() * w.z
				_rest = 0.4 if pace < 1.0 else 0.0
		here = next
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-9.0 * delta))
	else:
		_speed = move_toward(_speed, 0.0, delta * 6.0)
		_rest -= delta
		if _rest <= 0.0:
			_rest = randf_range(1.5, 6.0)
			_to = _keep_in(home + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * roam)
			if randf() < 0.75:
				_rest = 0.0 if here.distance_to(_to) > 0.3 else 1.0
	if moving and here.distance_to(_to) <= 0.08:
		_rest = randf_range(2.0, 7.0)
	position = Vector3(here.x, _terrain.get_height(here.x, here.y), here.y)
	_gait += delta * _speed * 17.0
	var go := clampf(_speed / 0.4, 0.0, 1.0)
	if _bones:
		var feeds := go < 0.2 and fmod(_t, 5.2) > 1.6
		_pose(go, (0.78 + 0.22 * signf(sin(_t * 11.0))) if feeds else 0.0, delta)
		return
	_legs[0].rotation.x = sin(_gait) * 0.7 * go
	_legs[1].rotation.x = -sin(_gait) * 0.7 * go
	_body.position.y = 0.19 + absf(cos(_gait)) * 0.008 * go
	# The head stays behind, then catches up; standing, it goes down to peck.
	var busy := go < 0.2 and fmod(_t, 5.2) > 1.6
	var peck := (0.75 + 0.25 * signf(sin(_t * 11.0))) if busy else 0.0
	var ease := 1.0 - exp(-16.0 * delta)
	_neck.rotation.x = lerpf(_neck.rotation.x, -peck * 1.95, ease)
	_neck.position.z = lerpf(_neck.position.z, -0.095 - peck * 0.03 + sin(_gait * 2.0) * 0.018 * go, ease)
	_body.rotation.x = lerpf(_body.rotation.x, -peck * 0.38, ease)
	for leg in _legs:
		if go < 0.2:
			leg.rotation.x = -_body.rotation.x


func _keep_in(p: Vector2) -> Vector2:
	var off := p - home
	return home + off.limit_length(roam)
