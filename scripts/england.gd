extends Node3D

## The raid: land, get past the guards, fill the ship, get out alive.

@export var terrain_path: NodePath

## Courtyard walls; the gap in the west side is the secret way in.
const YARD := Rect2(-20, -33, 40, 35)
const BREACH := Vector2(-18.5, -13.0)
const BELL_DELAY := 9.0
const RIDERS_DELAY := 70.0
const WAVE_GAP := 32.0
## [position, yaw, least gold, most gold, name]
const CHESTS := [
	[Vector2(-2.2, -28.6), 0.3, 34, 46, "Sunak sandığı"], [Vector2(3.1, -27.2), -0.6, 26, 38, "Rahiplerin sandığı"],
	[Vector2(15.5, -25.5), -1.2, 20, 30, "Ambar sandığı"], [Vector2(27.6, 8.4), -0.9, 14, 22, "Köy sandığı"],
	[Vector2(-15.6, -25.0), 0.9, 12, 18, "Torvald'ın sandığı"],
]
const CRIES := ["Arkandayım!", "Solundan geliyor!", "Skjaldborg!", "Bırak bana!"]

var chests: Array = CHESTS
var title := "Manastır"
var _terrain: Node
var _hero: Node3D
var _opened := 0
var _raised := false
var _bell_in := -1.0
var _rope_cut := false
var _riders_in := -1.0
var _wave := 0
var _over := false
var _ship: InteractPoint
var _night := false
var _cry := 12.0
var _monk: Node3D
var _tick := 0.0
var _champion: Fighter
var _armed := 0
var _helped := false


func _enter_tree() -> void:
	_night = Hero.has("arrive_night")
	GameClock.time_of_day = 0.94 if _night else 0.285
	GameClock.set_process(false)


func _ready() -> void:
	add_to_group("raid")
	_terrain = get_node(terrain_path)
	_hero = get_tree().get_first_node_in_group("player")
	_build()
	get_node("../Weather").forced = 0.0
	_land.call_deferred()


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _put(n: Node3D, p: Vector2, yaw := 0.0) -> Node3D:
	n.position = _ground(p)
	n.rotation.y = yaw
	add_child(n)
	return n


func _wall(a: Vector2, b: Vector2) -> void:
	add_child(Saxon.wall(_ground(a), _ground(b)))


func _build() -> void:
	_put(Saxon.church(), Vector2(0, -21.5))
	_put(Saxon.tower(), Vector2(-7.6, -14.0))
	var r := YARD
	_wall(Vector2(r.position.x, r.end.y), Vector2(-2.2, r.end.y))
	_wall(Vector2(2.2, r.end.y), Vector2(r.end.x, r.end.y))
	_wall(Vector2(r.end.x, r.end.y), Vector2(r.end.x, r.position.y))
	_wall(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.position.y))
	_wall(Vector2(r.position.x, r.position.y), Vector2(r.position.x, -17.0))
	_wall(Vector2(r.position.x, -10.5), Vector2(r.position.x, r.end.y))
	add_child(Saxon.rubble(_ground(Vector2(r.position.x, -17.0)), _ground(Vector2(r.position.x, -10.5))))
	for p: Array in [[24.0, 17.5, 2.6], [30.5, 11.0, -1.5], [22.5, 7.0, 0.5]]:
		_put(Saxon.hut(), Vector2(p[0], p[1]), p[2])
	_put(Saxon.hut(6.5, 4.6), Vector2(14.5, -29.0), 0.0)
	for i in 8:
		_put(Saxon.grave(i == 3), Vector2(-17.4 + (i % 4) * 2.1, -22.0 + int(i / 4) * 3.6), 0.05 * sin(i * 3.0))
	for p: Vector2 in [Vector2(12, -8), Vector2(13, -9), Vector2(-12, -3), Vector2(26.5, 13.5), Vector2(3.5, 0.6)]:
		_put(Structures.barrel(), p)
	for p: Vector2 in [Vector2(10.6, -8.6), Vector2(-3.6, 0.4), Vector2(20.5, 11.5)]:
		_put(Structures.crate(0.8), p, p.x)
	for p: Vector2 in [Vector2(-2.9, 3.0), Vector2(2.9, 3.0), Vector2(-2.6, -11.2), Vector2(2.6, -11.2), Vector2(12.0, -18.0), Vector2(23.0, 12.0)]:
		_torch(p)
	_beach()
	for i in chests.size():
		_chest(i)
	var rope := _point("Çanın ipini kes", _ground(Vector2(-7.6, -12.0)), 0.8, _cut_rope, 1.2, "Interact")
	rope.available = func() -> bool: return not _rope_cut
	_people()
	Sound.loop_at("amb_fire", self, _ground(Vector2(0, 3)) + Vector3.UP * 2, 12.0, -3.0)


