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
var _legs: Array[MeshInstance3D] = []
var _head: Node3D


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
	if goat:
		_build_goat()
	else:
		_build_sheep()


func _leg(at: Vector3, hide: Color, sock: Color, thick: float, hind: bool) -> void:
	var l := at.y
	var knee := 0.03 if hind else -0.012
	var leg := Coat.loft([[Vector3(0, 0.06, 0), 0.05 * thick, 0.085 * thick], [Vector3(0, -l * 0.20, 0), 0.046 * thick, 0.066 * thick], [Vector3(0, -l * 0.48, knee), 0.026 * thick, 0.031 * thick],
		[Vector3(0, -l * 0.56, knee), 0.027, 0.030], [Vector3(0, -l * 0.86, 0), 0.019, 0.021], [Vector3(0, -l * 0.91, 0), 0.025, 0.027]], hide, hide, 9)
	leg.position = at
	var low := Coat.loft([[Vector3(0, -l * 0.90, 0), 0.026, 0.029], [Vector3(0, -l * 0.995, -0.012), 0.032, 0.037], [Vector3(0, -l, -0.012), 0.004, 0.004]], sock, sock, 8)
	leg.add_child(low)
	add_child(leg)
	_legs.append(leg)


func _face(skin: Color, wide: float) -> void:
	var kit := MeshKit.new()
	var black := Mats.flat(Color(0.03, 0.02, 0.02), 0.25)
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.flat(Color(0.62, 0.46, 0.18), 0.3), [Vector3(s * wide * 0.92, 0.055, -0.075), Vector3(s * (wide + 0.004), 0.055, -0.077)], [0.017, 0.012], 9)
		kit.box(black, Transform3D(Basis(), Vector3(s * (wide + 0.002), 0.055, -0.077)), Vector3(0.008, 0.007, 0.019))
		kit.tube(black, [Vector3(s * 0.016, -0.062, -0.262), Vector3(s * 0.018, -0.062, -0.270)], [0.008, 0.002], 6)
	_head.add_child(Mats.instance(kit.commit(), false))
	for s: float in [-1.0, 1.0]:
		var ear := Coat.loft([[Vector3(0, 0.0, 0.0), 0.014, 0.016], [Vector3(0, 0.05, 0.012), 0.012, 0.034], [Vector3(0, 0.11, 0.022), 0.009, 0.028], [Vector3(0, 0.155, 0.026), 0.002, 0.004]], skin, skin.lightened(0.12), 8)
		ear.position = Vector3(s * wide * 0.85, 0.085, 0.005)
		ear.rotation = Vector3(0.1, 0, -s * 1.72)
		_head.add_child(ear)


