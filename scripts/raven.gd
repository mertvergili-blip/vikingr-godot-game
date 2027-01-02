class_name Raven
extends Node3D

## Comes to what lies dead. Four of them circle over it, so that a kill can be
## seen from afar; then they drop down, hop about it and pull. Anybody near
## sends them up again.

enum { ALOFT, DOWN, FEED, UP }

var feast: Node3D
var rank := 0
var _mode := ALOFT
var _t := randf() * 9.0
var _clock := 0.0
var _vel := Vector3.ZERO
var _spot := Vector3.ZERO
var _hop := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _spread := 1.0
var _peck := 0.0
var _body := Node3D.new()
var _folded: MeshInstance3D
var _wings: Array[Node3D] = []

static var _meshes: Array = []


func _ready() -> void:
	add_to_group("raven")
	if _meshes.is_empty():
		_model()
	add_child(_body)
	_body.add_child(Mats.instance(_meshes[0]))
	_folded = Mats.instance(_meshes[1], false)
	_body.add_child(_folded)
	for s: float in [-1.0, 1.0]:
		var root := Node3D.new()
		root.position = Vector3(s * 0.045, 0.035, -0.06)
		var arm := Mats.instance(_meshes[2 if s < 0.0 else 3], false)
		root.add_child(arm)
		var hand := Node3D.new()
		hand.position = Vector3(s * 0.24, 0, 0)
		hand.add_child(Mats.instance(_meshes[4 if s < 0.0 else 5], false))
		root.add_child(hand)
		_body.add_child(root)
		_wings.append(root)
		_wings.append(hand)
	_clock = 9.0 + rank * 3.5
	global_position = feast.global_position + Vector3(cos(rank * 1.6), 0, sin(rank * 1.6)) * 60.0 + Vector3.UP * 24.0


static func _model() -> void:
	var coat := Mats.flat(Color(0.045, 0.047, 0.060), 0.38)
	var horn := Mats.flat(Color(0.03, 0.03, 0.035), 0.3)
	var kit := MeshKit.new()
	kit.tube(coat, [Vector3(0, 0.060, -0.190), Vector3(0, 0.068, -0.170), Vector3(0, 0.064, -0.130), Vector3(0, 0.040, -0.080), Vector3(0, 0.010, -0.010), Vector3(0, 0.0, 0.070), Vector3(0, 0.010, 0.140), Vector3(0, 0.016, 0.175)], [0.012, 0.032, 0.038, 0.046, 0.070, 0.064, 0.036, 0.016], 12)
	# A heavy bill and the beard at the throat.
	kit.tube(horn, [Vector3(0, 0.066, -0.190), Vector3(0, 0.066, -0.225), Vector3(0, 0.056, -0.262)], [0.0155, 0.012, 0.002], 8)
	kit.tube(coat, [Vector3(0, 0.040, -0.150), Vector3(0, 0.022, -0.125), Vector3(0, 0.012, -0.095)], [0.014, 0.022, 0.010], 7)
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.flat(Color(0.30, 0.26, 0.22), 0.1), [Vector3(s * 0.026, 0.074, -0.178), Vector3(s * 0.032, 0.074, -0.179)], [0.005, 0.003], 6)
		kit.tube(horn, [Vector3(s * 0.028, -0.045, 0.01), Vector3(s * 0.030, -0.085, 0.02), Vector3(s * 0.030, -0.130, 0.0)], [0.016, 0.008, 0.006], 6)
		for toe: Vector3 in [Vector3(0.016, 0, -0.045), Vector3(-0.016, 0, -0.045), Vector3(0, 0, -0.050), Vector3(0, 0, 0.035)]:
			kit.tube(horn, [Vector3(s * 0.030, -0.128, 0.0), Vector3(s * 0.030, -0.132, 0.0) + toe], [0.005, 0.002], 5)
	# Wedge tail.
	for i in 7:
		var a := (i - 3) * 0.10
		_quill(kit, coat, Vector3((i - 3) * 0.006, 0.016 - absi(i - 3) * 0.002, 0.15), Vector3(sin(a), -0.08, cos(a)), 0.19 - absi(i - 3) * 0.018, 0.036)
	_meshes.append(kit.commit())
	var rest := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		for i in 5:
			_quill(rest, coat, Vector3(s * (0.052 + 0.010 * sin(i * 0.8)), 0.040 - i * 0.014, -0.085 + i * 0.012), Vector3(-s * 0.10, 0.02 + i * 0.01, 1.0), 0.33 - i * 0.045, 0.062, s * 1.1)
	_meshes.append(rest.commit())
	for part in 2:
		for s: float in [-1.0, 1.0]:
			var w := MeshKit.new()
			if part == 0:
				w.tube(coat, [Vector3(0, 0, 0), Vector3(s * 0.12, 0.006, -0.03), Vector3(s * 0.25, 0, 0)], [0.022, 0.016, 0.011], 7)
				for i in 8:
					_quill(w, coat, Vector3(s * 0.25 * i / 7.0, 0.002, -0.02), Vector3(s * 0.05, 0, 1.0), 0.20, 0.050)
			else:
				w.tube(coat, [Vector3(0, 0, 0), Vector3(s * 0.10, 0, -0.01)], [0.011, 0.006], 6)
				for i in 8:
					var a := lerpf(0.10, 1.25, i / 7.0)
					# Fingered tips.
					_quill(w, coat, Vector3(s * 0.10 * i / 7.0, 0.001 * i, -0.01), Vector3(s * sin(a), 0, cos(a)), lerpf(0.21, 0.31, sin(i / 7.0 * 2.2)), 0.040)
			_meshes.append(w.commit())