## The ship, run up on the sand.
func _beach() -> void:
	var s: float = _terrain.shore_z(8.0)
	var ship := Structures.longship()
	ship.position = Vector3(8.0, -0.05, s + 3.5)
	ship.rotation.y = 0.12
	add_child(ship)
	Structures.keep_dry(ship, _terrain.get_node("Water").material_override)
	_ship = _point("Gemiye bin", _ground(Vector2(5.2, s - 1.6)), 1.6, _board)


func _point(text: String, at: Vector3, radius: float, action: Callable, time := 0.0, clip := "Interact") -> InteractPoint:
	var p := InteractPoint.create(text, radius, action, time, clip)
	p.position = at
	add_child(p)
	return p


func _torch(p: Vector2) -> void:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark"), [Vector3(0, -0.4, 0), Vector3(0, 1.9, 0)], [0.08, 0.065], 6)
	kit.tube(Mats.flat(Color(0.2, 0.2, 0.21), 0.6, 0.6), [Vector3(0, 1.8, 0), Vector3(0, 2.08, 0)], [0.08, 0.15], 7)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Structures.flames(Vector3(0, 2.1, 0), 0.42))
	root.add_child(Structures.fire_light(Vector3(0, 2.5, 0), 8.0, 1.2))
	_put(root, p)


func _chest(i: int) -> void:
	var c: Array = chests[i]
	var box := _put(Saxon.chest(), c[0], c[1])
	if chests == CHESTS and Rect2(-4.2, -30.5, 8.4, 18).has_point(c[0]):
		box.position.y = _terrain.get_height(0, -21.5) + 0.13
	var p := _point("%s: aç" % c[4], box.position, 1.0, _open_chest.bind(i, box), 2.0, "Fixing_Kneeling")
	p.set_meta("open", false)
	# First the lid, then what lies inside.
	p.reaches = 2
	p.grasp = func(_who: Node3D, n: int) -> Vector3: return box.global_position + Vector3.UP * (0.55 - 0.15 * n)
	p.touched = func(n: int) -> void:
		if n == 0 and box.get_node("Lid").rotation.x > -0.1:
			Sound.play("chop0", -8.0)
			box.create_tween().tween_property(box.get_node("Lid"), "rotation:x", -1.7, 0.5).set_trans(Tween.TRANS_BACK)
	p.available = func() -> bool: return not p.get_meta("open")
	p.add_to_group("chest")
	box.set_meta("point", p)


func _open_chest(i: int, box: Node3D) -> void:
	(box.get_meta("point") as Node).set_meta("open", true)
	var c: Array = chests[i]
	var gold := randi_range(c[2], c[3])
	Journey.add_loot(gold)
	_opened += 1
	Sound.play("coin", -4.0)
	Interactable.hud(self).pop_gain("gold", gold, box.global_position + Vector3.UP)
	Inventory.add("iron", 2)
	if chests == CHESTS and i == 4 and not Hero.has("ring_found"):
		Hero.flags["ring_found"] = true
		Hero.write("Mezarlıktaki sandıkta gümüş bir halka buldum. İçinde çocuk eliyle kazınmış bir çizik var. Torvald'ın.")
		Interactable.hud(self).banner("Torvald'ın halkası", "Björn'ün kardeşi burada yatıyor")


func _fighter(who: String, side: String, at: Vector2) -> Fighter:
	var f := Fighter.new()
	f.side = side
	f.fighter_name = who
	f.position = _ground(at) + Vector3.UP * 0.2
	return f


