extends Node

var _last_bark := -10.0

## Runs the tales: which one a villager has waiting, and what choices do.


## Tree waiting with this villager, or "".
func pending(who: String) -> String:
	var h := Hero
	if who == "Sigvald":
		return LongFoe.pending()
	var back := Visitors.pending(who)
	if back != "":
		return back
	var plot := Uprising.pending(who)
	if plot != "":
		return plot
	if Kingdom.pending(who) != "":
		return Kingdom.pending(who)
	match who:
		"Halvard":
			if not Crime.open_cases().is_empty():
				return "crime:charge"
			if h.raids > 0 and not h.has("feast_done"):
				return "halvard_feast"
			if not h.has("met_halvard") and QuestManager.current_index == 0:
				return "halvard_meet"
			if h.has("met_torstein") and Folk.here("Torstein") and GameClock.day >= 5 and not h.has("theft_on") and h.has("met_halvard") and (not h.has("ulf_lost") or h.has("ulf_home")):
				return "halvard_theft"
			if Council.due() and not Errands.news_for(who):
				return "halvard_council"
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
			if h.nick != "" and h.tattoo == "" and not h.has("tattoo_refused"):
				return "audur_tattoo"
		"Freydis":
			if not h.has("met_freydis"):
				return "freydis_meet"
		"Torstein", "Ragnhild", "Ulf", "Gunnar", "Sigrid", "Toke", "Dalla":
			if not h.has("met_" + who.to_lower()):
				return who.to_lower() + "_meet"
			if who == "Ragnhild" and h.has("met_ulf") and GameClock.day >= 2 and Folk.here("Ulf") and Folk.age("Ulf") < 16 and not h.has("ulf_lost") and GameClock.get_period() == "day":
				return "ragnhild_ulf"
			if who == "Torstein" and h.has("theft_found") and not h.has("theft_done"):
				return "torstein_thief"
			if who == "Gunnar":
				if h.has("first_hunt") and not h.has("wolf_hunt"):
					return "gunnar_wolves"
				if h.has("wolves_gone") and not h.has("wolves_told"):
					return "gunnar_spared" if h.has("wolf_spared") else "gunnar_slain"
				if h.has("wolves_told") and not h.has("cabin_started") and not h.has("bear_slain"):
					return "gunnar_cabin"
		"Groa":
			if not h.has("groa_gone"):
				return "groa"
		"Hrafn":
			if not h.has("feud_over") and not h.has("feud_killed"):
				return "hrafn"
		"Steinar":
			if not h.has("met_steinar"):
				return "steinar_meet"
			if Fame.player_fame >= 40 and not h.has("steinar_offer"):
				return "steinar_offer"
			if duel_open():
				return "steinar_duel"
	if Errands.news_for(who):
		return "errand_news"
	return ""


## Steinar accepts one challenge a day, in daylight, from a proven warrior.
func duel_open() -> bool:
	var h := Hero
	return h.has("met_steinar") and h.has("steinar_offer") and not h.has("duel_won") and Uprising.fate() == "" \
		and Fame.player_fame >= Fame.threshold("Savaşçı") and int(h.flags.get("duel_day", -1)) != GameClock.day \
		and GameClock.time_of_day > 0.27 and GameClock.time_of_day < 0.72


