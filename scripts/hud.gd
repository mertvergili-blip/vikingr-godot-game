extends CanvasLayer

## In-game interface: portrait, quest, clock, prompt, talk, markers and the
## hero's book. What has not changed recently fades out of the way.

const NAMES := {"wood": "Odun", "wheat": "Buğday", "fish": "Balık", "wool": "Yün", "milk": "Süt", "egg": "Yumurta", "meat": "Et", "hide": "Post", "iron": "Demir", "gold": "Altın"}
const SOURCE_HINT := {"wood": "Ağaç", "wheat": "Tarla", "fish": "İskele", "wool": "Ağıl", "milk": "Ağıl"}

const BLESSINGS := {"bounty": "Bereket", "wind": "Rüzgâr", "war": "Savaş"}

var _root := Control.new()
## The words by the portrait, and the picture they are shown as.
var _standing: VBoxContainer
var _still: Still
var _portrait := Portrait.new()
var _name: Label
var _title: Label
var _health: ProgressBar
var _food: ProgressBar
var _stamina: ProgressBar
var _fame_box: VBoxContainer
var _fame_bar: ProgressBar
var _fame_text: Label
var _fame_shown := 0.0
## During rites: no errands, no markers.
var solemn := false
## Keeps a new title back until the right moment of a scene.
var hold_title := false
var _quest_title: Label
var _quest_rows: VBoxContainer
var _rumors: VBoxContainer
var _told: Array = []
var _purse: HBoxContainer
var _counts: Dictionary = {}
var _count_shown: Dictionary = {}
var _clock: Label
var _prompt: PanelContainer
var _prompt_label: Label
var _prompt_key: PanelContainer
var _work: ProgressBar
var _dialogue: PanelContainer
var _speaker: Label
var _role: Label
var _line: Label
var _toasts: VBoxContainer
var _news: Array[String] = []
var _marker: Still
var _whisper: Still
var _sides: Array[Still] = []
var _last_title := ""
## Lines on the left; the book holds the rest.
var LISTED := 2 if UI.touch() else 3
var _last_fame := 0
var _panel := ServicePanel.new()
var _talk := Conversation.new()
var _book := Book.new()
var _blessing: Label
var _alert: Node3D
var _alert_text := ""
var _mission_goal: Node3D
var _mission_text := ""
var _mission := false
var _hurt := TextureRect.new()
var _pain := 0.0
var _barks: Array = []
var _banner: VBoxContainer
var _after_talk: Callable


var _hold: VBoxContainer
var _prompt_pic: Still
var _count: VBoxContainer
var _caption: VBoxContainer
var _struggle: VBoxContainer
var _champion: VBoxContainer
var _sight := Crosshair.new()
var _map := MiniMap.new()


func _ready() -> void:
	add_to_group("hud")
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	_hurt.texture = load("res://assets/ui/vignette.png")
	_hurt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt.modulate = Color(0.5, 0.03, 0.02, 0.0)
	add_child(_hurt)
	add_child(_root)
	_root.add_child(_sight)
	_build_standing()
	_build_purse()
	_root.add_child(_map)
	_build_prompt()
	_build_dialogue()
	_marker = _build_marker(UI.GOLD)
	_whisper = _build_marker(Color(0.62, 0.78, 0.90))
	_sides.append(_build_marker(Color(0.80, 0.86, 0.70)))
	_ignore_mouse()
	for l: Label in _root.find_children("*", "Label", true, false):
		_outline(l)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_panel)
	add_child(center)
	add_child(_talk)
	add_child(_book)
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	# On a phone the free strip between the bars and the map lies off centre.
	_toasts.position = Vector2(-240 if UI.touch() else -300, 78)
	_toasts.custom_minimum_size.x = 600
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	add_child(preload("res://scripts/gauge.gd").new())
	_panel.closed.connect(_release_pointer)
	_book.closed.connect(_release_pointer)
	_talk.finished.connect(_on_talk_finished)
	Inventory.resource_changed.connect(_on_resource_changed)
	QuestManager.quest_advanced.connect(func(_i: int) -> void: _refresh_quest())
	Fame.player_fame_changed.connect(func(_v: int) -> void: _refresh_fame())
	Hero.hurt.connect(func(amount: float) -> void: _pain = minf(_pain + amount / 30.0, 1.0))
	Hero.wrote.connect(func(_t: String) -> void: toast("Sagana yazıldı"))
	Hero.changed.connect(_refresh_quest)
	SaveGame.loaded.connect(_on_loaded)
	Folk.changed.connect(_refresh_rumors)
	Folk.changed.connect(_refresh_quest)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		_refresh_fame()
		_refresh_rumors())
	add_child(timer)
	_on_loaded()


