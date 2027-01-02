class_name Deer
extends Node3D

## Red deer: grazes, listens, bolts. A clean hit drops it; a poor one sends it
## running with a trail of blood to follow.

signal bolted(from: Vector3)
signal fell(who: Deer)

enum State { GRAZE, WALK, ALERT, FLEE, DOWN, REST, DRINK }

const LEG := 0.84
## How far a careless hunter is noticed, by what they are doing.
const HEARS := {"run": 40.0, "walk": 30.0, "still": 19.0, "sneak": 12.0}

var stag := false
var young := false
## What sets one kind of game apart from another.
var size := 1.0
var leg := LEG
var chest := 0.95
var amble := 1.05
var dash := 10.5
var ears := 1.0
var voice := "deer"
var hoofed := true
## How it moves: "deer", "trot" or "bear".
var stride := "deer"
## How close to the village fires it dares to come.
var shy := 33.0
## How much the neck reaches out to the grass, and by how much now.
var reach := 0.0
var stretch := 0.0
## Turn of the neck and of the head when it feeds from the ground.
var browse := Vector2(-1.95, 0.72)
var state := State.GRAZE
var home := Vector2.ZERO
var wounded := false
var arrows_in := 0
## A fawn keeps to her side.
var mother: Deer
## Where the herd drinks; the middle of the water.
var spring := Vector2.INF
## Killed by wolves, and how much of it they have had.
var taken := false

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
var _wounds := 0
var _pitch := 0.0
var _hunter: Node3D
var _ran := 0.0
var _thirst := randf_range(25.0, 90.0)
var _to_water := false
var _bed := 0.0
## How it goes down: 0 over on its side, 1 the forelegs give first, 2 head
## over shoulder out of a run, 3 sinks where it stands.
var _way_down := 0
var _spin := 0.0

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
	return 0.60 if young else 1.14 if male else 1.0


# --- The animal itself --------------------------------------------------

func _build() -> void:
	add_child(_body)
	browse = Vector2(-2.25, 0.85)
	reach = 0.28
	# Does are paler and carry no antlers.
	var tone := randf_range(0.92, 1.05)
	var tint := Color(1.12, 1.0, 0.90) * tone if stag else Color(1.22, 1.06, 0.92) * tone
	if young:
		tint = Color(1.42, 1.10, 0.84) * tone
	(Beast.new() as Beast).wear(self, "deer" if stag else "doe", tint)


# --- What it does -------------------------------------------------------

## Time saved up while far from the hero.
var _owed := 0.0
var _skips := 0
var _every := 1 + randi() % 8


func _process(delta: float) -> void:
	# Far off and at peace, or behind the eye, it lives on in longer steps.
	if state != State.DOWN and state != State.FLEE:
		_owed += delta
		_skips += 1
		if _skips < _every:
			return
		_every = 1
		if Mats.plain:
			var cam := get_viewport().get_camera_3d()
			var off := cam.global_position.distance_to(global_position) if cam else 0.0
			if off > 25.0:
				_every = 8 if not visible or not cam.is_position_in_frustum(global_position + Vector3.UP) else 3 if off > 40.0 else 2
		delta = minf(_owed, 0.25)
	_owed = 0.0
	_skips = 0
	_live(delta)


