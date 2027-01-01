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

var _cooldown := 0.0
var _terrain: Node
var _target := Vector2.ZERO
var _rest := 1.0
var _t := 0.0
var _call_in := randf_range(4.0, 25.0)
var _legs: Array[MeshInstance3D] = []
var _head: Node3D
var _fleece: MeshInstance3D


func _ready() -> void:
	_terrain = get_node(terrain_path)
	if not stray:
		add_to_group("source_" + resource_type)
	add_range(1.1 if stray else 0.6)
	work_clip = "Fixing_Kneeling"
	work_time = 1.6
	work_sound = "milk" if goat else "shear"
	home = Vector2(position.x, position.z)
	_target = home
	_t = randf() * 10.0
	_build()


func _ball(mat: Material, at: Vector3, size: Vector3, parent: Node3D) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 14
	s.rings = 8
	s.material = mat
	var mi := Mats.instance(s)
	mi.position = at
	mi.scale = size
	parent.add_child(mi)
	return mi


func _build() -> void:
	var coat := Mats.textured("cloth", Color(0.5, 0.38, 0.28), 3.0) if goat else Mats.textured("cloth", Color(1.15, 1.1, 0.98), 3.0)
	var skin := Mats.flat(Color(0.34, 0.25, 0.19)) if goat else Mats.flat(Color(0.14, 0.12, 0.11))
	_fleece = _ball(coat, Vector3(0, 0.66, 0), Vector3(0.46, 0.46, 0.95) if goat else Vector3(0.62, 0.58, 1.02), self)
	if not goat:
		for i in 9:
			_ball(coat, Vector3(sin(i * 2.4) * 0.2, 0.72 + cos(i * 1.9) * 0.1, -0.36 + i * 0.09), Vector3.ONE * 0.36, self)
	_ball(coat, Vector3(0, 0.72, 0.52), Vector3(0.14, 0.2, 0.14), self)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var kit := MeshKit.new()
			kit.tube(skin, [Vector3(0, 0, 0), Vector3(0, -0.25, 0.01), Vector3(0, -0.5, 0)], [0.07, 0.045, 0.045], 7)
			var leg := Mats.instance(kit.commit())
			leg.position = Vector3(x * 0.16, 0.5, z * 0.32)
			add_child(leg)
			_legs.append(leg)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.84, -0.46)
	add_child(_head)
	_ball(coat if goat else skin, Vector3(0, 0.03, -0.1), Vector3(0.2, 0.23, 0.38), _head)
	_ball(skin, Vector3(0, -0.02, -0.25), Vector3(0.13, 0.13, 0.14), _head)
	for s: float in [-1.0, 1.0]:
		_ball(skin, Vector3(s * 0.14, 0.07, 0.0), Vector3(0.16, 0.05, 0.08), _head)
		_ball(Mats.flat(Color(0.02, 0.02, 0.02), 0.2), Vector3(s * 0.085, 0.07, -0.16), Vector3.ONE * 0.035, _head)
		if goat:
			var kit := MeshKit.new()
			kit.tube(Mats.flat(Color(0.55, 0.5, 0.42)), [Vector3(s * 0.05, 0.12, -0.03), Vector3(s * 0.08, 0.27, 0.03), Vector3(s * 0.12, 0.34, 0.16)], [0.03, 0.022, 0.006], 6)
			_head.add_child(Mats.instance(kit.commit()))
	if goat:
		_ball(coat, Vector3(0, -0.13, -0.2), Vector3(0.06, 0.18, 0.06), _head)


func _process(delta: float) -> void:
	_t += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = randf_range(14.0, 45.0)
		Sound.play_at("goat" if goat else "sheep%d" % (randi() % 2), global_position, -3.0)
	if stray:
		_follow_rope()
	prompt_text = "İpi boynuna geçir" if stray else (("Süt sağ" if goat else "Yün kırk") if _cooldown <= 0.0 else "Dinleniyor  %d sn" % ceili(_cooldown))
	var here := Vector2(position.x, position.z)
	var moving := here.distance_to(_target) > 0.15 and _rest <= 0.0 and not (led and here.distance_to(_target) < 1.9)
	if moving:
		var d := here.direction_to(_target)
		here += d * delta * (clampf((here.distance_to(_target) - 1.6) * 2.2, 0.6, 7.0) if led else 0.55)
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y), delta * (8.0 if led else 3.0))
	else:
		_rest -= delta
		if _rest <= -0.01 and here.distance_to(_target) <= 0.15:
			_rest = randf_range(3.0, 9.0)
			_target = home + Vector2.from_angle(randf() * TAU) * randf() * roam
	position = Vector3(here.x, _terrain.get_height(here.x, here.y), here.y)
	for i in 4:
		_legs[i].rotation.x = sin(_t * (13.0 if led else 7.0) + (PI if i in [1, 2] else 0.0)) * 0.45 if moving else 0.0
	var graze := 0.95 if not moving and sin(_t * 0.5) > -0.2 else 0.0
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


func interact(_player: Node) -> void:
	if stray:
		led = true
		Sound.play_at("sheep0", global_position, 0.0)
		hud(self).toast("Peşinden geliyor. Ağıla götür")
		return
	_cooldown = cooldown_time * (2.0 if GameClock.is_winter() else 1.0)
	_rest = 2.0
	gain(resource_type, 1)