## Loose threads, as short lines for the interface.
func rumors() -> Array[String]:
	var out: Array[String] = []
	var h := Hero
	if not Crime.open_cases().is_empty():
		out.append("Yasanın dışındasın. Halvard'a bedelini öde" if Crime.outlawed() else "Seni gördüler. Halvard'a git")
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
	for who: String in Folk.ill:
		out.append("%s hasta. 2 süt götür" % Folk.label(who))
	for who: String in Folk.promises:
		var p: Array = Folk.promises[who]
		out.append("Söz: %s, %d %s (%s)" % [Folk.label(who), p[1], Interactable.hud(self).NAMES[p[0]].to_lower(), Folk._days_left(p[2]).to_lower()])
	if GameClock.is_winter():
		out.append("Ambar: %d günlük yiyecek, %d günlük odun" % [Folk.food / Folk.mouths(), Folk.wood / Folk.WOOD_A_DAY])
	if h.has("met_halvard") and not h.bow:
		out.append("Gunnar babanın yayını av sehpasına astı")
	elif h.bow and not h.has("first_hunt"):
		out.append("Geyik izini sür" if h.has("read_tracks") else "Ormanın kıyısında taze iz var")
	for god: String in ["odin", "thor", "freyr", "njord"]:
		if h.favour(god):
			out.append("%s seninle  ·  %d gün" % [{"odin": "Odin", "thor": "Thor", "freyr": "Freyr", "njord": "Njord"}[god], int(h.flags["favour_" + god]) - GameClock.day + 1])
	if pending("Ragnhild") == "ragnhild_ulf":
		out.push_front("Ragnhild telaşla birini arıyor")
	if h.has("ulf_lost") and not h.has("ulf_home"):
		out.push_front("Ulf'u annesine götür" if h.has("ulf_back") else "Ulf'un izini sür")
	if pending("Halvard") == "halvard_theft":
		out.push_front("Halvard ambar için seni çağırıyor")
	if h.has("theft_on") and not h.has("theft_done"):
		out.push_front("Torstein'la konuş" if h.has("theft_found") else "Ambar hırsızının izini bul")
	if h.has("groa_seen") and not h.has("groa_gone"):
		out.push_front("Gezgin kâhin ateşin yanında")
	if h.has("hrafn_seen") and pending("Hrafn") != "":
		out.push_front("İskelede seni soran bir yabancı var")
	if h.has("first_hunt") and h.has("met_gunnar") and not h.has("wolf_hunt"):
		out.append("Gunnar'ın bir derdi var")
	if h.has("wolf_hunt") and not h.has("wolves_gone"):
		out.append("Gunnar için üç kurt avla")
	if h.has("wolves_gone") and not h.has("wolves_told"):
		out.append("Gunnar'a kurtları anlat")
	if h.has("cabin_started") and not h.has("bear_slain"):
		out.append("Dağdaki kulübede tek başına gecele")
	if h.nick != "" and h.tattoo == "" and not h.has("tattoo_refused"):
		out.append("Auður seni görmek istiyor")
	if QuestManager.is_active():
		for line: String in Calling.lines():
			out.push_front(line)
	for line: String in Steading.rumors() + Companions.rumors() + Kin.rumors() + Visitors.rumors() + LongFoe.rumors() + Training.rumors() + Forge.rumors() + Rowboat.rumors() + Neighbours.rumors():
		out.push_front(line)
	if Errands.wild_horse():
		out.push_front("Batı çayırında yabani bir at var")
	if Errands.job() != "":
		out.push_front("Yan iş: " + Errands.title(Errands.job()))
	if duel_open():
		out.push_front("Düello: Steinar'ın yanına git ve konuş")
	for line: String in Council.rumors() + Allies.rumors() + HighSeat.rumors() + Uprising.rumors() + Kingdom.rumors():
		out.push_front(line)
	return out