## Keeps words readable over a bright sky.
func _outline(l: Label) -> void:
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.02, 0.6))


func _release_pointer() -> void:
	get_tree().call_group("menu", "close_panel")


func _ignore_mouse() -> void:
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.clickthrough(_root)


func _place(c: Control, preset: Control.LayoutPreset, margin := 16) -> void:
	_root.add_child(c)
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, margin)


func _build_standing() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(_portrait)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_name = UI.label("", 22, UI.TEXT, true)
	v.add_child(_name)
	_title = UI.label("", 17, UI.GOLD)
	v.add_child(_title)
	_health = UI.bar(Color(0.72, 0.20, 0.15), 190, 9)
	_food = UI.bar(Color(0.80, 0.58, 0.26), 190, 5)
	_stamina = UI.bar(Color(0.58, 0.70, 0.42), 190, 5)
	for b: ProgressBar in [_health, _food, _stamina]:
		v.add_child(b)
	h.add_child(v)
	col.add_child(h)
	_fame_box = VBoxContainer.new()
	_fame_text = UI.label("", 17, UI.GOLD)
	_fame_bar = UI.bar(UI.GOLD, 250, 5)
	_fame_box.add_child(_fame_text)
	_fame_box.add_child(_fame_bar)
	_blessing = UI.label("", 18, UI.GOLD)
	_quest_title = UI.label("", 20, UI.TEXT, true)
	col.add_child(_quest_title)
	_quest_rows = VBoxContainer.new()
	col.add_child(_quest_rows)
	_rumors = VBoxContainer.new()
	col.add_child(_rumors)
	col.add_child(_blessing)
	col.add_child(_fame_box)
	_standing = col
	_still = Still.of(col)
	_place(_still, Control.PRESET_TOP_LEFT)


## Clock, and only those goods that just changed.
func _build_purse() -> void:
	var col := VBoxContainer.new()
	_clock = UI.label("", 19)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_clock)
	if not UI.touch():
		var hint := HBoxContainer.new()
		hint.alignment = BoxContainer.ALIGNMENT_END
		hint.add_child(UI.keycap("Tab"))
		hint.add_child(UI.label("Heybe ve saga", 17, UI.MUTED))
		hint.modulate.a = 0.8
		col.add_child(hint)
	_purse = HBoxContainer.new()
	_purse.alignment = BoxContainer.ALIGNMENT_END
	_purse.add_theme_constant_override("separation", 16)
	for res: String in NAMES:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		cell.add_child(UI.icon(res, 36))
		var n := UI.label("0", 24)
		cell.add_child(n)
		_purse.add_child(cell)
		_counts[res] = n
		_count_shown[res] = 0.0
		cell.visible = false
	col.add_child(_purse)
	var pic := Still.of(col)
	_place(pic, Control.PRESET_TOP_RIGHT)
	pic.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pic.side = 1.0


## Centers a panel horizontally, its lower edge this far above the bottom.
func _dock_bottom(c: Control, margin: int) -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_bottom = -margin
	col.alignment = BoxContainer.ALIGNMENT_END
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(c)
	_root.add_child(col)


func _build_prompt() -> void:
	_prompt = PanelContainer.new()
	_prompt.add_theme_stylebox_override("panel", UI.strip(0.66))
	var v := VBoxContainer.new()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_key = UI.keycap("Kullan" if UI.touch() else "E")
	h.add_child(_prompt_key)
	_prompt_label = UI.label("", 21)
	h.add_child(_prompt_label)
	v.add_child(h)
	_work = UI.bar(UI.GOLD, 150, 5)
	v.add_child(_work)
	_prompt.add_child(v)
	_prompt_pic = Still.of(_prompt)
	_prompt_pic.side = 0.5
	_prompt_pic.pace = 0.05
	_dock_bottom(_prompt_pic, 92)
	_prompt.visible = false
	_work.visible = false


