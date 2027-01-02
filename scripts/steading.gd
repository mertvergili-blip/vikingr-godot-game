class_name Steading
extends Node3D

## The village grows by the hero's hands: a wider field, a house for a new
## family, a longer pier and a yard of one's own with a goat and hens.
## Everything is kept in Hero.flags: site_<id> = [wood, gold, strokes],
## built_<id> = true.

## ask: where the sign stands. area: ground that is cleared for it.
const PLANS := {
	"hut": {"title": "Mini kulübe", "short": "Kulübe", "wood": 15, "gold": 0, "work": 12, "ask": Vector2(-25.2, 13.6), "area": Rect2(-32.4, 5.6, 9.4, 11.8), "fame": 4,
		"done": "Artık kendi avlun var. Ragnhild keçi satıyor", "saga": "Evimin arkasına kendi ellerimle bir kulübe yaptım."},
	"field": {"title": "Büyük tarla", "short": "Tarla", "wood": 14, "gold": 5, "work": 10, "ask": Vector2(28.4, 9.6), "area": Rect2(27.3, 8.7, 7.4, 9.7), "fame": 6,
		"done": "İki yeni ekin yeri. Ambar her gün 3 öğün fazla dolar", "saga": "Taşları söktüm, çiti taşıdım. Tarla iki kat oldu."},
	"house": {"title": "Yeni ev", "short": "Ev", "wood": 30, "gold": 20, "work": 18, "ask": Vector2(3.5, 14.0), "area": Rect2(3.6, 10.2, 9.8, 7.6), "fame": 15,
		"done": "Yarın bu eve yeni insanlar yerleşecek", "saga": "Köye bir ev yaptım. Kapısını ilk ben açtım, içi reçine kokuyordu."},
	"dock": {"title": "Uzun iskele", "short": "İskele", "wood": 24, "gold": 10, "work": 14, "ask": Vector2(3.0, 0.0), "area": Rect2(), "fame": 10,
		"done": "Ucunda derin su var: orada çekiş daha bereketli", "saga": "İskeleyi derin suya kadar uzattım."},
	"oven": {"title": "Köy fırını", "short": "Fırın", "wood": 16, "gold": 15, "work": 12, "ask": Vector2(31.2, 4.6), "area": Rect2(31.9, -2.2, 5.2, 5.2), "fame": 8,
		"done": "Ambar her gün 4 öğün fazla dolar. Burada da yemek pişer", "saga": "Köye bir fırın ördüm. Sabahları önce ekmek kokuyor, sonra gün doğuyor."},
	"tower": {"title": "Gözcü kulesi", "short": "Kule", "wood": 26, "gold": 10, "work": 16, "ask": Vector2(-23.8, 2.0), "area": Rect2(-29.0, -3.6, 4.4, 4.4), "fame": 10,
		"done": "Kurtlar artık köye yaklaşmadan görülür", "saga": "Kuleyi diktim. Tepesinden bütün fiyort avucumun içi gibi."},
	"naust": {"title": "Kızakhane", "short": "Kızakhane", "wood": 32, "gold": 25, "work": 18, "ask": Vector2(23.6, 21.2), "area": Rect2(25.2, 19.0, 5.6, 8.4), "fame": 12,
		"done": "Gemi kışı kuruda geçirir: seferde iki bölme fazla yer", "saga": "Gemilere bir ev yaptım. Kışın artık omurgaları çatlamayacak."},
}
const ORDER: Array[String] = ["hut", "field", "house", "dock", "oven", "tower", "naust"]
## Marked out only once the first ones stand or a way of life asks for them.
const LATER := {"oven": "hearth", "tower": "sword", "naust": "sea"}
const YARD := Rect2(-32, 6, 8.5, 11)
const HUT := Vector2(-29.6, 13.2)
const NEST := Vector2(-29.6, 7.4)
const TROUGH := Vector2(-26.4, 7.6)
const HOME := Vector2(-26.9, 11.4)
const GOAT_START := Vector2(-16.5, 11.4)
const GOAT_PRICE := 25
const HENS_PRICE := 20
const MOST_HENS := 6
const MOST_EGGS := 8
const CHICK_DAYS := 3

