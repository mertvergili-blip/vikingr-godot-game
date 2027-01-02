extends Interactable

## Choppable tree: the axe bites a notch, it falls over and lies there until it
## is cut into logs. The stump stays; a new one grows once nobody is near.

@export var kind := 0
@export var size := 1.0
@export var hits_needed := 4
@export var yield_amount := 7
@export var respawn_time := 200.0

var _hits := 0
var _felled := false
var _tree: MeshInstance3D
var _stump: MeshInstance3D
var _chips: CPUParticles3D
var _trunk: CollisionShape3D
## Standing still it is one of many in a shared drawing; see stand_in().
var _grove: Array[MultiMeshInstance3D] = []
var _place := 0
## Lying on the ground, this way, waiting to be cut up.
var _lying := Vector3.ZERO
var _notch: Node3D
var _bite := Vector3.BACK
var _logs: Array[Node3D] = []
const CUTS := 3
const LOG := 0.95


func _ready() -> void:
	prompt_text = "Ağacı kes"
	work_time = 0.72
	toil = "fell"
	strokes = maxi(hits_needed - Perks.tools["axe"], 1)
	stand = _footing
	spot = _edge
	stroke = _blow
	add_to_group("source_wood")
	add_range(0.7)

	_tree = Mats.instance(Flora.tree_mesh(kind))
	_tree.scale = Vector3.ONE * size
	add_child(_tree)
	var kit := MeshKit.new()
	kit.tube(Mats.textured("birchbark" if kind == 3 else "bark", Color(0.80, 0.77, 0.66) if kind == 3 else Color.WHITE), [Vector3(0, -0.3, 0), Vector3(0, 0.42, 0)], [0.25 * size, 0.19 * size], 9, 0.3)
	kit.tube(Mats.textured("planks", Color(1.9, 1.6, 1.25)), [Vector3(0, 0.42, 0), Vector3(0, 0.425, 0)], [0.19 * size, 0.005], 9)
	_stump = Mats.instance(kit.commit())
	_stump.visible = false
	add_child(_stump)

	var body := StaticBody3D.new()
	_trunk = CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.28
	cyl.height = 4.0
	_trunk.shape = cyl
	_trunk.position.y = 2.0
	body.add_child(_trunk)
	add_child(body)

	_chips = CPUParticles3D.new()
	_chips.emitting = false
	_chips.one_shot = true
	_chips.explosiveness = 0.95
	_chips.amount = 12
	_chips.lifetime = 0.8
	_chips.direction = Vector3.UP
	_chips.spread = 75.0
	_chips.initial_velocity_min = 1.8
	_chips.initial_velocity_max = 3.6
	var chip := BoxMesh.new()
	chip.size = Vector3(0.09, 0.025, 0.05)
	chip.material = Mats.flat(Color(0.66, 0.48, 0.29))
	_chips.mesh = chip
	_chips.position.y = 1.0
	add_child(_chips)


## From now on `grove` draws this tree, until somebody takes an axe to it.
func stand_in(grove: Array[MultiMeshInstance3D], place: int) -> void:
	_grove = grove
	_place = place
	_tree.hide()


func _step_out() -> void:
	for g in _grove:
		g.multimesh.set_instance_transform(_place, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), position - Vector3(0, 5, 0)))
	_tree.show()


func _step_back() -> void:
	if not _grove.is_empty() and not _felled and _hits == 0:
		for g in _grove:
			g.multimesh.set_instance_transform(_place, transform * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
		_tree.hide()


func can_interact() -> bool:
	return not _felled or (_lying != Vector3.ZERO and _logs.size() < CUTS)


func _ground(p: Vector3) -> Vector3:
	var land := get_node_or_null("/root/Main/Terrain")
	return Vector3(p.x, land.get_height(p.x, p.z) if land else global_position.y, p.z)


## Upright: an axe's length from the trunk. Down: beside the next cut.
func _footing(who: Node3D, n: int) -> Vector3:
	if _lying != Vector3.ZERO:
		var side := _lying.cross(Vector3.UP)
		side *= signf(side.dot((who.global_position - global_position) * Vector3(1, 0, 1)) + 0.0001)
		return _ground(global_position + _lying * (0.55 + LOG * (n + 1)) + side * 0.80)
	if n == 0 and _notch == null:
		_bite = ((who.global_position - global_position) * Vector3(1, 0, 1)).normalized()
	return _ground(global_position + _bite * (0.17 * size + 0.80))


func _edge(_who: Node3D, n: int) -> Vector3:
	if _lying != Vector3.ZERO:
		return _ground(global_position + _lying * (0.55 + LOG * (n + 1))) + Vector3.UP * 0.30 * size
	return global_position + _bite * 0.17 * size + Vector3.UP * 0.55


func _blow(n: int) -> void:
	_step_out()
	Sound.play_any("chop", 3, -3.0)
	_chips.position = to_local(_edge(null, n))
	_chips.restart()
	if _lying != Vector3.ZERO:
		_cut_log(n)
		return
	_hits = n + 1
	if _notch == null:
		_notch = Node3D.new()
		var kit := MeshKit.new()
		var fresh := Mats.flat(Color(0.80, 0.62, 0.40))
		kit.box(fresh, Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0, 0.055, 0)), Vector3(0.26, 0.13, 0.05), 0)
		kit.box(fresh, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, -0.045, 0)), Vector3(0.27, 0.07, 0.05), 0)
		kit.box(Mats.flat(Color(0.22, 0.13, 0.07)), Transform3D(Basis(), Vector3(0, -0.006, 0.008)), Vector3(0.25, 0.018, 0.05), 0)
		_notch.add_child(Mats.instance(kit.commit(), false))
		_tree.add_child(_notch)
		_notch.global_transform = Transform3D(Basis(Vector3.UP.cross(_bite), Vector3.UP, _bite), _edge(null, 0) + _bite * 0.012)
	_notch.scale = Vector3.ONE * size * lerpf(0.45, 1.05, float(n + 1) / strokes)
	var tw := create_tween()
	tw.tween_property(_tree, "rotation:z", 0.022, 0.06)
	tw.tween_property(_tree, "rotation:z", -0.014, 0.09)
	tw.tween_property(_tree, "rotation:z", 0.0, 0.14)


