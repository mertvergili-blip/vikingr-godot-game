class_name Life
extends Node3D

## Daily life at home: the hero's house, sleep, the evening fire, the ship
## and the small stories that wash up in the village.

@export var terrain_path: NodePath

## Floor of the hero's house, door at +Z.
static var HOME := Transform3D(Basis(Vector3.UP, 2.1), Vector3(-11.2, 1.58, 6.2))
const FIRES: Array[Vector2] = [Vector2(15.5, -25.5), Vector2(21.5, 23.0), Vector2(-10.5, -29.5)]
const BEACH := Vector2(-15.0, 24.5)
const FIRE_TALES := [
	"Babam derdi ki deniz borç verir, hediye vermez.", "Bir keresinde buzda yürüyen bir adam gördüm. Ayak izi yoktu.",
	"Thor'un keçilerini yediğini, ertesi sabah yine dirilttiğini bilir misin?", "Batıda taşları üst üste koyup içinde şarkı söylerler.",
	"Kış uzun olursa şarkılar kısalır.", "En iyi kürekçi susan kürekçidir.", "İlk akınımda miğferimi ters takmışım. Kimse söylemedi.",
]
const DREAMS := {
	"plain": ["Rüyanda baban ateşi karıştırıyor. Arkasını dönmüyor.", "Rüyanda deniz köyün içinden geçiyor. Kimse ıslanmıyor."],
	"honor": ["Rüyanda bir meşe görüyorsun. Dallarında tanıdığın herkesin adı asılı."],
	"shame": ["Rüyanda bir adam su istiyor. Bardağı uzatıyorsun, içi altın dolu."],
	"raid": ["Rüyanda çan sesi var. Uyanınca da bir süre susmuyor."],
}

var house: Dwelling
var _terrain: Node
var _hero: Node3D
var _stranger: Node3D
var _tick := 0.0
var _tale_wait := 3.0


func _ready() -> void:
	add_to_group("life")
	_terrain = get_node(terrain_path)
	_build_room()
	_build_points()
	GameClock.set_process(true)
	if Journey.arriving == "home":
		_arrive.call_deferred()


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _point(text: String, at: Vector3, radius: float, action: Callable, time := 0.0, clip := "Interact") -> InteractPoint:
	var p := InteractPoint.create(text, radius, action, time, clip)
	add_child(p)
	p.global_position = at
	return p


func _build_points() -> void:
	add_child(RaidPlan.new())
	var a := 0.75 + 3 * 1.57
	var seat := Vector2(cos(a), sin(a)) * 3.1
	# The log itself carries him: his feet stand before it, his hips above.
	var feet := seat.normalized() * 2.66
	_point("Ateşin başına otur", _ground(seat), 1.0, func() -> void:
		var along := seat.normalized().orthogonal()
		var hero := Vector2(_hero.global_position.x, _hero.global_position.z)
		var way: Array = [_ground(feet)]
		if hero.length() > 2.9:
			# Round the nearer end of the log.
			var end := along * (1.65 if (hero - seat).dot(along) > 0.0 else -1.65)
			way = [_ground(seat + end), _ground(feet + end * 0.8), _ground(feet)]
		_hero.sit_down(_ground(feet) + Vector3.UP * 0.02, atan2(seat.x, seat.y), way))
	add_child(Cookfire.over(_ground(Vector2.ZERO), 1.62))
	var s: float = _terrain.shore_z(3.0)
	var ship := _point("Yelken aç", Vector3(4.0, 0.62, s + 4.6), 0.9, _ask_sail)
	ship.available = func() -> bool: return not GameClock.is_winter() and (Hero.raids > 0 or (QuestManager.is_active() and QuestManager.current_quest().has("manual")))
	ship.add_to_group("sail_point")
	for i in FIRES.size():
		_dream_fire(i)
	_sync_people()


func _process(delta: float) -> void:
	_hero = get_tree().get_first_node_in_group("player")
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		_sync_people()
	if _hero.seated:
		GameClock.rate = 5.0
		Hero.health = minf(Hero.health + delta * 2.0, Hero.MAX_HEALTH)
		_tale_wait -= delta
		if _tale_wait <= 0.0 and GameClock.get_period() == "night":
			_tale_wait = 7.0
			var crew: Array = [get_node("../Halvard"), get_node("../Bjorn"), get_node("../Freydis")]
			Interactable.hud(self).bark(crew.pick_random(), FIRE_TALES.pick_random(), 6.0)