func _guard(at: Vector2, patrol: Array[Vector2], yaw := 0.0) -> Fighter:
	var chief := yaw == PI and not Hero.has("uhtred_fallen")
	var g := _fighter("Sakson", "saxon", at)
	g.patrol = patrol
	g.rotation.y = yaw
	g.sight_scale = 0.55 if _night else 1.0
	g.outfit = {"tunic": Color(0.44, 0.36, 0.18), "trim": Color(0.30, 0.10, 0.08), "hair": Color(0.45, 0.33, 0.18), "beard": 0.0, "helmet": true, "armor": 1, "trousers": Color(0.30, 0.28, 0.26)}
	_armed += 1
	# Each corner of the minster is held by another sort.
	g.weapon = ["sword", "wall", "bow", "spear", "great"][(_armed - 1) % 5] if not chief else "sword"
	if g.weapon == "bow":
		g.outfit.merge({"helmet": false, "hood": true, "armor": 0, "tunic": Color(0.24, 0.30, 0.18)}, true)
	elif g.weapon == "great":
		g.outfit.merge({"helmet": false, "beard": 1.3, "fur": true, "tunic": Color(0.34, 0.16, 0.12)}, true)
	if chief:
		g.outfit = {"tunic": Color(0.13, 0.12, 0.16), "trim": Color(0.66, 0.50, 0.20), "hair": Color(0.5, 0.48, 0.44), "beard": 1.2, "helmet": true, "fur": true, "armor": 2, "leather": Color(0.20, 0.17, 0.17), "trousers": Color(0.16, 0.14, 0.14)}
		g.build = Vector3(1.14, 1.1, 1.14)
		g.health = 210.0
		g.power = 16.0
		g.shield_color = Color(0.5, 0.42, 0.42)
		g.enraged.connect(_on_enraged)
	g.alerted.connect(_on_alerted)
	g.died.connect(_on_saxon_died)
	add_child(g)
	return g


func _people() -> void:
	_guard(Vector2(-2.6, 5.0), [Vector2(-2.6, 5.0), Vector2(4.0, 5.5)])
	_guard(Vector2(3.4, -2.0), [Vector2(3.4, -2.0), Vector2(-5.0, -4.0), Vector2(-3.0, -9.0)])
	_guard(Vector2(12.0, -14.0), [Vector2(12.0, -14.0), Vector2(15.0, -4.0)])
	_guard(Vector2(-13.0, -17.5), [Vector2(-13.0, -17.5), Vector2(-11.0, -28.0)])
	_guard(Vector2(20.5, 14.0), [Vector2(20.5, 14.0), Vector2(15.0, 12.0)])
	var chief := _guard(Vector2(0.0, -17.0), [], PI)
	if not Hero.has("uhtred_fallen"):
		_champion = chief
		chief.champion = "Uhtred, Manastırın Kılıcı"
	_crew()
	_monk = Node3D.new()
	_monk.set_meta("head", 1.0)
	_monk.position = Vector3(1.7, _terrain.get_height(0, -21.5) + 0.13, -27.6)
	_monk.rotation.y = PI
	add_child(_monk)
	var rig := CharacterRig.new()
	_monk.add_child(rig)
	rig.setup({"tunic": Color(0.20, 0.15, 0.11), "trim": Color(0.16, 0.12, 0.09), "trousers": Color(0.2, 0.15, 0.11), "hair": Color(0.7, 0.68, 0.64), "beard": 0.5, "hood": true})
	rig.play("Crouch_Idle")
	var p := _point("Keşişe yaklaş", _monk.position, 0.9, func() -> void: Interactable.hud(self).converse("monk", "Yaşlı keşiş", "Kitapların bekçisi", _monk))
	p.available = func() -> bool: return not Hero.has("monk_done") and not _fighting_near()


## Those who rowed here with the hero.
func _crew() -> void:
	var names: Array = Journey.plan["crew"] if not Journey.plan.is_empty() else ["Hakon", "Svala"] + (["Freydis"] if Perks.allied else [])
	for i in names.size():
		var who: String = names[i]
		var c: Dictionary = Raids.CREW.get(who, {})
		var f := _fighter(Raids.label(who), "norse", Vector2(1.0 + i * 1.5, _terrain.shore_z(3.0) - 4.5))
		f.set_meta("who", who)
		f.health = 70.0 if Journey.hungry() else 110.0
		f.power = 10.0 if Journey.hungry() else 14.0
		f.speed = 5.2
		f.shield_color = [Color(0.4, 0.65, 1.0), Color(0.5, 0.75, 0.5), Color(1.5, 1.05, 0.4), Color(0.9, 0.5, 0.4)][i % 4]
		if c.is_empty():
			# One of the hero's own children, grown.
			f.outfit = Kin.look(who)
			f.weapon = "sword"
			f.build = Vector3.ONE * Folk.growth(Folk.age(who))
		else:
			f.outfit = c["look"].duplicate()
			f.weapon = c["weapon"]
			f.build = c["build"]
		f.died.connect(_on_crew_fell)
		add_child(f)
	# A king does not sail with his own village alone.
	if Kingdom.crowned():
		var d: Dictionary = Allies.LIST["Arnkel"]["look"]
		var f := _fighter("Arnkel'in adamı", "norse", Vector2(5.5, _terrain.shore_z(3.0) - 4.5))
		f.health = 110.0
		f.weapon = "axe"
		f.power = 14.0
		f.speed = 5.2
		f.outfit = {"tunic": d["tunic"], "trim": d["trim"], "hair": Color(0.42, 0.28, 0.15), "beard": 0.9, "helmet": true, "armor": 1}
		f.died.connect(_on_crew_fell)
		add_child(f)


