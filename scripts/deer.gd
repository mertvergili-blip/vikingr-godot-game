class_name Deer
extends Node3D

## Red deer: grazes, listens, bolts. A clean hit drops it; a poor one sends it
## running with a trail of blood to follow.

signal bolted(from: Vector3)
signal fell(who: Deer)

enum State { GRAZE, WALK, ALERT, FLEE, DOWN }

const LEG := 0.84
## How far a careless hunter is noticed, by what they are doing.
const HEARS := {"run": 40.0, "walk": 30.0, "still": 19.0, "sneak": 12.0}

static var _coat: StandardMaterial3D

var stag := false
## What sets one kind of game apart from another.
var size := 1.0
var leg := LEG
var chest := 0.95
var amble := 1.05
var dash := 10.5
var ears := 1.0
var voice := "deer"
var hoofed := true
## Shaggy beasts: the skin takes the same tone as the hair on it.
var shaggy := false
## How close to the village fires it dares to come.
var shy := 33.0
## Turn of the neck and of the head when it feeds from the ground.
var browse := Vector2(-1.95, 0.72)
var coat_back := Color.WHITE
var coat_belly := Color.WHITE
var state := State.GRAZE
var home := Vector2.ZERO
var wounded := false
var arrows_in := 0

var _hunt: Node3D
var _terrain: Node
var _yaw := 0.0
var _speed := 0.0
var _goal := Vector2.ZERO
var _t := randf() * 9.0
var _wait := randf_range(2.0, 7.0)
var _notice := 0.0
var _flee := 0.0
var _heading := 0.0
var _steer := 0.0
var _gait := randf() * TAU
var _since_print := 0.0
var _fall := 0.0
var _side := 1.0
var _pitch := 0.0

var _body := Node3D.new()
var _neck := Node3D.new()
var _head := Node3D.new()
var _ears: Array[Node3D] = []
var _legs: Array = []


func setup(hunt: Node3D, terrain: Node, at: Vector2, male: bool) -> void:
	_hunt = hunt
	_terrain = terrain
	stag = male
	home = at
	_goal = at
	_yaw = randf() * TAU
	position = Vector3(at.x, terrain.get_height(at.x, at.y), at.y)
	rotation.y = _yaw
	size = _stature(male)
	_build()
	scale = Vector3.ONE * size


func _stature(male: bool) -> float:
	return 1.14 if male else 1.0


# --- The animal itself --------------------------------------------------

static func _fur() -> StandardMaterial3D:
	if _coat == null:
		_coat = StandardMaterial3D.new()
		_coat.vertex_color_use_as_albedo = true
		_coat.vertex_color_is_srgb = true
		_coat.albedo_texture = Mats.tex("fur.jpg")
		_coat.albedo_color = Color(1.3, 1.25, 1.2)
		# Short hair lying along the body.
		_coat.uv1_scale = Vector3(2.0, 1.6, 1.0)
		_coat.roughness = 0.95
		_coat.metallic_specular = 0.2
	return _coat