func _live(delta: float) -> void:
	_t += delta
	if state == State.DOWN:
		_collapse(delta)
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var far := global_position.distance_to(hero.global_position)
	# Nobody sees it out there; it waits.
	visible = far < (64.0 if Mats.plain else 130.0)
	if far > 110.0 and state != State.FLEE:
		return
	if state != State.FLEE:
		_listen(hero, far, delta)
	var here := Vector2(position.x, position.z)
	var want := 0.0
	match state:
		State.GRAZE:
			_wait -= delta
			_thirst -= delta
			if _with_mother(here):
				state = State.WALK
			elif _wait <= 0.0:
				_what_next(here)
		State.REST:
			_wait -= delta
			if _wait <= 0.0 and GameClock.get_period() != "night":
				state = State.GRAZE
				_wait = randf_range(4.0, 9.0)
		State.DRINK:
			_wait -= delta
			var on := spring - here
			_heading = atan2(-on.x, -on.y)
			if _wait <= 0.0:
				_thirst = randf_range(120.0, 240.0)
				state = State.GRAZE
				_wait = 1.0
		State.WALK:
			want = amble
			if is_instance_valid(mother) and mother.state != State.DOWN and not _to_water:
				_goal = _beside_mother()
				want = amble * (3.4 if here.distance_to(_goal) > 5.0 else 1.5)
			_steer -= delta
			if _steer <= 0.0:
				_steer = 0.4
				_heading = atan2(here.x - _goal.x, here.y - _goal.y)
				for off: float in [0.0, 0.8, -0.8, 1.5, -1.5]:
					if not _blocked(_heading + off, 1.8):
						_heading += off
						break
			if here.distance_to(_goal) < (0.9 if mother else 0.5) or _wait < -25.0:
				_wait = randf_range(3.0, 8.0)
				state = State.DRINK if _to_water and here.distance_to(spring) < 4.5 else State.GRAZE
				if state == State.DRINK:
					_wait = randf_range(9.0, 15.0)
				_to_water = false
			_wait -= delta
		State.ALERT:
			var to := hero.global_position - global_position
			_heading = lerp_angle(_yaw, atan2(-to.x, -to.z), 0.35)
			if _notice <= 0.0:
				state = State.GRAZE
				_wait = randf_range(3.0, 7.0)
		State.FLEE:
			# Nothing runs for ever: after a few hundred paces it tires.
			_ran += delta
			want = dash * (0.63 if wounded else lerpf(1.0, 0.72, smoothstep(2.5, 7.0, _ran) if is_instance_valid(_hunter) else smoothstep(5.0, 10.0, _ran)))
			_flee -= delta
			_steer -= delta
			if _steer <= 0.0:
				_steer = 0.22
				_heading = _way_out(_hunter.global_position if is_instance_valid(_hunter) else hero.global_position)
			if _flee <= 0.0:
				_hunter = null
				_ran = 0.0
				if wounded and not taken:
					_die()
					return
				if _open(here):
					home = here
				state = State.ALERT
				_notice = 0.6
	if far < 60.0 and state != State.FLEE:
		_keep_apart(delta)
	_travel(want, delta, state == State.FLEE, state in [State.ALERT, State.DRINK])


## Two of a herd never stand in one another.
func _keep_apart(delta: float) -> void:
	for o: Node3D in get_tree().get_nodes_in_group("game"):
		if o == self or o is Predator:
			continue
		var off := Vector2(position.x - o.position.x, position.z - o.position.z)
		var room: float = 1.15 * (size + o.size) * 0.5
		if off.length() < room:
			off = off.normalized() if off.length() > 0.01 else Vector2.from_angle(randf() * TAU)
			position.x += off.x * delta * 0.7
			position.z += off.y * delta * 0.7


## Night is for lying down, the heat of noon a little too; otherwise it eats,
## wanders a few steps and goes down to the water when it is thirsty.
func _what_next(here: Vector2) -> void:
	_to_water = false
	var night := GameClock.get_period() == "night"
	if hoofed and randf() < (0.8 if night else 0.14):
		state = State.REST
		_wait = randf_range(25.0, 60.0)
		return
	if _thirst <= 0.0 and spring != Vector2.INF and here.distance_to(spring) < 45.0:
		_goal = spring + spring.direction_to(here).rotated(randf_range(-0.9, 0.9)) * 3.1
		_to_water = true
		_steer = 0.0
		_wait = 0.0
		state = State.WALK
		return
	_goal = home + Vector2.from_angle(randf() * TAU) * randf_range(2.0, 8.0)
	_steer = 0.0
	state = State.WALK if _open(_goal) else State.GRAZE
	_wait = randf_range(5.0, 12.0) if state == State.GRAZE else 0.0


func _with_mother(here: Vector2) -> bool:
	if not is_instance_valid(mother) or mother.state == State.DOWN:
		return false
	home = Vector2(mother.position.x, mother.position.z)
	if here.distance_to(home) < 3.2:
		return false
	_wait = 0.0
	_steer = 0.0
	return true


