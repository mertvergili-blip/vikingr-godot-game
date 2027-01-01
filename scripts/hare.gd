class_name Hare
extends Deer

## Mountain hare: small, quick and gone in a heartbeat. White in winter.


func _stature(_male: bool) -> float:
	leg = 0.16
	chest = 0.16
	amble = 0.9
	dash = 11.5
	ears = 0.62
	voice = ""
	hoofed = false
	shaggy = true
	shy = 30.0
	return 1.25


func _build() -> void:
	var white := GameClock.is_winter()
	var sock := Color(0.80, 0.79, 0.76) if white else Color(0.60, 0.50, 0.38)
	var back := Color(0.86, 0.85, 0.82) if white else Color(0.50, 0.44, 0.36)
	var belly := Color(0.95, 0.94, 0.92) if white else Color(0.74, 0.66, 0.55)
	add_child(_body)
	var trunk := [
		[Vector3(0, 0.15, 0.215), 0.01, 0.01], [Vector3(0, 0.15, 0.20), 0.050, 0.060], [Vector3(0, 0.155, 0.13), 0.082, 0.095], [Vector3(0, 0.155, 0.04), 0.080, 0.092],
		[Vector3(0, 0.15, -0.06), 0.064, 0.074], [Vector3(0, 0.165, -0.13), 0.046, 0.058], [Vector3(0, 0.185, -0.165), 0.01, 0.01]]
	_body.add_child(_mesh(trunk, back, belly, 14))
	_body.add_child(Predator._shag(trunk.slice(1, 6), 110, 0.055, back, belly, Vector3(0, 0, 1)))
	_body.add_child(_mesh([[Vector3(0, 0.17, 0.205), 0.02, 0.02], [Vector3(0, 0.185, 0.235), 0.032, 0.032], [Vector3(0, 0.20, 0.265), 0.005, 0.005]], Color(0.9, 0.88, 0.84), Color(0.95, 0.94, 0.92), 8))
	_neck.position = Vector3(0, 0.185, -0.12)
	_body.add_child(_neck)
	_head.position = Vector3(0, 0.05, -0.045)
	_neck.add_child(_head)
	_head.add_child(_mesh([[Vector3(0, -0.02, 0.055), 0.01, 0.01], [Vector3(0, -0.01, 0.04), 0.040, 0.044], [Vector3(0, 0.005, 0.0), 0.043, 0.048], [Vector3(0, -0.006, -0.045), 0.031, 0.036], [Vector3(0, -0.018, -0.078), 0.016, 0.018], [Vector3(0, -0.020, -0.088), 0.003, 0.003]], back, belly, 10))
	var kit := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.flat(Color(0.02, 0.015, 0.012), 0.9), [Vector3(s * 0.033, 0.016, -0.022), Vector3(s * 0.041, 0.016, -0.023), Vector3(s * 0.043, 0.016, -0.0235)], [0.011, 0.009, 0.002], 8)
	kit.box(Mats.flat(Color(0.30, 0.17, 0.15)), Transform3D(Basis(), Vector3(0, -0.014, -0.087)), Vector3(0.010, 0.008, 0.006))
	_head.add_child(Mats.instance(kit.commit()))
	for s: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(s * 0.018, 0.045, 0.012)
		ear.rotation = Vector3(-0.35, 0, -s * 0.16)
		ear.add_child(_mesh([[Vector3.ZERO, 0.010, 0.008], [Vector3(0, 0.05, 0), 0.018, 0.007], [Vector3(0, 0.10, 0.004), 0.015, 0.006], [Vector3(0, 0.135, 0.008), 0.004, 0.003]], back.darkened(0.1), back.lerp(Color(0.72, 0.5, 0.42), 0.35), 8))
		ear.add_child(_mesh([[Vector3(0, 0.118, 0.005), 0.012, 0.0065], [Vector3(0, 0.137, 0.008), 0.0045, 0.0035]], Color(0.08, 0.06, 0.05), Color(0.08, 0.06, 0.05), 7))
		_head.add_child(ear)
		_ears.append(ear)
	for front: bool in [true, false]:
		for s: float in [-1.0, 1.0]:
			var hip := Node3D.new()
			hip.position = Vector3(s * 0.035, 0.13, -0.10) if front else Vector3(s * 0.058, 0.15, 0.12)
			_body.add_child(hip)
			var knee := Node3D.new()
			if front:
				hip.add_child(_mesh([[Vector3(0, 0.02, 0), 0.016, 0.022], [Vector3(0, -0.06, 0.004), 0.012, 0.014]], back, belly, 7))
				knee.position = Vector3(0, -0.06, 0)
				knee.add_child(_mesh([[Vector3(0, 0.01, 0), 0.012, 0.014], [Vector3(0, -0.055, -0.004), 0.010, 0.012], [Vector3(0, -0.07, -0.016), 0.011, 0.012], [Vector3(0, -0.072, -0.034), 0.003, 0.004]], sock, sock, 7))
			else:
				hip.add_child(_mesh([[Vector3(0, 0.055, -0.01), 0.012, 0.02], [Vector3(0, 0.0, -0.015), 0.034, 0.066], [Vector3(0, -0.07, 0.0), 0.022, 0.040], [Vector3(0, -0.11, 0.03), 0.012, 0.016]], back, back, 9))
				knee.position = Vector3(0, -0.115, 0.045)
				knee.add_child(_mesh([[Vector3(0, 0.0, 0.01), 0.013, 0.014], [Vector3(0, -0.022, -0.05), 0.015, 0.013], [Vector3(0, -0.026, -0.10), 0.013, 0.011], [Vector3(0, -0.028, -0.12), 0.003, 0.004]], sock, sock, 7))
			hip.add_child(knee)
			_legs.append([hip, knee, 0.0, front])