static func _quill(kit: MeshKit, m: Material, root: Vector3, along: Vector3, long: float, wide: float, lean := 0.0) -> void:
	along = along.normalized()
	var across := along.cross(Vector3.UP).normalized().rotated(along, lean) * wide * 0.5
	var tip := root + along * long
	var n := across.cross(along).normalized()
	for side: float in [1.0, -1.0]:
		var p := [root - across * 0.5, root + across * 0.5, tip + across * 0.45, tip - across * 0.45]
		if side < 0.0:
			p.reverse()
		kit.quad(m, p, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Color.WHITE, n * side)


func _process(delta: float) -> void:
	_t += delta
	_clock -= delta
	var gone := not is_instance_valid(feast) or feast.is_queued_for_deletion()
	var cam := get_viewport().get_camera_3d()
	if cam:
		visible = cam.global_position.distance_to(global_position) < 130.0
	match _mode:
		ALOFT:
			if gone:
				_mode = UP
				return
			var a := _t * 0.55 + rank * 1.57
			var ring := feast.global_position + Vector3(cos(a) * (6.0 + rank * 1.3), 9.0 + rank * 1.4 + sin(_t * 0.4), sin(a) * (6.0 + rank * 1.3))
			_fly(ring, 8.5, delta)
			if _clock <= 0.0:
				_clock = 2.0
				if not _disturbed(11.0):
					var side := rank * 1.57 + randf_range(-0.4, 0.4)
					_spot = feast.global_position + Vector3(cos(side), 0, sin(side)) * randf_range(0.75, 1.25)
					_spot.y = _ground(_spot)
					_mode = DOWN
		DOWN:
			_fly(_spot, 5.5, delta)
			if global_position.distance_to(_spot + Vector3.UP * 0.135) < 0.35:
				_mode = FEED
				_from = _spot
				_to = _spot
				_hop = 1.0
				_clock = randf_range(1.0, 3.0)
				Sound.play_at("flap", global_position, -18.0)
		FEED:
			if gone or _disturbed(6.0):
				_mode = UP
				_clock = randf_range(9.0, 15.0)
				_vel = Vector3(randf_range(-1, 1), 3.0, randf_range(-1, 1))
				Sound.play_at("flap", global_position, -8.0)
				return
			_eat(delta)
		UP:
			var off := Vector3(cos(rank * 1.57 + 0.5), 0.55, sin(rank * 1.57 + 0.5))
			_fly(global_position + off * 12.0, 9.0, delta)
			if _clock <= 0.0:
				if gone:
					if cam == null or cam.global_position.distance_to(global_position) > 60.0:
						queue_free()
				else:
					_mode = ALOFT
					_clock = randf_range(4.0, 9.0)
	var open := 0.0 if _mode == FEED and _hop >= 1.0 else 1.0
	_spread = move_toward(_spread, open, delta * 5.0)
	_folded.visible = _spread < 0.35
	for w in _wings:
		w.visible = _spread >= 0.35