var _terrain: Node
var _shown: Dictionary = {}
var _made: Dictionary = {}
var _sites: Dictionary = {}
var _tick := 0.0
var _goat: Node3D
var _birds: Array = []
var _birds_key := ""
var _nest: InteractPoint
var _feed: InteractPoint
var _eggs: Array = []
var _stone: Node3D


func _ready() -> void:
	add_to_group("steading")
	_terrain = get_node("../Terrain")
	sync()


# --- What stands where --------------------------------------------------

static func part(id: String, what: String) -> int:
	var s: Array = Hero.flags.get("site_" + id, [0, 0, 0])
	return int(s[["wood", "gold", "work"].find(what)])


static func lacking(id: String, res: String) -> int:
	return maxi(PLANS[id][res] - part(id, res), 0)


static func stocked(id: String) -> bool:
	return lacking(id, "wood") == 0 and lacking(id, "gold") == 0


static func built(id: String) -> bool:
	return Hero.has("built_" + id)


static func offered(id: String) -> bool:
	return not LATER.has(id) or built(id) or Hero.flags.has("site_" + id) or Calling.way() == LATER[id] or ["hut", "field", "house", "dock"].filter(built).size() >= 2


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _shore() -> float:
	return _terrain.shore_z(3.0)


func _hud() -> Node:
	return Interactable.hud(self)


## 0 marked out, 1 and 2 under way, 3 finished.
func _stage(id: String) -> int:
	if built(id):
		return 3
	if not stocked(id):
		return 0
	return 1 if part(id, "work") * 2 < int(PLANS[id]["work"]) else 2


## Makes the world match what the saga says. Called before the fields are
## restored, and whenever something changes.
func sync() -> void:
	raise_stone()
	for id: String in PLANS:
		if not offered(id):
			continue
		var key := "%d/%d" % [_stage(id), part(id, "wood")] if _stage(id) == 0 else str(_stage(id))
		if _shown.get(id, "") == key:
			continue
		var fresh: bool = not _shown.has(id) or _shown[id].begins_with("0") != key.begins_with("0") or key == "3"
		_shown[id] = key
		if _made.has(id):
			_made[id].queue_free()
			for f in _made[id].find_children("*", "", true, false):
				if f.is_in_group("source_wheat") or f.is_in_group("source_fish"):
					f.remove_from_group("source_wheat")
					f.remove_from_group("source_fish")
		var root := Node3D.new()
		add_child(root)
		_made[id] = root
		if _stage(id) > 0 and PLANS[id]["area"].has_area():
			get_node("../Vegetation").clear(PLANS[id]["area"])
		call("_raise_" + id, root, _stage(id))
		_mark(id, root)
		if fresh and Paths.current:
			Paths.current.redo(PLANS[id]["area"].grow(1.5) if PLANS[id]["area"].has_area() else Rect2(-1, _shore() - 4.0, 9, 4))
	for id: String in _sites:
		_sites[id].refresh()


## The sign, the rope and the pile of timber of a plot still to be built.
func _mark(id: String, root: Node3D) -> void:
	if built(id):
		if _sites.has(id):
			_sites[id].gone = true
			_sites[id].prompt_text = ""
			get_tree().create_timer(1.2).timeout.connect(_sites[id].queue_free)
			_sites.erase(id)
		return
	var at := ask(id)
	if not _sites.has(id):
		var site := BuildSite.new()
		site.id = id
		site.steading = self
		add_child(site)
		site.global_position = at
		_sites[id] = site
	var post := Yard.sign_post()
	var pile := Yard.stock(ceili(part(id, "wood") / 2.0))
	root.add_child(post)
	root.add_child(pile)
	match id:
		"hut":
			post.position = at + Vector3(-0.3, 0, 0.9)
			post.rotation.y = 1.2
			pile.position = at + Vector3(0.0, 0, 2.2)
		"field":
			post.position = at + Vector3(0.6, 0, 0.3)
			post.rotation.y = -2.6
			pile.position = at + Vector3(2.8, 0, 0.0)
			pile.rotation.y = PI * 0.5
		"house":
			post.position = at + Vector3(0.25, 0, 1.0)
			post.rotation.y = -1.9
			pile.position = at + Vector3(0.9, 0, -3.1)
			pile.rotation.y = PI * 0.5
		"oven":
			post.position = at + Vector3(-0.2, 0, 1.0)
			post.rotation.y = -0.6
			pile.position = at + Vector3(2.6, 0, 1.2)
			pile.rotation.y = PI * 0.5
		"tower":
			post.position = at + Vector3(0.9, 0, 0.5)
			post.rotation.y = 0.9
			pile.position = at + Vector3(-2.6, 0, 1.4)
			pile.rotation.y = PI * 0.5
		"naust":
			post.position = at + Vector3(-0.4, 0, -0.9)
			post.rotation.y = PI + 0.6
			pile.position = at + Vector3(-1.4, 0, 2.0)
		"dock":
			post.position = at + Vector3(-1.1, 0, 0.4)
			post.rotation.y = PI
			pile.position = at + Vector3(-0.35, 0.02, 1.4)
			pile.scale = Vector3.ONE * 0.6


