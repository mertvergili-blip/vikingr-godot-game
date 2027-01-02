class_name LongFoe
extends Node3D

## One enemy for a whole life. Sigvald wants the house he was born in: he asks
## for it, burns at it, waits on the road, grows old over it, and what is done
## to him in the end comes back to the hero's children through his son.

const PIER := Vector3(2.6, 18.2, 0.8)
const STONES := Vector2(28, -10)
const FIRES := [Vector3(4.5, 0, 2.6), Vector3(4.6, 0, -2.4), Vector3(-1.6, 0, 6.1)]
const PATIENCE := 42.0

var _terrain: Node
var _tick := 2.0
var _npc: Node3D
var _foe: Fighter
var _mates: Array = []
var _blazes: Array = []
var _burning := 0.0
var _runs := 0.0
var _down := false


func _ready() -> void:
	add_to_group("long_foe")
	_terrain = get_node("../Terrain")


## stage: claim, fire, road, offer, stones, over, then the son: son, sonwait.
static func st() -> Dictionary:
	return Hero.flags.get_or_add("foe", {"stage": "claim", "day": 9, "scar": false})


static func stage() -> String:
	return st()["stage"]


static func _next(to: String, days: int) -> void:
	st()["stage"] = to
	st()["day"] = GameClock.day + days


static func tree(key: String) -> Dictionary:
	var t: Dictionary = KinTales.FOE[key.trim_prefix("foe:")].duplicate(true)
	if key == "foe:offer":
		t["start"]["t"] = String(t["start"]["t"]).replace("{scar}", "Yanağımdaki izi sen bıraktın. Her tıraşta seni anıyorum. " if st()["scar"] else "Yolda sırtını dönmüş kaçıyordun son gördüğümde. ")
		t["hand"]["t"] = "Sen bana bir kere 'Halvard'ın önünde konuşalım' demiştin. Kimse babama bunu dememişti. ...Ev senin. Elimi sık." if st().get("temper", "") == "law" else "El mi? Babamın eli de açıktı. Al işte benimki. Yumruk."
	return t


static func settle(what: String) -> void:
	match what:
		"proud", "law", "mock":
			st()["temper"] = what
			_next("fire", 5 if what == "mock" else 8)
			Hero.write("Sigvald diye biri evimin ona ait olduğunu söyledi. Kurt dişi takıyordu.")
		"peace": _end("peace", "Sigvald'a 50 altın verdim. İkimiz de rahat uyuduk.")
		"hand":
			if st().get("temper", "") == "law":
				Hero.honor += 2
				_end("peace", "Sigvald elimi sıktı. Yıllar önce ona bir kez adil davranmıştım.")
			else:
				_next("stones", 0)
		"war": _next("stones", 0)
		"spared": _end("spared", "Sigvald diz çöktü. Kılıcı değil elimi uzattım.")
		"killed": _end("killed", "Sigvald'ı taşların arasında öldürdüm. Oğlu izliyordu.")
		"son_paid": _end("done", "Ulfar'a babasının kan bedelini ödedim.")
		"son_friend": _end("done", "Sigvald'ın oğlu evimde bir gece uyudu. Kan davası bitti.")
		"son_fight": _next("son_fight", 0)
	SaveGame.request()


static func _end(how: String, saga: String) -> void:
	st()["end"] = how if how != "done" else st().get("end", "done")
	if how == "done":
		_next("done", 0)
	else:
		_next("son", GameClock.YEAR_DAYS * 8)
	Hero.write(saga)


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if st().get("here", false):
		out.append("İskelede Ulfar seni bekliyor" if stage() == "son" else "İskelede Sigvald seni bekliyor")
	elif stage() == "stones":
		out.append("Sigvald dikili taşların arasında bekliyor")
	return out


