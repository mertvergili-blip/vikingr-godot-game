class_name Errands
extends Node3D

## Small things that come up by themselves: one a day, never the same twice in
## a row, so there is always somewhere to go. Also keeps the wild horse.

const KINDS: Array[String] = ["sheep", "outlaws", "chest", "news", "herbs"]
const WOODS: Array[Vector2] = [Vector2(25, -43), Vector2(-17, -47), Vector2(9, -49), Vector2(38, -32), Vector2(50, 0), Vector2(49, 9), Vector2(-43, -25), Vector2(-30, -52), Vector2(47, -17)]
const PEN := Vector2(-15.5, 16.5)
const LASTS := 2
const NEWS := [
	["Torstein", "Gunnar", "Ağ için geyik siniri lazım"], ["Gunnar", "Bjorn", "Bıçağın ağzı yine döndü"], ["Sigrid", "Ragnhild", "Maya hazır, gelip alsın"],
	["Bjorn", "Freydis", "Geminin çivileri hazır"], ["Ragnhild", "Torstein", "Yelken bezi kurudu"], ["Freydis", "Sigrid", "Yol ekmeği on kişilik olsun"],
]

var _terrain: Node
var _tick := 0.5
var _horse: Horse
var _made: Array = []
var _foes: Array = []
var _sheep: Node3D
var _built := ""


func _ready() -> void:
	add_to_group("errands")
	_terrain = get_node("../Terrain")
	SaveGame.loaded.connect(_clear)


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _hud() -> Node:
	return Interactable.hud(self)


static func job() -> String:
	return Hero.flags.get("job", "")


static func wild_horse() -> bool:
	return not Hero.has("horse_tame") and Hero.has("met_halvard") and (GameClock.day >= 1 or QuestManager.current_index >= 1)


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active or Curtain.is_closed():
		return
	_tick = 0.4
	_keep_horse()
	_keep_job()


# --- The horse ----------------------------------------------------------

func _keep_horse() -> void:
	var tame := Hero.has("horse_tame")
	if _horse == null and (tame or wild_horse()):
		_horse = Horse.new()
		add_child(_horse)
		_horse.setup(get_node("../Hunt"), _terrain, Horse.HITCH if tame else Horse.PASTURE, true)
		if tame:
			_horse.settle()


# --- One errand at a time -----------------------------------------------

func _keep_job() -> void:
	var kind := job()
	if kind == "":
		_take_down()
		if GameClock.day >= 1 and Hero.has("met_halvard") and int(Hero.flags.get("job_day", -1)) != GameClock.day and GameClock.time_of_day > 0.27 and GameClock.time_of_day < 0.7:
			start(_next())
		return
	if GameClock.day > int(Hero.flags["job_day"]) + LASTS and not _busy():
		_hud().toast("Geç kaldın: %s" % title(kind))
		_finish()
		return
	if _built != kind:
		_take_down()
		_built = kind
		call("_set_" + kind)
	match kind:
		"sheep": _mind_sheep()
		"outlaws": _mind_outlaws()
		"herbs": _mind_herbs()


## Nothing is called off while the hero is in the middle of it.
func _busy() -> bool:
	return (is_instance_valid(_sheep) and _sheep.led) or _foes.any(func(f: Variant) -> bool: return is_instance_valid(f) and f.state != Fighter.State.POST)


func _next() -> String:
	var pool := KINDS.filter(func(k: String) -> bool: return k != Hero.flags.get("job_last", ""))
	if GameClock.is_winter():
		pool.erase("herbs")
	return pool.pick_random()


func start(kind: String) -> void:
	Hero.flags["job"] = kind
	Hero.flags["job_last"] = kind
	Hero.flags["job_day"] = GameClock.day
	Hero.flags["job_at"] = randi() % (NEWS.size() if kind == "news" else WOODS.size())
	if kind == "news":
		for i in NEWS.size():
			var n: Array = NEWS[(int(Hero.flags["job_at"]) + i) % NEWS.size()]
			if Folk.here(n[0]) and Folk.here(n[1]):
				Hero.flags["job_at"] = (int(Hero.flags["job_at"]) + i) % NEWS.size()
				break
	for i in 3:
		Hero.flags.erase("herb%d" % i)
	_hud().toast("Yeni yan iş: %s" % title(kind))
	_hud()._refresh_quest()
	SaveGame.request()


static func title(kind: String) -> String:
	match kind:
		"sheep": return "Kaçan koyunu ağıla getir"
		"outlaws": return "Ormandaki iki haydudu kov"
		"chest": return "Kıyıya vuran sandığa bak"
		"herbs":
			var n := 0
			for i in 3:
				n += 1 if Hero.has("herb%d" % i) else 0
			return "Auður için üç civanperçemi topla  %d / 3" % n
		"news":
			var n: Array = NEWS[int(Hero.flags.get("job_at", 0))]
			return "Haber götür: %s" % Folk.label(n[1])
	return ""


