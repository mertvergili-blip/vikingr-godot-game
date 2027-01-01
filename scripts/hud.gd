extends CanvasLayer

## In-game interface: standing, quest, resources, clock, prompt, dialogue,
## objective marker and floating gains.

const NAMES := {"wood": "Odun", "wheat": "Buğday", "fish": "Balık", "wool": "Yün", "milk": "Süt", "gold": "Altın"}
const SOURCE_HINT := {"wood": "Ağaç", "wheat": "Tarla", "fish": "İskele", "wool": "Ağıl", "milk": "Ağıl"}

var _root := Control.new()
var _title: Label
var _fame_bar: ProgressBar
var _fame_text: Label
var _rival_bar: ProgressBar
var _rival_text: Label
var _stamina: ProgressBar
var _quest_title: Label
var _quest_rows: VBoxContainer
var _counts: Dictionary = {}
var _clock: Label
var _clock_hand: Control
var _prompt: PanelContainer
var _prompt_label: Label
var _prompt_key: PanelContainer
var _work: ProgressBar
var _dialogue: PanelContainer
var _speaker: Label
var _role: Label
var _line: Label
var _toasts: VBoxContainer
var _marker: VBoxContainer
var _marker_text: Label
var _marker_arrow: Label
var _last_title := ""
var _panel := ServicePanel.new()
var _blessing: Label
var _alert: Node3D
var _alert_text := ""


func _ready() -> void:
	add_to_group("hud")
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_build_standing()
	_build_resources()
	_build_prompt()
	_build_dialogue()
	_build_marker()
	_toasts = VBoxContainer.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toasts.position = Vector2(-250, 92)
	_toasts.custom_minimum_size.x = 500
	_root.add_child(_toasts)
	_ignore_mouse()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_panel)
	_root.add_child(center)
	_root.move_child(_toasts, -1)
	_panel.closed.connect(func() -> void: get_tree().call_group("menu", "close_panel"))
	Inventory.resource_changed.connect(_on_resource_changed)
	QuestManager.quest_advanced.connect(func(_i: int) -> void: _refresh_quest())
	Fame.player_fame_changed.connect(func(_v: int) -> void: _refresh_fame())
	SaveGame.loaded.connect(_on_loaded)
	_last_title = Fame.get_title()
	_refresh_quest()
	_refresh_fame()
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_refresh_fame)
	add_child(timer)


func _ignore_mouse() -> void:
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.clickthrough(_root)


func _place(c: Control, preset: Control.LayoutPreset, margin := 16) -> void:
	_root.add_child(c)
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, margin)


func _build_standing() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)
	_title = UI.label("Köylü", 21, UI.GOLD, true)
	v.add_child(_title)
	_fame_bar = UI.bar(UI.GOLD, 236)
	_fame_text = UI.label("", 15)
	v.add_child(_fame_text)
	v.add_child(_fame_bar)
	_rival_text = UI.label("", 15, UI.MUTED)
	_rival_bar = UI.bar(UI.RED, 236, 5)
	v.add_child(_rival_text)
	v.add_child(_rival_bar)
	col.add_child(card)

	var quest := PanelContainer.new()
	quest.add_theme_stylebox_override("panel", UI.panel(0.6))
	var q := VBoxContainer.new()
	q.add_theme_constant_override("separation", 5)
	quest.add_child(q)
	_quest_title = UI.label("", 18, UI.TEXT, true)
	q.add_child(_quest_title)
	_quest_rows = VBoxContainer.new()
	q.add_child(_quest_rows)
	col.add_child(quest)
	_blessing = UI.label("", 18, UI.GOLD)
	col.add_child(_blessing)
	_place(col, Control.PRESET_TOP_LEFT)

	_stamina = UI.bar(Color(0.62, 0.74, 0.40), 220, 6)
	_root.add_child(_stamina)
	_stamina.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 20)
	_stamina.modulate.a = 0.0