## Svala binds the worst of it, once.
func _help_hero() -> void:
	if _helped or Hero.health > 45.0 or not "Svala" in Journey.plan.get("crew", []):
		return
	for f: Node in get_tree().get_nodes_in_group("norse"):
		if f is Fighter and f.get_meta("who", "") == "Svala" and f.is_alive() and f.global_position.distance_to(_hero.global_position) < 6.0:
			_helped = true
			Hero.health = minf(Hero.health + 40.0, Hero.MAX_HEALTH)
			Wounds.tend()
			Interactable.hud(self).bark(f, "Kıpırdama. Bağladım. Devam!", 3.0)


func _fighting_near() -> bool:
	return get_tree().get_nodes_in_group("saxon").any(func(f: Fighter) -> bool:
		return f.state != Fighter.State.POST and f.global_position.distance_to(_hero.global_position) < 9.0)


func _land() -> void:
	Hero.flags.erase("monk_done")
	_hero.place(_ground(Vector2(3.2, _terrain.shore_z(3.0) - 6.0)) + Vector3.UP * 0.2, 0.0)
	_hero.set_enabled(false)
	_refresh()
	await Curtain.tell(["Kürekler sustu. Kum, geminin altında iç çekti.", "Yukarıda taştan bir ev. Kulesinde bir çan."])
	_hero.set_enabled(true)
	await Curtain.open(1.6)
	var hud := Interactable.hud(self)
	# A title over the middle of a fight hides the fight.
	if not _hero.armed:
		hud.banner("İngiltere kıyısı", "Gece. Nöbetçiler uzağı görmüyor" if _night else "Gün ağarıyor. Her gölge görünür")
	await get_tree().create_timer(5.0).timeout
	hud.bark(_hero, "Eğilirsem beni geç fark ederler.", 6.0)


# --- Alarm --------------------------------------------------------------

func _on_alerted(who: Fighter) -> void:
	for g: Node in get_tree().get_nodes_in_group("saxon"):
		if g != who and g.global_position.distance_to(who.global_position) < 15.0:
			g.alert(false)
	Sound.battle = true
	if not _raised:
		_raised = true
		if not _rope_cut:
			_bell_in = BELL_DELAY
			Interactable.hud(self).toast("Seni gördüler! Biri çana koşuyor")


func _cut_rope() -> void:
	_rope_cut = true
	_bell_in = -1.0
	Sound.play("chop1", -6.0)
	Hero.write("Çanın ipini kestim. O gece kimse yardıma çağrılmadı.")
	Interactable.hud(self).toast("Çan sustu. Atlılar gelmeyecek")
	_refresh()


func _ring_bell() -> void:
	for i in 4:
		get_tree().create_timer(i * 1.5).timeout.connect(func() -> void: Sound.play_at("bell", _ground(Vector2(-7.6, -14)) + Vector3.UP * 9, 6.0))
	_riders_in = RIDERS_DELAY
	Interactable.hud(self).banner("Çan çalıyor", "Atlılar yolda. Ganimeti al ve gemiye dön")
	_refresh()


## The champion's second wind brings the weather with it.
func _on_enraged() -> void:
	get_node("../Weather").forced = 1.0
	Sound.play("thunder", 0.0)
	Sound.play("grunt", 2.0)
	_hero.shake(1.6)
	var hud := Interactable.hud(self)
	hud.bark(_champion, "Gök de bizden yana, kuzeyli!", 4.0)
	hud.toast("Uhtred öfkelendi. Uzaktan atılabilir!")


func _champion_down() -> void:
	Interactable.hud(self).set_champion("", 0.0)
	Hero.flags["uhtred_fallen"] = true
	Hero.might += 1
	Journey.add_loot(60)
	Hero.write("Uhtred'i yendim. Manastırın Kılıcı derlerdi ona. Yağmur ikimizin üstüne de eşit yağdı.")
	Interactable.hud(self).banner("Uhtred düştü", "Altın kemeri artık senin  ·  +60 altın, +1 cesaret")
	Sound.play("cheer", -2.0)


func _on_saxon_died(who: Fighter) -> void:
	if who == _champion:
		_champion_down()
	elif not _raised:
		Interactable.hud(self).toast("Kimse duymadı")
	_check_calm()


