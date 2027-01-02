class_name RaidPlan
extends Node

## The talk on the pier before sailing: where to, who rows, what goes aboard.

var npc_name := "Sefer hazırlığı"
var npc_title := "Uzun gemi"
var plan: Dictionary = {}
var page := "place"


func _ready() -> void:
	add_to_group("raid_plan")


func open() -> void:
	plan = Raids.fresh()
	page = "place"
	Interactable.hud(self).open_panel(self)


func panel_closed() -> void:
	pass


func panel_text() -> String:
	var p: Dictionary = Raids.PLACES[plan["place"]]
	match page:
		"place": return "1 / 3  ·  Pruva nereye dönsün?"
		"crew": return "2 / 3  ·  %s için kim kürek çeksin?  %d / %d" % [p["n"], plan["crew"].size(), Raids.most()]
	var need := Raids.food_need(plan)
	return "3 / 3  ·  %s, %d gün.  Boş ambar: %d altınlık yer.  Azık: %d / %d bölme%s" % [p["n"], Raids.days(plan), Raids.room(plan), plan["food"], need, "" if plan["food"] >= need else ". Eksik azıkla mürettebat güçsüz düşer"]


func services() -> Array:
	match page:
		"place": return _places()
		"crew": return _crew()
	return _hold()


func _go(to: String) -> void:
	page = to


func _places() -> Array:
	var rows: Array = []
	for id: String in Raids.PLACES:
		var p: Dictionary = Raids.PLACES[id]
		var open := Raids.known(id)
		var was: String = {"trade": "  ·  ticaret dostu", "tribute": "  ·  haraç veriyor", "settled": "  ·  senin köyün", "allied": "  ·  dost", "freed": "  ·  tutsaklar kurtuldu", "blessed": "  ·  koru seni tanıyor", "cursed": "  ·  koru seni tanıyor, kötü", "raided": "  ·  yağmalandı"}.get(Raids.stands(id), "")
		rows.append({"icon": p["icon"], "title": (p["n"] + was) if open else "Bilinmeyen kıyı", "detail": "%s (%d gün)" % [p["about"], int(ceil(p["days"] * 2.0)) + 1] if open else "%d seferden sonra yolu öğrenilir." % p["after"],
			"buttons": [["Seç", open, _pick.bind(id)]] if open else []})
	return rows


func _pick(id: String) -> void:
	plan["place"] = id
	Raids.pack(plan)
	page = "crew"


func _crew() -> Array:
	var rows: Array = [{"icon": "wood", "title": "Ambara geç", "detail": "Mürettebat tamamsa devam et.", "buttons": [["Geri", true, _go.bind("place")], ["Devam", true, _to_hold]]}]
	for who: String in Raids.willing():
		var aboard: bool = who in plan["crew"]
		rows.append({"icon": "", "title": Raids.label(who) + ("  ·  gemide" if aboard else ""), "detail": Raids.gift(who) + ".",
			"buttons": [["Kalsın" if aboard else "Gelsin", aboard or plan["crew"].size() < Raids.most(), _toggle.bind(who)]]})
	return rows


func _to_hold() -> void:
	Raids.pack(plan, false)
	page = "hold"


func _toggle(who: String) -> void:
	if who in plan["crew"]:
		plan["crew"].erase(who)
	else:
		plan["crew"].append(who)


func _hold() -> Array:
	var rows: Array = [{"icon": "gold", "title": "Yelken aç", "detail": "Boş yer ne kadarsa o kadar ganimet sığar.", "buttons": [["Geri", true, _go.bind("crew")], ["Açıl", Raids.used(plan) <= Raids.spaces(plan), _sail]]}]
	rows.append(_row("food", "fish", "Azık", "Köy ilk azığı kendi yükledi." if Raids.first() else "Balık, et ve buğdaydan. 4 yiyecek bir bölme."))
	for g: String in ["wood", "hide", "wool", "iron"]:
		rows.append(_row(g, g, Raids.GOODS[g][0], "Fırtınada gemiyi onarır. Yeni ocak için de gerekir." if g == "wood" else "Dyflin'de bölmesi %d altın." % (Raids.GOODS[g][1] * Raids.UNITS)))
	return rows


func _row(key: String, icon: String, title: String, detail: String) -> Dictionary:
	return {"icon": icon, "title": "%s  ·  %d bölme" % [title, plan[key]], "detail": detail,
		"buttons": [["Çıkar", int(plan[key]) > 0, _shift.bind(key, -1)], ["Koy", Raids.can_add(plan, key), _shift.bind(key, 1)]]}


func _shift(key: String, by: int) -> void:
	plan[key] = int(plan[key]) + by


func _sail() -> void:
	get_tree().call_group("service_panel", "close")
	Journey.plan = plan
	Journey.set_sail.call_deferred()