func _ground(p: Vector3) -> float:
	return (get_parent() as Hunt)._terrain.get_height(p.x, p.z)


func _disturbed(near: float) -> bool:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero and hero.global_position.distance_to(feast.global_position) < near * (0.6 if hero.sneaking else 1.0):
		return true
	return get_tree().get_nodes_in_group("beast").any(func(b: Node3D) -> bool: return b.is_alive() and b.global_position.distance_to(feast.global_position) < 4.0)


## Beats when it climbs, glides when it sinks.
func _fly(to: Vector3, pace: float, delta: float) -> void:
	var want := (to + Vector3.UP * 0.135 - global_position)
	var near := want.length()
	want = want.normalized() * minf(pace, near * 2.2 + 0.6)
	_vel = _vel.lerp(want, 1.0 - exp(-2.2 * delta))
	global_position += _vel * delta
	var flat := Vector2(_vel.x, _vel.z)
	if flat.length() > 0.4:
		var yaw := atan2(-flat.x, -flat.y)
		var turn := wrapf(yaw - rotation.y, -PI, PI)
		rotation.y += turn * (1.0 - exp(-5.0 * delta))
		_body.rotation.z = lerpf(_body.rotation.z, clampf(turn * 1.4, -0.6, 0.6), 1.0 - exp(-4.0 * delta))
	_body.rotation.x = lerpf(_body.rotation.x, clampf(_vel.y * 0.10, -0.5, 0.6), 1.0 - exp(-5.0 * delta))
	var work := clampf(0.25 + _vel.y * 0.35 + (0.9 if _mode == UP else 0.0) + (0.8 if _mode == DOWN and near < 2.5 else 0.0), 0.0, 1.0)
	if fmod(_t, 4.0) < 1.3:
		work = maxf(work, 0.7)
	var beat := sin(_t * 15.0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_wings[i * 2].rotation.z = s * (0.14 + beat * 0.62 * work)
		_wings[i * 2 + 1].rotation.z = s * (-0.05 + sin(_t * 15.0 - 0.9) * 0.45 * work)


func _eat(delta: float) -> void:
	_body.rotation.z = lerpf(_body.rotation.z, 0.0, 0.2)
	var to := feast.global_position - global_position
	if _hop < 1.0:
		_hop = minf(_hop + delta * 3.4, 1.0)
		var p := _from.lerp(_to, _hop)
		p.y = lerpf(_from.y, _to.y, _hop) + 0.135 + sin(_hop * PI) * 0.13
		global_position = p
	else:
		global_position = _to + Vector3.UP * 0.135
		if _clock <= 0.0:
			_clock = randf_range(1.2, 4.5)
			if randf() < 0.45:
				var side := atan2(-to.z, -to.x) + randf_range(-0.6, 0.6)
				_from = _to
				_to = feast.global_position + Vector3(cos(side), 0, sin(side)) * randf_range(0.65, 1.5)
				_to.y = _ground(_to)
				_hop = 0.0
			else:
				_peck = 1.0
	var face := atan2(-to.x, -to.z) + sin(_t * 0.7 + rank) * 0.5
	rotation.y = lerp_angle(rotation.y, face, 1.0 - exp(-6.0 * delta))
	_peck = move_toward(_peck, 0.0, delta * 0.55)
	var down := sin(_peck * PI)
	# Head down, tail up, and a tug.
	_body.rotation.x = lerpf(_body.rotation.x, 0.28 - down * 0.95 + (sin(_t * 19.0) * 0.07 * down), 1.0 - exp(-14.0 * delta))