func ask(id: String) -> Vector3:
	return Vector3(3.0, 0.66, _shore() + 1.0) if id == "dock" else _ground(PLANS[id]["ask"])


func _corners(r: Rect2) -> Array:
	return [_ground(r.position), _ground(Vector2(r.end.x, r.position.y)), _ground(r.end), _ground(Vector2(r.position.x, r.end.y))]


func _stand(n: Node3D, root: Node3D, at: Vector3, yaw := 0.0) -> void:
	n.position = at
	n.rotation.y = yaw
	root.add_child(n)


func _raise_house(root: Node3D, stage: int) -> void:
	var at := _ground(Vector2(8.9, 14.0))
	if stage == 0:
		root.add_child(Yard.rope_ring(_corners(Rect2(4.5, 10.8, 8.8, 6.4))))
		return
	_terrain.tread(Rect2(4.0, 10.4, 9.8, 7.4), 0.55)
	_terrain.tread(Rect2(1.6, 12.9, 3.6, 2.2), 0.85)
	if stage == 3:
		at.y = Homes.floor_over(_terrain, Vector3(at.x, at.z, -PI * 0.5))
	_stand(Homes.raise("Toke", "daub", "Toke'nin evine gir") if stage == 3 else Yard.frame(8.7, 6.3, 2.0, stage), root, at, -PI * 0.5)
	if stage == 3:
		_stand(Structures.barrel(), root, _ground(Vector2(4.3, 16.6)))
		_stand(Structures.crate(0.7), root, _ground(Vector2(4.3, 11.5)), 0.4)
		_stand(Structures.log_pile(), root, _ground(Vector2(9.2, 18.1)), PI * 0.5)


func _raise_hut(root: Node3D, stage: int) -> void:
	if stage == 0:
		root.add_child(Yard.rope_ring(_corners(Rect2(HUT.x - 1.8, HUT.y - 1.5, 3.6, 3.0))))
		return
	_terrain.tread(Rect2(HUT.x - 2.2, HUT.y - 2.0, 5.0, 4.0), 0.6)
	_stand(Yard.hut() if stage == 3 else Yard.frame(3.4, 2.9, 1.5, stage), root, _ground(HUT), PI * 0.5)
	if stage < 3:
		return
	_terrain.tread(Rect2(-28.5, 7.0, 4.6, 5.4), 0.7)
	_terrain.tread(Rect2(-24.5, 9.2, 5.0, 1.8), 0.6)
	var y := YARD
	var run := [Vector2(y.end.x, 8.4), Vector2(y.end.x, y.position.y), y.position, Vector2(y.position.x, y.end.y), y.end, Vector2(y.end.x, 11.8)]
	for i in run.size() - 1:
		root.add_child(Structures.wattle_fence(_ground(run[i]), _ground(run[i + 1])))
	_stand(Yard.nest(), root, _ground(NEST), 0.35)
	_stand(Yard.trough(), root, _ground(TROUGH), 1.3)
	_stand(Structures.barrel(), root, _ground(Vector2(-27.3, 15.8)))