func _build_dialogue() -> void:
	_dialogue = PanelContainer.new()
	_dialogue.add_theme_stylebox_override("panel", UI.carved())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_speaker = UI.label("", 24, UI.GOLD, true)
	_role = UI.label("", 17, UI.MUTED)
	_role.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_speaker)
	head.add_child(_role)
	v.add_child(head)
	_line = UI.label("", 22)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(640, 62)
	v.add_child(_line)
	_dialogue.add_child(v)
	_dock_bottom(_dialogue, 158)
	_dialogue.visible = false


func _build_marker(color: Color) -> Still:
	var m := VBoxContainer.new()
	m.add_theme_constant_override("separation", -4)
	for text: String in ["", "◆"]:
		var l := UI.label(text, 17, color)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_outline(l)
		m.add_child(l)
	var pic := Still.of(m)
	pic.side = 0.5
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(pic)
	_root.move_child(pic, 0)
	return pic


var _spied: Array = []
var _spy_left := 0.0


## Living things seen from a height stay on the map for a while.
func spy(what: Array, time: float) -> void:
	_spied = what
	_spy_left = time


## Where to go next is looked up five times a second, not in every frame.
var _look_in := 0.0
var _goal_kept := []
var _hint_kept := []
var _others_kept := []


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var resting: bool = player != null and player.get("seated") == true or solemn
	_standing.visible = not solemn
	_look_in -= delta
	var look := _look_in <= 0.0
	if look:
		_look_in = 0.2
		_goal_kept = _objective(player) if player else []
		_hint_kept = Story.rumor_goal(get_tree()) if player and not _mission else []
		_others_kept = Story.side_goals(get_tree()) if player and not _mission else []
	var goal := _goal_kept if player and not resting else []
	if is_instance_valid(_banner):
		goal = []
	_update_marker(_marker, goal, player)
	_marker.modulate = Color(1.0, 0.45, 0.35) if _alert else Color.WHITE
	var hint := _hint_kept if player and not _mission and not resting else []
	_update_marker(_whisper, hint, player)
	var others := _others_kept.filter(func(g: Array) -> bool: return not g.is_empty() and is_instance_valid(g[0])) if player and not _mission and not resting and not _alert else []
	_map.goals = others.map(func(g: Array) -> Array: return [g, Color(0.62, 0.72, 0.45)]) + [[hint, Color(0.55, 0.76, 0.92)], [goal, UI.GOLD]]
	_spy_left -= delta
	if _spy_left > 0.0:
		for n: Variant in _spied:
			if is_instance_valid(n):
				_map.goals.append([[n], Color(0.86, 0.42, 0.26)])
	# The map shows them all; in the air only the nearest is named.
	if player:
		var here := player.global_position
		others = others.filter(func(g: Array) -> bool: return not g.is_empty() and is_instance_valid(g[0]))
		others.sort_custom(func(a: Array, b: Array) -> bool: return a[0].global_position.distance_squared_to(here) < b[0].global_position.distance_squared_to(here))
	for i in _sides.size():
		_update_marker(_sides[i], others[i] if i < others.size() else [], player)
	_make_room(player, delta)
	_update_barks(delta)
	_next_toast()
	_share_the_middle(delta)
	_pain = move_toward(_pain, 0.0, delta * 0.9)
	var weak := clampf((35.0 - Hero.health) / 35.0, 0.0, 1.0) * (0.45 + 0.15 * sin(Time.get_ticks_msec() * 0.005))
	_hurt.modulate.a = maxf(_pain * 0.8, weak) if _root.visible else 0.0
	_health.value = Hero.health / Hero.MAX_HEALTH
	_food.value = Hero.food / 100.0
	_blessing.visible = Perks.blessing != ""
	if Perks.blessing == "war":
		_blessing.text = "Savaş kutsaması  ·  ilk akına kadar"
	elif Perks.blessing != "":
		_blessing.text = "%s kutsaması  %d:%02d" % [BLESSINGS[Perks.blessing], int(Perks.blessing_left) / 60, int(Perks.blessing_left) % 60]
	_fame_shown = maxf(_fame_shown - delta, 0.0)
	_fame_box.visible = _fame_shown > 0.0
	_fame_box.modulate.a = minf(_fame_shown, 1.0)
	for res: String in NAMES:
		_count_shown[res] = maxf(_count_shown[res] - delta, 0.0)
		_counts[res].get_parent().visible = _count_shown[res] > 0.0
		_counts[res].get_parent().modulate.a = minf(_count_shown[res], 1.0)
	var hours := GameClock.time_of_day * 24.0
	_clock.text = "%s %d  ·  %02d:%02d" % [GameClock.SEASONS[GameClock.season()], GameClock.season_day(), int(hours), int(fmod(hours, 1.0) * 6.0) * 10]


