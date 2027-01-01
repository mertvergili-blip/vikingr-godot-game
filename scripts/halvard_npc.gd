extends "res://scripts/npc.gd"

## Quest giver: turns in the active quest when its requirements are met.


func _ready() -> void:
	super()
	add_to_group("quest_giver")


func services() -> Array:
	return []


func _next_line() -> String:
	if not QuestManager.is_active():
		_line += 1
		var mind := Folk.remark("Halvard")
		if mind != "" and _line % 2 == 1:
			return mind
		if Hero.has("chief"):
			return ["Koltuk sert, değil mi? Ben kırk kış alışamadım.", "Sabahları artık geç kalkıyorum. Bunu bana sen verdin, reis.", "Reis dediğin en son yer, en son uyur. Gerisi süs."][_line % 3]
		return "Sana verdiğim her işi başardın. Meclis toplanınca adını ilk ben anacağım."
	var quest := QuestManager.current_quest()
	if not QuestManager.can_turn_in():
		return quest["ask"]
	var title := Fame.get_title()
	Hero.write("%s: Halvard'ın istediğini getirdim." % quest["title"])
	QuestManager.turn_in()
	# A new title brings its own, longer fanfare.
	if Fame.get_title() == title:
		Sound.play("quest", -6.0)
	hud(self).toast("Görev tamamlandı  ·  +%d Şöhret" % quest["fame"])
	if QuestManager.is_active():
		return "%s\n%s" % [quest["thanks"], QuestManager.current_quest()["ask"]]
	return quest["thanks"]