## Hops: gathers the hind legs under, then stretches out in the air.
func _move_limbs(delta: float) -> void:
	var ease := 1.0 - exp(-12.0 * delta)
	var go := smoothstep(0.1, 0.7, _speed)
	var fast := smoothstep(2.0, 7.0, _speed)
	_gait += delta * lerpf(9.0, 20.0, fast) * go
	var air := maxf(sin(_gait), 0.0) * go
	_body.position.y = air * lerpf(0.05, 0.24, fast)
	_body.rotation.x = cos(_gait) * 0.30 * go * lerpf(0.6, 1.0, fast)
	_legs[0][0].rotation.x = sin(_gait + 0.5) * 0.9 * go
	_legs[1][0].rotation.x = sin(_gait + 0.2) * 0.9 * go
	for i in [2, 3]:
		_legs[i][0].rotation.x = -sin(_gait) * 1.1 * go
		_legs[i][1].rotation.x = air * 1.0
	var up := state == State.ALERT
	var nibble := state == State.GRAZE and fmod(_t, 7.0) > 2.5
	_neck.rotation.x = lerpf(_neck.rotation.x, -0.55 + sin(_t * 9.0) * 0.05 if nibble else (0.5 if up else 0.05), ease * 0.4)
	for i in 2:
		# Ears up to listen, flat when running.
		_ears[i].rotation.x = lerpf(_ears[i].rotation.x, 0.05 if up else (-1.15 if fast > 0.3 else -0.35 + sin(_t * 1.3 + i * 2.0) * 0.15), ease)


func struck(a: Vector3, b: Vector3, ease: float) -> String:
	if state == State.DOWN:
		return ""
	var c := _body.global_transform * Vector3(0, 0.16, 0.02)
	return "heart" if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < 0.17 + ease else ""


func shot(_where: String, _power: float, from: Vector3) -> void:
	super.shot("heart", 1.0, from)


func _collapse(delta: float) -> void:
	_fall = minf(_fall + delta * 2.5, 1.0)
	position.y = _terrain.get_height(position.x, position.z)
	_body.rotation = Vector3(0, 0, _side * _fall * 1.45)
	_body.position = Vector3(_side * _fall * 0.10, _fall * 0.05, 0)
	if _fall >= 1.0:
		set_process(false)
