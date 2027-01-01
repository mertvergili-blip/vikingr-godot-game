extends Node3D

## Holmgang: a duel with Steinar inside a roped ring, the village watching.
## Nobody dies; the first to fall loses fame.

## Once it is settled. When the high seat was at stake and is won, the
## curtain is still down.
signal decided(won: bool)

const RING := Vector3(8.8, 12.0, 5.4)
const WIN_FAME := 25
const LOSS_FAME := -15
## Where each villager stands, as an angle around the ring.
const CROWD := {"Halvard": -1.75, "Bjorn": -1.2, "Freydis": -2.3, "Audur": -0.65}

var _terrain: Node
var _hero: Node3D
var _steinar: Node3D
var _rival: Fighter
var _ring := Node3D.new()
var _places: Dictionary = {}
var _running := false
var _over := false
var _stake := false


func _ready() -> void:
	add_to_group("duel")
	_terrain = get_node("../Terrain")
	_steinar = get_node("../Steinar")
	_build_ring()


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _around(angle: float, radius: float) -> Vector3:
	return _ground(Vector2(RING.x, RING.y) + Vector2.from_angle(angle) * radius)


func _build_ring() -> void:
	var kit := MeshKit.new()
	var posts := 10
	for i in posts:
		var a := _around(i * TAU / posts, RING.z + 0.45)
		var b := _around((i + 1) * TAU / posts, RING.z + 0.45)
		kit.tube(Mats.textured("bark"), [a - Vector3.UP * 0.3, a + Vector3.UP * 1.05], [0.055, 0.04], 6)
		var sag := (a + b) * 0.5 + Vector3.UP * 0.72
		kit.tube(Mats.flat(Color(0.62, 0.52, 0.36), 0.9), [a + Vector3.UP * 0.9, sag, b + Vector3.UP * 0.9], [0.02, 0.02, 0.02], 5)
	_ring.add_child(Mats.instance(kit.commit()))
	_ring.visible = false
	add_child(_ring)


func begin(stake := false) -> void:
	if _running:
		return
	_stake = stake
	_running = true
	_over = false
	_hero = get_tree().get_first_node_in_group("player")
	Hero.flags["duel_day"] = GameClock.day
	_hero.set_enabled(false)
	await Curtain.close(0.8)
	GameClock.set_process(false)
	_ring.visible = true
	_gather()
	_spawn_rival()
	Hero.health = Hero.MAX_HEALTH
	_hero.set_dueling(true, RING)
	_hero.place(_around(PI * 0.5, 3.4) + Vector3.UP * 0.1, 0.0)
	var hud := Interactable.hud(self)
	hud.set_mission("Düello", [["Steinar'ı yere ser", false]])
	hud.set_goal(null, "")
	await Curtain.tell(["Sözler bitti. Dört fındık dalı, bir ip.", "İçeriden kim ayakta çıkarsa koltuğa o oturacak."] if stake else ["Dört fındık dalı, bir ip. İçeride iki kişi.", "Köy susmuş, sana bakıyor."])
	_hero.set_enabled(true)
	await Curtain.open(1.0)
	hud.banner("Düello", "Korunmayı vuruş gelirken başlat, sonra bitir")
	Sound.battle = true
	_rival.set_physics_process(true)
	_rival.alert(false)


func _spawn_rival() -> void:
	_rival = Fighter.new()
	_rival.side = "saxon"
	_rival.fighter_name = "Steinar"
	_rival.champion = "Steinar"
	_rival.health = 200.0
	_rival.power = 14.0
	_rival.defence = 0.6
	_rival.outfit = _steinar.outfit
	_rival.build = Vector3(1.08, 1.05, 1.08)
	_rival.shield_color = Color(0.35, 0.35, 0.4)
	_rival.position = _around(-PI * 0.5, 3.0) + Vector3.UP * 0.05
	_rival.rotation.y = PI
	_rival.died.connect(func(_who: Fighter) -> void: _finish(true))
	_rival.enraged.connect(func() -> void:
		Sound.play("grunt", 2.0)
		_hero.shake(1.0)
		Interactable.hud(self).bark(_rival, "Yeter! Çiftçi çocuğu!", 3.5))
	add_child(_rival)
	_rival.set_physics_process(false)
	_rival.rig.play("Sword_Idle")


## Villagers line the far side of the ring; Steinar himself steps inside.
func _gather() -> void:
	for who: String in CROWD:
		var n: Node3D = get_node("../" + who)
		_places[who] = n.position
		n.position = _around(CROWD[who], RING.z + 1.5)
		n.watching = Vector2(RING.x, RING.y)
	_places["Steinar"] = _steinar.position
	_steinar.process_mode = Node.PROCESS_MODE_DISABLED
	_steinar.visible = false
	_steinar.position.y = -60.0


func _disperse() -> void:
	for who: String in _places:
		var n: Node3D = get_node("../" + who)
		n.position = _places[who]
		n.watching = Vector2.INF
	_steinar.visible = true
	_steinar.process_mode = Node.PROCESS_MODE_INHERIT
	_places.clear()


func _physics_process(_delta: float) -> void:
	if not _running or not is_instance_valid(_rival):
		return
	var c := Vector2(RING.x, RING.y)
	var p := c + (Vector2(_rival.global_position.x, _rival.global_position.z) - c).limit_length(RING.z)
	_rival.global_position.x = p.x
	_rival.global_position.z = p.y
	if _over:
		return
	Interactable.hud(self).set_champion("Steinar", _rival.health / _rival.full_health)
	if _hero.beaten:
		_finish(false)


func _finish(won: bool) -> void:
	if _over:
		return
	_over = true
	var hud := Interactable.hud(self)
	hud.set_champion("", 0.0)
	Sound.battle = false
	Sound.play("cheer" if won else "fail", -3.0)
	await get_tree().create_timer(2.4).timeout
	_hero.set_enabled(false)
	await Curtain.close(1.0)
	_rival.queue_free()
	_rival = null
	_ring.visible = false
	_disperse()
	_hero.set_dueling(false)
	_hero.place(_around(PI, RING.z + 1.8) + Vector3.UP * 0.1, -PI * 0.25)
	Hero.health = maxf(Hero.health, 35.0)
	GameClock.set_process(true)
	hud.end_mission()
	if won:
		Hero.flags["duel_won"] = true
		Folk.deed("duel")
		Hero.write("Steinar'la halkaya girdim. O yerde kaldı, ben ayakta.")
		await Curtain.tell(["Steinar elini uzatmadı. Ama gözlerini de kaçırdı."])
	else:
		Hero.write("Steinar'la halkaya girdim. Toprağın tadını öğrendim.")
		await Curtain.tell(["Gökyüzü. Sonra Freydis'in yüzü. 'Kalk. Yarın da bir gün.'"])
	Fame.add_player_fame(WIN_FAME if won else LOSS_FAME)
	_running = false
	if _stake and won:
		decided.emit(true)
		return
	SaveGame.save()
	_hero.set_enabled(true)
	await Curtain.open(1.2)
	hud.toast("Düelloyu kazandın  ·  +%d Şöhret" % WIN_FAME if won else ("Düelloyu kaybettin  ·  %d Şöhret. Meclis üç gün sonra toplanır" if _stake else "Düelloyu kaybettin  ·  %d Şöhret. Yarın yeniden dene") % LOSS_FAME)
	decided.emit(won)