## Skin over oval rings: [centre, half width, half height].
func _loft(st: SurfaceTool, rings: Array, back: Color, belly: Color, sides := 12) -> void:
	var made: Array = []
	var run := 0.0
	var last := Vector3.ZERO
	for i in rings.size():
		var dir: Vector3 = (rings[mini(i + 1, rings.size() - 1)][0] - rings[maxi(i - 1, 0)][0]).normalized()
		var up := Vector3.RIGHT.cross(dir).normalized()
		if (up.y < 0.0 if last == Vector3.ZERO else up.dot(last) < 0.0):
			up = -up
		last = up
		if i > 0:
			run += rings[i][0].distance_to(rings[i - 1][0])
		var ring: Array = []
		for s in sides + 1:
			var a := TAU * s / sides
			var off: Vector3 = Vector3.RIGHT * cos(a) * rings[i][1] + up * sin(a) * rings[i][2]
			var n := (Vector3.RIGHT * cos(a) / maxf(rings[i][1], 0.01) + up * sin(a) / maxf(rings[i][2], 0.01)).normalized()
			var tone := belly.lerp(back, smoothstep(-0.75, -0.15, sin(a)))
			ring.append([rings[i][0] + off, n, Vector2(float(s) / sides, run), tone.darkened(0.16 * smoothstep(0.75, 1.0, sin(a)))])
		made.append(ring)
	var flow: Vector3 = rings[-1][0] - rings[0][0]
	for i in made.size() - 1:
		for s in sides:
			var q := [made[i][s], made[i][s + 1], made[i + 1][s + 1], made[i + 1][s]]
			# Front faces run clockwise seen from outside.
			var turned: bool = (q[1][0] - q[0][0]).cross(q[3][0] - q[0][0]).dot(q[0][1] + q[2][1]) > 0.0
			for k: int in ([0, 3, 2, 0, 2, 1] if turned else [0, 1, 2, 0, 2, 3]):
				st.set_color(q[k][3])
				st.set_normal(q[k][1])
				st.set_uv(q[k][2])
				st.add_vertex(q[k][0])
	assert(flow.length() > 0.0)


func _mesh(rings: Array, back: Color, belly: Color, sides := 12) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if shaggy:
		back = (back * 1.12).srgb_to_linear()
		belly = (belly * 1.12).srgb_to_linear()
	_loft(st, rings, back, belly, sides)
	st.index()
	st.set_material(_fur())
	return Mats.instance(st.commit())


