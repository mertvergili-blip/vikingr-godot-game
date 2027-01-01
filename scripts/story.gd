extends Node

var _last_bark := -10.0

## Runs the tales: which one a villager has waiting, and what choices do.


## Tree waiting with this villager, or "".
func pending(who: String) -> String:
	var h := Hero
	match who:
		"Halvard":
			if h.raids > 0 and not h.has("feast_done"):
				return "halvard_feast"
			if not h.has("met_halvard") and QuestManager.current_index == 0:
				return "halvard_meet"
		"Bjorn":
			if not h.has("met_bjorn"):
				return "bjorn_meet"
			if h.has("ring_found") and not h.has("ring_returned"):
				return "bjorn_ring"
		"Audur":
			if not h.has("met_audur"):
				return "audur_meet"
			if h.has("dream_lit") and not h.has("dream_done"):
				return "audur_dream_done"
			if GameClock.day >= 1 and not h.has("dream_started") and not h.has("dream_refused"):
				return "audur_dream"
		"Freydis":
			if not h.has("met_freydis"):
				return "freydis_meet"
		"Steinar":
			if not h.has("met_steinar"):
				return "steinar_meet"
			if Fame.player_fame >= 40 and not h.has("steinar_offer"):
				return "steinar_offer"
			if duel_open():
				return "steinar_duel"
	return ""


## Steinar accepts one challenge a day, in daylight, from a proven warrior.
func duel_open() -> bool:
	var h := Hero
	return h.has("met_steinar") and h.has("steinar_offer") and not h.has("duel_won") \
		and Fame.player_fame >= Fame.threshold("Savaşçı") and int(h.flags.get("duel_day", -1)) != GameClock.day \
		and GameClock.time_of_day > 0.27 and GameClock.time_of_day < 0.72


## Loose threads, as short lines for the interface.
func rumors() -> Array[String]:
	var out: Array[String] = []
	var h := Hero
	if h.has("stranger_seen") and not h.has("stranger_done"):
		out.append("Kıyıda yarı ölü biri yatıyor")
	if h.has("dream_started") and not h.has("dream_lit"):
		var lit := 0
		for i in 3:
			lit += 1 if h.has("fire%d" % i) else 0
		out.append("Üç ateşi yak  %d / 3%s" % [lit, "" if GameClock.get_period() == "night" else "  (gece)"])
	if h.has("dream_lit") and not h.has("dream_done"):
		out.append("Auður'a dön")
	if h.has("ring_found") and not h.has("ring_returned"):
		out.append("Torvald'ın halkasını Björn'e götür")
	if duel_open():
		out.append("Steinar'a meydan okuyabilirsin")
	return out


func rumor_goal(tree: SceneTree) -> Array:
	var h := Hero
	if h.has("stranger_seen") and not h.has("stranger_done"):
		return [tree.get_first_node_in_group("stranger"), "Yabancı"]
	if h.has("dream_started") and not h.has("dream_lit") and GameClock.get_period() == "night":
		for n in tree.get_nodes_in_group("dream_fire"):
			if n.can_interact():
				return [n, "Sönük ateş"]
	var main := tree.current_scene
	if h.has("dream_lit") and not h.has("dream_done"):
		return [main.get_node_or_null("Audur"), "Auður"]
	if h.has("ring_found") and not h.has("ring_returned"):
		return [main.get_node_or_null("Bjorn"), "Björn"]
	return []


func fill(text: String) -> String:
	return text.replace("{name}", Hero.hero_name)


func meets(needs: Dictionary) -> bool:
	for res: String in needs:
		if Inventory.get_amount(res) < needs[res]:
			return false
	return true


func apply(e: Dictionary) -> void:
	for key: String in e:
		var v: Variant = e[key]
		match key:
			"honor": Hero.honor += v
			"cunning": Hero.cunning += v
			"might": Hero.might += v
			"fame": Fame.add_player_fame(v)
			"rival": Fame.add_steinar_fame(v)
			"flag", "also": Hero.flags[v] = true
			"saga": Hero.write(v)
			"bless": Perks.bless(v)
			"sword": Hero.sword = true
			"health": Hero.health = maxf(Hero.health + v, 10.0)
			"loot": Journey.add_loot(v)
			"duel": get_tree().call_group.call_deferred("duel", "begin")
			"sail": Journey.set_sail.call_deferred()
			_: Inventory.add(key, v)
	Hero.changed.emit()
	SaveGame.request()


## One voice at a time.
func may_speak() -> bool:
	var now := Time.get_ticks_msec() * 0.001
	if now - _last_bark < 4.5:
		return false
	_last_bark = now
	return true


func bark(who: String) -> String:
	var b: Dictionary = Tales.BARKS[who]
	var kinds: Array[String] = ["night" if GameClock.get_period() == "night" else "day"]
	if Hero.raids > 0:
		kinds.append("raid")
	if Hero.honor >= 5:
		kinds.append("honor")
	elif Hero.honor <= -2:
		kinds.append("shame")
	var lines: Array = b[kinds.pick_random()]
	return fill(lines.pick_random())
