extends Node3D

## The hunters' cabin up in the woods: nights alone, and the one who comes
## for the meat.

## On the flat of the ridge, the door away from the village.
const AT := Vector2(-15, -90)
const YARD := AT + Vector2(0, -7.5)

var _terrain: Node
var _bear: Predator
var _busy := false


func _ready() -> void:
	add_to_group("cabin")
	_terrain = get_node("../Terrain")
	var hut := Homes.raise("Cabin", "log", "Kulübeye gir")
	var floor_y := Homes.floor_over(_terrain, Vector3(AT.x, AT.y, PI))
	hut.position = Vector3(AT.x, floor_y, AT.y)
	hut.rotation.y = PI
	add_child(hut)
	var pile := Structures.log_pile()
	pile.position = _ground(AT - Vector2(4.9, 1.5))
	pile.rotation.y = PI * 0.5
	add_child(pile)
	var fire := Structures.campfire()
	fire.position = _ground(YARD - Vector2(4.2, 1.0))
	fire.scale = Vector3.ONE * 0.7
	add_child(fire)
	add_child(_rack())
	var door := InteractPoint.create("Kulübede geceyi bekle", 1.6, _wait_out)
	add_child(door)
	# By the bed.
	door.global_position = hut.position + Vector3(-0.95, 0, 1.35)
	door.available = func() -> bool: return Hero.has("cabin_started") and not Hero.has("bear_slain") and not _busy
	door.add_to_group("cabin_door")


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


## A frame with hides stretched on it.
func _rack() -> Node3D:
	var kit := MeshKit.new()
	var wood := Mats.textured("bark", Color(1.1, 1.0, 0.9))
	for s: float in [-1.0, 1.0]:
		kit.tube(wood, [Vector3(s, -0.2, 0), Vector3(s, 2.0, 0)], [0.05, 0.04], 6)
	kit.tube(wood, [Vector3(-1.2, 1.85, 0), Vector3(1.2, 1.85, 0)], [0.035, 0.035], 6)
	kit.tube(wood, [Vector3(-1.1, 0.45, 0), Vector3(1.1, 0.45, 0)], [0.03, 0.03], 6)
	var hide := Mats.textured("fur", Color(0.60, 0.42, 0.28))
	kit.box(hide, Transform3D(Basis(), Vector3(-0.42, 1.15, 0)), Vector3(0.72, 1.2, 0.02))
	kit.box(hide, Transform3D(Basis(), Vector3(0.48, 1.22, 0)), Vector3(0.6, 1.0, 0.02))
	var n := Mats.instance(kit.commit())
	n.position = _ground(AT - Vector2(-5.9, 3.9))
	n.rotation.y = 0.9 + PI
	return n


func _wait_out() -> void:
	if _busy:
		return
	_busy = true
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	hero.set_enabled(false)
	await Curtain.close(1.0)
	get_tree().call_group("hunt", "clear_beasts")
	GameClock.day += 2
	GameClock.time_of_day = 0.31
	GameClock.time_changed.emit(0.31)
	GameClock.set_process(false)
	Folk.catch_up()
	Hero.health = Hero.MAX_HEALTH
	Hero.food = maxf(Hero.food, 45.0)
	hero.place(_ground(AT - Vector2(0, 6.5)) + Vector3.UP * 0.1, 0.0)
	_bear = get_tree().get_first_node_in_group("hunt").release("bear", YARD - Vector2(-3.0, 9.0), false)
	_bear.stand_and_fight = true
	_bear.rotation.y = 0.0
	_bear._yaw = 0.0
	_bear.home = YARD - Vector2(-3.0, 9.0)
	_bear.angered.connect(func(_who: Predator) -> void:
		Interactable.hud(self).banner("Ayı", "Pençesini karşıla, sendelerken bitir")
		Sound.battle = true)
	_bear.enraged.connect(func() -> void:
		hero.shake(1.2)
		Interactable.hud(self).toast("Ayı deliye döndü"))
	_bear.fell.connect(func(_who: Deer) -> void:
		Interactable.hud(self).set_champion("", 0.0)
		hero.shake(1.0))
	await Curtain.tell(["İlk gece rüzgâr kapıyı yokladı. Ateşle konuştun, cevap vermedi.",
		"İkinci gün tuzağa bir geyik düştü. Asıp bıraktın.", "Üçüncü sabah dışarıdan bir ses geldi. Kemik sesi.", "Baltanı aldın. Kapıyı açtın."])
	hero.set_enabled(true)
	await Curtain.open(1.4)
	Interactable.hud(self).banner("Yalnız değilsin", "Tuzaktaki eti bir ayı bulmuş")


func _process(_delta: float) -> void:
	if not is_instance_valid(_bear) or not _bear.is_alive():
		return
	if _bear.angry():
		Interactable.hud(self).set_champion("Ayı", _bear.health / _bear.full_health)


## Carried off beaten: the bear keeps the clearing until the next try.
func abandon() -> void:
	if is_instance_valid(_bear):
		_bear.queue_free()
	_end()


func done() -> void:
	_end()


func _end() -> void:
	if not _busy:
		return
	_busy = false
	Interactable.hud(self).set_champion("", 0.0)
	GameClock.set_process(true)
