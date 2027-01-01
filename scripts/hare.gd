class_name Hare
extends Deer

## Mountain hare: small, quick and gone in a heartbeat. White in winter.

## The rump sinks on folded hind legs; how much the chest lifts with it.
const REST := 0.36
## The soles are turned this much when they lie flat.
const SOLE := 0.44

var _skin := Beast.new()
var _tilt := REST
var _sink := 0.01
var _hock := Vector3.ZERO


func _stature(_male: bool) -> float:
	chest = 0.24
	amble = 0.9
	dash = 11.5
	ears = 0.62
	voice = ""
	hoofed = false
	shy = 30.0
	return 1.25


func _build() -> void:
	add_child(_body)
	var tone := randf_range(0.92, 1.06)
	_skin.wear(self, "hare", Color(1.08, 0.98, 0.86) * tone, null, null, 1.0 if GameClock.is_winter() else 0.0)
	_hock = Beast.at("hare", "hock_2")


## Hops: gathers the hind legs under, then stretches out in the air. At rest it
## sits back on its heels.
func _move_limbs(delta: float) -> void:
	var ease := 1.0 - exp(-12.0 * delta)
	var go := smoothstep(0.1, 0.7, _speed)
	var fast := smoothstep(2.0, 7.0, _speed)
	_gait += delta * lerpf(9.0, 20.0, fast) * go
	var up := state == State.ALERT
	var nibble := state == State.GRAZE and fmod(_t, 7.0) > 2.5
	_tilt = lerpf(_tilt, 0.52 if up else (0.10 if nibble else REST), ease * 0.35)
	_sink = lerpf(_sink, 0.0 if up else (0.075 if nibble else 0.012), ease * 0.35)
	var air := maxf(sin(_gait), 0.0) * go
	var still := 1.0 - go
	var front: Vector3 = _legs[0][0].position
	_body.rotation.x = cos(_gait) * 0.30 * go * lerpf(0.6, 1.0, fast) + _tilt * still
	_body.position.y = air * lerpf(0.05, 0.20, fast) - (absf(front.z) * sin(_tilt) + _sink) * still - 0.03 * go
	# Front legs stay under the chest, a little bent when it is low.
	var bend := acos(clampf(1.0 - _sink / front.y, -1.0, 1.0))
	_legs[0][0].rotation.x = sin(_gait + 0.5) * 0.9 * go + (bend - _tilt) * still
	_legs[1][0].rotation.x = sin(_gait + 0.2) * 0.9 * go + (bend - _tilt) * still
	var fold := _sit()
	for i in 4:
		if i < 2:
			_legs[i][1].rotation.x = -maxf(cos(_gait), 0.0) * 0.7 * go - 2.0 * bend * still
		else:
			_legs[i][0].rotation.x = -sin(_gait) * 1.0 * go + fold.x * still
			_legs[i][1].rotation.x = air * 0.9 + fold.y * still
	_skin.hock_bend = (SOLE - _tilt - fold.x) * still
	_neck.rotation.x = lerpf(_neck.rotation.x, -1.15 + sin(_t * 9.0) * 0.05 if nibble and go < 0.5 else (0.0 if up else (-_tilt * 0.6 * still - 0.15 * fast)), ease * 0.4)
	_head.rotation.x = lerpf(_head.rotation.x, -0.15 if nibble and go < 0.5 else (-_tilt * 0.7 * still), ease * 0.4)
	for i in 2:
		# Ears up to listen, flat when running.
		_ears[i].rotation.x = lerpf(_ears[i].rotation.x, 0.0 if up else (1.05 if fast > 0.3 else (0.55 if nibble else 0.22) + sin(_t * 1.3 + i * 2.0) * 0.15), ease)


## Turns of thigh and shin that set the heel on the ground below the rump.
func _sit() -> Vector2:
	var hip: Vector3 = _legs[2][0].position
	var thigh: Vector3 = _legs[2][1].position
	var shin: Vector3 = _hock - hip - thigh
	var drop: float = absf(_legs[0][0].position.z) * sin(_tilt) + _sink
	var heel := (Vector3(0, 0.030 + drop, _hock.z - 0.005)).rotated(Vector3.RIGHT, -_tilt) - hip
	var a := Vector2(thigh.y, thigh.z)
	var b := Vector2(shin.y, shin.z)
	var to := Vector2(heel.y, heel.z)
	var far := clampf(to.length(), absf(a.length() - b.length()) + 0.002, a.length() + b.length() - 0.002)
	# The knee points forward.
	var open := acos(clampf((a.length_squared() + far * far - b.length_squared()) / (2.0 * a.length() * far), -1.0, 1.0))
	var turn := to.angle() + open - a.angle()
	var knee := a.rotated(turn)
	return Vector2(wrapf(turn, -PI, PI), wrapf((to.normalized() * far - knee).angle() - b.angle() - turn, -PI, PI))


func struck(a: Vector3, b: Vector3, ease: float) -> String:
	if state == State.DOWN:
		return ""
	var c := _body.global_transform * Vector3(0, 0.25, 0.02)
	return "heart" if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < 0.17 + ease else ""


func shot(_where: String, _power: float, from: Vector3) -> void:
	super.shot("heart", 1.0, from)


func _collapse(delta: float) -> void:
	_fall = minf(_fall + delta * 2.5, 1.0)
	position.y = _terrain.get_height(position.x, position.z)
	_body.rotation = Vector3(0, 0, _side * _fall * 1.45)
	_body.position = Vector3(_side * _fall * 0.24, _fall * 0.03, 0)
	# Limbs go slack.
	var ease := 1.0 - exp(-9.0 * delta)
	for i in 4:
		_legs[i][0].rotation.x = lerpf(_legs[i][0].rotation.x, 0.25 if i < 2 else -0.35, ease)
		_legs[i][1].rotation.x = lerpf(_legs[i][1].rotation.x, -0.2 if i < 2 else 0.1, ease)
	_neck.rotation.x = lerpf(_neck.rotation.x, 0.1, ease)
	_skin.hock_bend = lerpf(_skin.hock_bend, 0.0, ease)
	if _fall >= 1.0:
		set_process(false)


## Held across the jaws by the back, limp; laid on its side again when let go.
func hang(held: bool) -> void:
	_body.rotation.z = 0.0 if held else _side * 1.45
	_body.position = Vector3(0, -0.24, -0.02) if held else Vector3(_side * 0.24, 0.03, 0)
	_neck.rotation.x = -0.9 if held else 0.1