func goal() -> Array:
	if is_instance_valid(_npc):
		return [_npc, _npc.npc_name]
	return []


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _look(son := false) -> Dictionary:
	if son:
		return {"tunic": Color(0.20, 0.22, 0.26), "trim": Color(0.5, 0.46, 0.4), "hair": Color(0.42, 0.30, 0.16), "beard": 0.5, "years": 24}
	var o := {"cast": "steinar", "lent": true, "dye": Color(0.17, 0.20, 0.18), "tunic": Color(0.17, 0.20, 0.18), "trim": Color(0.5, 0.46, 0.4), "hair": Folk.greyed(Color(0.50, 0.38, 0.20), 34 + Folk.years_passed() * 2), "beard": 1.0, "fur": true, "years": 36}
	if st()["scar"]:
		o["scars"] = ["cheek"]
	return o


func _free_to_begin() -> bool:
	var hero := _hero()
	return hero.enabled and not Sound.battle and not hero.armed and GameClock.day >= int(st()["day"]) and not Uprising.raging and Hero.has("met_halvard") and Hero.raids > 0


func _process(delta: float) -> void:
	if _runs > 0.0:
		_run_off(delta)
	if _burning > 0.0:
		_blaze(delta)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	if not SaveGame.active or Curtain.is_closed() or Interactable.hud(self).talking():
		return
	match stage():
		"claim", "offer", "son": _at_the_pier()
		"fire": _set_fire()
		"road": _ambush()
		"stones": _at_the_stones()
		"son_fight": _son_fights()
		_: _leave()


func _leave() -> void:
	st()["here"] = false
	if is_instance_valid(_npc):
		_npc.queue_free()
	_npc = null


func _at_the_pier() -> void:
	if is_instance_valid(_npc) or not (st().get("here", false) or (_free_to_begin() and not GameClock.is_winter() and Hero.flags.get("visitor", "") == "")):
		return
	# Someone else has his quarrel with the hero first.
	if Hero.has("hrafn_seen") and Story.pending("Hrafn") != "":
		return
	var son := stage() == "son"
	if not st().get("here", false):
		st()["here"] = true
		Folk.untold.append("Genç biri iskelede. Boynunda bir kurt dişi var" if son else "İskelede kurt dişi takan bir adam evini soruyor" if stage() == "claim" else "Sigvald geri geldi. Bu kez yalnız")
	_npc = load("res://scenes/npc.tscn").instantiate()
	_npc.name = "Sigvald"
	_npc.terrain_path = NodePath("../Terrain")
	_npc.npc_name = "Ulfar" if son else "Sigvald"
	_npc.npc_title = "Sigvald'ın oğlu" if son else "Kurtdişi"
	_npc.day_zone = PIER
	_npc.night_zone = PIER
	_npc.outfit = _look(son)
	_npc.build = Vector3(1.04, 1.02, 1.04)
	get_parent().add_child(_npc)
	_npc._rig.wear_sword()


static func pending() -> String:
	match stage():
		"claim": return "foe:claim"
		"offer": return "foe:offer"
		"son": return "foe:son:killed" if st().get("end", "") == "killed" else "foe:son:spared"
	return ""


# --- Fire at the house ----------------------------------------------------------

func _set_fire() -> void:
	_leave()
	var hero := _hero()
	if _burning > 0.0 or not _free_to_begin() or GameClock.time_of_day < 0.72 or GameClock.time_of_day > 0.95 or hero.global_position.distance_to(Life.HOME.origin) > 46.0 or Indoors.sealed(hero.global_position):
		return
	_burning = PATIENCE
	Sound.play("alarm", -3.0)
	Interactable.hud(self).banner("Evin yanıyor!", "Üç ateşi de söndür")
	var hands := Life.HOME.basis
	for at: Vector3 in FIRES:
		var p: Vector3 = Life.HOME.origin + hands * at
		p.y = _terrain.get_height(p.x, p.z)
		var n := Node3D.new()
		add_child(n)
		n.global_position = p
		n.add_child(Structures.flames(Vector3(0, 0.3, 0), 1.0))
		n.add_child(Structures.smoke(Vector3(0, 1.4, 0), 1.0))
		n.add_child(Structures.fire_light(Vector3(0, 1.2, 0), 9.0, 2.0))
		Sound.loop_at("amb_fire", n, Vector3(0, 0.6, 0), 20.0, 3.0)
		var out := InteractPoint.create("Toprak at, söndür", 2.0, _put_out.bind(n), 1.6, "Fixing_Kneeling")
		n.add_child(out)
		_blazes.append(n)