func _raise_field(root: Node3D, stage: int) -> void:
	var village := get_node("../Village")
	village.east_fence.visible = stage < 3
	for cs: CollisionShape3D in village.east_fence.find_children("*", "CollisionShape3D", true, false):
		cs.set_deferred("disabled", stage == 3)
	var r := Rect2(27.5, 10.0, 6.8, 7.2)
	if stage == 0:
		root.add_child(Yard.rope_ring(_corners(r)))
		return
	_terrain.tread(r, 0.95 if stage == 3 else 0.55 * stage)
	var run := [Vector2(27, 18.5), Vector2(34.6, 18.5), Vector2(34.6, 8.5)]
	for i in (2 if stage == 3 else stage - 1):
		root.add_child(Structures.wattle_fence(_ground(run[i]), _ground(run[i + 1])))
	if stage < 3:
		return
	for i in 2:
		var plot: Node3D = load("res://scenes/farm_plot.tscn").instantiate()
		plot.name = "Farm%d" % (4 + i)
		var at := _ground(Vector2(28.9 + i * 3.6, 13.6))
		plot.position = at
		root.add_child(plot)


func _raise_oven(root: Node3D, stage: int) -> void:
	var at := _ground(Vector2(34.4, 0.4))
	if stage == 0:
		root.add_child(Yard.rope_ring(_corners(Rect2(32.2, -1.8, 4.4, 4.4))))
		return
	_terrain.tread(Rect2(31.8, -2.2, 5.4, 6.0), 0.75)
	_stand(Yard.bakehouse() if stage == 3 else Yard.frame(3.6, 3.6, 1.9, stage), root, at)
	if stage == 3:
		root.add_child(Structures.smoke(at + Vector3(-0.5, 2.1, -0.9), 0.35))
		root.add_child(Cookfire.over(at + Vector3(-0.5, 0.02, 0.05), 1.25, Vector3.BACK))


func _raise_tower(root: Node3D, stage: int) -> void:
	var at := _ground(Vector2(-26.8, -1.4))
	if stage == 0:
		root.add_child(Yard.rope_ring(_corners(Rect2(-28.6, -3.2, 3.6, 3.6))))
		return
	_terrain.tread(Rect2(-29.0, -3.6, 4.6, 4.8), 0.6)
	_stand(Yard.tower(stage), root, at)
	if stage == 3:
		root.add_child(Yard.fire_basket(at + Vector3(0.95, 6.75, 0.95)))
		var up := InteractPoint.create("Kuleye çık", 1.5, func() -> void: _hero().climb(at, true))
		up.position = at + Vector3(0, 0.8, 2.9)
		root.add_child(up)
		var down := InteractPoint.create("Kuleden in", 0.8, func() -> void: _hero().climb(at, false))
		down.position = at + Vector3(0, 6.6, 1.05)
		root.add_child(down)
		var look := InteractPoint.create("Ufku gözle", 1.0, _look_out)
		look.position = at + Vector3(0, 6.6, -0.9)
		root.add_child(look)


func _hero() -> Node:
	return get_tree().get_first_node_in_group("player")


## From up there the game on the slopes is seen, and shown on the map a while.
func _look_out() -> void:
	var hud := Interactable.hud(self)
	var here := (_hero() as Node3D).global_position
	var seen: Array = []
	var count := {}
	for n: Node in get_tree().root.find_children("*", "Node3D", true, false):
		var beast := n as Deer
		if beast == null or beast is Horse or beast.state == Deer.State.DOWN or beast.global_position.distance_to(here) > 170.0:
			continue
		var what := "tavşan" if beast is Hare else "tilki" if beast is Fox else "yırtıcı" if beast is Predator else "geyik"
		seen.append(beast)
		count[what] = int(count.get(what, 0)) + 1
	hud.spy(seen, 150.0)
	if seen.is_empty():
		hud.toast("Ufuk boş. Ne av var ne yelken")
		return
	var words: Array = count.keys().map(func(k: String) -> String: return "%d %s" % [count[k], k])
	hud.toast("Gördüklerin: %s. Haritana işledin" % ", ".join(words))


