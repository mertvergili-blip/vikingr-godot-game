extends "res://scripts/npc.gd"

## Smith and trader: buys goods for gold, sells better tools.

const PRICES := {"wood": 1, "wheat": 2, "fish": 3, "milk": 4, "egg": 3, "wool": 5, "meat": 4, "hide": 9}
## [name, effect, gold] per level.
const TOOLS := {
	"axe": [["Keskin balta", "Ağaçlar 4 yerine 3 vuruşta devrilir", 30], ["Usta baltası", "2 vuruş yeter, her ağaçtan 2 fazla odun", 80]],
	"sickle": [["Demir orak", "Her hasatta 4 fazla buğday", 35]],
	"hook": [["Çift kanca", "Her çekişte 1 fazla balık", 35]],
	"boots": [["Yumuşak çizme", "Koşarken yarı yarıya az yorulursun", 45]],
}
## Friends pay less; those who let him down pay more.
func _price(base: int) -> int:
	var b := Folk.bond("Bjorn")
	return roundi(base * (0.8 if b >= 12.0 else 0.9 if b >= 5.0 else 1.0 if b > -3.0 else 1.25))


const TOOL_ICONS := {"axe": "wood", "sickle": "wheat", "hook": "fish", "boots": "wool"}


func panel_text() -> String:
	return "%s\nKesen: %d altın" % [_spoken(), Inventory.get_amount("gold")]


func services() -> Array:
	var rows: Array = []
	for res: String in PRICES:
		var have: int = Inventory.get_amount(res)
		if have > 0:
			rows.append({"icon": res, "title": "%s  ×%d" % [Interactable.hud(self).NAMES[res], have], "detail": "Tanesi %d altın" % PRICES[res],
				"buttons": [["1 sat", true, _sell.bind(res, 1)], ["Hepsi", true, _sell.bind(res, have)]]})
	for tool: String in TOOLS:
		var level: int = Perks.tools[tool]
		if level < TOOLS[tool].size():
			var t: Array = TOOLS[tool][level]
			rows.append({"icon": TOOL_ICONS[tool], "title": t[0], "detail": t[1], "buttons": [["%d altın" % _price(t[2]), Inventory.get_amount("gold") >= _price(t[2]), _buy.bind(tool, t)]]})
	if not Hero.shield:
		var known: bool = Fame.player_fame >= 50
		rows.append({"icon": "wood", "title": "Yuvarlak kalkan", "detail": "Akında darbeleri karşılar" if known else "Önce Savaşçı ol (50 şöhret)", "buttons": [["%d altın" % _price(60), known and Inventory.get_amount("gold") >= _price(60), _arm.bind("shield", _price(60), "Kalkan")]]})
	if not Hero.sword:
		var worthy: bool = Fame.player_fame >= 120
		rows.append({"icon": "gold", "title": "Kılıç", "detail": "Baltadan yarı yarıya güçlü vurur" if worthy else "Önce Reis Adayı ol (120 şöhret)", "buttons": [["%d altın" % _price(120), worthy and Inventory.get_amount("gold") >= _price(120), _arm.bind("sword", _price(120), "Kılıç")]]})
	return Folk.rows(self) + rows


func _arm(what: String, price: int, label: String) -> void:
	if Inventory.get_amount("gold") < price:
		return
	Inventory.add("gold", -price)
	Hero.set(what, true)
	Hero.write("Björn bana bir %s dövdü." % label.to_lower())
	Sound.play("anvil", -8.0)
	hud(self).toast("%s artık senin" % label)


func _sell(res: String, amount: int) -> void:
	Inventory.add(res, -amount)
	Inventory.add("gold", amount * PRICES[res])
	Sound.play("coin", -6.0)


func _buy(tool: String, t: Array) -> void:
	if Inventory.get_amount("gold") < _price(t[2]):
		return
	Inventory.add("gold", -_price(t[2]))
	Perks.tools[tool] += 1
	Sound.play("anvil", -8.0)
	hud(self).toast("%s artık senin" % t[0])
