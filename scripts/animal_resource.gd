extends Interactable

## Grazing sheep or goat that yields wool/milk, then needs time to recover.

@export var resource_type := "wool"
@export var cooldown_time := 25.0
@export var goat := false
@export var terrain_path: NodePath
@export var home := Vector2.ZERO
@export var roam := 2.6

## Run off into the woods: caught with a rope, then led home.
var stray := false
var led := false
## The hero's own goat: has a name and gives a little more.
var owned := false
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


func _ready() -> void:
	_terrain = get_node(terrain_path)
	if not stray:
		add_to_group("source_" + resource_type)
	else:
		add_to_group("stray")
	add_range(1.1 if stray else 0.6)
	work_clip = "Fixing_Kneeling"
	work_time = 1.6
	work_sound = "milk" if goat else "shear"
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
	skin.scale = Vector3.ONE * randf_range(0.95, 1.05)
	add_child(skin)
	_bones = skin.find_children("*", "Skeleton3D", true, false)[0]
	for b: String in ["neck_a", "neck_b", "head", "tail"]:
		_joint[b] = _bones.find_bone(b)
	for i in 4:
		_joint["hip_%d" % i] = _bones.find_bone("hip_%d" % i)
		_joint["knee_%d" % i] = _bones.find_bone("knee_%d" % i)
		_joint["hock_%d" % i] = _bones.find_bone("hock_%d" % i)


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
	for b: String in ["neck_b", "head"]:
		_bones.set_bone_pose_position(_joint[b], _bones.get_bone_rest(_joint[b]).origin * (1.0 + _graze * 0.62))


func _process(delta: float) -> void:
	_t += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = randf_range(14.0, 45.0)
		Sound.play_at("goat" if goat else "sheep%d" % (randi() % 2), global_position, -3.0)
	if stray:
		_follow_rope()
	prompt_text = "İpi boynuna geçir" if stray else ((("%s: süt sağ" % Hero.flags.get("goat_name", "Keçin") if owned else "Süt sağ") if goat else "Yün kırk") if _cooldown <= 0.0 else "Dinleniyor  %d sn" % ceili(_cooldown))
	var here := Vector2(position.x, position.z)
	var run := _bolt(here) if stray and not led else 0.0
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
	_graze = lerpf(_graze, 1.0 if not moving and sin(_t * 0.5) > -0.2 else 0.0, 1.0 - exp(-2.0 * delta))
	_pose((13.0 if led or run > 0.0 else 6.0) if moving else 0.0, delta)


func can_interact() -> bool:
	return not led and _cooldown <= 0.0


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
	gain(resource_type, 2 if owned else 1)
