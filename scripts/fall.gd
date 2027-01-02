class_name Fall

## A body that has nothing left to hold it up. Fifteen points tied together
## the way bones are, pulled down by their own weight and pushed by the blow
## that ended it, so nobody falls the same way twice. The rig asks for a step
## every frame and lays the skeleton over the points.

const PARTS := ["pelvis", "spine_03", "Head", "thigh_l", "thigh_r", "upperarm_l", "upperarm_r", "calf_l", "calf_r", "foot_l", "foot_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]
const THICK := [0.115, 0.13, 0.10, 0.10, 0.10, 0.11, 0.11, 0.065, 0.065, 0.055, 0.055, 0.05, 0.05, 0.04, 0.04]
## How much each point weighs against the others.
const LIGHT := [0.5, 0.5, 0.9, 0.6, 0.6, 0.7, 0.7, 1.0, 1.0, 1.1, 1.1, 1.2, 1.2, 1.4, 1.4]
## The trunk keeps its shape; the rest hangs on it.
const TRUNK := [[0, 1], [0, 3], [0, 4], [3, 4], [1, 5], [1, 6], [5, 6], [0, 5], [0, 6], [1, 3], [1, 4], [3, 5], [4, 6], [3, 6], [4, 5]]
const RODS := [[3, 7], [7, 9], [4, 8], [8, 10], [5, 11], [11, 13], [6, 12], [12, 14], [1, 2]]

static var busy := 0

var done := false
var _skeleton: Skeleton3D
var _ids: Array[int] = []
var _p := PackedVector3Array()
var _old := PackedVector3Array()
var _len := {}
var _from: Array[Quaternion] = []
var _hips := Quaternion.IDENTITY
var _chest := Quaternion.IDENTITY
var _hip_off := Vector3.ZERO
var _spine: Array[int] = []
var _ground: Callable
var _wall := Plane()
var _has_wall := false
var _time := 0.0
var _still := 0.0
var _scale := 1.0
## Which knee gives first, and how long the legs still try.
var _weak := 0
var _hold := 0.3
var _landed := false
var _counted := false
var thud: Callable


## `push` is the speed the body is already moving at, `blow` what the last
## stroke adds at `high` metres above the feet.
func _init(skeleton: Skeleton3D, push: Vector3, blow: Vector3, high: float, ground: Callable) -> void:
	_skeleton = skeleton
	_ground = ground
	_scale = skeleton.global_basis.get_scale().y
	var world := skeleton.global_transform
	var feet := world.origin.y
	for name: String in PARTS:
		_ids.append(skeleton.find_bone(name))
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		_spine.append(skeleton.find_bone(b))
	for i in PARTS.size():
		var at := world * skeleton.get_bone_global_pose(_ids[i]).origin
		if i == 2:
			at = world * (skeleton.get_bone_global_pose(_ids[2]) * Vector3(0, 0.10, 0))
		_p.append(at)
	for pair: Array in TRUNK + RODS:
		_len[pair] = _p[pair[0]].distance_to(_p[pair[1]])
	_hips = _frame(_p[4] - _p[3], _p[1] - _p[0]).inverse() * (world.basis.orthonormalized() * skeleton.get_bone_global_pose(_ids[0]).basis.orthonormalized()).get_rotation_quaternion()
	_chest = _frame(_p[6] - _p[5], _p[1] - _p[0]).inverse() * (world.basis.orthonormalized() * skeleton.get_bone_global_pose(_ids[1]).basis.orthonormalized()).get_rotation_quaternion()
	_weak = randi() % 2
	_hold = randf_range(0.10, 0.42)
	var turn := randf_range(-1.1, 1.1)
	var middle := _p[0]
	_old.resize(_p.size())
	for i in _p.size():
		var near := exp(-pow((_p[i].y - feet - high) / 0.42, 2.0))
		var v := push * 0.8 + blow * near
		# The blow is never quite in the middle: it turns him round.
		v += Vector3.UP.cross((_p[i] - middle) * Vector3(1, 0, 1)) * turn * 3.0
		_old[i] = _p[i] - v / 60.0
	busy += 1
	_counted = true


## A wall close behind: he slides down it instead of through it.
func against(at: Vector3, normal: Vector3) -> void:
	_wall = Plane(normal, at)
	_has_wall = true


func _frame(across: Vector3, up: Vector3) -> Quaternion:
	up = up.normalized()
	across = (across - up * across.dot(up)).normalized()
	return Basis(across, up, across.cross(up)).get_rotation_quaternion()


func _tie(a: int, b: int, want: float, firm: float) -> void:
	var d := _p[b] - _p[a]
	var long := d.length()
	if long < 0.0001:
		return
	var share: Vector3 = d * ((long - want) / long * firm / (LIGHT[a] + LIGHT[b]))
	_p[a] += share * LIGHT[a]
	_p[b] -= share * LIGHT[b]


## Never closer than `least`.
func _apart(a: int, b: int, least: float) -> void:
	if _p[a].distance_squared_to(_p[b]) < least * least:
		_tie(a, b, least, 0.8)


func step(delta: float) -> void:
	_time += delta
	var h := clampf(delta, 0.008, 0.034)
	var fell := Vector3(0, -9.8 * h * h, 0)
	var moved := 0.0
	var ratio := h * 60.0
	for i in _p.size():
		var v := (_p[i] - _old[i]) * (0.992 if _time < 0.8 else 0.965)
		v = v.limit_length(0.16 * ratio)
		_old[i] = _p[i]
		_p[i] += v + fell
		moved = maxf(moved, v.length() / h)
	var legs := clampf(1.0 - _time / _hold, 0.0, 1.0)
	for go in 5:
		for pair: Array in TRUNK:
			_tie(pair[0], pair[1], _len[pair], 0.55 if pair[0] == 0 and pair[1] > 4 else 0.95)
		for pair: Array in RODS:
			_tie(pair[0], pair[1], _len[pair], 1.0)
		for s in 2:
			var hip := 3 + s
			var knee := 7 + s
			var foot := 9 + s
			var leg: float = _len[RODS[s * 2]] + _len[RODS[s * 2 + 1]]
			# What strength is left goes out of one leg before the other.
			_apart(hip, foot, leg * lerpf(0.42, 0.97, legs * (0.35 if s == _weak else 1.0)))
			_apart(5 + s, 13 + s, 0.24 * _scale)
			# Knees bend one way only, elbows the other.
			_hinge(hip, knee, foot, 1.0)
			_hinge(5 + s, 11 + s, 13 + s, -1.0)
			_apart(13 + s, 0, 0.20 * _scale)
			_apart(11 + s, 0, 0.17 * _scale)
			_apart(11 + s, 1, 0.20 * _scale)
			_apart(7 + s, 1, 0.34 * _scale)
			_apart(2, 5 + s, 0.20 * _scale)
		_apart(2, 0, _len[TRUNK[0]] + 0.02)
		_apart(7, 8, 0.15 * _scale)
		_apart(9, 10, 0.13 * _scale)
		_apart(7, 10, 0.12 * _scale)
		_apart(8, 9, 0.12 * _scale)
		for i in _p.size():
			var low: float = _ground.call(_p[i]) + THICK[i] * _scale
			if _p[i].y < low:
				_p[i].y = low
				# Grass and cloth hold on to each other.
				var slip := (_p[i] - _old[i]) * Vector3(1, 0, 1)
				_old[i] += slip * 0.16
				_old[i].y = lerpf(_old[i].y, _p[i].y, 0.6)
				if not _landed and i < 2:
					_landed = true
					if thud.is_valid():
						thud.call(_p[i])
			if _has_wall:
				var into: float = _wall.distance_to(_p[i]) - THICK[i] * _scale
				if into < 0.0 and into > -0.9:
					_p[i] -= _wall.normal * into
	_still = _still + delta if moved < 0.22 else 0.0
	_lay()
	if (_landed and _still > 0.35) or _time > 4.5:
		finish()


func finish() -> void:
	done = true
	release()


func release() -> void:
	if _counted:
		_counted = false
		busy -= 1


## Pushes a joint back when it has bent the wrong way.
func _hinge(a: int, b: int, c: int, side: float) -> void:
	var fore := (_p[4] - _p[3]).cross(_p[1] - _p[0]).normalized() * side
	var line := (_p[c] - _p[a])
	if line.length_squared() < 0.0001:
		return
	var n := line.normalized()
	fore = fore - n * fore.dot(n)
	if fore.length_squared() < 0.01:
		return
	fore = fore.normalized()
	var off := (_p[b] - _p[a].lerp(_p[c], 0.5)).dot(fore)
	if off < 0.015:
		var fix := fore * (0.015 - off) * 0.5
		_p[b] += fix
		_p[a] -= fix * 0.4
		_p[c] -= fix * 0.4


func _turn(bone: int, q: Quaternion) -> void:
	var up := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var mine := _skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(bone, (up.inverse() * q * mine).normalized())


## Skeleton over points.
func _lay() -> void:
	var world := _skeleton.global_transform
	var back := world.affine_inverse()
	var turn := world.basis.orthonormalized().get_rotation_quaternion().inverse()
	var root := _ids[0]
	var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(root)) if _skeleton.get_bone_parent(root) >= 0 else Transform3D.IDENTITY
	_skeleton.set_bone_pose_position(root, above.affine_inverse() * (back * _p[0]))
	var hips := turn * _frame(_p[4] - _p[3], _p[1] - _p[0]) * _hips
	_skeleton.set_bone_pose_rotation(root, (above.basis.get_rotation_quaternion().inverse() * hips).normalized())
	# The twist between hips and shoulders is shared out along the back.
	var chest := turn * _frame(_p[6] - _p[5], _p[1] - _p[0]) * _chest
	for i in 3:
		var now := _skeleton.get_bone_global_pose(_spine[2]).basis.get_rotation_quaternion()
		_turn(_spine[i], Quaternion.IDENTITY.slerp(chest * now.inverse(), 1.0 / (3 - i)))
	var neck := _skeleton.get_bone_parent(_ids[2])
	_aim(neck, _skeleton.get_bone_global_pose(_ids[2]) * Vector3(0, 0.10, 0), back * _p[2])
	for s in 2:
		for l: Array in [[3 + s, 7 + s], [7 + s, 9 + s], [5 + s, 11 + s], [11 + s, 13 + s]]:
			_aim(_ids[l[0]], _skeleton.get_bone_global_pose(_ids[l[1]]).origin, back * _p[l[1]])


func _aim(bone: int, tip: Vector3, want: Vector3) -> void:
	var from := _skeleton.get_bone_global_pose(bone).origin
	var a := (tip - from).normalized()
	var b := (want - from).normalized()
	if a.dot(b) > -0.999:
		_turn(bone, Quaternion(a, b))


## Where the chest lies.
func middle() -> Vector3:
	return _p[1]