func _raise_naust(root: Node3D, stage: int) -> void:
	var at := _ground(Vector2(28.0, 23.0))
	if stage == 0:
		root.add_child(Yard.rope_ring(_corners(Rect2(25.6, 19.2, 4.8, 7.6))))
		return
	_terrain.tread(Rect2(25.2, 19.0, 5.6, 9.0), 0.55)
	_stand(Yard.boathouse() if stage == 3 else Yard.frame(7.4, 4.4, 1.9, stage), root, at)


## The stone the village puts up for somebody who went their way to the end.
func raise_stone() -> void:
	if _stone != null:
		return
	for w: String in Calling.WAYS:
		if Calling.fulfilled(w):
			_stone = Yard.way_stone(w)
			_stand(_stone, self, _ground(Vector2(5.4, 8.0)), -0.5)
			return


func _raise_dock(root: Node3D, stage: int) -> void:
	var z := _shore() + 11.0
	if stage == 0:
		return
	var at := Vector3(3, 0.62, z)
	if stage < 3:
		_stand(Yard.piles(8.0, stage), root, at)
		return
	_stand(Structures.dock(8.0), root, at)
	_stand(Yard.pier_head(6.6, 3.2), root, at + Vector3(0, 0.005, 7.9))
	_stand(Structures.barrel(), root, at + Vector3(-2.7, 0.04, 8.5))
	_stand(Structures.crate(0.65), root, at + Vector3(-1.9, 0.04, 8.45), 0.3)
	# A fire basket on the corner post shows the way home after dark.
	root.add_child(Yard.fire_basket(at + Vector3(3.1, 0.95, 10.85)))
	var spot: Node3D = load("res://scenes/fishing_spot.tscn").instantiate()
	spot.deep = true
	spot.position = at + Vector3(0, 0, 10.2)
	root.add_child(spot)


# --- Carrying and building ----------------------------------------------

## Lays down whatever the hero has of what is missing.
func bring(id: String) -> void:
	var s: Array = [part(id, "wood"), part(id, "gold"), part(id, "work")]
	for i in 2:
		var res: String = ["wood", "gold"][i]
		var n := mini(lacking(id, res), Inventory.get_amount(res))
		if n > 0:
			s[i] += n
			Inventory.add(res, -n)
	Hero.flags["site_" + id] = s
	Sound.play("land", -4.0)
	if stocked(id):
		_hud().toast("Malzeme tamam. Baltayla işe koyul")
		_make_room(id)
	SaveGame.request()
	sync()


## Nobody is left standing inside a wall.
func _make_room(id: String) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var at := Vector2(hero.global_position.x, hero.global_position.z)
	var full: Rect2 = {"house": Rect2(4.9, 11.2, 8.0, 5.6), "hut": Rect2(HUT.x - 2.3, HUT.y - 2.0, 4.6, 4.0), "oven": Rect2(32.2, -1.8, 4.6, 4.6), "tower": Rect2(-28.8, -3.4, 4.0, 4.0), "naust": Rect2(25.4, 19.0, 5.2, 8.0)}.get(id, Rect2())
	if full.has_point(at):
		hero.place(ask(id) + Vector3(0, 0.1, 0), hero.rig.global_rotation.y)


func strike(id: String) -> void:
	var s: Array = [part(id, "wood"), part(id, "gold"), part(id, "work") + 1]
	Hero.flags["site_" + id] = s
	var before := _stage(id)
	if s[2] >= int(PLANS[id]["work"]):
		_finish(id)
		return
	sync()
	if _stage(id) != before or s[2] == 1:
		_dust(id)
	SaveGame.request()


func _dust(id: String) -> void:
	var puff := Structures._particles(Vector3(0, 0.4, 0), 24, 1.3, 0.5, false, [Color(0.62, 0.55, 0.44, 0.5), Color(0.62, 0.55, 0.44, 0.0)], [0.5, 1.4])
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.direction = Vector3.UP
	puff.spread = 85.0
	puff.initial_velocity_min = 0.8
	puff.initial_velocity_max = 2.0
	add_child(puff)
	puff.global_position = ask(id) + (_middle(id) - ask(id)) * 0.55
	Sound.play_at("tree_fall", ask(id), -9.0)
	get_tree().create_timer(3.0).timeout.connect(puff.queue_free)


