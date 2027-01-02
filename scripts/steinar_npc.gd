extends "res://scripts/npc.gd"

## Rival. Once the player outshines him he creeps to their store at night;
## catching him earns fame, missing him costs goods and fame.

enum Theft { NONE, SNEAKING, LOOTING, FLEEING }

## Between the houses, from his side of the village to the store.
const ROUTE: Array[Vector2] = [Vector2(-23.5, -3.5), Vector2(-17.5, 1.6), Vector2(-10.6, -0.8)]
const NIGHT_WINDOW := Vector2(0.82, 0.97)
const LOOT_TIME := 14.0
const CAUGHT_FAME := 8
const ROBBED_FAME := -6
const HOSTILE := ["Şarkılar seni anlatıyormuş. Şarkılar çabuk unutulur.", "İyi uyu, kahraman. Ben uyumam."]

var _theft := Theft.NONE
var _step := 0
var _loot_left := 0.0


func services() -> Array:
	return []


func _next_line() -> String:
	_line += 1
	var mind := Folk.remark(String(name))
	if mind != "" and _line % 2 == 0:
		return mind
	if Uprising.fate() == "spared":
		return ["Beni o gece bitirebilirdin. Hâlâ nedenini düşünüyorum.", "Evimin önünü süpürüyorum. Babam görse gülerdi.", "Denizden biri gelirse haber ver. Elim boş ama kolum sağlam."][_line % 3]
	var lines: Array = HOSTILE if Fame.player_fame > Fame.steinar_fame else dialogue_lines
	return lines[_line % lines.size()]


func _process(delta: float) -> void:
	if _theft == Theft.NONE:
		if _wants_to_steal():
			_begin()
		else:
			super(delta)
		return
	position.y = _terrain.get_height(position.x, position.z)
	match _theft:
		Theft.SNEAKING:
			if _walk_to(ROUTE[_step], 1.5, "Crouch_Fwd", delta):
				_step += 1
				if _step == ROUTE.size():
					_theft = Theft.LOOTING
					_loot_left = LOOT_TIME
		Theft.LOOTING:
			_turn(Vector2(1, 0.9), delta)
			_rig.play("Fixing_Kneeling")
			_loot_left -= delta
			if _loot_left <= 0.0:
				_rob()
		Theft.FLEEING:
			if _walk_to(ROUTE[_step], 5.5, "Jog_Fwd", delta):
				_step -= 1
				if _step < 0:
					_theft = Theft.NONE
					_rest = 3.0
					prompt_text = "%s ile konuş" % npc_name


func _wants_to_steal() -> bool:
	var t := GameClock.time_of_day
	return SaveGame.active and Uprising.fate() == "" and not _talking and Perks.theft_day != GameClock.day and t > NIGHT_WINDOW.x and t < NIGHT_WINDOW.y \
		and Fame.player_fame > Fame.steinar_fame and Inventory.get_amount(_richest()) >= 5


func _begin() -> void:
	if _night != Night.OUT:
		_up_and_out()
	_rig.visible = true
	_theft = Theft.SNEAKING
	_step = 0
	prompt_text = "Steinar'ı yakala"
	Sound.play("alarm", -4.0)
	hud(self).toast("Biri ambarına doğru süzülüyor!")
	hud(self).set_alert(self, "Hırsız")


func _walk_to(goal: Vector2, speed: float, clip: String, delta: float) -> bool:
	var to := goal - Vector2(position.x, position.z)
	if to.length() < 0.25:
		return true
	var d := to.normalized()
	position.x += d.x * speed * delta
	position.z += d.y * speed * delta
	_turn(d, delta)
	_rig.play(clip)
	return false


func _richest() -> String:
	var best := "wood"
	for res: String in Inventory.resources:
		if Inventory.get_amount(res) > Inventory.get_amount(best):
			best = res
	return best


func can_interact() -> bool:
	return _theft != Theft.FLEEING and super()


func interact(player: Node) -> void:
	if _theft == Theft.NONE:
		super(player)
		return
	Fame.add_player_fame(CAUGHT_FAME)
	Folk.deed("thief")
	Sound.play("quest", -6.0)
	hud(self).toast("Steinar'ı suçüstü yakaladın  ·  +%d Şöhret" % CAUGHT_FAME)
	_flee()


func _rob() -> void:
	var res := _richest()
	var amount := clampi(Inventory.get_amount(res) / 4, 3, 15)
	Inventory.add(res, -amount)
	Fame.add_player_fame(ROBBED_FAME)
	Sound.play("fail", -4.0)
	hud(self).toast("Steinar %d %s çaldı  ·  %d Şöhret" % [amount, hud(self).NAMES[res].to_lower(), ROBBED_FAME])
	_flee()


## The hero slept through the night; an unguarded store is an invitation.
func night_passed() -> bool:
	if Uprising.fate() != "" or Perks.theft_day == GameClock.day or Fame.player_fame <= Fame.steinar_fame or Inventory.get_amount(_richest()) < 5 or randf() < 0.5:
		return false
	_rob()
	_theft = Theft.NONE
	prompt_text = "%s ile konuş" % npc_name
	return true


func _flee() -> void:
	Perks.theft_day = GameClock.day
	_theft = Theft.FLEEING
	_step = mini(_step, ROUTE.size() - 1)
	prompt_text = ""
	hud(self).clear_alert()
	SaveGame.request()