func _build() -> void:
	var back := Color(0.44, 0.27, 0.15) if not stag else Color(0.37, 0.23, 0.14)
	var belly := Color(0.66, 0.53, 0.38)
	var dark := Color(0.22, 0.15, 0.10)
	add_child(_body)
	_body.add_child(_mesh([
		[Vector3(0, 1.02, 0.66), 0.02, 0.03], [Vector3(0, 1.01, 0.63), 0.10, 0.12], [Vector3(0, 0.99, 0.54), 0.155, 0.195],
		[Vector3(0, 0.97, 0.40), 0.182, 0.232], [Vector3(0, 0.955, 0.22), 0.168, 0.212], [Vector3(0, 0.935, 0.04), 0.178, 0.222],
		[Vector3(0, 0.925, -0.14), 0.186, 0.245], [Vector3(0, 0.935, -0.30), 0.172, 0.255], [Vector3(0, 0.975, -0.44), 0.135, 0.22],
		[Vector3(0, 1.02, -0.54), 0.085, 0.14], [Vector3(0, 1.04, -0.59), 0.02, 0.04]], back, belly, 16))
	# Pale rump and a short tail.
	_body.add_child(_mesh([[Vector3(0, 1.10, 0.60), 0.03, 0.03], [Vector3(0, 1.06, 0.665), 0.042, 0.03], [Vector3(0, 0.95, 0.69), 0.030, 0.022], [Vector3(0, 0.90, 0.685), 0.005, 0.005]], belly, Color(0.85, 0.78, 0.66), 8))
	_neck.position = Vector3(0, 1.03, -0.46)
	_body.add_child(_neck)
	var thick := 1.25 if stag else 1.0
	_neck.add_child(_mesh([
		[Vector3(0, -0.11, 0.10), 0.01, 0.01], [Vector3(0, -0.075, 0.07), 0.07, 0.10], [Vector3(0, -0.01, 0.01), 0.098 * thick, 0.145], [Vector3(0, 0.08, -0.07), 0.092 * thick, 0.138 * thick], [Vector3(0, 0.20, -0.17), 0.075 * thick, 0.112 * thick],
		[Vector3(0, 0.34, -0.26), 0.062, 0.085], [Vector3(0, 0.45, -0.325), 0.058, 0.072], [Vector3(0, 0.50, -0.35), 0.03, 0.04]], back, belly))
	_head.position = Vector3(0, 0.46, -0.33)
	_neck.add_child(_head)
	_head.add_child(_mesh([
		[Vector3(0, 0.035, 0.065), 0.02, 0.02], [Vector3(0, 0.035, 0.04), 0.052, 0.058], [Vector3(0, 0.03, -0.02), 0.068, 0.076], [Vector3(0, 0.012, -0.09), 0.060, 0.068],
		[Vector3(0, -0.018, -0.17), 0.041, 0.050], [Vector3(0, -0.045, -0.25), 0.034, 0.038], [Vector3(0, -0.055, -0.285), 0.030, 0.032], [Vector3(0, -0.058, -0.305), 0.008, 0.01]], back.lightened(0.05), belly, 12))
	var kit := MeshKit.new()
	var black := Mats.flat(Color(0.02, 0.015, 0.012), 0.95)
	kit.box(black, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, -0.040, -0.300)), Vector3(0.040, 0.026, 0.016))
	for s: float in [-1.0, 1.0]:
		kit.tube(black, [Vector3(s * 0.050, 0.040, -0.075), Vector3(s * 0.064, 0.040, -0.078), Vector3(s * 0.067, 0.040, -0.079)], [0.016, 0.013, 0.002], 8)
		if stag:
			_antler(kit, s)
	_head.add_child(Mats.instance(kit.commit()))
	for s: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(s * 0.052, 0.085, 0.02)
		ear.rotation = Vector3(0.25, 0, -s * 0.95)
		ear.add_child(_mesh([[Vector3.ZERO, 0.014, 0.014], [Vector3(0, 0.05, 0), 0.036, 0.012], [Vector3(0, 0.11, 0.004), 0.030, 0.010], [Vector3(0, 0.165, 0.010), 0.004, 0.004]], back, belly, 8))
		_head.add_child(ear)
		_ears.append(ear)
	# Legs: [hip node, knee node, phase offset, front]
	for front: bool in [true, false]:
		for s: float in [-1.0, 1.0]:
			var hip := Node3D.new()
			hip.position = Vector3(s * 0.095, 0.84, -0.36) if front else Vector3(s * 0.105, 0.86, 0.44)
			_body.add_child(hip)
			var knee := Node3D.new()
			knee.position = Vector3(0, -0.42, 0.0) if front else Vector3(0, -0.43, 0.07)
			if front:
				hip.add_child(_mesh([[Vector3(0, 0.10, 0.02), 0.03, 0.05], [Vector3(0, 0.0, 0.01), 0.066, 0.094], [Vector3(0, -0.16, 0.0), 0.046, 0.058], [Vector3(0, -0.34, 0.0), 0.031, 0.034], [Vector3(0, -0.45, 0.0), 0.031, 0.034]], back, back, 9))
			else:
				hip.add_child(_mesh([[Vector3(0, 0.16, -0.02), 0.03, 0.06], [Vector3(0, 0.04, -0.02), 0.080, 0.150], [Vector3(0, -0.14, -0.05), 0.064, 0.108], [Vector3(0, -0.29, 0.0), 0.040, 0.052], [Vector3(0, -0.40, 0.065), 0.028, 0.036], [Vector3(0, -0.45, 0.07), 0.028, 0.034]], back, back, 9))
			hip.add_child(knee)
			var low := knee.position.y + hip.position.y
			knee.add_child(_mesh([[Vector3(0, 0.03, 0), 0.028, 0.032], [Vector3(0, -0.08, 0), 0.021, 0.025], [Vector3(0, -low + 0.13, 0), 0.018, 0.021], [Vector3(0, -low + 0.075, -0.004), 0.025, 0.029], [Vector3(0, -low + 0.05, -0.012), 0.022, 0.025]], back.darkened(0.12), back.darkened(0.12), 8))
			var hoof := MeshKit.new()
			hoof.tube(Mats.flat(dark, 0.6), [Vector3(0, -low + 0.055, -0.012), Vector3(0, -low + 0.03, -0.018), Vector3(0, -low, -0.026), Vector3(0, -low - 0.002, -0.026)], [0.022, 0.028, 0.034, 0.002], 8)
			knee.add_child(Mats.instance(hoof.commit()))
			_legs.append([hip, knee, 0.0 if s > 0.0 else PI, front])