func _put_out(n: Node3D) -> void:
	_blazes.erase(n)
	n.queue_free()
	Sound.play("splash", -10.0)
	if _blazes.is_empty():
		_burned(true)


func _blaze(delta: float) -> void:
	_burning -= delta
	if _burning > 0.0 and not _blazes.is_empty():
		Interactable.hud(self).set_count("Ev yanıyor  %d" % ceili(_burning), _burning / PATIENCE * 100.0)
	elif not _blazes.is_empty():
		_burned(false)


func _burned(saved: bool) -> void:
	_burning = 0.0
	Interactable.hud(self).set_count("", 0.0)
	for n: Node3D in _blazes:
		n.queue_free()
	_blazes.clear()
	if saved:
		Interactable.hud(self).toast("Ev kurtuldu. Eşikte bir kurt dişi duruyor")
		Hero.write("Evimi yakmaya kalktılar. Söndürdüm. Eşikte bir kurt dişi buldum.")
		Fame.add_player_fame(4)
	else:
		for res: String in ["wood", "wheat", "wool", "hide"]:
			Inventory.add(res, -Inventory.get_amount(res) / 2)
		Interactable.hud(self).toast("Köylüler söndürdü ama kileri kurtaramadı. Eşikte bir kurt dişi var")
		Hero.write("Evim yandı, kilerin yarısı gitti. Eşikte bir kurt dişi vardı.")
	_next("road", 7)
	SaveGame.request()


# --- On the road ------------------------------------------------------------------

func _stand(called: String, at: Vector3, look: Dictionary, health: float, power: float) -> Fighter:
	return get_tree().get_first_node_in_group("troubles")._fighter(called, at, look, health, power)


func _ambush() -> void:
	if is_instance_valid(_foe):
		_watch()
		return
	var hero := _hero()
	var here := Vector2(hero.global_position.x, hero.global_position.z)
	if not _free_to_begin() or here.length() < 34.0 or here.length() > 110.0 or hero.mount != null or Indoors.sealed(hero.global_position) or _terrain.get_height(here.x, here.y) < 1.4 or GameClock.get_period() != "day" or hero.boat != null:
		return
	var spots: Array = []
	for i in 16:
		var p := here + Vector2.from_angle(i * 2.4) * 10.0
		if _terrain.get_height(p.x, p.y) > 1.2 and _terrain.slope(p.x, p.y) < 0.5 and (Paths.current == null or not Paths.current.ready_to_use or Paths.current.is_free(p)):
			spots.append(Vector3(p.x, _terrain.get_height(p.x, p.y), p.y))
	if spots.size() < 3:
		return
	_foe = _stand("Sigvald", spots[0], _look(), 190.0, 13.0)
	_foe.champion = "Sigvald"
	_foe.yields = true
	_mates = []
	for i in 2:
		_mates.append(_stand("Haydut", spots[i + 1], {"tunic": Color(0.28, 0.24, 0.19), "trim": Color(0.2, 0.16, 0.12), "hair": Color(0.25, 0.17, 0.10), "beard": 0.9, "nth": i + 1, "hood": i == 0}, 48.0, 8.0))
	Sound.play("alarm", -4.0)
	Interactable.hud(self).banner("Pusu!", "Sigvald yolunu kesti")


## Beaten, he does not stay to die: he takes the cut and runs.
func _watch() -> void:
	if _runs > 0.0:
		return
	Interactable.hud(self).set_champion("Sigvald", _foe.health / _foe.full_health)
	if _foe.health < _foe.full_health * 0.35:
		st()["scar"] = true
		_foe.remove_from_group("saxon")
		_foe.set_physics_process(false)
		_foe.rig.guard = 0.0
		Interactable.hud(self).set_champion("", 0.0)
		Interactable.hud(self).bark(_foe, "Bu izi unutmam!", 3.0)
		_runs = 6.0