func _middle(id: String) -> Vector3:
	if id == "dock":
		return ask(id) + Vector3(0, 0, 6)
	var c: Vector2 = (PLANS[id]["area"] as Rect2).get_center()
	return _ground(c)


func _finish(id: String) -> void:
	var plan: Dictionary = PLANS[id]
	Hero.flags.erase("site_" + id)
	Hero.flags["built_" + id] = true
	Hero.flags["built_%s_day" % id] = GameClock.day
	_dust(id)
	sync()
	Sound.play("cheer", -5.0)
	Sound.play("quest", -6.0)
	Fame.add_player_fame(plan["fame"])
	Hero.write(plan["saga"])
	if Folk.DEEDS.has("built_" + id):
		Folk.deed("built_" + id)
	_hud().banner("%s hazır" % plan["title"], plan["done"])
	SaveGame.request()


# --- Where to go next ---------------------------------------------------

## The plot already begun, else the next one worth starting.
static func current() -> String:
	for id: String in ORDER:
		if not built(id) and Hero.flags.has("site_" + id):
			return id
	for id: String in ORDER:
		if not built(id) and Calling.way() != "" and LATER.get(id, "") == Calling.way():
			return id
	for id: String in ORDER:
		if not built(id) and offered(id):
			return id
	return ""


static func open() -> bool:
	return Hero.has("met_halvard") and (GameClock.day >= 1 or QuestManager.current_index >= 1)


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if not open():
		return out
	var id := current()
	if id != "":
		if stocked(id):
			out.append("%s: inşa et" % PLANS[id]["title"])
		else:
			var gold := ", altın %d/%d" % [part(id, "gold"), PLANS[id]["gold"]] if PLANS[id]["gold"] > 0 else ""
			out.append("%s: odun %d/%d%s" % [PLANS[id]["title"], part(id, "wood"), PLANS[id]["wood"], gold])
	if built("hut"):
		if Hero.flags.get("goat", "") == "lead":
			out.append("Keçiyi avluna götür")
		elif not Hero.flags.has("goat"):
			out.append("Ragnhild keçi satıyor")
		if Hero.has("house_folk") and hens() == 0:
			out.append("Dalla tavuk satıyor")
	return out


## [node, text] for the marker.
func goal() -> Array:
	if not open():
		return []
	if Hero.flags.get("goat", "") == "lead":
		return [_feed if _feed else _sites.get("hut"), "Avlun"]
	var id := current()
	return [_sites[id], PLANS[id]["title"]] if _sites.has(id) else []


# --- The yard: goat and hens --------------------------------------------

static func hens() -> int:
	return int(Hero.flags.get("hens", 0))


static func chicks() -> Array:
	return Hero.flags.get("chicks", [])


static func eggs() -> int:
	return int(Hero.flags.get("eggs", 0))


## Extra rows in the villagers' windows.
static func offers(npc: Node) -> Array:
	var purse := Inventory.get_amount("gold")
	match String(npc.name):
		"Ragnhild":
			if not Hero.flags.has("goat"):
				return [{"icon": "milk", "title": "Genç bir keçi", "detail": "Her gün süt verir. İple avluna götürürsün" if built("hut") else "Önce ona bir kulübe yap",
					"buttons": [["%d altın" % GOAT_PRICE, built("hut") and purse >= GOAT_PRICE, npc.get_tree().get_first_node_in_group("steading").buy_goat]]}]
		"Dalla":
			if hens() == 0:
				return [{"icon": "egg", "title": "İki tavuk, bir horoz", "detail": "Her sabah yumurta" if built("hut") else "Önce onlara bir kulübe yap",
					"buttons": [["%d altın" % HENS_PRICE, built("hut") and purse >= HENS_PRICE, npc.get_tree().get_first_node_in_group("steading").buy_hens]]}]
	return []


func buy_goat() -> void:
	if Inventory.get_amount("gold") < GOAT_PRICE or Hero.flags.has("goat"):
		return
	Inventory.add("gold", -GOAT_PRICE)
	Hero.flags["goat"] = "lead"
	Sound.play("coin", -6.0)
	_hud().close_panel()
	_hud().toast("İp sende. Keçiyi avluna götür")
	SaveGame.request()