func _antler(kit: MeshKit, s: float) -> void:
	var bone := Mats.textured("bark", Color(3.2, 2.7, 2.1), 2.0)
	var main := [Vector3(0.030, 0.09, 0.0), Vector3(0.07, 0.19, 0.07), Vector3(0.17, 0.34, 0.14), Vector3(0.25, 0.50, 0.10), Vector3(0.25, 0.66, 0.0)]
	var side := func(p: Vector3) -> Vector3: return p * Vector3(s, 1, 1)
	kit.tube(bone, main.map(side), [0.020, 0.018, 0.016, 0.013, 0.003], 7)
	for t: Array in [[main[0] + Vector3(0.01, 0.03, 0), Vector3(0.07, 0.15, -0.10), Vector3(0.08, 0.24, -0.17)], [main[1], Vector3(0.13, 0.25, -0.03), Vector3(0.15, 0.34, -0.09)],
		[main[2], Vector3(0.20, 0.40, 0.02), Vector3(0.20, 0.50, -0.05)], [main[3], Vector3(0.31, 0.58, 0.13), Vector3(0.34, 0.68, 0.14)]]:
		kit.tube(bone, t.map(side), [0.013, 0.010, 0.002], 6)


# --- What it does -------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if state == State.DOWN:
		_collapse(delta)
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var far := global_position.distance_to(hero.global_position)
	# Nobody sees it out there; it waits.
	visible = far < 130.0
	if far > 110.0 and state != State.FLEE:
		return
	if state != State.FLEE:
		_listen(hero, far, delta)
	var here := Vector2(position.x, position.z)
	var want := 0.0
	match state:
		State.GRAZE:
			_wait -= delta
			if _wait <= 0.0:
				_goal = home + Vector2.from_angle(randf() * TAU) * randf_range(2.0, 8.0)
				state = State.WALK if _open(_goal) else State.GRAZE
				_wait = randf_range(5.0, 12.0)
		State.WALK:
			want = amble
			_heading = atan2(here.x - _goal.x, here.y - _goal.y)
			if here.distance_to(_goal) < 0.5 or _blocked(_heading, 1.6):
				state = State.GRAZE
		State.ALERT:
			var to := hero.global_position - global_position
			_heading = lerp_angle(_yaw, atan2(-to.x, -to.z), 0.35)
			if _notice <= 0.0:
				state = State.GRAZE
				_wait = randf_range(3.0, 7.0)
		State.FLEE:
			want = dash * 0.63 if wounded else dash
			_flee -= delta
			_steer -= delta
			if _steer <= 0.0:
				_steer = 0.22
				_heading = _way_out(hero.global_position)
			if _flee <= 0.0:
				if wounded:
					_die()
					return
				if _open(here):
					home = here
				state = State.ALERT
				_notice = 0.6
	_travel(want, delta, state == State.FLEE, state == State.ALERT)


