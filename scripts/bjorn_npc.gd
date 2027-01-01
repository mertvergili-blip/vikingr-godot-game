extends "res://scripts/npc.gd"

## Smith and trader: buys goods for gold, sells better tools.

const PRICES := {"wood": 1, "wheat": 2, "fish": 3, "milk": 4, "wool": 5}
## [name, effect, gold] per level.
const TOOLS := {
	"axe": [["Keskin balta", "Ağaçlar 4 yerine 3 vuruşta devrilir", 30], ["Usta baltası", "2 vuruş yeter, her ağaçtan 2 fazla odun", 80]],
	"sickle": [["Demir orak", "Her hasatta 4 fazla buğday", 35]],
	"hook": [["Çift kanca", "Her çekişte 1 fazla balık", 35]],
	"boots": [["Yumuşak çizme", "Koşarken yarı yarıya az yorulursun", 45]],
}
const TOOL_ICONS := {"axe": "wood", "sickle": "wheat", "hook": "fish", "boots": "wool"}


func panel_text() -> String:
	return "%s\nKesen: %d altın" % [dialogue_lines[_line % dialogue_lines.size()], Inventory.get_amount("gold")]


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
			rows.append({"icon": TOOL_ICONS[tool], "title": t[0], "detail": t[1], "buttons": [["%d altın" % t[2], Inventory.get_amount("gold") >= t[2], _buy.bind(tool, t)]]})
	return rows


func _sell(res: String, amount: int) -> void:
	Inventory.add(res, -amount)
	Inventory.add("gold", amount * PRICES[res])
	Sound.play("coin", -6.0)


func _buy(tool: String, t: Array) -> void:
	if Inventory.get_amount("gold") < t[2]:
		return
	Inventory.add("gold", -t[2])
	Perks.tools[tool] += 1
	Sound.play("anvil", -8.0)
	hud(self).toast("%s artık senin" % t[0])
