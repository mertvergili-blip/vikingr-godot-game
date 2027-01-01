class_name BuildSite
extends Interactable

## One marked plot: first the timber and silver are carried here, then it is
## hewn and raised by hand, stroke by stroke.

var id := ""
var steading: Node
## Finished: only waits for the last swing to end.
var gone := false
var _chips: CPUParticles3D


func _ready() -> void:
	work_clip = "Sword_Attack"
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
	uses_axe = building
	repeats = building
	work_time = 0.72 if building else 0.0
	var plan: Dictionary = Steading.PLANS[id]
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


func interact(player: Node) -> void:
	if not Steading.stocked(id):
		steading.bring(id)
		return
	Sound.play_any("chop", 3, -3.0)
	var away: Vector3 = (global_position - player.global_position) * Vector3(1, 0, 1)
	_chips.position = to_local(player.global_position + away.normalized() * 0.75 + Vector3.UP * 0.9)
	_chips.restart()
	steading.strike(id)