## The last thing said about an errand, and what it was worth.
func _done(fame: int, gold: int, saga: String, goods := {}) -> void:
	var words := "+%d Şöhret" % fame
	Fame.add_player_fame(fame)
	if gold > 0:
		Inventory.add("gold", gold)
		words += "  ·  +%d altın" % gold
	for res: String in goods:
		Inventory.add(res, goods[res])
		words += "  ·  +%d %s" % [goods[res], _hud().NAMES[res].to_lower()]
	Sound.play("quest", -5.0)
	_hud().toast("Yan iş bitti  ·  " + words)
	if saga != "":
		Hero.write(saga)
	_finish()


func _finish() -> void:
	Hero.flags.erase("job")
	_take_down()
	_hud()._refresh_quest()
	SaveGame.request()


func _take_down() -> void:
	_built = ""
	for n: Variant in _made:
		if is_instance_valid(n):
			n.queue_free()
	_made.clear()
	_foes.clear()
	_sheep = null


func _clear() -> void:
	_take_down()
	if is_instance_valid(_horse):
		_horse.queue_free()
	_horse = null


func _spot() -> Vector2:
	return WOODS[int(Hero.flags["job_at"]) % WOODS.size()]


## A patch without trees near `p`, wide enough to stand in.
func _room(p: Vector2, wide := 2.2) -> Vector2:
	var ball := SphereShape3D.new()
	ball.radius = wide
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	for i in 40:
		var at := p + Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 1.5
		q.transform.origin = _ground(at) + Vector3.UP * (wide + 1.0)
		if _terrain.slope(at.x, at.y) < 0.35 and _terrain.get_height(at.x, at.y) > 1.2 and get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return at
	return p


func _put(node: Node3D, at: Vector2) -> Node3D:
	add_child(node)
	node.global_position = _ground(at)
	_made.append(node)
	return node


## What the marker over the world should point at.
func goal() -> Array:
	match job():
		"news":
			var n: Array = NEWS[int(Hero.flags["job_at"])]
			return [get_node_or_null("../" + n[1]), Folk.label(n[1])]
		"sheep":
			if is_instance_valid(_sheep):
				return [_made[1], "Ağıl"] if _sheep.led else [_sheep, "Kaçan koyun"]
		"outlaws":
			for f: Variant in _foes:
				if is_instance_valid(f) and f.is_alive():
					return [f, "Haydutlar"]
		"chest", "herbs":
			for n: Variant in _made:
				if is_instance_valid(n) and n is InteractPoint and not n.is_queued_for_deletion():
					return [n, "Sandık" if job() == "chest" else "Civanperçemi"]
	return []


# --- Sheep --------------------------------------------------------------

func _set_sheep() -> void:
	_sheep = preload("res://scenes/animal_resource.tscn").instantiate()
	var at := _room(_spot())
	_sheep.terrain_path = NodePath("../../Terrain")
	_sheep.position = _ground(at)
	_sheep.stray = true
	add_child(_sheep)
	_made.append(_sheep)
	var post := Marker3D.new()
	_put(post, PEN)


func _mind_sheep() -> void:
	if is_instance_valid(_sheep) and _sheep.led and Vector2(_sheep.position.x, _sheep.position.z).distance_to(PEN) < 7.0:
		_done(5, 12, "Ormana kaçan koyunu iple ağıla indirdim. Yol boyunca söylendi.", {"wool": 2})


# --- Outlaws ------------------------------------------------------------

func _set_outlaws() -> void:
	var at := _room(_spot(), 2.6)
	var fire := Structures.campfire()
	_put(fire, at)
	for i in 2:
		var f := Fighter.new()
		f.side = "saxon"
		f.fighter_name = "Haydut"
		f.health = 52.0 if i == 0 else 42.0
		f.power = 9.0
		f.weapon = "axe" if i == 0 else "knife"
		f.outfit = {"tunic": Color(0.30, 0.27, 0.22) if i == 0 else Color(0.36, 0.24, 0.18), "trim": Color(0.24, 0.20, 0.16), "hair": Color(0.20, 0.14, 0.09), "beard": 1.1 if i == 0 else 0.5, "long_hair": i == 0, "hood": i == 1, "fur": i == 0}
		f.shield_color = Color(0.30, 0.27, 0.24)
		add_child(f)
		f.global_position = _ground(at + Vector2(1.9 if i == 0 else -1.7, 0.6)) + Vector3.UP * 0.1
		f.look_at(_ground(at) * Vector3(1, 0, 1) + Vector3.UP * f.global_position.y)
		_made.append(f)
		_foes.append(f)


func _mind_outlaws() -> void:
	if not _foes.is_empty() and not _foes.any(func(f: Variant) -> bool: return is_instance_valid(f) and f.is_alive()):
		_done(7, 22, "Ormanda yol kesen iki haydut vardı. Artık yoklar.")


