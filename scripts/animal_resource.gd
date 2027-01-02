extends Interactable

## Grazing sheep or goat that yields wool/milk, then needs time to recover.

@export var resource_type := "wool"
@export var cooldown_time := 60.0
@export var goat := false
@export var terrain_path: NodePath
@export var home := Vector2.ZERO
@export var roam := 2.6

## Run off into the woods: caught with a rope, then led home.
var stray := false
## Inside the village fence, with room for a sheep's length.
const PEN := Rect2(-19.2, 13.8, 6.9, 5.4)
var led := false
## The hero's own goat: has a name and gives a little more.
var owned := false
## A lamb at its mother's side: nothing to take from it.
var dam: Node3D
## Killed by wolves; another stands in its place the next day.
var taken := false
var _fell_on := 0
var _skin: Node3D
var _small := 1.0
var _lie := 0.0
var _up_for := 0.0
var _scared := 0.0
var _look := randf() * 0.3
var _down := 0.0
var _hop := 0.0
var _rope: ImmediateMesh
var _thrown := 0.0

var _cooldown := 0.0
var _terrain: Node
var _target := Vector2.ZERO
var _rest := 1.0
var _t := 0.0
var _call_in := randf_range(4.0, 25.0)
var _bones: Skeleton3D
var _joint: Dictionary = {}
var _graze := 0.0
var _gait := 0.0
var _step := 0.0
var _side := 1.0
var _hide: ShaderMaterial
## 0 in full wool, 1 freshly shorn.
var _bare := 0.0
var _tufts: Array[Node3D] = []
var _pail: Node3D
var _jet: Node3D


func _ready() -> void:
	_terrain = get_node(terrain_path)
	if dam:
		pass
	elif not stray:
		add_to_group("source_" + resource_type)
		add_to_group("flock")
	else:
		add_to_group("stray")
	if dam == null:
		add_range(1.1 if stray else 0.6)
	work_time = 1.6
	if not stray and dam == null:
		_ready_to_work()
	home = Vector2(position.x, position.z)
	_target = home
	_t = randf() * 10.0
	_build()