func _beside_mother() -> Vector2:
	var side := mother.global_basis.x.normalized() * 1.1 + mother.global_basis.z.normalized() * 0.5
	return Vector2(mother.position.x + side.x, mother.position.z + side.z)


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
	if state in [State.GRAZE, State.DRINK]:
		reach *= 0.85
	elif state == State.REST:
		reach *= 0.65
	if far < reach:
		_notice += delta * lerpf(1.6, 0.22, clampf(far / reach, 0.0, 1.0))
	else:
		_notice = maxf(_notice - delta * 0.22, 0.0)
	if _notice > 0.35 and state in [State.GRAZE, State.WALK, State.REST, State.DRINK]:
		state = State.ALERT
	if _notice >= 1.0:
		scare(hero.global_position)


## Wolves on the heels: it runs from them, not from the hero.
func chased(by: Node3D) -> void:
	if state == State.DOWN:
		return
	_hunter = by
	if state != State.FLEE:
		_start_run(by.global_position, 11.0)
		bolted.emit(by.global_position)
	_flee = maxf(_flee, 2.5)


## Jaws close on it. The first time it may tear loose, the second it goes down.
func seized(by: Node3D) -> bool:
	if state == State.DOWN:
		return true
	Sound.play_at("hit0", global_position, -2.0)
	bleed(global_position - by.global_position, 1.0)
	if wounded or young or randf() < 0.3:
		taken = true
		_die()
		return true
	wounded = true
	_flee = 9.0
	return false


func scare(from: Vector3) -> void:
	if state in [State.DOWN, State.FLEE]:
		return
	_start_run(from, randf_range(6.0, 8.5))
	bolted.emit(from)


func _start_run(from: Vector3, time: float) -> void:
	state = State.FLEE
	_flee = time
	_steer = 0.0
	_ran = 0.0
	_to_water = false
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
	# Wolves and foxes trot, legs moving in crossed pairs; a bear ambles, both
	# legs of one side nearly together; deer set their feet one after another.
	var trot := (1.0 if stride == "trot" else 0.55 if stride == "deer" else 0.0) * smoothstep(1.5, 2.6, _speed) * (1.0 - fast)
	var behind := 0.28 if stride == "bear" else lerpf(PI * 0.5, PI, trot)
	for l: Array in _legs:
		var walk: float = l[2] + (0.0 if l[3] else behind)
		var run: float = l[2] * 0.14 + (0.0 if l[3] else PI * 0.85)
		var p := _gait + lerpf(walk, run, fast)
		# Legs hang plumb on a slope.
		l[0].rotation.x = sin(p) * amp - _pitch * 0.85
		l[1].rotation.x = -maxf(cos(p), 0.0) * amp * 1.5
	if wounded and fast > 0.1:
		# One leg is spared.
		_legs[1][0].rotation.x = lerpf(_legs[1][0].rotation.x, 0.45, 0.75)
		_legs[1][1].rotation.x = lerpf(_legs[1][1].rotation.x, -1.3, 0.75)
	_body.position.y = sin(_gait + 0.6) * 0.075 * fast + sin(_gait * 2.0) * 0.008 * minf(_speed, 1.0)
	_body.rotation.x = sin(_gait + 1.9) * 0.085 * fast
	_body.position.y += absf(sin(_gait)) * 0.022 * trot
	if stride == "bear":
		# The weight rolls from side to side, the rump swings after it.
		var go := smoothstep(0.1, 0.8, _speed)
		_body.rotation.z = sin(_gait) * lerpf(0.065, 0.02, fast) * go
		_body.rotation.y = sin(_gait + 0.9) * 0.05 * go * (1.0 - fast)
		_body.position.y += sin(_gait + 0.6) * 0.05 * fast
		_body.rotation.x += sin(_gait + 1.9) * 0.07 * fast
	elif stride == "deer" and not wounded:
		# In flight it clears things that are not there.
		var bound := maxf(sin(_gait + 0.6), 0.0) * smoothstep(8.0, 10.0, _speed) * (1.0 if fmod(_gait, TAU * 3.0) < TAU else 0.25)
		_body.position.y += bound * 0.34
		for l: Array in _legs:
			l[1].rotation.x -= bound * 0.7
	var graze := (state == State.GRAZE and fmod(_t, 13.0) > 3.0) or (state == State.DRINK and fmod(_t, 6.0) > 1.2)
	stretch = lerpf(stretch, reach if graze else 0.0, ease * 0.3)
	if stretch > 0.001:
		# The chest dips between the front legs.
		_body.rotation.x -= stretch * 0.28
		for l: Array in _legs:
			l[0].rotation.x += stretch * 0.28
	_bed = move_toward(_bed, 1.0 if state == State.REST and _speed < 0.2 else 0.0, delta * (0.55 if state == State.REST else 1.8))
	if _bed > 0.001 and hoofed:
		_lie_down(_bed * _bed * (3.0 - 2.0 * _bed))
	# Nibbling: the whole neck swings down to the grass.
	_neck.rotation.x = lerpf(_neck.rotation.x, (browse.x - _pitch + sin(_t * 2.3) * 0.04) if graze else ((0.30 if state == State.ALERT else 0.12) - _pitch * 0.7 -0.42 * fast - 0.12 * minf(_speed, 1.0) + sin(_gait * 2.0) * 0.03 * minf(_speed, 1.0)), ease * (0.45 if not fast else 1.0))
	_head.rotation.x = lerpf(_head.rotation.x, browse.y if graze else (-0.25 if state == State.ALERT else -0.05), ease * 0.5)
	for i in 2:
		_ears[i].rotation.y = sin(_t * 1.7 + i * 2.0) * 0.35 * (1.0 if sin(_t * 0.6 + i) > 0.3 else 0.0)