func _run_off(delta: float) -> void:
	_runs -= delta
	if not is_instance_valid(_foe):
		_runs = 0.0
		return
	var away: Vector3 = (_foe.global_position - _hero().global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	_foe.global_position += away * 5.2 * delta
	_foe.global_position.y = _terrain.get_height(_foe.global_position.x, _foe.global_position.z)
	_foe.rig.global_rotation.y = atan2(-away.x, -away.z)
	_foe.rig.travel("Sprint", 5.2)
	if _runs <= 0.0:
		_foe.queue_free()
		_foe = null
		_next("offer", GameClock.YEAR_DAYS)
		Fame.add_player_fame(8)
		Hero.write("Sigvald yolumu kesti. Yüzünde benim izimle kaçtı.")
		SaveGame.request()


# --- Among the stones ----------------------------------------------------------------

func _at_the_stones() -> void:
	_leave()
	_last_stand("Sigvald", _look(), 300.0, 17.0)


func _son_fights() -> void:
	_leave()
	_last_stand("Ulfar", _look(true), 260.0, 16.0)


func _last_stand(called: String, look: Dictionary, health: float, power: float) -> void:
	var hero := _hero()
	if not is_instance_valid(_foe):
		if not hero.enabled or _down or Indoors.sealed(hero.global_position):
			return
		if called == "Sigvald" and Vector2(hero.global_position.x, hero.global_position.z).distance_to(STONES) > 13.0:
			return
		var at := STONES + Vector2(-5.0, 4.0) if called == "Sigvald" else Vector2(PIER.x, PIER.y)
		_foe = _stand(called, Vector3(at.x, _terrain.get_height(at.x, at.y), at.y), look, health, power)
		_foe.champion = called
		_foe.yields = true
		_foe.died.connect(func(_w: Fighter) -> void: _fell())
		Interactable.hud(self).banner(called, "Bir evin iki sahibi" if called == "Sigvald" else "Babasının kılıcıyla")
		return
	Interactable.hud(self).set_champion(called, _foe.health / _foe.full_health)
	if _foe.health < _foe.full_health * 0.28 and _foe.is_alive() and not _down:
		_down = true
		_foe.set_physics_process(false)
		_foe.remove_from_group("saxon")
		_foe.rig.guard = 0.0
		_foe.rig.play("Crouch_Idle")
		_foe.set_meta("head", 1.05)
		Interactable.hud(self).set_champion("", 0.0)
		await get_tree().create_timer(0.9).timeout
		if called == "Ulfar":
			settle("son_friend")
			Interactable.hud(self).bark(_foe, "...Yeter. Yoruldum. Babam da yorulmuştu.", 5.0)
			Hero.honor += 1
			_clear(4.0)
		else:
			Interactable.hud(self).converse("foe:down", "Sigvald", "Kılıcı yerde", _foe, func() -> void:
				if st().get("end", "") == "killed":
					_foe.rig.play("Death01")
				_clear(5.0))


func _fell() -> void:
	if _down:
		return
	settle("killed" if stage() == "stones" else "son_paid")
	Interactable.hud(self).set_champion("", 0.0)
	_clear(6.0)


func _clear(time: float) -> void:
	var f := _foe
	_foe = null
	_down = false
	await get_tree().create_timer(time).timeout
	if is_instance_valid(f):
		f.queue_free()


## The hero went down before him: what is told, and what it costs.
func beaten() -> Array:
	if not is_instance_valid(_foe):
		for f: Variant in _mates:
			if is_instance_valid(f):
				f.queue_free()
		return []
	var gold := Inventory.get_amount("gold") / 4
	Inventory.add("gold", -gold)
	for f: Variant in _mates + [_foe]:
		if is_instance_valid(f):
			f.queue_free()
	_foe = null
	_mates = []
	_down = false
	_runs = 0.0
	Interactable.hud(self).set_champion("", 0.0)
	match stage():
		"road": _next("offer", GameClock.YEAR_DAYS)
		"stones": _next("stones", 2)
		_: _next("son_fight", 2)
	Fame.add_player_fame(-6)
	Hero.write("Sigvald'ın soyu beni yere serdi.")
	return ["Kesenin ipi kesildi. Bir ıslık sesi uzaklaştı.", "'Öldürmem,' dedi. 'O evi sana kendi ellerinle verdireceğim.'"]
