class_name FirstBlood
extends Battle

## The first fight, minutes into the game: two outlaws at the village store,
## Björn beside the hero, and a shield to learn.

## East of the fire, where nothing lies between the two sides.
const RING := Vector3(5, -1, 15)

var _tick := 2.0
var _won := false
var _shown := ""
var _parries := 0
var _begun := 0.0


func _process(delta: float) -> void:
	if _fighting:
		_watch(delta)
		return
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active:
		return
	_tick = 0.5
	# Only in the first days of a new life.
	if Hero.has("first_blood") or raging or Journey.away() or QuestManager.current_index != 1 or Hero.raids > 0:
		return
	if _can_begin() and not Indoors.holds(_hero().global_position) and not _hero().mount:
		begin()


func begin() -> void:
	raging = true
	var hud := Interactable.hud(self)
	var hero := _hero()
	hero.set_enabled(false)
	await get_tree().create_timer(0.8).timeout
	Sound.play("alarm", -4.0)
	hud.caption("Björn", "Ambar! Haydutlar ambarda!", 1.8)
	await get_tree().create_timer(1.9).timeout
	await Curtain.close(0.5)
	GameClock.set_process(false)
	hud.solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	Hero.health = Hero.MAX_HEALTH
	_foes.clear()
	_friends.clear()
	for i in 2:
		var f := _fighter("Haydut", "saxon", _spot([5.2, 7.4][i], [-5.4, -6.4][i]), Uprising.MEN[i], ["axe", "sword"][i])
		f.health = [46.0, 40.0][i]
		f.full_health = f.health
		f.power = 6.5
		f.defence = 0.15
		f.shield_color = Color(0.30, 0.27, 0.24)
		_foes.append(f)
	var b := _rouse("Bjorn", "norse", _spot(8.2, 3.6))
	b.health = 160.0
	b.full_health = 160.0
	b.power = 6.0
	_friends.append(b)
	_hide_village()
	hero.stand()
	hero.place(_ground(Vector2(6.0, 4.8)) + Vector3.UP * 0.1, 0.0)
	_look(_foes[0], 2.3)
	await Curtain.open(0.5)
	await _say("Haydut", Story.fill("{father} denizin dibinde, reis ihtiyar. Kim durduracak bizi?"), 3.4)
	hero.camera.make_current()
	_glow.visible = false
	hud.solemn = false
	get_tree().call_group("menu", "close_panel")
	get_tree().call_group("menu", "resume_control")
	hero.set_enabled(true)
	hero.arena = RING
	hero._arm(true)
	_parries = hero.blocked
	_begun = 0.0
	_shown = ""
	for f: Fighter in _foes + _friends:
		f.set_physics_process(true)
		f.alert(false)
	# One at a time while it is being learnt.
	_foes[1].set_physics_process(false)
	_foes[1].remove_from_group("saxon")
	hud.banner("İlk dövüş", "Korun'u basılı tut, darbeyi karşıla, sonra vur")
	_fighting = true


func _watch(delta: float) -> void:
	var hud := Interactable.hud(self)
	var hero := _hero()
	_begun += delta
	if hero.beaten:
		_finish(false)
		return
	var held: bool = not _foes[1].is_in_group("saxon") and _foes[1].is_alive()
	if held and (not _up(_foes[0]) or _begun > 14.0 or _foes[1].health < _foes[1].full_health):
		_loose(_foes[1])
		hud.toast("İkincisi de geliyor!")
	var b := _friends[0]
	if _up(b) and b.health < b.full_health * 0.22:
		_kneel(b)
	var left := _foes.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.is_alive()).size()
	var met: bool = hero.blocked > _parries
	var now := str(left, met)
	if now != _shown:
		_shown = now
		hud.set_mission("Ambarı koru", [["Bir darbeyi karşıla", met], ["Haydutlar: %d kaldı" % left if left > 0 else "Haydutlar bitti", left == 0]])
		for f: Variant in _foes:
			if is_instance_valid(f) and f.is_alive():
				hud.set_goal(f, "Haydut")
				break
	_cry -= delta
	if _cry <= 0.0 and _up(b):
		_cry = 7.0
		hud.bark(b, ["Kalkanını kaldır, sonra vur!", "Arkana geçmesine izin verme!", "Baban da böyle dururdu!"].pick_random(), 2.6)
	if left == 0:
		_finish(true)


func _finish(won: bool) -> void:
	_fighting = false
	var hud := Interactable.hud(self)
	var hero := _hero()
	_still()
	Hero.flags["first_blood"] = true
	if won:
		Sound.play("cheer", -5.0)
		await get_tree().create_timer(1.6).timeout
	else:
		for f: Fighter in _foes:
			if _up(f):
				_run_off(f)
		await get_tree().create_timer(1.2).timeout
	hero.set_enabled(false)
	await Curtain.close(0.8)
	hero.recover()
	_clear()
	Hero.health = Hero.MAX_HEALTH
	hero.place(_ground(Vector2(0, 5.4)) + Vector3.UP * 0.1, 0.0)
	GameClock.set_process(true)
	if won:
		Fame.add_player_fame(8)
		Inventory.add("gold", 6)
		Hero.write("Ambara iki haydut geldi. Björn'le yan yana durduk. Titreyen elim değil, baltaydı.")
		await Curtain.tell(["Björn baltasını otlara sildi. \"Baban görseydi bir şey demezdi. Ama gülerdi.\""])
	else:
		Hero.write("Ambara iki haydut geldi. Yere düştüm. Björn ikisini de kovaladı.")
		await Curtain.tell(["Björn seni kolundan tutup kaldırdı. \"İlkinde ben de düştüm. İkincisinde düşme.\""])
	raging = false
	hero.set_enabled(true)
	SaveGame.save()
	await Curtain.open(1.0)
	hud.banner("Ambar kurtuldu" if won else "Haydutlar kaçtı", "+8 Şöhret  ·  +6 altın" if won else "Demircinin yanında talim yapabilirsin")
