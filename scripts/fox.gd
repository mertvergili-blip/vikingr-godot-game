class_name Fox
extends Deer

## A red fox: trots about with its nose down, leaps on mice it has heard under
## the grass, runs down hares and comes to what the wolves have left.

enum Aim { NONE, MOUSE, HARE, SCRAPS, AWAY }

var aim := Aim.NONE
var prey: Node3D
var _skin := Beast.new()
var _tail := Node3D.new()
var _leap := 0.0
var _mouse_in := randf_range(6.0, 14.0)
var _hunger := randf_range(15.0, 60.0)
var _spent := 0.0
var _ate := 0.0


func _stature(_male: bool) -> float:
	hoofed = false
	stride = "trot"
	leg = 0.55
	chest = 0.58
	amble = 1.5
	dash = 10.0
	ears = 1.05
	voice = ""
	shy = 27.0
	return 0.60


func _build() -> void:
	add_child(_body)
	_skin.wear(self, "wolf", Color.WHITE, null, _tail)
	for m: MeshInstance3D in _skin.find_children("*", "MeshInstance3D", true, false):
		if m.material_override is ShaderMaterial:
			(m.material_override as ShaderMaterial).set_shader_parameter("russet", 1.0)
	var bones := _skin._bones
	bones.set_bone_pose_scale(bones.find_bone("tail"), Vector3(1.55, 1.55, 1.35))
	# A narrower face than the wolf's.
	bones.set_bone_pose_scale(bones.find_bone("head"), Vector3(0.86, 0.92, 0.92))
	for i in 2:
		bones.set_bone_pose_scale(bones.find_bone("ear_%d" % i), Vector3(1.35, 1.35, 1.35))


func _process(delta: float) -> void:
	if state == State.DOWN:
		_let_go()
		super._process(delta)
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var far := global_position.distance_to(hero.global_position)
	if aim == Aim.AWAY:
		_make_off(hero, far, delta)
		return
	if far > 110.0 or state == State.FLEE:
		aim = Aim.NONE
		prey = null
		_leap = 0.0
		super._process(delta)
		return
	_hunger -= delta
	match aim:
		Aim.NONE:
			if _hunger <= 0.0 and state == State.GRAZE:
				_hunger = 20.0
				_look_for_food()
			elif state == State.GRAZE and _speed < 0.1:
				_mouse_in -= delta
				if _mouse_in <= 0.0:
					_mouse_in = randf_range(9.0, 22.0)
					_leap = 0.001
					aim = Aim.MOUSE
			super._process(delta)
		Aim.MOUSE:
			_t += delta
			visible = far < (64.0 if Mats.plain else 130.0)
			_listen(hero, far, delta)
			var was := _leap
			_leap += delta
			var ahead := Vector2(-sin(_yaw), -cos(_yaw)) * 2.3 * delta
			if _leap > 1.1 and _leap < 1.7 and _open(Vector2(position.x, position.z) + ahead * 8.0):
				position += Vector3(ahead.x, 0, ahead.y)
			if was < 1.7 and _leap >= 1.7:
				Sound.play_at("land", global_position, -16.0)
			_travel(0.0, delta, false)
			if _leap > 3.6:
				_leap = 0.0
				aim = Aim.NONE
		_:
			_go_for(hero, far, delta)


func _look_for_food() -> void:
	var here := global_position
	for c: Node3D in get_tree().get_nodes_in_group("carcass"):
		if c.global_position.distance_to(here) < 55.0:
			prey = c
			aim = Aim.SCRAPS
			return
	for h: Node3D in get_tree().get_nodes_in_group("game"):
		if h is Hare and h.state != State.DOWN and h.global_position.distance_to(here) < 34.0:
			prey = h
			aim = Aim.HARE
			_spent = 0.0
			return


func _go_for(hero: Node3D, far: float, delta: float) -> void:
	_t += delta
	visible = far < (64.0 if Mats.plain else 130.0)
	_listen(hero, far, delta)
	if state == State.FLEE or not is_instance_valid(prey):
		aim = Aim.NONE
		prey = null
		return
	state = State.WALK
	var here := Vector2(position.x, position.z)
	var to := Vector2(prey.global_position.x, prey.global_position.z) - here
	_heading = atan2(-to.x, -to.y)
	var want := 0.0
	if aim == Aim.HARE:
		if prey.state == State.DOWN:
			aim = Aim.NONE
			return
		if _spent == 0.0 and to.length() > 8.0:
			# Belly to the ground.
			want = 1.1 if to.length() < 16.0 else 2.4
		else:
			_spent += delta
			want = 13.0
			prey.chased(self)
			if to.length() < 0.8:
				if prey.seized(self):
					prey.set_process(false)
					prey._collapse(0.5)
					prey.hang(true)
					aim = Aim.AWAY
					_hunger = 260.0
					return
				_speed *= 0.4
			if _spent > 7.0:
				aim = Aim.NONE
				_hunger = 50.0
				home = here
	else:
		var wolves := get_tree().get_nodes_in_group("beast").any(func(b: Node3D) -> bool: return b.global_position.distance_to(prey.global_position) < 14.0)
		if wolves:
			# Waits its turn at a distance.
			want = amble if to.length() > 17.0 else 0.0
		elif to.length() > 1.0:
			want = 2.6 if to.length() > 9.0 else 1.1
		else:
			state = State.GRAZE
			_ate += delta
			if _ate > 24.0:
				_ate = 0.0
				_hunger = 240.0
				home = here
				aim = Aim.NONE
	_travel(want, delta, aim == Aim.HARE and _spent > 0.0, want == 0.0)