func rumor_goal(tree: SceneTree) -> Array:
	var h := Hero
	var main := tree.current_scene
	if h.has("ulf_lost") and not h.has("ulf_home"):
		if h.has("ulf_back"):
			return [main.get_node_or_null("Ragnhild"), "Ragnhild"]
		var ulf := tree.get_first_node_in_group("lost_ulf")
		return [ulf, "Ulf"] if ulf else [tree.get_first_node_in_group("trace"), "Ulf'un izi"]
	if h.has("theft_on") and not h.has("theft_done"):
		return [main.get_node_or_null("Torstein"), "Torstein"] if h.has("theft_found") else [tree.get_first_node_in_group("trace"), "İz"]
	if h.has("hrafn_seen") and pending("Hrafn") != "":
		return [main.get_node_or_null("Hrafn"), "Yabancı"]
	if h.has("stranger_seen") and not h.has("stranger_done"):
		return [tree.get_first_node_in_group("stranger"), "Yabancı"]
	if h.has("dream_started") and not h.has("dream_lit") and GameClock.get_period() == "night":
		for n in tree.get_nodes_in_group("dream_fire"):
			if n.can_interact():
				return [n, "Sönük ateş"]
	for who: String in Folk.ill:
		return [main.get_node_or_null(who), "%s hasta" % Folk.label(who)]
	if h.has("dream_lit") and not h.has("dream_done"):
		return [main.get_node_or_null("Audur"), "Auður"]
	if h.has("ring_found") and not h.has("ring_returned"):
		return [main.get_node_or_null("Bjorn"), "Björn"]
	if h.has("met_halvard") and not h.bow:
		return [tree.get_first_node_in_group("bow_stand"), "Babanın yayı"]
	if h.bow and not h.has("first_hunt") and not h.has("read_tracks"):
		return [tree.get_first_node_in_group("fresh_tracks"), "Taze iz"]
	if h.has("read_tracks") and not h.has("first_hunt"):
		var hunt := tree.get_first_node_in_group("hunt")
		if hunt and not hunt._way.is_empty():
			return [hunt._ahead, "İz"]
	if h.has("wolf_hunt") and not h.has("wolves_gone"):
		for w: Predator in tree.get_nodes_in_group("beast"):
			if w.kind == "wolf":
				return [w, "Kurt sürüsü"]
	if h.has("wolves_gone") and not h.has("wolves_told"):
		return [main.get_node_or_null("Gunnar"), "Gunnar"]
	if h.has("cabin_started") and not h.has("bear_slain"):
		return [tree.get_first_node_in_group("cabin_door"), "Dağ kulübesi"]
	return []


## Everything else worth a marker, each with its own.
func side_goals(tree: SceneTree) -> Array:
	var out: Array = []
	if Errands.job() != "":
		var errands := tree.get_first_node_in_group("errands")
		out.append(errands.goal() if errands else [])
	if Errands.wild_horse():
		out.append([tree.get_first_node_in_group("horse"), "Yabani at"])
	var friends := tree.get_first_node_in_group("companions")
	if friends:
		out = friends.goals() + out
	for g: String in ["training", "forge", "rowboat", "neighbours", "high_seat", "uprising", "kingdom", "visitors", "long_foe"]:
		var place := tree.get_first_node_in_group(g)
		if place and not place.goal().is_empty():
			out.append(place.goal())
	var steading := tree.get_first_node_in_group("steading")
	if steading and not steading.goal().is_empty():
		out.append(steading.goal())
	if duel_open():
		out.append([tree.current_scene.get_node_or_null("Steinar"), "Steinar (düello)"])
	return out


func fill(text: String) -> String:
	if "{news" in text:
		var n := Errands.news_line()
		text = text.replace("{news_from}", Folk.label(n[0])).replace("{news}", n[2])
	if "{votes}" in text:
		text = text.replace("{votes}", Council.reckoning())
	if Kingdom.crowned():
		text = _as_king(text)
	return text.replace("{name}", Hero.hero_name).replace("{nick}", Hero.nick).replace("{father}", Hero.father).replace("{omen}", Rites.omen() if "{omen}" in text else "")


## The same people, another word for the one on the seat.
func _as_king(text: String) -> String:
	for end: String in [".", ",", "!", "?"]:
		text = text.replace(" reis" + end, " kralım" + end).replace(" reisim" + end, " kralım" + end)
	return text.replace("Reis {name}", "Kral {name}")