func _build() -> void:
	var tint := Color(1.06, 1.0, 0.90)
	if goat and not owned:
		tint = Color(0.66, 0.52, 0.38)   # the village goat is brown, the hero's own white
	elif not goat:
		tint = Color(1.05, 1.0, 0.92).lerp(Color(0.84, 0.78, 0.70), randf())
	var skin := Beast.hide_of("goat" if goat else "sheep", tint)
	_small = 0.52 if dam else 1.0
	skin.scale = Vector3.ONE * randf_range(0.95, 1.05) * _small
	add_child(skin)
	_skin = skin
	if dam:
		_dehorn(skin.find_children("*", "MeshInstance3D", true, false)[0])
	_hide = (skin.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override
	_hide.set_shader_parameter("trunk", Vector3(0.40, 0.84, -0.20))
	if goat:
		var bag := MeshKit.new()
		var pink := Mats.flat(Color(0.74, 0.52, 0.46), 0.7)
		bag.tube(pink, [Vector3(0, 0.50, 0.24), Vector3(0, 0.44, 0.24), Vector3(0, 0.38, 0.24)], [0.05, 0.075, 0.03], 9)
		for s: float in [-1.0, 1.0]:
			bag.tube(pink, [Vector3(s * 0.03, 0.40, 0.24), Vector3(s * 0.04, 0.33, 0.24)], [0.014, 0.008], 6)
		skin.add_child(Mats.instance(bag.commit()))
	_bones = skin.find_children("*", "Skeleton3D", true, false)[0]
	for b: String in ["neck_a", "neck_b", "head", "tail"]:
		_joint[b] = _bones.find_bone(b)
	for i in 4:
		_joint["hip_%d" % i] = _bones.find_bone("hip_%d" % i)
		_joint["knee_%d" % i] = _bones.find_bone("knee_%d" % i)
		_joint["hock_%d" % i] = _bones.find_bone("hock_%d" % i)


static var _young: ArrayMesh


## Lambs have no horns yet: those of the grown one are drawn in to the skull.
static func _dehorn(m: MeshInstance3D) -> void:
	if _young == null:
		_young = ArrayMesh.new()
		for s in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var p := v[i]
				if p.y > 0.70 and p.z < -0.27 and p.z > -0.56 and absf(p.x) > 0.066:
					p.x = signf(p.x) * (0.066 + (absf(p.x) - 0.066) * 0.12)
					v[i] = p
				if p.y > 0.965 and p.z < -0.27:
					v[i].y = 0.965 + (p.y - 0.965) * 0.15
			a[Mesh.ARRAY_VERTEX] = v
			_young.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_young.resource_name = "lamb"
	m.mesh = _young


func _turn(bone: String, x: float, y := 0.0) -> void:
	_bones.set_bone_pose_rotation(_joint[bone], Quaternion(Vector3.UP, y) * Quaternion(Vector3.RIGHT, x))


## Legs in diagonal pairs; the neck folds down to the grass and stretches a
## little, and the jaw works from side to side.
func _pose(going: float, delta: float) -> void:
	_step = move_toward(_step, 1.0 if going > 0.0 else 0.0, delta * 4.0)
	_gait += delta * going
	for i in 4:
		var phase := _gait + (PI if i in [1, 2] else 0.0)
		var lift := maxf(cos(phase), 0.0) * _step
		_turn("hip_%d" % i, sin(phase) * 0.42 * _step)
		if i < 2:
			_turn("knee_%d" % i, -lift * 0.75)
		else:
			_turn("knee_%d" % i, lift * 0.55)
			_turn("hock_%d" % i, -lift * 0.75)
	var chew := sin(_t * 9.0) * 0.05 * smoothstep(0.6, 0.9, _graze) * float(fmod(_t, 4.0) < 2.8)
	_turn("neck_a", -_graze * 1.15, sin(_t * 0.23) * 0.25)
	_turn("neck_b", -_graze * 0.62)
	_turn("head", _graze * 0.15 + sin(_t * 0.9) * 0.05, chew + sin(_t * 0.37) * 0.25 * (1.0 - _graze))
	_turn("tail", 0.0, sin(_t * 11.0) * 0.35 * float(fmod(_t, 7.0) < 0.9))
	_lie_down(delta)
	for b: String in ["neck_b", "head"]:
		_bones.set_bone_pose_position(_joint[b], _bones.get_bone_rest(_joint[b]).origin * (1.0 + _graze * 0.62))


## Kneels, then the haunches go down; legs tucked under the wool.
func _lie_down(delta: float) -> void:
	_hop = maxf(_hop - delta * 2.2, 0.0)
	var low := _lie * _lie * (3.0 - 2.0 * _lie)
	_skin.position.y = -0.27 * low * _small + sin(_hop * PI) * 0.30
	_skin.rotation.x = -(smoothstep(0.0, 0.7, low) - smoothstep(0.3, 1.0, low)) * 0.3 + sin(_hop * TAU) * 0.25
	if low < 0.01:
		return
	for i in 4:
		var a := _bones.get_bone_pose_rotation(_joint["hip_%d" % i])
		var b := _bones.get_bone_pose_rotation(_joint["knee_%d" % i])
		_bones.set_bone_pose_rotation(_joint["hip_%d" % i], a.slerp(Quaternion(Vector3.RIGHT, 1.25 if i < 2 else 1.15), low))
		_bones.set_bone_pose_rotation(_joint["knee_%d" % i], b.slerp(Quaternion(Vector3.RIGHT, -2.5 if i < 2 else -1.2), low))
		if i > 1:
			_bones.set_bone_pose_rotation(_joint["hock_%d" % i], _bones.get_bone_pose_rotation(_joint["hock_%d" % i]).slerp(Quaternion(Vector3.RIGHT, 1.3), low))


## Out of the way of wolves and of anybody running; nobody minds a walker.
func _watch_out(here: Vector2, delta: float) -> void:
	_look -= delta
	_scared = maxf(_scared - delta, 0.0)
	if _look > 0.0 or stray or led or _at_work():
		return
	_look = 0.25
	var from := Vector2.INF
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero and Vector2(hero.velocity.x, hero.velocity.z).length() > 4.6 and hero.global_position.distance_to(global_position) < 4.2:
		from = Vector2(hero.global_position.x, hero.global_position.z)
	for w: Node3D in get_tree().get_nodes_in_group("beast"):
		if w.global_position.distance_to(global_position) < 15.0 and not w is Dog:
			from = Vector2(w.global_position.x, w.global_position.z)
	if from != Vector2.INF:
		_flee_from(here, from)


func _flee_from(here: Vector2, from: Vector2) -> void:
	if _scared <= 0.0 and randf() < 0.6:
		Sound.play_at("goat" if goat else "sheep%d" % (randi() % 2), global_position, 0.0)
	_scared = 1.6
	_up_for = 20.0
	_rest = 0.0
	# Away from it, or round the edge of the pen when there is no more room.
	var to := here + from.direction_to(here) * 3.0
	var off := to - home
	if off.length() > roam + 0.7:
		off = off.normalized().rotated(0.9 * (1.0 if get_instance_id() % 2 else -1.0)) * (roam + 0.7)
	_target = home + off
	if PEN.has_point(home):
		_target = _target.clamp(PEN.position, PEN.end)


func chased(by: Node3D) -> void:
	_flee_from(Vector2(position.x, position.z), Vector2(by.global_position.x, by.global_position.z))


func belly() -> Vector3:
	return global_position + Vector3.UP * 0.2


func seized(_by: Node3D) -> bool:
	if taken:
		return true
	taken = true
	_fell_on = GameClock.day
	_side = 1.0 if randf() < 0.5 else -1.0
	Sound.play_at("sheep0", global_position, 4.0)
	Sound.play_at("hit0", global_position, 0.0)
	if Blood.shown:
		Blood.of(self).burst(global_position + Vector3.UP * 0.5, Vector3(_side, 0, 0), 1.0)
		Blood.of(self).pool(global_position, 0.9, 9.0)
	hud(self).toast("Kurtlar bir koyun boğdu")
	return true


## Lies where it fell until the next day brings another.
func _lie_dead(delta: float) -> void:
	_down = minf(_down + delta * 1.6, 1.0)
	prompt_text = ""
	_skin.rotation.z = _side * _down * 1.5
	_skin.position = Vector3(_side * _down * 0.35, 0.14 * _down, 0)
	_turn("neck_a", -0.5 * _down)
	for i in 4:
		_turn("hip_%d" % i, [0.4, 0.1, -0.2, -0.5][i] * _down)
	if GameClock.day != _fell_on:
		taken = false
		_down = 0.0
		_skin.rotation = Vector3.ZERO
		_skin.position = Vector3.ZERO
		position = Vector3(home.x, _terrain.get_height(home.x, home.y), home.y)


func bear_lamb() -> void:
	var lamb: Node3D = load("res://scenes/animal_resource.tscn").instantiate()
	lamb.dam = self
	lamb.terrain_path = NodePath("../Terrain")
	lamb.roam = 1.2
	lamb.position = position + Vector3(0.7, 0, 0.4)
	get_parent().add_child(lamb)


func _mind_dam(here: Vector2) -> void:
	home = Vector2(dam.position.x, dam.position.z)
	if here.distance_to(home) > 1.9 and not dam.taken:
		_rest = 0.0
		_target = home + home.direction_to(here) * 0.8
	elif _rest > 0.5 and _lie < 0.1 and _hop <= 0.0 and randf() < 0.004:
		# Play: a leap on the spot, now and then a dash round its mother.
		_hop = 1.0
		if randf() < 0.5:
			_rest = 0.0
			_scared = 1.0
			_target = home + home.direction_to(here).rotated(2.2) * 1.5


var _owed := 0.0
var _skips := randi() % 6


func _process(delta: float) -> void:
	_owed += delta
	_skips += 1
	if _skips < Heed.every(global_position, get_viewport().get_camera_3d()) and not led and not taken and not stray:
		return
	delta = minf(_owed, 0.4)
	_owed = 0.0
	_skips = 0
	_t += delta
	if taken:
		_lie_dead(delta)
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = randf_range(14.0, 45.0)
		Sound.play_at("goat" if goat else "sheep%d" % (randi() % 2), global_position, -3.0)
	if stray:
		_follow_rope()
	_show_work(delta)
	prompt_text = "İpi boynuna geçir" if stray else ((("%s: süt sağ" % Hero.flags.get("goat_name", "Keçin") if owned else "Süt sağ") if goat else "Yün kırk") if _cooldown <= 0.0 else "Yünü uzuyor  %d sn" % ceili(_cooldown) if not goat else "Memesi doluyor  %d sn" % ceili(_cooldown))
	var here := Vector2(position.x, position.z)
	var run := _bolt(here) if stray and not led else 0.0
	_watch_out(here, delta)
	if dam:
		_mind_dam(here)
	if _scared > 0.0:
		run = 3.6
	_up_for = maxf(_up_for - delta, 0.0)
	var sleepy := GameClock.get_period() == "night" and not led and not stray and _up_for <= 0.0 and not _at_work()
	if sleepy and _rest < 2.0 and here.distance_to(_target) < 0.5:
		_rest = 4.0
	_lie = move_toward(_lie, 1.0 if sleepy and _rest > 0.0 else 0.0, delta * (0.5 if sleepy else 1.6))
	if _lie > 0.3:
		_rest = maxf(_rest, 0.2)
	var moving := here.distance_to(_target) > 0.15 and _rest <= 0.0 and not (led and here.distance_to(_target) < 1.9)
	if moving:
		var d := here.direction_to(_target)
		here += d * delta * (clampf((here.distance_to(_target) - 1.6) * 2.2, 0.6, 9.5) if led else maxf(run, 0.55))
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y), delta * (8.0 if led or run > 0.0 else 3.0))
	else:
		_rest -= delta
		if _rest <= -0.01 and here.distance_to(_target) <= 0.15:
			_rest = randf_range(3.0, 9.0)
			_target = home + Vector2.from_angle(randf() * TAU) * randf() * roam
	position = Vector3(here.x, _terrain.get_height(here.x, here.y), here.y)
	_graze = lerpf(_graze, 1.0 if not moving and sin(_t * 0.5) > -0.2 and _lie < 0.05 else 0.0, 1.0 - exp(-2.0 * delta))
	_pose((13.0 if led or run > 0.0 else 6.0) if moving else 0.0, delta)