## Moves over the ground at the wanted pace, never off it.
func _travel(want: float, delta: float, urgent: bool, turning := false) -> void:
	var here := Vector2(position.x, position.z)
	_speed = move_toward(_speed, want, delta * (14.0 if urgent else 2.5))
	if _speed > 0.05 or turning:
		_yaw = rotate_toward(_yaw, _heading, delta * (4.5 if urgent else 1.7))
	var step := Vector2(-sin(_yaw), -cos(_yaw)) * _speed * delta
	if _open(here) and not _open(here + step):
		# Shore, cliff or the edge of the woods: turn along it, never through it.
		for turn: float in [0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
			if _open(here + step.rotated(turn) * 3.0):
				step = step.rotated(turn)
				_yaw = atan2(-step.x, -step.y)
				_heading = _yaw
				break
		if not _open(here + step):
			step = Vector2.ZERO
	here += step
	var y: float = _terrain.get_height(here.x, here.y)
	position = Vector3(here.x, y, here.y)
	var ahead: float = _terrain.get_height(here.x - sin(_yaw) * 0.5, here.y - cos(_yaw) * 0.5) - _terrain.get_height(here.x + sin(_yaw) * 0.5, here.y + cos(_yaw) * 0.5)
	_pitch = lerpf(_pitch, atan(ahead), 1.0 - exp(-8.0 * delta))
	rotation = Vector3(_pitch, _yaw, 0)
	_since_print += step.length()
	if _since_print > (0.75 if _speed < 3.0 else 1.5):
		_since_print = 0.0
		if hoofed or wounded:
			_hunt.print_hoof(here, _yaw, wounded, hoofed)
	_move_limbs(delta)


## Sound and sight together: careful hunters get close, careless ones do not.
func _listen(hero: Node3D, far: float, delta: float) -> void:
	var pace := Vector2(hero.velocity.x, hero.velocity.z).length()
	var how := "sneak" if hero.sneaking else ("run" if pace > 5.5 else ("walk" if pace > 0.6 else "still"))
	var reach: float = HEARS[how] * ears
	# Head down in the grass it notices less.
	if state == State.GRAZE:
		reach *= 0.85
	if far < reach:
		_notice += delta * lerpf(1.6, 0.22, clampf(far / reach, 0.0, 1.0))
	else:
		_notice = maxf(_notice - delta * 0.22, 0.0)
	if _notice > 0.35 and state in [State.GRAZE, State.WALK]:
		state = State.ALERT
	if _notice >= 1.0:
		scare(hero.global_position)


func scare(from: Vector3) -> void:
	if state in [State.DOWN, State.FLEE]:
		return
	_start_run(from, randf_range(6.0, 8.5))
	bolted.emit(from)


func _start_run(from: Vector3, time: float) -> void:
	state = State.FLEE
	_flee = time
	_steer = 0.0
	_heading = _way_out(from)
	if voice != "":
		Sound.play_at(voice, global_position, 2.0)


func _open(p: Vector2) -> bool:
	var y: float = _terrain.get_height(p.x, p.y)
	return y > 1.35 and p.length() > shy and p.length() < 128.0 and _terrain.slope(p.x, p.y) < 0.85


func _blocked(heading: float, reach: float) -> bool:
	var a := global_position + Vector3.UP * 0.9
	var q := PhysicsRayQueryParameters3D.create(a, a + Vector3(-sin(heading), 0.15, -cos(heading)) * reach, 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _way_out(from: Vector3) -> float:
	var away := atan2(from.x - position.x, from.z - position.z)
	var best := away
	var best_score := -INF
	for i in 12:
		var a := away + TAU * i / 12.0
		var d := Vector2(-sin(a), -cos(a))
		var score := cos(a - away) * 1.0 + cos(a - _yaw) * 0.7
		var here := Vector2(position.x, position.z)
		for reach: float in [3.0, 7.0, 13.0]:
			if not _open(here + d * reach):
				score -= 2.5
		if not _open(here):
			# Strayed: back towards the pasture before anything else.
			score += 6.0 * d.dot((home - here).normalized())
		if _blocked(a, 5.0):
			score -= 3.0
		if score > best_score:
			best_score = score
			best = a
	return best


func _move_limbs(delta: float) -> void:
	var ease := 1.0 - exp(-7.0 * delta)
	var fast := smoothstep(2.5, 6.0, _speed)
	var amp := lerpf(0.36, 0.78, fast) * smoothstep(0.0, 0.5, _speed)
	# Cadence follows the ground covered, so hooves do not skate.
	_gait += delta * _speed * PI / (2.0 * leg * size * sin(maxf(amp, 0.2))) / lerpf(1.0, 2.3, fast)
	for l: Array in _legs:
		var walk: float = l[2] + (0.0 if l[3] else PI * 0.5)
		var run: float = l[2] * 0.14 + (0.0 if l[3] else PI * 0.85)
		var p := _gait + lerpf(walk, run, fast)
		# Legs hang plumb on a slope.
		l[0].rotation.x = sin(p) * amp - _pitch * 0.85
		l[1].rotation.x = -maxf(cos(p), 0.0) * amp * 1.5
	_body.position.y = sin(_gait + 0.6) * 0.075 * fast + sin(_gait * 2.0) * 0.008 * minf(_speed, 1.0)
	_body.rotation.x = sin(_gait + 1.9) * 0.085 * fast
	var graze := state == State.GRAZE and fmod(_t, 13.0) > 3.0
	# Nibbling: the whole neck swings down to the grass.
	_neck.rotation.x = lerpf(_neck.rotation.x, (browse.x - _pitch + sin(_t * 2.3) * 0.04) if graze else ((0.30 if state == State.ALERT else 0.12) - _pitch * 0.7 -0.42 * fast - 0.12 * minf(_speed, 1.0) + sin(_gait * 2.0) * 0.03 * minf(_speed, 1.0)), ease * (0.45 if not fast else 1.0))
	_head.rotation.x = lerpf(_head.rotation.x, browse.y if graze else (-0.25 if state == State.ALERT else -0.05), ease * 0.5)
	for i in 2:
		_ears[i].rotation.y = sin(_t * 1.7 + i * 2.0) * 0.35 * (1.0 if sin(_t * 0.6 + i) > 0.3 else 0.0)


# --- Hit ----------------------------------------------------------------

## Where the line from a to b meets the animal: "", "heart" or "body".
func struck(a: Vector3, b: Vector3, ease: float) -> String:
	if state == State.DOWN:
		return ""
	for s: Array in [[Vector3(0, 0.93, -0.27), 0.20, "heart"], [_neck.position + _neck.basis * (_head.position + Vector3(0, 0, -0.06)), 0.12, "heart"], [_neck.position + _neck.basis * (_head.position * 0.5), 0.12, "heart"],
		[Vector3(0, 0.95, 0.06), 0.24, "body"], [Vector3(0, 0.97, 0.40), 0.24, "body"], [Vector3(0, 1.0, -0.38), 0.2, "body"]]:
		var c: Vector3 = _body.global_transform * s[0]
		if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < (s[1] + ease) * size:
			return s[2]
	return ""


func shot(where: String, power: float, from: Vector3) -> void:
	arrows_in += 1
	Sound.play_at("hit%d" % (randi() % 2), global_position, 0.0)
	if (where == "heart" and power > 0.55) or wounded:
		bolted.emit(from)
		_die()
		return
	wounded = true
	_start_run(from, randf_range(5.0, 7.5))
	bolted.emit(from)


func _die() -> void:
	state = State.DOWN
	_side = 1.0 if randf() < 0.5 else -1.0
	fell.emit(self)


func _collapse(delta: float) -> void:
	if _fall >= 1.0:
		set_process(false)
		return
	_fall = minf(_fall + delta * 1.5, 1.0)
	_speed = move_toward(_speed, 0.0, delta * 12.0)
	position.x -= sin(_yaw) * _speed * delta
	position.z -= cos(_yaw) * _speed * delta
	position.y = _terrain.get_height(position.x, position.z)
	var k := _fall * _fall * (3.0 - 2.0 * _fall)
	_body.rotation = Vector3(0, 0, _side * k * 1.50)
	_body.position = Vector3(_side * k * 0.55, k * 0.16, 0)
	_neck.rotation.x = lerpf(_neck.rotation.x, -0.75, k * 0.2)
	_neck.rotation.z = -_side * k * 0.12
	for i in 4:
		_legs[i][0].rotation.x = lerpf(_legs[i][0].rotation.x, [0.35, 0.12, -0.20, -0.42][i], k * 0.25)
		_legs[i][1].rotation.x = lerpf(_legs[i][1].rotation.x, [-0.75, -0.35, -0.25, -0.55][i], k * 0.25)