func open_panel(npc: Node) -> void:
	get_tree().call_group("menu", "open_panel")
	_root.visible = false
	if is_instance_valid(_banner):
		_banner.hide()
	_panel.open(npc)


func open_book() -> void:
	get_tree().call_group("menu", "open_panel")
	_root.visible = false
	_book.open()


## Starts a branching talk; done is called once it is over.
func converse(tree: String, speaker: String, role: String, focus: Node3D, done := Callable()) -> void:
	get_tree().call_group("menu", "open_panel")
	_after_talk = done
	_root.visible = false
	_talk.start(tree, speaker, role, focus)


func _on_talk_finished() -> void:
	_release_pointer()
	_refresh_quest()
	if _after_talk.is_valid():
		var done := _after_talk
		_after_talk = Callable()
		done.call()


func talking() -> bool:
	return _talk.visible


## Replaces the village quest while away: [[text, done], ...].
func set_mission(title: String, rows: Array) -> void:
	_mission = true
	_quest_title.text = title
	UI.clear(_quest_rows)
	for r: Array in rows:
		_quest_rows.add_child(UI.label(("✓  " if r[1] else "·  ") + r[0], 18, UI.MUTED if r[1] else UI.TEXT))
	UI.clickthrough(_quest_rows)


func end_mission() -> void:
	_mission = false
	_mission_goal = null
	_refresh_quest()


func set_goal(target: Node3D, text: String) -> void:
	_mission_goal = target
	_mission_text = text


## Something said aloud, floating over the speaker.
func bark(who: Node3D, text: String, time := 4.0) -> void:
	for b: Array in _barks:
		if b[0] == who:
			b[2] = 0.0
	var l := UI.label(text, 19)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := Still.of(l)
	pic.side = 0.5
	_root.add_child(pic)
	_barks.append([who, pic, time])
	# Strangers across the sea speak another tongue.
	if not who.is_in_group("saxon"):
		var loud := text.ends_with("!")
		Sound.say(String(who.name), ("alarm" if Sound.battle else "angry") if loud and randf() < 0.6 else "talk", who.global_position + Vector3.UP * 1.6, -3.0)


