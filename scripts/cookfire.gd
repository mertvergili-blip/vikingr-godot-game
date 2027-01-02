class_name Cookfire
extends InteractPoint

## A fire to cook on. Meat or fish goes on a stick and is turned until it
## browns; anything better goes into the pot and is stirred. Raw flesh out of
## the bag feeds nobody.

const TURNS := 3
const STIRS := 4
## How far from the middle of the fire one stands or kneels.
var _off := 1.55
## On one side only, where a hearth stands in the way: direction or zero.
var _side := Vector3.ZERO
var _what := "meat"
## What has been chosen and is being made, or nothing.
var _making := ""
var _since := 0.0
var _spit: Node3D
var _steam: CPUParticles3D
var _pot: Node3D
var _menu: Kitchen


static func over(fire: Vector3, off: float, side := Vector3.ZERO) -> Cookfire:
	var c := Cookfire.new()
	c._off = off
	c._side = side
	c.position = fire
	return c


func _ready() -> void:
	add_range(_off + 0.45)
	add_to_group("cookfire")
	_menu = Kitchen.new()
	_menu.fire = self
	add_child(_menu)
	available = func() -> bool: return _making != "" or not Kitchen.choices().is_empty()
	stand = func(who: Node3D, _n: int) -> Vector3:
		var at := global_position + _way(who) * _off
		at.y = who.global_position.y
		return at
	spot = func(who: Node3D, n: int) -> Vector3:
		if toil != "stir":
			return global_position + _way(who) * 0.34 + Vector3.UP * 0.52
		return _pot.global_position + Vector3.UP * (0.66 if _pot and not _pot.has_meta("flat") else 0.56) + _way(who) * (0.06 if n % 2 == 0 else 0.0)
	kit = _take
	stroke = _work_on


func _process(delta: float) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero == null or hero.get("_work") == self:
		_since = 0.0
		return
	if _making != "":
		_since += delta
		# Walked away from it: everything is still in the bag.
		if _since > 6.0:
			_making = ""
			_clear_pot()
		return
	var can := Kitchen.choices()
	var plain: bool = can.all(func(c: String) -> bool: return c in ["meat", "fish"])
	if can.is_empty():
		return
	toil = "roast" if plain else ""
	strokes = TURNS
	_what = "meat" if can.has("meat") else "fish"
	prompt_text = "Yemek pişir" if not plain else "Et kızart" if _what == "meat" else "Balık kızart"


func _way(who: Node3D) -> Vector3:
	if _side != Vector3.ZERO:
		return _side
	var d := (who.global_position - global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.1 else Vector3.BACK


## Chosen from the panel: sets up what it needs and goes to work.
func begin(what: String) -> void:
	get_tree().call_group("service_panel", "close")
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_making = what
	_what = what
	_since = 0.0
	begun = 0
	var roast := what in ["meat", "fish"]
	toil = "roast" if roast else "stir"
	strokes = TURNS if roast else STIRS
	if not roast:
		_clear_pot()
		var flat := what in ["bread", "omelette"]
		_pot = Yard.pot(flat)
		if flat:
			_pot.set_meta("flat", true)
		add_child(_pot)
		_pot.global_position = global_position + _way(hero) * maxf(_off - 0.92, 0.1)
		_steam = Structures.smoke(Vector3(0, 0.72, 0), 0.16)
		_pot.add_child(_steam)
	hero.labour.call_deferred(self)


func _clear_pot() -> void:
	if is_instance_valid(_pot):
		_pot.queue_free()
	_pot = null


func _take() -> Array:
	if toil == "stir":
		return [Toil.stick(0.66), null]
	_spit = Toil.spit(_what, 0.0)
	_steam = Structures.smoke(Vector3(0, 0.66, 0), 0.10)
	_spit.add_child(_steam)
	return [_spit, null]


## Darker with every turn, and fat hisses in the embers.
func _work_on(n: int) -> void:
	if toil == "roast" and is_instance_valid(_spit):
		var old := _spit.get_node("Meat")
		old.name = "Old"
		old.queue_free()
		_spit.add_child(Toil.joint(_what, float(n + 1) / TURNS))
	Sound.play_at("milk", global_position, -13.0)


func interact(who: Node) -> void:
	if _making == "" and toil == "":
		Interactable.hud(self).open_panel(_menu)
		return
	var made := _what
	_making = ""
	if not Kitchen.can(made):
		_clear_pot()
		return
	Kitchen.serve(made)
	if made in ["meat", "fish"]:
		who.munch(Toil.bite(made), "roasted")
		return
	who.munch(Toil.morsel("bread") if made in ["bread", "omelette"] else Yard.bowl(), "roasted")
	Interactable.hud(self).toast("%s hazır. %s" % [Kitchen.MEALS[made]["n"], Kitchen.MEALS[made]["does"]])
	_share()
	var left := _pot
	get_tree().create_timer(14.0).timeout.connect(func() -> void:
		if is_instance_valid(left) and left == _pot and _making == "":
			_clear_pot())


## Whoever is near gets a bowl, once a day each.
func _share() -> void:
	var told := 0
	for n: Node in get_tree().current_scene.get_children():
		if told >= 2 or not n is Node3D or not Folk.PEOPLE.has(String(n.name)) or not n.visible or (n as Node3D).global_position.distance_to(global_position) > 7.0:
			continue
		var who := String(n.name)
		if int(Hero.flags.get("fed_" + who, -1)) == GameClock.day:
			continue
		Hero.flags["fed_" + who] = GameClock.day
		Folk.deed("fed", who)
		if told == 0:
			Interactable.hud(self).bark(n, ["Bu koku beni buraya kadar yürüttü. Sağ ol.", "İçim ısındı. Ellerin dert görmesin.", "Bir kepçe daha var mı?"].pick_random(), 4.0)
		told += 1