# --- Shearing and milking -------------------------------------------------

func _ready_to_work() -> void:
	toil = "milk" if goat else "shears"
	strokes = 6
	stand = func(who: Node3D, n: int) -> Vector3:
		# It stands still for somebody who means no harm.
		_rest = maxf(_rest, 2.5)
		_up_for = 6.0
		if n == 0 and not _at_work():
			_side = 1.0 if to_local(who.global_position).x > 0.0 else -1.0
			global_rotation.x = 0.0
		var p := to_global(Vector3(_side * (0.72 if goat else 0.72), 0, _along(n)))
		return Vector3(p.x, _terrain.get_height(p.x, p.z), p.z)
	spot = func(_who: Node3D, n: int) -> Vector3:
		return to_global(Vector3(_side * 0.03, 0.39, 0.24) if goat else Vector3(_side * 0.20, 0.48 + 0.07 * (n % 3), _along(n)))
	kit = func() -> Array:
		if goat and _pail == null:
			_pail = Toil.bucket()
			add_child(_pail)
			_pail.position = Vector3(_side * 0.03, 0.0, 0.24)
			_jet = Node3D.new()
			for s: float in [-1.0, 1.0]:
				var line := MeshKit.new()
				line.tube(Mats.flat(Color(0.96, 0.94, 0.88), 0.4), [Vector3(s * 0.04, 0.33, 0), Vector3(s * 0.03, 0.06, 0)], [0.004, 0.005], 4)
				_jet.add_child(Mats.instance(line.commit(), false))
			add_child(_jet)
			_jet.position = _pail.position
		return [Toil.tool(toil), null]
	stroke = func(n: int) -> void:
		if goat:
			Sound.play_at("milk", global_position, -8.0)
			var white: Node3D = _pail.get_node("Milk")
			white.visible = true
			create_tween().tween_method(func(y: float) -> void:
				white.position.y = y
				white.scale = Vector3(0.80 + y * 0.9, 1, 0.80 + y * 0.9), 0.03 + 0.16 * n / strokes, 0.03 + 0.16 * (n + 1) / strokes, 0.5)
		else:
			Sound.play_at("shear", global_position, -5.0)
			create_tween().tween_method(_shear, n / 6.0, (n + 1.0) / 6.0, 0.35)
			_drop_wool()