func _update_barks(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for b: Array in _barks.duplicate():
		b[2] -= delta
		if b[2] <= 0.0 or not is_instance_valid(b[0]):
			b[1].queue_free()
			_barks.erase(b)
			continue
		var at: Vector3 = b[0].global_position + Vector3.UP * 2.15
		b[1].visible = cam != null and not cam.is_position_behind(at) and cam.global_position.distance_to(at) < 26.0
		# Large words and the hero's own would lie on each other.
		b[1].modulate.a = 0.0 if b[0].is_in_group("player") and is_instance_valid(_banner) and _banner.visible else 1.0
		if b[1].visible:
			b[1].position = cam.unproject_position(at) - Vector2(b[1].size.x * 0.5, b[1].size.y)
			# A speaker at the edge is still heard in full.
			var room: float = size_of_screen() - b[1].size.x - 12.0
			b[1].position.x = clampf(b[1].position.x, minf(12.0, room), room)
			b[1].modulate.a = minf(b[2], 1.0)


func size_of_screen() -> float:
	return get_viewport().get_visible_rect().size.x


## Large words across the screen: a place, a turning point.
func banner(title: String, sub: String) -> void:
	if _middle_taken() or is_instance_valid(_banner) and _banner_age < 2.4 and _shown_banner != [title, sub]:
		_waiting = [title, sub]
		return
	_shown_banner = [title, sub]
	_banner_age = 0.0
	if is_instance_valid(_banner):
		_banner.queue_free()
	_banner = VBoxContainer.new()
	var big := UI.label(title, 50, UI.TEXT, true)
	var small := UI.label(sub, 22, UI.GOLD)
	for l: Label in [big, small]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_child(big)
	_banner.add_child(UI.divider(420))
	_banner.add_child(small)
	add_child(_banner)
	UI.clickthrough(_banner)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 170
	_banner.modulate.a = 0.0
	# The list on the left would stand behind these words on a phone.
	_rumors.modulate.a = 0.0
	var tw := _banner.create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.6)
	tw.tween_property(_banner, "modulate:a", 0.0, 1.0)
	tw.tween_callback(func() -> void: _rumors.modulate.a = 1.0)
	tw.tween_callback(_banner.queue_free)


## 0 in peace, 1 in a fight: everything that is not the fight steps aside.
var _fight := 0.0


func _make_room(player: Node3D, delta: float) -> void:
	var hot: bool = player != null and player.get("armed") == true and Sound.battle
	_fight = move_toward(_fight, 1.0 if hot else 0.0, delta * (4.0 if hot else 1.0))
	var rest := 1.0 - _fight
	_purse.modulate.a = rest
	# A raid's own list stays; the village's affairs do not.
	_rumors.visible = _fight < 0.5
	_quest_title.visible = _mission or _fight < 0.5
	_quest_rows.visible = _quest_title.visible
	_clock.modulate.a = rest
	_blessing.modulate.a = rest
	if _fight > 0.5:
		_whisper.visible = false
		for m in _sides:
			m.visible = false


var _waiting: Array = []
var _shown_banner: Array = []
var _banner_age := 0.0


## A bar that takes a steady hand owns the middle of the screen.
func _middle_taken() -> bool:
	return is_instance_valid(_hold) or is_instance_valid(_struggle)


## Large words give way to such a bar and come back when it is gone.
func _share_the_middle(delta: float) -> void:
	_banner_age += delta
	if _middle_taken():
		if is_instance_valid(_banner):
			if _banner_age < 2.2:
				_waiting = _shown_banner
			_banner.queue_free()
			_banner = null
			_rumors.modulate.a = 1.0
	elif not _waiting.is_empty() and not (is_instance_valid(_banner) and _banner_age < 2.4):
		var words := _waiting
		_waiting = []
		banner(words[0], words[1])
	# News moves down when a name or a tally stands at the top.
	_toasts.position.y = 112.0 if is_instance_valid(_champion) or is_instance_valid(_count) else 78.0
	# Older news stands in the way of large words; it has been read by then.
	var clear := _middle_taken() or is_instance_valid(_banner)
	_toasts.visible = not clear and not _book.visible
	if _middle_taken():
		_rumors.modulate.a = 0.0
	elif not clear:
		_rumors.modulate.a = 1.0
	if clear:
		for m: Still in [_marker, _whisper] + _sides:
			m.visible = false


## Something is at hand that the use button would do.
func can_use() -> bool:
	return _prompt.visible and _prompt_key.visible


func close_panel() -> void:
	_panel.close()
	_book.close()


## Points the marker at something urgent instead of the quest.
func set_alert(target: Node3D, text: String) -> void:
	_alert = target
	_alert_text = text


func clear_alert() -> void:
	_alert = null