func buy_hens() -> void:
	if Inventory.get_amount("gold") < HENS_PRICE or hens() > 0:
		return
	Inventory.add("gold", -HENS_PRICE)
	Hero.flags["hens"] = 2
	Hero.flags["eggs"] = 0
	Hero.flags["chicks"] = []
	Hero.flags["hen_day"] = GameClock.day
	Hero.flags["fed"] = -1
	Sound.play("cluck0", -2.0)
	Hero.write("Dalla'dan iki tavukla bir horoz aldım. Horoz beni sevmedi.")
	_hud().toast("Tavuklar avluna bırakıldı. Yemliğe buğday koy")
	SaveGame.request()


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active:
		return
	_tick = 0.4
	sync()
	if built("house") and not Hero.has("house_folk") and GameClock.day > int(Hero.flags.get("built_house_day", 0)) and not Curtain.is_closed():
		Hero.flags["house_folk"] = true
		Folk.deed("home_given")
		Folk.untold.append("Yeni eve iki kişi yerleşti: Toke ile Dalla")
		Hero.write("Yaptığım eve Toke ile Dalla yerleşti. Köy artık daha kalabalık.")
	_keep_goat()
	_keep_hens()


func _keep_goat() -> void:
	var how: String = Hero.flags.get("goat", "")
	if how == "" or not built("hut"):
		if is_instance_valid(_goat):
			_goat.queue_free()
		_goat = null
		return
	if not is_instance_valid(_goat):
		var hero: Node3D = get_tree().get_first_node_in_group("player")
		if how == "lead" and Indoors.holds(hero.global_position):
			return
		_goat = load("res://scenes/animal_resource.tscn").instantiate()
		_goat.goat = true
		_goat.resource_type = "milk"
		_goat.owned = true
		_goat.terrain_path = NodePath("../../Terrain")
		_goat.roam = 2.3
		var at := HOME
		if how == "lead":
			# From the village pen, or wherever the rope was left.
			at = GOAT_START
			if Vector2(hero.global_position.x, hero.global_position.z).distance_to(at) < 1.0:
				at += Vector2(1.5, 0)
		_goat.position = _ground(at)
		_goat.stray = how == "lead"
		add_child(_goat)
		_goat.led = how == "lead"
	if how == "lead" and YARD.grow(-0.6).has_point(Vector2(_goat.position.x, _goat.position.z)) and not _hud().talking():
		_goat.stray = false
		_goat.led = false
		_goat.home = HOME
		_goat.add_to_group("source_milk")
		Hero.flags["goat"] = "yard"
		Sound.play("goat", -3.0)
		_hud().converse("goat_name", "Genç keçi", "Artık senin", _goat, func() -> void:
			_hud().banner(Hero.flags.get("goat_name", "Keçin"), "Günde birkaç kez sağabilirsin"))
		SaveGame.request()