func _along(n: int) -> float:
	return 0.24 if goat else -0.02 + 0.15 * (n % 4)


func _at_work() -> bool:
	var hero := get_tree().get_first_node_in_group("player")
	return hero != null and hero.get("_work") == self


func _shear(k: float) -> void:
	_bare = k
	_hide.set_shader_parameter("shorn", k)


func _drop_wool() -> void:
	var kit := MeshKit.new()
	var wool := Mats.textured("fur", Color(1.25, 1.18, 1.05), 3.0)
	for i in 4:
		var o := Vector3(cos(i * 1.9) * 0.05, 0.03 + 0.015 * i, sin(i * 1.9) * 0.05)
		kit.tube(wool, [o - Vector3(0.07, 0, 0), o, o + Vector3(0.07, 0.01, 0)], [0.01, 0.055, 0.01], 7)
	var tuft := Mats.instance(kit.commit())
	get_parent().add_child(tuft)
	var from := to_global(Vector3(_side * 0.24, 0.5, 0.1))
	var p := to_global(Vector3(_side * randf_range(0.34, 0.50), 0, randf_range(-0.10, 0.45)))
	p.y = _terrain.get_height(p.x, p.z)
	tuft.rotation.y = randf() * TAU
	var t := create_tween()
	t.tween_method(func(k: float) -> void: tuft.global_position = from.lerp(p, k), 0.0, 1.0, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tufts.append(tuft)


## Wool and pail go along with whoever did the work.
func _pack_up() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var things: Array[Node3D] = _tufts.duplicate()
	if _pail:
		things.append(_pail)
		_jet.queue_free()
	for thing in things:
		var from := thing.global_position
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			thing.global_position = from.lerp(hero.global_position + Vector3.UP * 1.0, k) + Vector3.UP * sin(k * PI) * 0.25
			thing.scale = Vector3.ONE * (1.0 - 0.6 * k), 0.0, 1.0, 0.45)
		t.tween_callback(thing.queue_free)
	_tufts.clear()
	_pail = null
	_jet = null


