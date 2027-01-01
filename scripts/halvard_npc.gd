extends "res://scripts/npc.gd"

## Quest giver: turns in the active quest when its requirements are met.


func _ready() -> void:
	super()
	add_to_group("quest_giver")


func _next_line() -> String:
	if not QuestManager.is_active():
		return "Sana verdiğim her işi başardın. Meclis toplanınca adını ilk ben anacağım."
	var quest := QuestManager.current_quest()
	if not QuestManager.can_turn_in():
		return quest["ask"]
	QuestManager.turn_in()
	hud(self).toast("Görev tamamlandı  ·  +%d Şöhret" % quest["fame"])
	if QuestManager.is_active():
		return "%s\n%s" % [quest["thanks"], QuestManager.current_quest()["ask"]]
	return quest["thanks"]