## Forelegs fold first, then the haunches: legs tucked under, head up or, deep
## in the night, curled back along the flank.
func _lie_down(k: float) -> void:
	var fore := smoothstep(0.0, 0.7, k)
	var hind := smoothstep(0.3, 1.0, k)
	_body.position.y -= 0.50 * k
	_body.rotation.x -= (fore - hind) * 0.35
	for i in 2:
		_legs[i][0].rotation.x = lerpf(_legs[i][0].rotation.x, 1.25 - 0.2 * i, fore)
		_legs[i][1].rotation.x = lerpf(_legs[i][1].rotation.x, -2.55, fore)
		_legs[i + 2][0].rotation.x = lerpf(_legs[i + 2][0].rotation.x, 1.30, hind)
		_legs[i + 2][1].rotation.x = lerpf(_legs[i + 2][1].rotation.x, -1.35, hind)


# --- Hit ----------------------------------------------------------------

## Where the line from a to b meets the animal: "", "heart" or "body".
func struck(a: Vector3, b: Vector3, ease: float) -> String:
	if state == State.DOWN:
		return ""
	for s: Array in [[Vector3(0, 0.93, -0.27), 0.20, "heart"], [_neck.position + _neck.basis * (_head.position + Vector3(0, 0, -0.06)), 0.12, "heart"], [_neck.position + _neck.basis * (_head.position * 0.5), 0.12, "heart"],
		[Vector3(0, 0.90, -0.04), 0.26, "body"], [Vector3(0, 0.90, 0.20), 0.26, "body"], [Vector3(0, 0.95, 0.44), 0.25, "body"], [Vector3(0, 0.98, -0.42), 0.24, "body"]]:
		var c: Vector3 = _body.global_transform * s[0]
		if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < (s[1] + ease) * size:
			return s[2]
	return ""


func shot(where: String, power: float, from: Vector3) -> void:
	arrows_in += 1
	Sound.play_at("hit%d" % (randi() % 2), global_position, 0.0)
	bleed(global_position - from, 0.8)
	if (where == "heart" and power > 0.55) or wounded:
		bolted.emit(from)
		_die()
		return
	wounded = true
	_start_run(from, randf_range(5.0, 7.5))
	bolted.emit(from)


## Where the meat is, for those who come to eat.
func belly() -> Vector3:
	return _body.global_transform * Vector3(0, chest * 0.8, 0.05)