func _show_work(delta: float) -> void:
	if _jet:
		var hero := get_tree().get_first_node_in_group("player")
		var t: float = hero.rig.toil_t if _at_work() else 0.9
		(_jet.get_child(0) as Node3D).visible = t > 0.12 and t < 0.36
		(_jet.get_child(1) as Node3D).visible = t > 0.62 and t < 0.86
	if _bare > 0.0 and not _at_work() and _cooldown < cooldown_time * 0.5:
		# The fleece closes again over the second half of the wait.
		_shear(move_toward(_bare, 0.0, delta / (cooldown_time * 0.5)))


func can_interact() -> bool:
	return not led and _cooldown <= 0.0 and not taken and dam == null


func _follow_rope() -> void:
	if not led:
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_rest = 0.0
	if not Indoors.holds(hero.global_position):
		_target = Vector2(hero.global_position.x, hero.global_position.z)
	_draw_rope(hero)


## A rider coming up makes it run, slower than a trotting horse.
func _bolt(here: Vector2) -> float:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var from := Vector2(hero.global_position.x, hero.global_position.z)
	if hero.mount == null or from.distance_to(here) > 10.0 or Indoors.holds(hero.global_position):
		return 0.0
	_rest = 0.0
	_target = here + from.direction_to(here) * 4.0
	if _target.distance_to(home) > 22.0 or _terrain.get_height(_target.x, _target.y) < 1.0:
		# Doubles back past the rider instead of running into the sea.
		_target = here + (home - here).limit_length(4.0)
	return 4.4


## The rope flies out in an arc, then hangs between hand and neck.
func _draw_rope(hero: Node3D) -> void:
	if _rope == null:
		_rope = ImmediateMesh.new()
		var mi := MeshInstance3D.new()
		mi.mesh = _rope
		mi.top_level = true
		mi.material_override = Mats.flat(Color(0.50, 0.39, 0.24), 0.9).duplicate()
		mi.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
	_thrown = minf(_thrown + get_process_delta_time() * 3.2, 1.0)
	_rope.clear_surfaces()
	if Indoors.holds(hero.global_position):
		return
	var hand: Vector3 = hero.global_position + Vector3.UP * (2.05 if hero.mount else 0.95) + hero.rig.global_basis.x.normalized() * 0.28
	var neck: Vector3 = global_transform * Vector3(0, 0.86, -0.48)
	var end: Vector3 = hand.lerp(neck, _thrown) + Vector3.UP * sin(_thrown * PI) * 0.9
	var sag := clampf(2.6 - hand.distance_to(end) * 0.5, 0.08, 0.7) * _thrown
	_rope.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 15:
		var t := i / 14.0
		var p: Vector3 = hand.lerp(end, t) - Vector3.UP * sin(t * PI) * sag
		p.y = maxf(p.y, _terrain.get_height(p.x, p.z) + 0.03)
		for side: float in [-1.0, 1.0]:
			_rope.surface_set_normal(Vector3.UP)
			_rope.surface_add_vertex(p + Vector3(0.0, 0.014 * side, 0.0) + (end - hand).cross(Vector3.UP).normalized() * 0.014 * side)
	_rope.surface_end()


func interact(_player: Node) -> void:
	if stray:
		led = true
		Sound.play_at("sheep0", global_position, 0.0)
		hud(self).toast("Peşinden geliyor. Ağıla götür")
		return
	_cooldown = cooldown_time * (2.0 if GameClock.is_winter() else 1.0)
	_rest = 2.0
	_pack_up()
	gain(resource_type, 2 if owned else 1)