func interact(_player: Node) -> void:
	if _lying != Vector3.ZERO:
		_gather()
		return
	_felled = true
	prompt_text = ""
	_trunk.disabled = true
	Sound.play_at("tree_fall", global_position, -1.0)
	_stump.visible = true
	var away := _clear_way()
	var axis := (global_basis.inverse() * Vector3.UP.cross(away)).normalized()
	var start := Basis().scaled(Vector3.ONE * size)
	var rise := (_ground(global_position + away * 4.0).y - global_position.y) / 4.0
	var aside := global_basis.inverse() * (away * 0.42)
	var flat := PI * 0.5 - atan(rise)
	if _notch:
		_notch.hide()
	var fall := create_tween()
	# It tips over the hinge, then the butt slips off the stump.
	fall.tween_method(func(a: float) -> void:
		_tree.basis = Basis(axis, a) * start
		_tree.position = Vector3(0, 0.42 - 0.42 * cos(a), 0) + aside * smoothstep(0.6, 1.5, a) - Vector3(0, 0.30 * smoothstep(1.0, 1.55, a), 0), 0.0, flat, 1.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	fall.tween_callback(func() -> void:
		Sound.play_at("land", global_position + away * 3.0, 0.0)
		_dust(away))
	# The crown gives once more before it lies still.
	fall.tween_property(_tree, "position:y", 0.20, 0.12)
	fall.tween_property(_tree, "position:y", 0.12, 0.16)
	fall.tween_callback(func() -> void:
		_lying = away
		toil = "split"
		strokes = CUTS
		prompt_text = "Kütüğü böl")


## Falls away from the axe, but never onto a house or another trunk.
func _clear_way() -> Vector3:
	var space := get_world_3d().direct_space_state
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var way := (-_bite).rotated(Vector3.UP, turn)
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.3 + way * 0.5, _ground(global_position + way * 5.5) + Vector3.UP * 1.3, 1)
		if space.intersect_ray(q).is_empty():
			return way
	return -_bite


func _dust(away: Vector3) -> void:
	var p := Structures._particles(away * 3.0 + Vector3.UP * 0.2, 16, 1.2, 0.55, false, [Color(0.52, 0.46, 0.34, 0.45), Color(0.5, 0.45, 0.34, 0.0)], [0.5, 1.5])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.6
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_max = 1.6
	p.emitting = true
	add_child(p)
	get_tree().create_timer(2.5).timeout.connect(p.queue_free)


## One log comes off; with the first cut the crown is dragged aside.
func _cut_log(n: int) -> void:
	if n == 0:
		var tw := create_tween()
		tw.tween_property(_tree, "scale", Vector3.ONE * 0.05, 0.55).set_ease(Tween.EASE_IN)
		tw.tween_callback(_tree.hide)
		for i in CUTS:
			var l := Toil.log_(LOG - 0.05, 0.16 * size, "birchbark" if kind == 3 else "bark")
			add_child(l)
			_logs.append(l)
			var at := _ground(global_position + _lying * (0.55 + LOG * (i + 0.5))) + Vector3.UP * 0.15 * size
			l.global_transform = Transform3D(Basis(_lying, Vector3.UP, _lying.cross(Vector3.UP)), at)
		_logs.resize(CUTS)
	var l := _logs[n]
	var side := _lying.cross(Vector3.UP)
	var t := create_tween().set_parallel()
	t.tween_property(l, "global_position", l.global_position + side * (0.12 if n % 2 == 0 else -0.10) + _lying * 0.05, 0.3).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "rotation:y", l.rotation.y + (0.10 if n % 2 == 0 else -0.12), 0.3)


func _gather() -> void:
	prompt_text = ""
	_lying = Vector3.ZERO
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	for i in _logs.size():
		var l := _logs[i]
		var from := l.global_position
		var t := create_tween()
		t.tween_interval(0.12 * i)
		t.tween_method(func(k: float) -> void:
			l.global_position = from.lerp(hero.global_position + Vector3.UP * 1.25, k) + Vector3.UP * sin(k * PI) * 0.3
			l.scale = Vector3.ONE * (1.0 - 0.4 * k), 0.0, 1.0, 0.4)
		t.tween_callback(l.queue_free)
	gain("wood", yield_amount + (2 if Perks.tools["axe"] > 1 else 0))
	if hero.has_method("shoulder"):
		hero.shoulder("wood")
	_grow_back()


## Not before its time, and never before somebody's eyes.
func _grow_back() -> void:
	await get_tree().create_timer(respawn_time, false).timeout
	while is_inside_tree():
		var hero: Node3D = get_tree().get_first_node_in_group("player")
		if hero and hero.global_position.distance_to(global_position) > 26.0:
			_regrow()
			return
		await get_tree().create_timer(5.0, false).timeout


func _regrow() -> void:
	_hits = 0
	_felled = false
	_logs.clear()
	if _notch:
		_notch.queue_free()
		_notch = null
	toil = "fell"
	strokes = maxi(hits_needed - Perks.tools["axe"], 1)
	prompt_text = "Ağacı kes"
	_trunk.disabled = false
	_stump.visible = false
	_tree.position = Vector3.ZERO
	_tree.basis = Basis().scaled(Vector3.ONE * size)
	_tree.visible = true
	_step_back()
