extends Interactable

## Choppable tree: several axe blows, falls over, leaves a stump, regrows.

@export var kind := 0
@export var size := 1.0
@export var hits_needed := 4
@export var yield_amount := 5
@export var respawn_time := 90.0

var _hits := 0
var _felled := false
var _tree: MeshInstance3D
var _stump: MeshInstance3D
var _chips: CPUParticles3D
var _trunk: CollisionShape3D
## Standing still it is one of many in a shared drawing; see stand_in().
var _grove: MultiMesh
var _place := 0


func _ready() -> void:
	prompt_text = "Ağacı kes"
	work_time = 0.72
	work_clip = "Sword_Attack"
	repeats = true
	uses_axe = true
	add_to_group("source_wood")
	add_range(0.7)

	_tree = Mats.instance(Flora.tree_mesh(kind))
	_tree.scale = Vector3.ONE * size
	add_child(_tree)
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark"), [Vector3(0, -0.3, 0), Vector3(0, 0.42, 0)], [0.3 * size, 0.23 * size], 9, 0.3)
	kit.tube(Mats.textured("planks", Color(1.9, 1.6, 1.25)), [Vector3(0, 0.42, 0), Vector3(0, 0.425, 0)], [0.23 * size, 0.005], 9)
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
func stand_in(grove: MultiMesh, place: int) -> void:
	_grove = grove
	_place = place
	_tree.hide()


func _step_out() -> void:
	if _grove:
		_grove.set_instance_transform(_place, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), position - Vector3(0, 5, 0)))
		_tree.show()


func _step_back() -> void:
	if _grove and not _felled and _hits == 0:
		_grove.set_instance_transform(_place, transform * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
		_tree.hide()


func can_interact() -> bool:
	return not _felled


func interact(player: Node) -> void:
	_step_out()
	_hits += 1
	Sound.play_any("chop", 3, -3.0)
	var away: Vector3 = (global_position - player.global_position) * Vector3(1, 0, 1)
	_chips.position = to_local(global_position - away.normalized() * 0.3 + Vector3.UP)
	_chips.restart()
	if _hits < hits_needed - Perks.tools["axe"]:
		var tw := create_tween()
		tw.tween_property(_tree, "rotation:z", 0.035, 0.06)
		tw.tween_property(_tree, "rotation:z", -0.02, 0.09)
		tw.tween_property(_tree, "rotation:z", 0.0, 0.14)
		return
	_felled = true
	prompt_text = ""
	_trunk.disabled = true
	Sound.play_at("tree_fall", global_position, -1.0)
	_stump.visible = true
	var axis := (global_basis.inverse() * Vector3.UP.cross(away.normalized())).normalized()
	var start := _tree.basis
	var fall := create_tween()
	fall.tween_method(func(a: float) -> void: _tree.basis = Basis(axis, a) * start, 0.0, PI * 0.49, 1.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(func() -> void: gain("wood", yield_amount + (2 if Perks.tools["axe"] > 1 else 0)))
	fall.tween_interval(1.2)
	fall.tween_property(_tree, "position:y", -1.6, 1.0)
	fall.tween_callback(_tree.hide)
	get_tree().create_timer(respawn_time, false).timeout.connect(_regrow)


func _regrow() -> void:
	_hits = 0
	_felled = false
	prompt_text = "Ağacı kes"
	_trunk.disabled = false
	_stump.visible = false
	_tree.position.y = 0.0
	_tree.basis = Basis()
	_tree.scale = Vector3.ONE * 0.1
	_tree.visible = true
	var tw := create_tween()
	tw.tween_property(_tree, "scale", Vector3.ONE * size, 2.5).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_step_back)