func _objective(player: Node3D) -> Array:
	if _alert:
		return [_alert, _alert_text]
	if _mission:
		return [_mission_goal, _mission_text] if is_instance_valid(_mission_goal) else []
	if Story.pending("Halvard") != "":
		return [get_tree().get_first_node_in_group("quest_giver"), "Halvard seni bekliyor"]
	if not QuestManager.is_active():
		return []
	if QuestManager.current_quest().has("manual") and not QuestManager.raid_completed:
		return [] if GameClock.is_winter() else [get_tree().get_first_node_in_group("sail_point"), "Gemi"]
	var missing := QuestManager.next_missing()
	if missing == "":
		return [get_tree().get_first_node_in_group("quest_giver"), "Halvard'a dön"]
	var best: Interactable = null
	for n: Interactable in get_tree().get_nodes_in_group("source_" + missing):
		if n.can_interact() and (best == null or n.global_position.distance_squared_to(player.global_position) < best.global_position.distance_squared_to(player.global_position)):
			best = n
	return [best, SOURCE_HINT[missing]] if best else []


func _update_marker(m: Still, goal: Array, player: Node3D) -> void:
	var cam := get_viewport().get_camera_3d()
	m.visible = false
	if player == null or cam == null or goal.is_empty() or not is_instance_valid(goal[0]):
		return
	var at: Vector3 = goal[0].global_position + Vector3.UP * 2.5
	var dist := player.global_position.distance_to(goal[0].global_position)
	# Nothing outside can be pointed at from inside the house.
	var roof := Indoors.room(player.global_position)
	if dist < 3.5 or dist > (150.0 if m in _sides else 190.0) or (roof and not roof.holds(goal[0].global_position)):
		return
	m.visible = true
	# Far off, every fifth metre is enough.
	m._what.get_child(0).text = "%s  %d m" % [goal[1], int(dist) if dist < 20.0 else int(dist / 5.0) * 5]
	var size := _root.size
	var local := cam.global_transform.affine_inverse() * at
	var p: Vector2
	if local.z < 0.0:
		p = cam.unproject_position(at)
	else:
		p = Vector2(size.x if local.x > 0.0 else 0.0, size.y * 0.5)
	# Clear of the words on the left, however long they are.
	var left := maxf(350.0, _still.position.x + _standing.size.x + 70.0)
	var inner := Rect2(Vector2(left, 130), size - Vector2(left + 240.0, 360))
	p = p.clamp(inner.position, inner.end)
	m.position = p - Vector2(m.size.x * 0.5, m.size.y)
	# The second marker gives way when both point the same way.
	# Names never sit on top of one another.
	for o: Still in [_marker, _whisper] + _sides:
		if o == m:
			break
		if o.visible and m.get_rect().grow(4.0).intersects(o.get_rect()):
			m.position.y = o.position.y - m.size.y - 4.0


func _on_loaded() -> void:
	# Restored, not earned: no title fanfare.
	_last_title = Fame.get_title()
	_last_fame = Fame.player_fame
	_name.text = Hero.hero_name
	_portrait.refresh()
	_still.again()
	_refresh_fame()
	if not _mission:
		_refresh_quest()


func _refresh_fame() -> void:
	var goal := Fame.next_goal()
	_title.text = Fame.get_title()
	_fame_text.text = "Şöhret  %d / %d" % [Fame.player_fame, goal]
	_fame_bar.value = clampf(float(Fame.player_fame) / goal, 0.0, 1.0)
	if Fame.player_fame != _last_fame:
		_last_fame = Fame.player_fame
		_fame_shown = 6.0
	if Fame.get_title() != _last_title and not hold_title:
		var rose := Fame.threshold(Fame.get_title()) > Fame.threshold(_last_title)
		_last_title = Fame.get_title()
		if rose:
			banner(_last_title, "Köy artık sana böyle sesleniyor")
			Hero.write("Köy bana ilk kez %s dedi." % _last_title)
			Sound.play("rank", -5.0)