## Off with the hare, head high, to where nobody will share it.
func _make_off(hero: Node3D, far: float, delta: float) -> void:
	_t += delta
	visible = far < (64.0 if Mats.plain else 130.0)
	if not is_instance_valid(prey):
		aim = Aim.NONE
		return
	_steer -= delta
	if _steer <= 0.0:
		_steer = 0.4
		_heading = _way_out(hero.global_position)
	_travel(5.5 if far < 40.0 else 3.2, delta, true)
	var m: Array = Beast.facts("wolf")["mouth"]
	var jaws := _head.global_transform * ((Vector3(0, m[1], m[2]) - Beast.at("wolf", "head")) + Vector3(0, -0.02, 0.05))
	prey.global_transform = Transform3D(Basis(Vector3.UP, _yaw + PI * 0.5), jaws)
	prey.scale = Vector3.ONE * prey.size * 0.85
	prey.visible = visible
	if far > 75.0:
		var left: Variant = prey.get_meta("spoil") if prey.has_meta("spoil") else null
		if is_instance_valid(left):
			left.queue_free()
		prey.queue_free()
		prey = null
		aim = Aim.NONE
		home = Vector2(position.x, position.z)
		state = State.GRAZE


func _let_go() -> void:
	if aim == Aim.AWAY and is_instance_valid(prey):
		prey.global_position = Vector3(position.x, _terrain.get_height(position.x, position.z), position.z)
		prey.rotation = Vector3(0, randf() * TAU, 0)
		prey.hang(false)
	aim = Aim.NONE
	prey = null


func scare(from: Vector3) -> void:
	if aim != Aim.AWAY:
		super.scare(from)


func _move_limbs(delta: float) -> void:
	super._move_limbs(delta)
	var ease := 1.0 - exp(-10.0 * delta)
	_tail.rotation.x = lerpf(_tail.rotation.x, 0.25 if _speed > 3.0 else -0.05, ease)
	_tail.rotation.y = sin(_t * 1.6) * 0.10
	var nose := state in [State.GRAZE, State.WALK] and aim != Aim.AWAY and _speed < 2.0 and fmod(_t, 11.0) > 4.0
	_neck.rotation.x = lerpf(_neck.rotation.x, (-0.95 if nose else 0.10 if aim == Aim.AWAY else -0.28) - _pitch * 0.6, ease * 0.6)
	_head.rotation.x = lerpf(_head.rotation.x, 0.25 if nose else 0.12, ease)
	if aim == Aim.SCRAPS and _ate > 0.0 and _speed < 0.2:
		_neck.rotation.x = -1.25 + maxf(sin(_t * 3.4), 0.0) * 0.25
		_head.rotation.y = sin(_t * 13.0) * 0.12
	else:
		_head.rotation.y = lerpf(_head.rotation.y, 0.0, ease)
	if _leap > 0.0:
		# Listens, head on one side; gathers itself; over the top and nose down.
		var listen := 1.0 - smoothstep(0.7, 1.0, _leap)
		var gather := smoothstep(0.5, 1.0, _leap) * (1.0 - smoothstep(1.05, 1.15, _leap))
		var air := clampf((_leap - 1.1) / 0.6, 0.0, 1.0)
		var dig := smoothstep(1.65, 1.8, _leap) * (1.0 - smoothstep(3.2, 3.6, _leap))
		_neck.rotation.x = lerpf(-0.35 * listen, -1.3, dig)
		_head.rotation = Vector3(-0.3 * listen + 0.1 * dig, sin(_t * 15.0) * 0.15 * dig, sin(_t * 2.0) * 0.35 * listen)
		_body.position.y += sin(air * PI) * 1.05 - gather * 0.10 - dig * 0.06
		_body.rotation.x = (0.75 * (1.0 - air * 2.1)) * (1.0 if air > 0.0 and air < 1.0 else 0.0) + gather * 0.10 - dig * 0.12
		if air > 0.0 and air < 1.0:
			for i in 4:
				_legs[i][0].rotation.x = 0.7 if i < 2 else -0.8 + air * 1.2
				_legs[i][1].rotation.x = -0.9 if i < 2 else -0.3


func shot(where: String, power: float, from: Vector3) -> void:
	super.shot("heart" if where == "body" else where, power, from)
