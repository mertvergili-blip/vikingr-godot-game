class_name BuildSite
extends Interactable

## One marked plot: first the timber and silver are carried here, then it is
## hewn and raised by hand, stroke by stroke.

var id := ""
var steading: Node
## Finished: only waits for the last swing to end.
var gone := false
var _busy := false
var _chips: CPUParticles3D
var _bench: Node3D


## Two legs and a beam to work on.
func _trestle() -> Node3D:
	var made := MeshKit.new()
	var wood := Structures._wood()
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			made.tube(Mats.textured("bark", Color(1.3, 1.2, 1.1)), [Vector3(s * 0.46, -0.1, z * 0.24), Vector3(s * 0.42, 0.68, z * 0.05)], [0.035, 0.03], 7)
		made.box(wood, Transform3D(Basis(), Vector3(s * 0.43, 0.69, 0)), Vector3(0.08, 0.05, 0.34), 2)
	made.box(Mats.textured("planks", Color(1.5, 1.2, 0.9)), Transform3D(Basis(), Vector3(0, 0.765, 0)), Vector3(1.35, 0.10, 0.20), 0)
	for i in 4:
		made.tube(Mats.flat(Color(0.2, 0.2, 0.21), 0.5, 0.6), [Vector3(-0.36 + 0.24 * i, 0.80, 0.02), Vector3(-0.36 + 0.24 * i, 0.828, 0.02)], [0.008, 0.012], 6)
	var root := Mats.instance(made.commit())
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.35, 0.9, 0.36)
	cs.shape = shape
	cs.position.y = 0.45
	body.add_child(cs)
	root.add_child(body)
	return root


func _ready() -> void:
	_bench = _trestle()
	add_child(_bench)
	_bench.position = {"hut": Vector3(0.95, 0, -0.9), "field": Vector3(-1.1, 0, -0.2), "house": Vector3(-1.1, 0, -0.5), "dock": Vector3(0.0, 0, -0.9)}.get(id, Vector3(1, 0, 0))
	_bench.rotation.y = {"hut": 1.2, "field": -1.5, "house": -1.3, "dock": 0.0}.get(id, 0.0)
	stand = func(_who: Node3D, _n: int) -> Vector3:
		var p: Vector3 = _bench.to_global(Vector3(0, 0, 0.56))
		return Vector3(p.x, maxf(steading._terrain.get_height(p.x, p.z), global_position.y if id == "dock" else -9.0), p.z)
	spot = func(_who: Node3D, n: int) -> Vector3: return _bench.to_global(Vector3(-0.36 + 0.24 * ((n * 2) % 4), 0.83, 0.02))
	stroke = _strike
	kit = func() -> Array: return [Toil.tool("hammer"), Toil.nail()]
	add_range(1.15)
	_chips = CPUParticles3D.new()
	_chips.emitting = false
	_chips.one_shot = true
	_chips.explosiveness = 0.95
	_chips.amount = 10
	_chips.lifetime = 0.8
	_chips.direction = Vector3.UP
	_chips.spread = 70.0
	_chips.initial_velocity_min = 1.6
	_chips.initial_velocity_max = 3.2
	var chip := BoxMesh.new()
	chip.size = Vector3(0.09, 0.025, 0.05)
	chip.material = Mats.flat(Color(0.66, 0.48, 0.29))
	_chips.mesh = chip
	add_child(_chips)
	refresh()


func refresh() -> void:
	var building := Steading.stocked(id)
	work_time = 0.72 if building else 0.0
	toil = "hammer" if building else ""
	var plan: Dictionary = Steading.PLANS[id]
	strokes = int(plan["work"])
	if not _busy:
		begun = Steading.part(id, "work")
	if building:
		prompt_text = "%s: inşa et  %%%d" % [plan["short"], 100 * Steading.part(id, "work") / int(plan["work"])]
		return
	var lacks: Array[String] = []
	for res: String in ["wood", "gold"]:
		var left := Steading.lacking(id, res)
		if left > 0:
			lacks.append("%d %s" % [left, "odun" if res == "wood" else "altın"])
	prompt_text = "%s: %s %s" % [plan["short"], " ve ".join(lacks), "bırak" if _carrying() else "gerek"]


func _carrying() -> bool:
	return ["wood", "gold"].any(func(res: String) -> bool: return Steading.lacking(id, res) > 0 and Inventory.get_amount(res) > 0)


func can_interact() -> bool:
	return not gone and (Steading.stocked(id) or _carrying())


func interact(_player: Node) -> void:
	if not gone and not Steading.stocked(id):
		steading.bring(id)


func _strike(n: int) -> void:
	Sound.play_any("chop", 3, -6.0)
	_chips.position = to_local(spot.call(null, n))
	_chips.restart()
	_busy = true
	steading.strike(id)
	_busy = false