func _refresh_quest() -> void:
	if _mission:
		return
	UI.clear(_quest_rows)
	if not QuestManager.is_active():
		_quest_title.text = Calling.WAYS[Calling.way()]["n"] if Calling.way() != "" else "Kendi yolun"
		for l: String in Calling.lines():
			_quest_rows.add_child(UI.label(l, 18, UI.GOLD if l.begins_with("Bugün") else UI.TEXT))
		UI.clickthrough(_quest_rows)
		_told = ["?"]
		_refresh_rumors()
		return
	if Story.pending("Halvard") == "halvard_meet":
		_quest_title.text = "Yeni bir sabah"
		_quest_rows.add_child(UI.label("Reis Halvard'la konuş", 18, UI.GOLD))
		return
	var q := QuestManager.current_quest()
	_quest_title.text = q["title"]
	for res: String in q["needs"]:
		var need: int = q["needs"][res]
		var have := mini(Inventory.get_amount(res), need)
		var row := HBoxContainer.new()
		row.add_child(UI.icon(res, 26))
		row.add_child(UI.label("%s  %d / %d" % [NAMES[res], have, need], 18, UI.GOLD if have >= need else UI.TEXT))
		_quest_rows.add_child(row)
	if QuestManager.can_turn_in():
		_quest_rows.add_child(UI.label("Reis Halvard'a götür" if not q.has("manual") else "Reis Halvard'a anlat", 18, UI.GOLD))
	elif q.has("manual"):
		_quest_rows.add_child(UI.label("Deniz buz tuttu. Baharı bekle" if GameClock.is_winter() else "İskeledeki gemiyle batıya yelken aç", 18, UI.GOLD))
	UI.clickthrough(_quest_rows)
	_refresh_rumors()


func _refresh_rumors() -> void:
	var all := Story.rumors() if not _mission else ([] as Array[String])
	if all.slice(0, LISTED) == _told:
		return
	_told = all.slice(0, LISTED)
	UI.clear(_rumors)
	# A long list is only noise; the book holds the rest.
	for r: String in _told:
		_rumors.add_child(UI.label(r, 17, Color(0.70, 0.83, 0.92)))
	UI.clickthrough(_rumors)
	for l: Label in _rumors.get_children() + _quest_rows.find_children("*", "Label", true, false):
		_outline(l)


func _on_resource_changed(res: String, _amount: int) -> void:
	_counts[res].text = str(Inventory.get_amount(res))
	_count_shown[res] = 5.0
	_refresh_quest()


## Last chance bar in the middle of the screen; below 0 hides it.
func set_struggle(value: float, text: String) -> void:
	if value < 0.0:
		if is_instance_valid(_struggle):
			_struggle.queue_free()
		_struggle = null
		return
	if not is_instance_valid(_struggle):
		_struggle = _center_bar(text, "Zıpla düğmesine art arda bas" if UI.touch() else "Boşluk tuşuna art arda bas", 330)
	(_struggle.get_node("Bar") as ProgressBar).value = value


## A bar with an order above it, for anything that takes a steady hand.
func set_hold(value: float, title := "", sub := "") -> void:
	if value < 0.0:
		if is_instance_valid(_hold):
			_hold.queue_free()
		_hold = null
		return
	if not is_instance_valid(_hold):
		_hold = _center_bar(title, sub, 190)
	(_hold.get_child(0) as Label).text = title
	if _hold.get_child_count() > 2:
		(_hold.get_child(2) as Label).text = sub
	(_hold.get_node("Bar") as ProgressBar).value = value


## A tally along the top, clear of every face.
func set_count(title: String, value: float) -> void:
	if is_instance_valid(_count):
		if title == "":
			_count.queue_free()
			_count = null
			return
	elif title != "":
		_count = _center_bar(title, "", 20)
		(_count.get_node("Bar") as ProgressBar).add_theme_stylebox_override("fill", _gold_fill())
	else:
		return
	(_count.get_child(0) as Label).text = title
	(_count.get_node("Bar") as ProgressBar).value = value


func _gold_fill() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = UI.GOLD
	return s


## Spoken words along the foot of the screen, for scenes with their own camera.
func caption(who: String, text: String, time: float) -> void:
	if is_instance_valid(_caption):
		_caption.queue_free()
	_caption = VBoxContainer.new()
	var say := UI.label(text, 26, UI.TEXT)
	say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l: Label in [UI.label(who, 22, UI.GOLD, true), say]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_outline(l)
		_caption.add_child(l)
	add_child(_caption)
	UI.clickthrough(_caption)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_left = 220
	_caption.offset_right = -220
	_caption.offset_top = -130
	if not solemn:
		# Spoken while the hands are busy: clear of the prompt and the buttons.
		_caption.offset_top = -240
		_caption.offset_bottom = -160
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var tw := _caption.create_tween()
	tw.tween_interval(time)
	tw.tween_property(_caption, "modulate:a", 0.0, 0.3)
	tw.tween_callback(_caption.queue_free)