# --- Openings -----------------------------------------------------------

func begin_story() -> void:
	_hero = get_tree().get_first_node_in_group("player")
	_hero.dress()
	await Curtain.close(0.01)
	_hero.set_enabled(false)
	await get_node("../Funeral").run()
	_hero.set_enabled(false)
	_hero.place(HOME * Vector3(-1.5, 0.1, -1.6), PI + 2.1)
	await Curtain.tell(["Sabah oldu. Ev ilk kez bu kadar sessiz.",
		"Baban bir balta bıraktı, bir de boş bir ev.", "Bu köyde seni ailenin adıyla tanıyorlar: {name}, %s." % Hero.full_name().get_slice(", ", 1),
		"Bugün kendi adını kazanmaya başlıyorsun."])
	Hero.write("Babamın evinde tek başıma uyandım. Ateş sönmek üzereydi.")
	_hero.set_enabled(true)
	SaveGame.save()
	await Curtain.open(1.6)
	Interactable.hud(self).banner("Babanın evi", "Kapıdan çık, Reis Halvard seni bekliyor")


func _arrive() -> void:
	_hero = get_tree().get_first_node_in_group("player")
	_hero.dress()
	var s: float = _terrain.shore_z(3.0)
	_hero.place(Vector3(3, 0.75, s + 3.0), 0.0)
	var won := Journey.outcome == Journey.Outcome.VICTORY
	var lines := Journey.settle()
	if Perks.blessing == "war":
		Perks.blessing = ""
	Journey.arriving = ""
	SaveGame.resume()
	_hero.set_enabled(false)
	await Curtain.tell(lines)
	_hero.set_enabled(true)
	await Curtain.open(1.5)
	if won:
		Sound.play("cheer", -4.0)
		Interactable.hud(self).banner("Eve dönüş", "Halvard ateşin başında seni bekliyor")
	else:
		Interactable.hud(self).banner("Eve dönüş", "Her kürek aynı denizi döver")


func _ask_sail() -> void:
	get_tree().get_first_node_in_group("raid_plan").open()


# --- The house ----------------------------------------------------------

func _build_room() -> void:
	house = Dwelling.create(Interior.HOME, Interior.hall(), "Evine gir", "Dışarı çık")
	house.transform = HOME
	add_child(house)
	_point("Uyu", HOME * Vector3(-2.1, 0, -2.6), 0.9, _sleep)
	_point("Ocağın başında mevsimi geçir", HOME * Vector3(-1.2, 0, 0.3), 0.7, func() -> void: Interactable.hud(self).converse("wait_season", "Ocak", "Babanın evi", null))
	add_child(Cookfire.over(HOME * Vector3(-0.1, 0, 0.95), 1.18, HOME.basis * Vector3.LEFT))
	_point("Babanın kalkanına bak", HOME * Vector3(0, 0, -4.1), 0.8, _look_shield)


func _look_shield() -> void:
	var line := "Kenarında üç balta izi var. Üçü de önden."
	if Hero.raids > 0:
		line = "Artık onun yanında senin getirdiğin de asılı."
	Interactable.hud(self).bark(_hero, line, 5.0)


