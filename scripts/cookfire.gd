class_name Cookfire
extends InteractPoint

## Meat or fish on a stick over a real fire: it is turned, it browns, it is
## eaten. Raw flesh out of the bag feeds nobody.

const TURNS := 3
## How far from the middle of the fire one kneels.
var _off := 1.55
## On one side only, where a hearth stands in the way: direction or zero.
var _side := Vector3.ZERO
var _what := "meat"
var _spit: Node3D
var _steam: CPUParticles3D


static func over(fire: Vector3, off: float, side := Vector3.ZERO) -> Cookfire:
	var c := Cookfire.new()
	c._off = off
	c._side = side
	c.position = fire
	return c


func _ready() -> void:
	add_range(_off + 0.45)
	add_to_group("cookfire")
	toil = "roast"
	strokes = TURNS
	available = func() -> bool: return _choice() != ""
	stand = func(who: Node3D, _n: int) -> Vector3:
		var at := global_position + _way(who) * _off
		at.y = who.global_position.y
		return at
	spot = func(who: Node3D, _n: int) -> Vector3: return global_position + _way(who) * 0.34 + Vector3.UP * 0.52
	kit = _take
	stroke = _brown


func _process(_delta: float) -> void:
	var c := _choice()
	if c != "":
		prompt_text = "Et kızart" if c == "meat" else "Balık kızart"


func _choice() -> String:
	return "meat" if Inventory.get_amount("meat") > 0 else "fish" if Inventory.get_amount("fish") > 0 else ""


func _way(who: Node3D) -> Vector3:
	if _side != Vector3.ZERO:
		return _side
	var d := (who.global_position - global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.1 else Vector3.BACK


func _take() -> Array:
	_what = _choice()
	_spit = Toil.spit(_what, 0.0)
	_steam = Structures.smoke(Vector3(0, 0.66, 0), 0.10)
	_spit.add_child(_steam)
	return [_spit, null]


## Darker with every turn, and fat hisses in the embers.
func _brown(n: int) -> void:
	if is_instance_valid(_spit):
		var old := _spit.get_node("Meat")
		old.name = "Old"
		old.queue_free()
		_spit.add_child(Toil.joint(_what, float(n + 1) / TURNS))
	Sound.play_at("milk", global_position, -13.0)


func interact(who: Node) -> void:
	if Inventory.get_amount(_what) <= 0:
		return
	Hero.eat(_what, true)
	who.munch(Toil.bite(_what), "roasted")