func _build_resources() -> void:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UI.panel(0.66, 7))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	row.add_child(h)
	for res: String in NAMES:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		cell.add_child(UI.icon(res, 32))
		var n := UI.label("0", 20)
		n.custom_minimum_size.x = 22
		cell.add_child(n)
		h.add_child(cell)
		_counts[res] = n
	col.add_child(row)
	_clock = UI.label("", 17, UI.MUTED)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_clock)
	_place(col, Control.PRESET_TOP_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for res: String in NAMES:
		_set_count(res)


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
	_prompt.add_theme_stylebox_override("panel", UI.panel(0.74, 9))
	var v := VBoxContainer.new()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_key = UI.keycap("E")
	h.add_child(_prompt_key)
	_prompt_label = UI.label("", 21)
	h.add_child(_prompt_label)
	v.add_child(h)
	_work = UI.bar(UI.GOLD, 150, 5)
	v.add_child(_work)
	_prompt.add_child(v)
	_dock_bottom(_prompt, 92)
	_prompt.visible = false
	_work.visible = false


func _build_dialogue() -> void:
	_dialogue = PanelContainer.new()
	_dialogue.add_theme_stylebox_override("panel", UI.panel(0.88, 20))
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


func _build_marker() -> void:
	_marker = VBoxContainer.new()
	_marker.add_theme_constant_override("separation", -4)
	_marker_text = UI.label("", 16, UI.GOLD)
	_marker_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker_arrow = UI.label("◆", 18, UI.GOLD)
	_marker_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker.add_child(_marker_text)
	_marker.add_child(_marker_arrow)
	_root.add_child(_marker)
	_root.move_child(_marker, 0)


func _process(_delta: float) -> void:
	_update_marker()
	_blessing.text = "" if Perks.blessing == "" else "%s kutsaması  %d:%02d" % ["Bereket" if Perks.blessing == "bounty" else "Rüzgâr", int(Perks.blessing_left) / 60, int(Perks.blessing_left) % 60]
	var hours := GameClock.time_of_day * 24.0
	_clock.text = "%s  %02d:%02d" % ["Gece" if GameClock.get_period() == "night" else "Gündüz", int(hours), int(fmod(hours, 1.0) * 6.0) * 10]


func open_panel(npc: Node) -> void:
	get_tree().call_group("menu", "open_panel")
	_panel.open(npc)


func close_panel() -> void:
	_panel.close()


## Points the marker at something urgent instead of the quest.
func set_alert(target: Node3D, text: String) -> void:
	_alert = target
	_alert_text = text


func clear_alert() -> void:
	_alert = null


func _objective(player: Node3D) -> Array:
	if _alert:
		return [_alert, _alert_text]
	if not QuestManager.is_active() or QuestManager.current_quest().has("manual"):
		return []
	var missing := QuestManager.next_missing()
	if missing == "":
		return [get_tree().get_first_node_in_group("quest_giver"), "Halvard'a dön"]
	var best: Interactable = null
	for n: Interactable in get_tree().get_nodes_in_group("source_" + missing):
		if n.can_interact() and (best == null or n.global_position.distance_squared_to(player.global_position) < best.global_position.distance_squared_to(player.global_position)):
			best = n
	return [best, SOURCE_HINT[missing]] if best else []


func _update_marker() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var cam := get_viewport().get_camera_3d()
	_marker.visible = false
	if player == null or cam == null or not _root.visible:
		return
	var goal := _objective(player)
	if goal.is_empty() or goal[0] == null:
		return
	var at: Vector3 = goal[0].global_position + Vector3.UP * 2.3
	var dist := player.global_position.distance_to(goal[0].global_position)
	if dist < 3.5:
		return
	_marker.visible = true
	_marker.modulate = Color(1.0, 0.45, 0.35) if _alert else Color.WHITE
	_marker_text.text = "%s  %d m" % [goal[1], int(dist)]
	var size := _root.size
	var local := cam.global_transform.affine_inverse() * at
	var p: Vector2
	if local.z < 0.0:
		p = cam.unproject_position(at)
	else:
		p = Vector2(size.x if local.x > 0.0 else 0.0, size.y * 0.5)
	var inner := Rect2(Vector2(330, 130), size - Vector2(430, 360))
	p = p.clamp(inner.position, inner.end)
	_marker.position = p - Vector2(_marker.size.x * 0.5, _marker.size.y)


func _on_loaded() -> void:
	# Restored, not earned: no title fanfare.
	_last_title = Fame.get_title()
	_refresh_fame()
	_refresh_quest()
	for res: String in NAMES:
		_set_count(res)


func _refresh_fame() -> void:
	var goal := Fame.next_goal()
	_title.text = Fame.get_title()
	_fame_text.text = "Şöhret  %d / %d" % [Fame.player_fame, goal]
	_fame_bar.value = clampf(float(Fame.player_fame) / goal, 0.0, 1.0)
	_rival_text.text = "Steinar  %d" % int(Fame.steinar_fame)
	_rival_bar.value = clampf(Fame.steinar_fame / goal, 0.0, 1.0)
	if Fame.get_title() != _last_title:
		var rose := Fame.threshold(Fame.get_title()) > Fame.threshold(_last_title)
		_last_title = Fame.get_title()
		if rose:
			toast("Yeni unvan: %s" % _last_title)
			Sound.play("rank", -5.0)


func _refresh_quest() -> void:
	for c in _quest_rows.get_children():
		c.queue_free()
	if not QuestManager.is_active():
		_quest_title.text = "Halvard'ın işleri bitti"
		return
	var q := QuestManager.current_quest()
	_quest_title.text = q["title"]
	for res: String in q["needs"]:
		var need: int = q["needs"][res]
		var have := mini(Inventory.get_amount(res), need)
		var row := HBoxContainer.new()
		row.add_child(UI.icon(res, 24))
		var done := have >= need
		var l := UI.label("%s  %d / %d" % [NAMES[res], have, need], 17, UI.GOLD if done else UI.TEXT)
		l.custom_minimum_size.x = 118
		row.add_child(l)
		var b := UI.bar(UI.GOLD, 82, 6)
		b.value = float(have) / need
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		_quest_rows.add_child(row)
	if QuestManager.can_turn_in():
		_quest_rows.add_child(UI.label("Reis Halvard'a götür", 17, UI.GOLD))
	elif q.has("manual"):
		_quest_rows.add_child(UI.label("Sefer için rüzgârı bekle", 17, UI.MUTED))
	UI.clickthrough(_quest_rows)


func _on_resource_changed(res: String, _amount: int) -> void:
	_set_count(res)
	_refresh_quest()


func _set_count(res: String) -> void:
	var n: int = Inventory.get_amount(res)
	_counts[res].text = str(n)
	_counts[res].get_parent().modulate.a = 1.0 if n > 0 else 0.5


func set_prompt(text: String, usable := true) -> void:
	_prompt.visible = text != ""
	_prompt_label.text = text
	_prompt_key.visible = usable


func set_work(value: float) -> void:
	_work.visible = value >= 0.0
	_work.value = value


func set_stamina(value: float) -> void:
	_stamina.value = value
	_stamina.modulate.a = move_toward(_stamina.modulate.a, 1.0 if value < 0.99 else 0.0, 0.06)


func set_playing(on: bool) -> void:
	_root.visible = on


func show_dialogue(speaker: String, role: String, text: String) -> void:
	_speaker.text = speaker
	_role.text = role
	_line.text = text
	_line.visible_ratio = 0.0
	_dialogue.visible = true
	Sound.play("talk", -9.0)
	create_tween().tween_property(_line, "visible_ratio", 1.0, text.length() * 0.018)


func hide_dialogue() -> void:
	_dialogue.visible = false


func toast(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.panel(0.82, 10))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(text, 21, UI.GOLD)
	p.add_child(l)
	_toasts.add_child(p)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func pop_gain(res: String, amount: int, at: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam.is_position_behind(at):
		return
	var h := HBoxContainer.new()
	h.add_child(UI.icon(res, 38))
	h.add_child(UI.label("+%d" % amount, 28, UI.GOLD))
	h.position = cam.unproject_position(at) - Vector2(40, 20)
	_root.add_child(h)
	UI.clickthrough(h)
	var tw := h.create_tween().set_parallel()
	tw.tween_property(h, "position:y", h.position.y - 80.0, 1.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(h, "modulate:a", 0.0, 0.5).set_delay(0.8)
	tw.chain().tween_callback(h.queue_free)