## The hero was carried home from their fire.
func beaten() -> Array:
	if job() != "outlaws" or not _busy():
		return []
	_finish()
	return ["Ateşin yanında iki gölge. Birinin baltası havada.", "Gunnar'ın oku haydutları kaçırmış. Seni o taşımış."]


# --- Chest --------------------------------------------------------------

func _set_chest() -> void:
	var xs := [-34.0, -24.0, 22.0, 32.0, 41.0, 13.0, -40.0, 28.0, 37.0]
	var x: float = xs[int(Hero.flags["job_at"]) % xs.size()]
	var z := 10.0
	while z < 60.0 and _terrain.get_height(x, z) > 0.55:
		z += 0.5
	var p := InteractPoint.create("Sandığı aç", 1.3, _open_chest, 1.4, "Fixing_Kneeling")
	p.work_sound = "chop0"
	p.reaches = 2
	p.grasp = func(_who: Node3D, n: int) -> Vector3: return p.global_position + Vector3.UP * (0.62 - 0.14 * n)
	var box := Structures.crate(0.7)
	box.rotation = Vector3(0.16, x, 0.10)
	p.add_child(box)
	_put(p, Vector2(x, z))


func _open_chest() -> void:
	match int(Hero.flags["job_at"]) % 3:
		0: _done(3, 18, "Deniz bir sandık getirdi. Sahibini getirmedi.")
		1:
			Hero.arrows += 10
			_done(3, 6, "Batık bir geminin sandığından on ok çıktı.")
			_hud().toast("+10 ok")
		2: _done(3, 8, "Kıyıda bir sandık yün buldum, üstünde yabancı bir damga.", {"wool": 4})


# --- Herbs --------------------------------------------------------------

func _set_herbs() -> void:
	for i in 3:
		if Hero.has("herb%d" % i):
			continue
		var at := _room(_spot() + Vector2.from_angle(i * TAU / 3.0 + 0.5) * 7.0, 1.0)
		var p := InteractPoint.create("Civanperçemi topla", 1.2, _pick.bind(i), 1.0, "Fixing_Kneeling")
		p.add_child(_yarrow())
		p.grasp = func(_who: Node3D, _n: int) -> Vector3: return p.global_position + Vector3.UP * 0.16
		p.held = func() -> Node3D:
			var bunch := _yarrow()
			bunch.scale = Vector3.ONE * 0.6
			return bunch
		_put(p, at)
		p.set_meta("herb", i)


func _pick(i: int) -> void:
	Hero.flags["herb%d" % i] = true
	Sound.play("harvest", -6.0)
	for n: Variant in _made:
		if is_instance_valid(n) and n.has_meta("herb") and n.get_meta("herb") == i:
			n.queue_free()
	_hud()._refresh_quest()
	SaveGame.request()


func _mind_herbs() -> void:
	for i in 3:
		if not Hero.has("herb%d" % i):
			return
	Folk.deed("herbs")
	Hero.health = Hero.MAX_HEALTH
	_done(4, 8, "Auður için ormandan civanperçemi topladım. Bir tutamını yarama bastı.")


func _yarrow() -> Node3D:
	var kit := MeshKit.new()
	var stem := Mats.flat(Color(0.30, 0.42, 0.18), 0.9)
	var bloom := Mats.flat(Color(0.95, 0.93, 0.86), 0.8)
	for i in 9:
		var a := i * 2.4
		var foot := Vector3(cos(a), 0, sin(a)) * 0.10 * sqrt(float(i))
		var top := foot * 1.5 + Vector3(0, 0.42 + 0.10 * sin(i * 1.7), 0)
		kit.tube(stem, [foot - Vector3(0, 0.1, 0), (foot + top) * 0.5, top], [0.010, 0.008, 0.006], 5)
		for k in 7:
			var b := k * 2.4
			var c := top + Vector3(cos(b), 0, sin(b)) * 0.026 * sqrt(float(k))
			kit.tube(bloom, [c - Vector3(0, 0.006, 0), c + Vector3(0, 0.014, 0), c + Vector3(0, 0.022, 0)], [0.012, 0.022, 0.003], 6)
		for k in 3:
			var h := 0.10 + k * 0.09
			var d := Vector3(cos(a + k * 2.1), 0.35, sin(a + k * 2.1)) * 0.11
			var at := foot.lerp(top, h / 0.42)
			kit.tube(stem, [at, at + d * 0.6, at + d], [0.006, 0.014, 0.002], 4)
	return Mats.instance(kit.commit())


# --- News ---------------------------------------------------------------

func _set_news() -> void:
	pass


static func news_for(who: String) -> bool:
	return job() == "news" and NEWS[int(Hero.flags["job_at"])][1] == who


static func news_line() -> Array:
	return NEWS[int(Hero.flags.get("job_at", 0))]


func told() -> void:
	_done(3, 6, "")