func _check_calm() -> void:
	var hot := get_tree().get_nodes_in_group("saxon").any(func(f: Fighter) -> bool: return f.state != Fighter.State.POST)
	Sound.battle = hot or _wave > 0


func _on_crew_fell(who: Fighter) -> void:
	if who.has_meta("who"):
		Journey.fallen.append(who.get_meta("who"))
	Interactable.hud(self).toast("%s yaralandı, gemiye çekiliyor" % who.fighter_name)
	get_tree().create_timer(3.0).timeout.connect(who.queue_free)


func _send_wave() -> void:
	_wave += 1
	_riders_in = WAVE_GAP
	Interactable.hud(self).toast("Yeni savaşçılar geliyor!")
	Sound.play("alarm", -5.0)
	for i in mini(1 + _wave, 4):
		var g := _guard(Vector2(6.0 + i * 1.8, 9.0 + i % 2 * 2.0) if i % 2 == 0 else Vector2(34.0, 20.0 + i), [])
		g.health = 52.0
		g.alert(false)


func _process(delta: float) -> void:
	if _over:
		return
	if _bell_in > 0.0:
		_bell_in -= delta
		if _bell_in <= 0.0:
			_ring_bell()
	if _riders_in > 0.0 and _hero.enabled:
		_riders_in -= delta
		if _riders_in <= 0.0:
			_send_wave()
	_cry -= delta
	# Among enemies who have not noticed yet.
	if not Sound.battle:
		Sound.unease = 4.0
	if _cry <= 0.0 and Sound.battle:
		_cry = randf_range(7.0, 13.0)
		var crew := get_tree().get_nodes_in_group("norse").filter(func(n: Node) -> bool: return n is Fighter)
		if not crew.is_empty():
			Interactable.hud(self).bark(crew.pick_random(), CRIES.pick_random(), 2.5)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_refresh()
		_help_hero()
	if is_instance_valid(_champion) and _champion.is_alive() and _champion.state != Fighter.State.POST:
		Interactable.hud(self).set_champion(_champion.champion, _champion.health / _champion.full_health)
	if _hero.beaten:
		_over = true
		_finish(Journey.Outcome.WOUNDED, 2.6)


func _refresh() -> void:
	var rows: Array = [["Sandıklar  %d / %d" % [_opened, chests.size()], _opened == chests.size()], ["Ambar  %d / %d altın" % [Journey.loot, Journey.hold()], Journey.loot > 0]]
	if _rope_cut:
		rows.append(["Çan susturuldu", true])
	elif _riders_in > 0.0:
		rows.append(["Atlılar  %d sn" % int(_riders_in), false])
	elif Hero.has("stranger_secret") and _opened == 0:
		rows.append(["Kenneth: batı duvarı yıkık", false])
	if _opened > 0:
		rows.append(["Gemiye dön, ya da daha fazlasını al", false])
	var hud := Interactable.hud(self)
	hud.set_mission(title, rows)
	var best: Node3D = null
	for c: Node3D in get_tree().get_nodes_in_group("chest"):
		if not c.get_meta("open") and (best == null or c.global_position.distance_to(_hero.global_position) < best.global_position.distance_to(_hero.global_position)):
			best = c
	if best == null or (_wave > 0 and _opened > 0):
		hud.set_goal(_ship, "Gemi")
	elif Hero.has("stranger_secret") and _opened == 0 and _hero.global_position.z > 0.0 and _hero.global_position.x > -20.0:
		hud.set_goal(_breach_mark(), "Yıkık duvar")
	else:
		hud.set_goal(best, "Sandık")


func _breach_mark() -> Node3D:
	if not has_node("Breach"):
		var n := Node3D.new()
		n.name = "Breach"
		n.position = _ground(Vector2(-22.0, -13.5))
		add_child(n)
	return get_node("Breach")


func _board() -> void:
	if _over:
		return
	if Journey.loot == 0 and not _ship.has_meta("warned"):
		_ship.set_meta("warned", true)
		Interactable.hud(self).bark(_hero, "Ellerim boş. Böyle mi döneceğim?", 4.0)
		return
	_over = true
	_hero.set_enabled(false)
	_finish(Journey.Outcome.VICTORY if Journey.loot > 0 else Journey.Outcome.EMPTY, 0.0)


func _finish(how: Journey.Outcome, wait: float) -> void:
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	_hero.set_enabled(false)
	await Curtain.close(1.0)
	Sound.battle = false
	Journey.go_home(how)