func _build_goat() -> void:
	# The hero's own is pale with a dark saddle, the village one brown.
	var back := Color(0.80, 0.73, 0.62) if owned else Color(0.44, 0.34, 0.25)
	var belly := Color(0.90, 0.86, 0.78) if owned else Color(0.64, 0.52, 0.38)
	var dark := Color(0.28, 0.19, 0.13) if owned else Color(0.22, 0.17, 0.13)
	var trunk := [[Vector3(0, 0.66, -0.49), 0.02, 0.03], [Vector3(0, 0.645, -0.46), 0.095, 0.125], [Vector3(0, 0.625, -0.33), 0.142, 0.190], [Vector3(0, 0.605, -0.13), 0.168, 0.205], [Vector3(0, 0.595, 0.08), 0.186, 0.213],
		[Vector3(0, 0.615, 0.28), 0.168, 0.190], [Vector3(0, 0.655, 0.42), 0.118, 0.135], [Vector3(0, 0.675, 0.49), 0.02, 0.03]]
	add_child(Coat.loft(trunk, back, belly, 16))
	add_child(Predator._shag(trunk.slice(1, 7), 560, 0.095, back, belly, Vector3(0, -0.5, 1), 0.3))
	# Saddle of darker hair along the spine, and the cocked tail.
	var spine := [[Vector3(0, 0.755, -0.40), 0.05, 0.035], [Vector3(0, 0.765, -0.10), 0.075, 0.052], [Vector3(0, 0.765, 0.18), 0.075, 0.050], [Vector3(0, 0.765, 0.40), 0.04, 0.030]]
	add_child(Predator._shag(spine, 110, 0.10, dark, dark, Vector3(0, 0.1, 1), 0.3))
	var tail := [[Vector3(0, 0.74, 0.44), 0.030, 0.026], [Vector3(0, 0.80, 0.51), 0.034, 0.024], [Vector3(0, 0.87, 0.54), 0.006, 0.006]]
	add_child(Coat.loft(tail, dark, belly, 8))
	add_child(Predator._shag(tail, 30, 0.07, dark, belly, Vector3(0, 1, 0.5), 0.2))
	# Udder.
	add_child(Coat.loft([[Vector3(0, 0.44, 0.34), 0.02, 0.02], [Vector3(0, 0.425, 0.27), 0.075, 0.062], [Vector3(0, 0.43, 0.17), 0.055, 0.045], [Vector3(0, 0.45, 0.10), 0.01, 0.01]], Color(0.76, 0.55, 0.47), Color(0.72, 0.49, 0.42), 10))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_leg(Vector3(x * 0.095, 0.52, 0.33 if z > 0.0 else -0.33), back.lerp(dark, 0.35), dark, 1.05 if z > 0.0 else 0.95, z > 0.0)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.99, -0.56)
	add_child(_head)
	var neck := [[Vector3(0, -0.36, 0.20), 0.085, 0.13], [Vector3(0, -0.20, 0.11), 0.076, 0.110], [Vector3(0, -0.06, 0.04), 0.060, 0.082], [Vector3(0, 0.03, 0.01), 0.045, 0.055]]
	_head.add_child(Coat.loft(neck, back, belly, 12))
	_head.add_child(Predator._shag(neck, 110, 0.085, back, belly, Vector3(0, -1, 0.3), 0.2))
	_head.add_child(Coat.loft([[Vector3(0, 0.05, 0.060), 0.01, 0.01], [Vector3(0, 0.05, 0.040), 0.050, 0.055], [Vector3(0, 0.045, -0.02), 0.066, 0.072], [Vector3(0, 0.025, -0.085), 0.058, 0.064], [Vector3(0, -0.015, -0.16), 0.041, 0.046], [Vector3(0, -0.055, -0.235), 0.034, 0.036], [Vector3(0, -0.070, -0.265), 0.024, 0.024], [Vector3(0, -0.074, -0.275), 0.004, 0.004]], back, belly, 12))
	_face(back.lerp(dark, 0.4), 0.060)
	var beard := [[Vector3(0, -0.065, -0.205), 0.014, 0.018], [Vector3(0, -0.10, -0.20), 0.011, 0.014], [Vector3(0, -0.15, -0.19), 0.004, 0.005]]
	_head.add_child(Predator._shag(beard, 26, 0.055, dark, dark, Vector3(0, -1, 0), 0.1))
	var horns := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		horns.tube(Mats.flat(Color(0.34, 0.29, 0.22), 0.6), [Vector3(s * 0.030, 0.10, 0.005), Vector3(s * 0.045, 0.20, 0.025), Vector3(s * 0.066, 0.285, 0.085), Vector3(s * 0.090, 0.325, 0.165), Vector3(s * 0.112, 0.315, 0.245)], [0.024, 0.021, 0.017, 0.011, 0.003], 8)
		for i in 5:
			var t := i / 5.0
			var p := Vector3(s * lerpf(0.032, 0.060, t), lerpf(0.115, 0.265, t), lerpf(0.006, 0.068, t * t))
			horns.tube(Mats.flat(Color(0.25, 0.21, 0.16), 0.7), [p, p + Vector3(s * 0.002, 0.010, 0.002)], [0.0255 - t * 0.006, 0.0250 - t * 0.006], 8)
	_head.add_child(Mats.instance(horns.commit()))