func _sleep() -> void:
	var t := GameClock.time_of_day
	if t > 0.28 and t < 0.68:
		Interactable.hud(self).bark(_hero, "Daha güneş tepede. Uyuyamam.")
		return
	if t > 0.5 and Uprising.tonight():
		get_tree().call_group("uprising", "begin")
		return
	await _lie_down()
	await Curtain.close(1.2)
	if t > 0.5 and Kin.st().has("fading"):
		if _cover:
			_cover.visible = false
		_end_sleep()
		await get_tree().get_first_node_in_group("kin").succeed("yaşlılık")
		return
	var robbed: bool = get_node("../Steinar").night_passed()
	if t > 0.5:
		GameClock.day += 1
	GameClock.time_of_day = 0.29
	Hero.health = Hero.MAX_HEALTH
	_hero.wipe()
	Folk.catch_up()
	# A cold hearth in winter makes for a poor night.
	var cold := false
	if GameClock.is_winter():
		cold = Inventory.get_amount("wood") < 2
		Inventory.add("wood", -mini(2, Inventory.get_amount("wood")))
		if cold:
			Hero.health = 55.0
	Hero.food = maxf(Hero.food - 18.0, 0.0)
	var kinds: Array[String] = ["plain"]
	if Hero.raids > 0:
		kinds.append("raid")
	if Hero.honor >= 3:
		kinds.append("honor")
	elif Hero.honor <= -2:
		kinds.append("shame")
	await Curtain.tell([DREAMS[kinds.pick_random()].pick_random()] + (["Ocak gece yarısı söndü. Titreyerek uyandın. Kışın her gece 2 odun gerek."] if cold else []))
	SaveGame.save()
	_hero.rig.asleep = false
	await Curtain.open(1.4)
	await _rise()
	_hero.set_enabled(true)
	Interactable.hud(self).banner("%s, %d. gün" % [GameClock.SEASONS[GameClock.season()], GameClock.season_day()], "Ambarın kapısı açık kalmış. Steinar!" if robbed else Kin.morning() if Kin.morning() != "" else "Yeni bir sabah")


var _bed_cam: Camera3D
var _cover: MeshInstance3D
const BED := Vector3(-2.42, 0, -2.52)
const EDGE := Vector3(-1.62, 0, -2.75)


## To the edge of the bed, sits, swings the legs up and draws the fur over.
func _lie_down() -> void:
	var out := HOME.basis * Vector3.RIGHT
	var yaw := atan2(-out.x, -out.z)
	await _hero.sit_down(HOME * (EDGE + Vector3(0, 0.12, 0)), yaw, [HOME * Vector3(-1.1, 0, EDGE.z)])
	_hero.set_enabled(false)
	_hero.stand()
	_hero.set_physics_process(false)
	if _bed_cam == null:
		_bed_cam = Camera3D.new()
		_bed_cam.fov = 52.0
		add_child(_bed_cam)
		_bed_cam.look_at_from_position(HOME * Vector3(0.35, 1.95, -1.55), HOME * Vector3(-2.25, 0.75, -3.35))
	_bed_cam.make_current()
	var hud := Interactable.hud(self)
	hud.visible = false
	_hero.rig.grounded = false
	_hero.rig.play("Sitting_Idle")
	await get_tree().create_timer(0.5, false).timeout
	_hero.rig.play("Idle", 0.5)
	await _tip(_hero.rig.global_transform, _abed(), 0.95)
	_cover = _fur()
	_cover.visible = true
	await get_tree().create_timer(0.7, false).timeout
	_hero.rig.asleep = true
	await get_tree().create_timer(0.9, false).timeout


func _abed() -> Transform3D:
	var size: Vector3 = _hero.rig.scale
	return Transform3D(HOME.basis * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(size), HOME * (BED + Vector3(Kin.side(), 0.74, 0)))


func _tip(from: Transform3D, to: Transform3D, time: float) -> void:
	var a := from.basis.get_rotation_quaternion()
	var b := to.basis.get_rotation_quaternion()
	var size: Vector3 = _hero.rig.scale
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		_hero.rig.global_transform = Transform3D(Basis(a.slerp(b, k)) * Basis.from_scale(size), from.origin.lerp(to.origin, k) + Vector3.UP * 0.10 * sin(k * PI)), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished


## Eyes open, legs out of bed, up.
func _rise() -> void:
	await get_tree().create_timer(0.8, false).timeout
	_cover.visible = false
	var out := HOME.basis * Vector3.RIGHT
	var beside := HOME * Vector3(-1.15, 0.05, -2.3)
	var up := Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)) * Basis.from_scale(_hero.rig.scale), beside)
	await _tip(_hero.rig.global_transform, up, 1.0)
	_end_sleep()
	_hero.place(beside, atan2(-out.x, -out.z))