## A wound in the flank, and what runs out of it.
func bleed(way: Vector3, force: float) -> void:
	if not Blood.shown:
		return
	Blood.of(self).burst(global_position + Vector3.UP * chest * size * 0.9, way, force)
	_wounds = mini(_wounds + 1, 3)
	var side := signf((global_basis.inverse() * way).x)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var hide := m.material_override as ShaderMaterial
		if hide and hide.shader.resource_path.ends_with("beast.gdshader"):
			var at := Vector3(-side * 0.17, chest * randf_range(0.88, 1.0), randf_range(-0.28, 0.22) * chest)
			hide.set_shader_parameter("gore_%d" % (_wounds - 1), Vector4(at.x, at.y, at.z, chest * (0.27 + 0.08 * force)))


func _die() -> void:
	state = State.DOWN
	_side = 1.0 if randf() < 0.5 else -1.0
	_bed = 0.0
	_way_down = 2 if _speed > 5.0 else [0, 1, 3][randi() % 3]
	_spin = _side * randf_range(0.3, 1.0) if _way_down == 2 else 0.0
	fell.emit(self)


func _collapse(delta: float) -> void:
	if _fall >= 1.0:
		set_process(false)
		if _wounds > 0:
			Blood.of(self).pool(_body.global_transform * Vector3(0, chest, -0.1), 0.95 * size, 10.0)
		return
	_fall = minf(_fall + delta * [0.85, 0.62, 0.80, 0.50][_way_down], 1.0)
	_speed = move_toward(_speed, 0.0, delta * (15.0 if _way_down == 2 else 12.0))
	_yaw += _spin * delta * _speed * 0.35
	rotation.y = _yaw
	position.x -= sin(_yaw) * _speed * delta
	position.z -= cos(_yaw) * _speed * delta
	position.y = _terrain.get_height(position.x, position.z)
	# When the body goes over, and how far forehand and haunches sink before.
	var over := smoothstep([0.0, 0.34, 0.12, 0.40][_way_down], [0.58, 0.72, 0.55, 0.80][_way_down], _fall)
	var fore: float = [0.25, 1.0, 1.0, 0.8][_way_down] * smoothstep(0.0, 0.30, _fall) * (1.0 - over)
	var hind: float = [0.10, 0.0, 0.0, 0.9][_way_down] * smoothstep(0.05, 0.36, _fall) * (1.0 - over)
	over = over * over * 0.4 + over * 0.6
	var drop := chest * 0.48
	_body.rotation = Vector3(-(fore - hind) * 0.42, 0, _side * over * 1.50)
	_body.position = Vector3(_side * over * 0.55, over * 0.16 - drop * (fore + hind) * 0.5 - chest * 0.07 * maxf(fore - hind, 0.0), 0)
	# The last kicks fade out.
	var kick := sin(_fall * 34.0) * 0.30 * smoothstep(0.45, 0.6, _fall) * (1.0 - smoothstep(0.65, 1.0, _fall))
	var ease := 1.0 - exp(-7.0 * delta)
	_neck.rotation.x = lerpf(_neck.rotation.x, -0.75 + 0.9 * fore, ease * 0.7)
	_neck.rotation.z = lerpf(_neck.rotation.z, _side * (-0.12 + 0.5 * (1.0 - over) * hind), ease)
	_head.rotation.x = lerpf(_head.rotation.x, -0.05, ease)
	for i in 4:
		var sunk := fore if i < 2 else hind
		_legs[i][0].rotation.x = lerpf(_legs[i][0].rotation.x, lerpf([0.35, 0.12, -0.20, -0.42][i] if over > 0.0 else 0.0, 1.0, sunk) + (0.42 * maxf(fore - hind, 0.0) if i > 1 else 0.0) + kick * (1.0 if i % 2 == 0 else -0.7), ease)
		_legs[i][1].rotation.x = lerpf(_legs[i][1].rotation.x, lerpf([-0.75, -0.35, -0.25, -0.55][i], -2.0 if i < 2 else -1.1, sunk), ease)
