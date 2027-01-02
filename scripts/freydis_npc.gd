extends "res://scripts/npc.gd"

## Young sailor: one gift a day earns her trust, then an alliance.

const GIFTS := {"fish": 3, "milk": 2, "wool": 2}
const ALLIANCE_FAME := 5
const THANKS := ["Bana mı? Bu köyde kimse böyle şeyler yapmaz.", "Yine sen. Alışmaya başlıyorum."]


func _next_line() -> String:
	return "Sözüm söz. Meclis toplandığında sesim seninle. Olta atarken de acele etme, sana öğrettiğim gibi." if Perks.allied else super()


func panel_text() -> String:
	if Perks.gift_day == GameClock.day and not Perks.allied:
		return THANKS[mini(Perks.gifts, THANKS.size()) - 1] + "\nYarın yine gel."
	return _spoken() if Perks.allied else "%s\nGüven: %d / %d" % [_spoken(), Perks.gifts, Perks.GIFTS_FOR_ALLIANCE]


func services() -> Array:
	if Crime.shunned("Freydis"):
		return Folk.rows(self)
	var rows: Array = Folk.rows(self)
	if Perks.allied:
		return rows
	for res: String in GIFTS:
		var fresh: bool = Perks.gift_day != GameClock.day
		rows.append({"icon": res, "title": "%d %s hediye et" % [GIFTS[res], hud(self).NAMES[res].to_lower()],
			"detail": "Günde bir hediye kabul eder" if fresh else "Bugünlük tamam",
			"buttons": [["Ver", fresh and Inventory.get_amount(res) >= GIFTS[res], _give.bind(res)]]})
	return rows


func _give(res: String) -> void:
	if Perks.gift_day == GameClock.day or Inventory.get_amount(res) < GIFTS[res]:
		return
	Inventory.add(res, -GIFTS[res])
	Perks.gift_day = GameClock.day
	Perks.gifts += 1
	Folk.deed("gift", "Freydis")
	if Perks.gifts < Perks.GIFTS_FOR_ALLIANCE:
		Sound.play("gain", -6.0)
		return
	Perks.allied = true
	Fame.add_player_fame(ALLIANCE_FAME)
	Sound.play("quest", -6.0)
	hud(self).toast("Freydis artık müttefikin  ·  +%d Şöhret" % ALLIANCE_FAME)
	hud(self).close_panel()