func _end_sleep() -> void:
	_hero.rig.transform = Transform3D(Basis.from_scale(_hero.rig.scale), Vector3.ZERO)
	_hero.rig.grounded = true
	_hero.rig.asleep = false
	_hero.set_physics_process(true)
	_hero.camera.make_current()
	Interactable.hud(self).visible = true


## A bear's or a sheep's hide drawn up to the chest.
func _fur() -> MeshInstance3D:
	if _cover:
		return _cover
	var body := CapsuleMesh.new()
	body.radius = 0.5
	body.height = 2.6
	body.radial_segments = 20
	body.rings = 6
	var mi := Mats.instance(body, false)
	mi.material_override = Mats.textured("fur", Color(0.44, 0.34, 0.27), 3.0)
	add_child(mi)
	mi.global_transform = HOME * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.88, 0.66, 0.88)), BED + Vector3(0, 0.69, -0.40))
	return mi


## Sits out the rest of the season; the village lives on meanwhile.
func pass_season() -> void:
	_hero.set_enabled(false)
	await Curtain.close(1.0)
	var days := GameClock.days_to_next_season()
	var ate := 0
	for i in days:
		GameClock.day += 1
		Fame.add_steinar_fame(Fame.rival_per_day())
		for res: String in ["wheat", "milk", "egg", "fish", "meat"]:
			if Inventory.get_amount(res) > 0:
				Inventory.add(res, -1)
				ate += 1
				break
	GameClock.time_of_day = 0.29
	Folk.catch_up()
	Hero.food = clampf(20.0 + 60.0 * ate / days, 20.0, 80.0)
	Hero.health = lerpf(45.0, Hero.MAX_HEALTH, float(ate) / days)
	var lines: Array = [["Kar suya döndü, su dereye.", "Günler uzadı, kollar yoruldu.", "Yapraklar köyün üstüne yağdı.", "Gece erken geldi ve uzun kaldı."][GameClock.season()]]
	lines.append_array(Folk.untold.slice(-6))
	Folk.untold.clear()
	if ate < days:
		lines.append("Heyben boşaldı. Son günleri aç geçirdin.")
	await Curtain.tell(lines)
	SaveGame.save()
	_hero.set_enabled(true)
	await Curtain.open(1.4)
	Interactable.hud(self).banner(GameClock.SEASONS[GameClock.season()], "%d. yıl  ·  %d yaşındasın" % [GameClock.year(), Folk.hero_age()])


## Years in one breath: the village looks after itself, children grow, and
## this may be how a life ends.
func pass_years(years: int) -> void:
	_hero.set_enabled(false)
	await Curtain.close(1.2)
	var gone := let_go(years)
	var lines: Array = ["Kışlar geldi, kışlar gitti." if years > 1 else "Bir yıl, dört mevsim, sayısız akşam."]
	lines.append_array(Folk.untold.filter(func(l: String) -> bool: return not l.begins_with("Buzlar") and not l.begins_with("Kar yağdı") and not l.begins_with("Ambarda")).slice(-6))
	Folk.untold.clear()
	Hero.food = 75.0
	Hero.health = Hero.MAX_HEALTH
	_hero.dress()
	await Curtain.tell(lines)
	if gone:
		await get_tree().get_first_node_in_group("kin").succeed("yaşlılık")
		return
	SaveGame.save()
	_hero.set_enabled(true)
	await Curtain.open(1.4)
	Interactable.hud(self).banner("%d. yıl" % GameClock.year(), "%d yaşındasın" % Folk.hero_age())


## Stops short at the spring the hero does not outlive; says whether it did.
func let_go(years: int, young := false) -> bool:
	Folk.skipping = true
	var gone := false
	for y in years:
		for d in GameClock.YEAR_DAYS:
			GameClock.day += 1
			Folk.catch_up()
		if young:
			continue
		Kin.quiet_year()
		if Kin.st().has("fading"):
			gone = true
			break
	Folk.skipping = false
	GameClock.time_of_day = 0.29
	return gone


# --- Small stories ------------------------------------------------------