## Name and life of a champion, along the top.
func set_champion(title: String, value: float) -> void:
	if title == "":
		if is_instance_valid(_champion):
			_champion.queue_free()
		_champion = null
		return
	if not is_instance_valid(_champion):
		_champion = _center_bar(title, "", 24)
	(_champion.get_node("Bar") as ProgressBar).value = value


func _center_bar(title: String, sub: String, top: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	var big := UI.label(title, 30, UI.TEXT, true)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(big)
	box.add_child(big)
	var bar := UI.bar(Color(0.68, 0.16, 0.12), 12)
	bar.name = "Bar"
	bar.custom_minimum_size.x = 420
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(bar)
	if sub != "":
		var small := UI.label(sub, 20, UI.GOLD)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_outline(small)
		box.add_child(small)
	add_child(box)
	UI.clickthrough(box)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = top
	return box


func set_prompt(text: String, usable := true) -> void:
	_prompt.visible = text != ""
	_prompt_label.text = text
	_prompt_key.visible = usable


## Bow sight: how raised, how far drawn, arrows left.
func set_aim(raised: float, drawn: float, arrows: int) -> void:
	_sight.show_aim(raised, drawn, arrows)


func set_work(value: float) -> void:
	_work.visible = value >= 0.0
	_work.value = value


func set_stamina(value: float) -> void:
	_stamina.value = value


func set_playing(on: bool) -> void:
	_root.visible = on


func show_dialogue(speaker: String, role: String, text: String) -> void:
	_speaker.text = speaker
	_role.text = role
	_line.text = text
	_line.visible_ratio = 0.0
	_dialogue.visible = true
	Sound.say(speaker, "greet", null, -6.0)
	create_tween().tween_property(_line, "visible_ratio", 1.0, text.length() * 0.018)


func hide_dialogue() -> void:
	_dialogue.visible = false


## News waits its turn: one line at a time, the same words only once, and
## nothing across a banner.
func toast(text: String) -> void:
	if text in _news or _toasts.get_children().any(func(c: Node) -> bool: return c.get_meta("text") == text and not c.is_queued_for_deletion()):
		return
	_news.append(text)
	_next_toast()


func _next_toast() -> void:
	# One at a time, and in a fight only the latest: the rest is read later.
	if not _news.is_empty() and _toasts.get_child_count() == 0 and not is_instance_valid(_banner) and not _book.visible:
		_show_toast(_news.pop_front())


func _show_toast(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.strip(0.72))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(text, 21, UI.GOLD)
	p.add_child(l)
	var pic := Still.of(p)
	pic.side = 0.5
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.set_meta("text", text)
	_toasts.add_child(pic)
	# Its picture is mixed with its own clearness, so all four fade together.
	pic.modulate = Color.TRANSPARENT
	var tw := pic.create_tween()
	tw.tween_property(pic, "modulate", Color.WHITE, 0.2)
	tw.tween_interval(2.4 if _news.is_empty() else 1.5)
	tw.tween_property(pic, "modulate", Color(0, 0, 0, 0), 0.3)
	tw.tween_callback(pic.queue_free)


func pop_gain(res: String, amount: int, at: Vector3, good := 0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam.is_position_behind(at):
		return
	var h := HBoxContainer.new()
	h.add_child(UI.icon(res, 38))
	h.add_child(UI.label("+%d" % amount, 28, UI.GOLD))
	if good > 0:
		h.add_child(UI.label("%d iyi cins" % good, 20, Color(0.82, 0.92, 1.0)))
	h.position = cam.unproject_position(at) - Vector2(40, 20)
	_root.add_child(h)
	UI.clickthrough(h)
	var tw := h.create_tween().set_parallel()
	tw.tween_property(h, "position:y", h.position.y - 80.0, 1.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(h, "modulate:a", 0.0, 0.5).set_delay(0.8)
	tw.chain().tween_callback(h.queue_free)