func _keep_hens() -> void:
	if hens() > 0 and built("hut"):
		_days()
		if _nest == null:
			_nest = InteractPoint.create("", 0.95, _gather)
			_nest.available = func() -> bool: return eggs() > 0
			_nest.grasp = func(_who: Node3D, _n: int) -> Vector3:
				return _eggs.back().global_position if not _eggs.is_empty() else _nest.global_position
			_nest.held = func() -> Node3D: return Mats.instance(Yard.egg_mesh())
			_made["hut"].add_child(_nest)
			_nest.global_position = _ground(NEST + Vector2(0.25, 0.75))
	if built("hut") and _feed == null:
		_feed = InteractPoint.create("", 0.95, _scatter, 1.2, "Interact")
		_feed.work_sound = "harvest"
		_feed.grasp = func(_who: Node3D, n: int) -> Vector3: return _ground(TROUGH) + Vector3(0.12 * n, 0.50, 0)
		_feed.reaches = 2
		_feed.available = func() -> bool: return hens() > 0 and not _fed() and Inventory.get_amount("wheat") > 0
		_made["hut"].add_child(_feed)
		_feed.global_position = _ground(TROUGH + Vector2(0.1, 0.6))
	if _feed:
		_feed.prompt_text = "Yemlik boş duruyor" if hens() == 0 else "Bugün karınları tok" if _fed() else "Yem ver (1 buğday)"
	if _nest:
		_nest.prompt_text = "%d yumurta topla" % eggs() if eggs() > 0 else ("Yumurta yarın sabah" if _fed() else "Folluk boş. Yem verirsen dolar")
		while _eggs.size() < eggs():
			var i := _eggs.size()
			var e := Mats.instance(Yard.egg_mesh())
			_made["hut"].add_child(e)
			var side := -0.36 if i % 2 == 0 else 0.36
			var local := Vector3(side + cos(i * 1.9) * 0.1, 0.43, sin(i * 1.9) * 0.1)
			e.position = _ground(NEST) + Basis(Vector3.UP, 0.35) * local
			e.rotation = Vector3(1.35, i * 1.3, 0)
			_eggs.append(e)
		while _eggs.size() > eggs():
			_eggs.pop_back().queue_free()
	var key := "%d/%s/%s" % [hens(), chicks().size(), built("hut")]
	if key == _birds_key:
		return
	_birds_key = key
	for b: Node3D in _birds:
		b.queue_free()
	_birds.clear()
	if hens() == 0 or not built("hut"):
		return
	for i in hens() + 1 + chicks().size():
		var h := Hen.new()
		h.cock = i == 0
		h.chick = i > hens()
		h.walls = [Vector3(NEST.x, NEST.y, 0.95), Vector3(TROUGH.x, TROUGH.y, 0.75), Vector3(HUT.x + 0.2, HUT.y, 2.15)]
		h.roam = 2.9
		add_child(h)
		h.setup(_terrain, Vector2(-27.7, 9.6), i)
		_birds.append(h)


static func _fed() -> bool:
	return int(Hero.flags.get("fed", -1)) == GameClock.day


func _scatter() -> void:
	if Inventory.get_amount("wheat") < 1 or _fed():
		return
	Inventory.add("wheat", -1)
	Hero.flags["fed"] = GameClock.day
	Sound.play("cluck1", -3.0)
	_hud().toast("Yemlik dolu. Yarın sabah folluğa bak")
	for b: Hen in _birds:
		b._to = TROUGH + Vector2(randf_range(-1.1, 0.2), randf_range(0.8, 1.3))
		b._rest = 0.0
	SaveGame.request()


func _gather() -> void:
	var n := eggs()
	if n <= 0:
		return
	Hero.flags["eggs"] = 0
	Inventory.add("egg", n)
	var good := Craft.harvest("egg", n)
	Sound.play("gain", -9.0)
	_hud().pop_gain("egg", n, _nest.global_position + Vector3.UP * 1.5, good)
	SaveGame.request()


## Night by night: chicks grow, forgotten eggs hatch, fed hens lay.
func _days() -> void:
	var last := int(Hero.flags.get("hen_day", GameClock.day))
	if last >= GameClock.day:
		return
	var news := ""
	var young: Array = chicks().duplicate()
	for d in range(last + 1, GameClock.day + 1):
		for i in range(young.size() - 1, -1, -1):
			if d - int(young[i]) >= CHICK_DAYS:
				young.remove_at(i)
				Hero.flags["hens"] = hens() + 1
				news = "Bir civciv büyüdü, artık yumurtluyor"
		if eggs() >= 2 and hens() + young.size() < MOST_HENS:
			Hero.flags["eggs"] = eggs() - 1
			young.append(d)
			news = "Follukta bir civciv çıktı!"
		var full := int(Hero.flags.get("fed", -1)) == d - 1
		var laid := hens() if full else 1
		if GameClock.season(d) == GameClock.WINTER:
			laid = ceili(laid * 0.5) if full else 0
		Hero.flags["eggs"] = mini(eggs() + laid, MOST_EGGS)
	Hero.flags["chicks"] = young
	Hero.flags["hen_day"] = GameClock.day
	if news != "":
		Folk.untold.append(news)
	SaveGame.request()