func _dream_fire(i: int) -> void:
	var at := _ground(FIRES[i])
	var pile := Node3D.new()
	pile.position = at
	add_child(pile)
	var kit := MeshKit.new()
	for k in 5:
		var a := TAU * k / 5
		kit.tube(Mats.textured("bark", Color(0.6, 0.55, 0.5)), [Vector3(cos(a) * 0.6, 0.03, sin(a) * 0.6), Vector3(cos(a) * -0.05, 0.6, sin(a) * -0.05)], [0.09, 0.06], 6)
	pile.add_child(Mats.instance(kit.commit()))
	var p := _point("Ateşi yak", at, 0.8, _light.bind(i, pile), 2.2, "Fixing_Kneeling")
	p.available = func() -> bool: return Hero.has("dream_started") and not Hero.has("fire%d" % i) and GameClock.get_period() == "night"
	p.add_to_group("dream_fire")


func _light(i: int, pile: Node3D) -> void:
	Hero.flags["fire%d" % i] = true
	pile.add_child(Structures.flames(Vector3(0, 0.15, 0), 0.9))
	pile.add_child(Structures.fire_light(Vector3(0, 1.2, 0), 11.0, 1.8))
	Sound.loop_at("amb_fire", pile, Vector3(0, 1, 0), 14.0, 2.0)
	Sound.play("bless", -8.0)
	var lit := 0
	for k in FIRES.size():
		lit += 1 if Hero.has("fire%d" % k) else 0
	if lit == FIRES.size():
		Hero.flags["dream_lit"] = true
		Interactable.hud(self).banner("Üç ateş yandı", "Auður taşların yanında bekliyor")
	else:
		Interactable.hud(self).toast("Ateş yandı  ·  %d / 3" % lit)
	SaveGame.request()


## Puts people where the hero's choices have left them.
func _sync_people() -> void:
	if not SaveGame.active:
		return
	if GameClock.day >= 1 and not Hero.has("stranger_done") and _stranger == null and _hero and not Indoors.holds(_hero.global_position):
		_wash_ashore()
	if Hero.has("stranger_done") and is_instance_valid(_stranger) and not Interactable.hud(self).talking():
		_stranger.queue_free()
		_stranger = null
	if Folk.here("Kenneth") and not has_node("../Kenneth") and not Interactable.hud(self).talking():
		var k: Node3D = load("res://scenes/npc.tscn").instantiate()
		k.name = "Kenneth"
		k.terrain_path = NodePath("../Terrain")
		k.npc_name = "Kenneth"
		k.npc_title = "Kıyıya vuran denizci"
		k.day_zone = Vector3(-4.5, 20.5, 1.2)
		k.night_zone = Vector3(-4.5, 18.5, 1.0)
		k.outfit = {"tunic": Color(0.36, 0.32, 0.24), "trim": Color(0.3, 0.27, 0.2), "hair": Color(0.45, 0.2, 0.08), "beard": 0.3}
		k.dialogue_lines = Array(["Burada herkes bana bakıyor ama kimse taş atmıyor. Bunu sana borçluyum.", "Batıda da yağmur böyle yağar. Aynı yağmur.", "Ağları onarıyorum. Biraz işe yarıyorum."], TYPE_STRING, "", null)
		get_parent().add_child(k)


func _wash_ashore() -> void:
	var at := _ground(BEACH)
	_stranger = Node3D.new()
	_stranger.position = at
	_stranger.rotation.y = 0.8
	_stranger.add_to_group("stranger")
	_stranger.set_meta("head", 0.35)
	add_child(_stranger)
	var rig := CharacterRig.new()
	_stranger.add_child(rig)
	rig.setup({"tunic": Color(0.36, 0.32, 0.24), "trim": Color(0.3, 0.27, 0.2), "hair": Color(0.45, 0.2, 0.08), "beard": 0.3})
	rig.anim.play("Death01", 0)
	rig.anim.seek(2.39, true)
	rig.anim.pause()
	var p := _point("Yabancıya yaklaş", at, 1.0, func() -> void:
		Interactable.hud(self).converse("stranger", "Yabancı", "Kıyıya vuran", _stranger))
	p.available = func() -> bool: return not Hero.has("stranger_done")
	p.reparent(_stranger)
	if not Hero.has("stranger_seen"):
		Hero.flags["stranger_seen"] = true
		Interactable.hud(self).toast("Martılar kıyıda bir şeyin üzerinde dönüyor")
