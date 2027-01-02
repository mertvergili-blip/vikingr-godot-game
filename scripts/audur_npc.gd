extends "res://scripts/npc.gd"

## Seer: blessings for offerings, and veiled warnings about Steinar.

const OFFERS := {
	"bounty": ["Bereket", "2,5 dakika boyunca topladığın her şey yarı yarıya artar", "milk", 2],
	"wind": ["Rüzgâr", "2,5 dakika boyunca daha hızlı koşar ve yüzersin", "fish", 3],
	"war": ["Savaş", "İlk akında vuruşların çok daha sert olur", "wool", 3],
}
const OFFERING_FAME := 4


func panel_text() -> String:
	var line := _spoken()
	if Fame.player_fame > Fame.steinar_fame:
		line = "Gölgeler kıskanınca uzar. Gece çökünce ambarını yalnız bırakma."
	return line


func services() -> Array:
	if Crime.shunned("Audur"):
		return Folk.rows(self)
	var rows: Array = []
	if Wounds.any() or Wounds.fever():
		rows.append({"icon": "wool", "title": "Yaranı diktir", "detail": "Ot, temiz yün ve iyi bir iğne. Ateş de düşer, bir gün erken kapanır.",
			"buttons": [["1 yün", (Wounds.open() or Wounds.fever()) and Inventory.get_amount("wool") >= 1, _tend]]})
	for kind: String in OFFERS:
		var o: Array = OFFERS[kind]
		var detail: String = o[1]
		if Perks.blessing == kind:
			detail = "Şu an üzerinde"
		rows.append({"icon": o[2], "title": "%s kutsaması" % o[0], "detail": detail,
			"buttons": [["%d %s" % [o[3], hud(self).NAMES[o[2]]], Perks.blessing != kind and Inventory.get_amount(o[2]) >= o[3], _offer.bind(kind)]]})
	return rows + Folk.rows(self)


func _tend() -> void:
	Inventory.add("wool", -1)
	Wounds.tend()
	Sound.play("harvest", -10.0)
	get_tree().call_group("player", "show_wounds")
	hud(self).toast("Auður yaranı yıkadı ve dikti")


func _offer(kind: String) -> void:
	var o: Array = OFFERS[kind]
	if Inventory.get_amount(o[2]) < o[3]:
		return
	Inventory.add(o[2], -o[3])
	Perks.bless(kind)
	Sound.play("bless", -5.0)
	# The gods notice one offering a day.
	if Perks.offering_day != GameClock.day:
		Perks.offering_day = GameClock.day
		Fame.add_player_fame(OFFERING_FAME)
		hud(self).toast("%s seninle  ·  +%d Şöhret" % [o[0], OFFERING_FAME])
	else:
		hud(self).toast("%s seninle" % o[0])