func meets(needs: Dictionary) -> bool:
	for res: String in needs:
		if res == "might":
			if Hero.might < needs[res]:
				return false
			continue
		if res == "timber":
			if int(Journey.plan.get("wood", 0)) < needs[res]:
				return false
			continue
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
			"flag", "also":
				Hero.flags[v] = true
				Folk.on_flag(v)
			"season": get_tree().call_group.call_deferred("life", "pass_season")
			"saga": Hero.write(fill(v))
			"bless": Perks.bless(v)
			"sword": Hero.sword = true
			"nick": Hero.nick = v
			"call": Hero.flags["horse_name"] = v
			"goat": Hero.flags["goat_name"] = v
			"dog": Hero.flags["dog_name"] = v
			"falcon": Hero.flags["falcon_name"] = v
			"news": get_tree().call_group.call_deferred("errands", "told")
			"today": Hero.flags[v] = GameClock.day
			"eat_store": Folk.lose_food(v)
			"fill_store": Folk.gift_of_freyr(v)
			"feud": get_tree().call_group.call_deferred("feud", "begin_feud_fight")
			"tattoo":
				Hero.tattoo = v
				get_tree().call_group("player", "dress")
			"health": Hero.health = maxf(Hero.health + v, 10.0)
			"loot": Journey.add_loot(v)
			"duel": get_tree().call_group.call_deferred("duel", "begin")
			"speech", "answer", "ruling", "host", "steinar_fate", "king_fate": Hero.flags[key] = v
			"summon": Hero.flags["summon_" + v] = GameClock.day
			"crime": Crime.settle(v)
			"plot": Uprising.settle(v)
			"king": Kingdom.settle(v)
			"kin": Kin.settle(v)
			"raid": get_tree().call_group("raid", "settle", v)
			"foe": LongFoe.settle(v)
			"years": get_tree().call_group.call_deferred("life", "pass_years", v)
			"council": get_tree().call_group.call_deferred("council", "convene")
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
	if Folk.is_ill(who):
		return ["Öhö... Yaklaşma, {name}.", "Üşüyorum. Ateş çok uzakta.", "Biraz süt olsa..."].pick_random().replace("{name}", Hero.hero_name)
	if randf() < 0.45:
		var line := Folk.remark(who)
		if line != "":
			return line
	if Hero.has("chief") and randf() < 0.3:
		if who == "Steinar":
			if Uprising.fate() == "spared":
				return ["Reis. ...Günaydın.", "Kılıcım sende. Elim hafif geliyor."].pick_random()
			return ["Reis. Kelime ağzımda ekşiyor.", "Koltuk rahat mı? Alışma."].pick_random()
		if who != "Halvard":
			return fill(["Reis {name}.", "Günaydın, reisim." if GameClock.get_period() != "night" else "İyi geceler, reisim.", "Sana oy verdim, pişman etme."].slice(0, 3 if Council.voters().has(who) else 2).pick_random())
	if Hero.has("chief") and who not in ["Steinar", "Halvard", "Ulf"] and randf() < 0.3:
		var said := HighSeat.bark()
		if said != "":
			return said
	if Craft.best() != "" and randf() < 0.18:
		return {"wood": "Kestiğin kütük cetvelle çizilmiş gibi.", "field": "Senin biçtiğin başak ayrı durur.", "fish": "Balıklar seni görünce teslim oluyor diyorlar.", "hunt": "Ormanda senin ayak sesini duyan yok.",
			"herd": "Hayvanlar sana koşuyor. Sırrın ne?", "cook": "Kazanının kokusu evime kadar geldi.", "smith": "Çekicinin sesi Björn'ünkünden temiz.", "fight": "Balta tutuşuna baktım. Kimse karşına çıkmaz.", "sea": "Rüzgâr seni tanıyor, belli."}[Craft.best()]
	if Calling.title() != "" and randf() < 0.15:
		return "%s geçiyor. Yol verin." % Calling.title()
	if GameClock.is_winter() and randf() < 0.5:
		return ["Ambarda ne kaldı, baktın mı?", "Kar sesi yutuyor.", "Bu kış uzun olacak.", "Odunu idareli yakın."].pick_random()
	var kinds: Array[String] = ["night" if GameClock.get_period() == "night" else "day"]
	if Hero.raids > 0:
		kinds.append("raid")
	if Hero.honor >= 5:
		kinds.append("honor")
	elif Hero.honor <= -2:
		kinds.append("shame")
	var lines: Array = b[kinds.pick_random()]
	return fill(Street.fresh(lines))