func _build_sheep() -> void:
	var wool := Color(0.82, 0.78, 0.69)
	var shade := Color(0.66, 0.60, 0.50)
	var skin := Color(0.17, 0.14, 0.12)
	var trunk := [[Vector3(0, 0.66, -0.50), 0.03, 0.04], [Vector3(0, 0.655, -0.45), 0.17, 0.18], [Vector3(0, 0.645, -0.30), 0.235, 0.245], [Vector3(0, 0.635, -0.08), 0.262, 0.262], [Vector3(0, 0.635, 0.14), 0.268, 0.262],
		[Vector3(0, 0.65, 0.34), 0.235, 0.240], [Vector3(0, 0.67, 0.47), 0.14, 0.16], [Vector3(0, 0.68, 0.52), 0.02, 0.03]]
	add_child(Coat.loft(trunk, wool, shade, 16))
	# Two layers of locks: short curls and a few that hang.
	add_child(Predator._shag(trunk.slice(0, 8), 620, 0.085, wool, shade, Vector3(0, -0.8, 0.5), 0.75))
	add_child(Predator._shag(trunk.slice(1, 7), 160, 0.12, wool.lightened(0.1), shade, Vector3(0, -1, 0.2), 0.3))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_leg(Vector3(x * 0.125, 0.46, 0.33 if z > 0.0 else -0.33), skin, skin.darkened(0.4), 0.95, z > 0.0)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.90, -0.60)
	add_child(_head)
	var neck := [[Vector3(0, -0.20, 0.20), 0.14, 0.16], [Vector3(0, -0.09, 0.11), 0.115, 0.125], [Vector3(0, 0.0, 0.05), 0.085, 0.085]]
	_head.add_child(Coat.loft(neck, wool, shade, 12))
	_head.add_child(Predator._shag(neck, 120, 0.085, wool, shade, Vector3(0, -0.8, 0.5), 0.7))
	_head.add_child(Coat.loft([[Vector3(0, 0.05, 0.065), 0.01, 0.01], [Vector3(0, 0.05, 0.045), 0.055, 0.058], [Vector3(0, 0.045, -0.02), 0.072, 0.076], [Vector3(0, 0.022, -0.09), 0.062, 0.068], [Vector3(0, -0.018, -0.165), 0.046, 0.050], [Vector3(0, -0.055, -0.235), 0.038, 0.038], [Vector3(0, -0.068, -0.262), 0.026, 0.024], [Vector3(0, -0.072, -0.272), 0.004, 0.004]], skin, skin.lightened(0.05), 12))
	_face(skin, 0.066)
	var cap := [[Vector3(0, 0.085, 0.05), 0.055, 0.04], [Vector3(0, 0.10, 0.0), 0.058, 0.035], [Vector3(0, 0.085, -0.05), 0.035, 0.03]]
	_head.add_child(Predator._shag(cap, 60, 0.06, wool, shade, Vector3(0, 0.2, -1), 0.8))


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
	for i in 4:
		_legs[i].rotation.x = sin(_t * (13.0 if led or run > 0.0 else 7.0) + (PI if i in [1, 2] else 0.0)) * 0.45 if moving else 0.0
	var graze := 1.15 if not moving and sin(_t * 0.5) > -0.2 else 0.0
	_head.rotation.x = lerpf(_head.rotation.x, -graze, delta * 2.0)


func can_interact() -> bool:
	return not led and _cooldown <= 0.0


func _follow_rope() -> void:
	if not led:
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_rest = 0.0
	if hero.global_position.y < 200.0:
		_target = Vector2(hero.global_position.x, hero.global_position.z)
	_draw_rope(hero)


## A rider coming up makes it run, slower than a trotting horse.
func _bolt(here: Vector2) -> float:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var from := Vector2(hero.global_position.x, hero.global_position.z)
	if hero.mount == null or from.distance_to(here) > 10.0 or hero.global_position.y > 200.0:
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
	if hero.global_position.y > 200.0:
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
