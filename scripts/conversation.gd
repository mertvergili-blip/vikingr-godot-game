class_name Conversation
extends Control

## Cinematic talk: camera over the hero's shoulder, typed lines and choices
## that carry consequences (see Tales and Story).

signal finished()

const TRAITS := {"honor": "Onur", "cunning": "Kurnazlık", "might": "Cesaret"}

var _tree: Dictionary
var _focus: Node3D
var _cam := Camera3D.new()
var _from: Camera3D
var _bars: Array[ColorRect] = []
var _name := UI.label("", 28, UI.GOLD, true)
var _role := UI.label("", 17, UI.MUTED)
var _line := UI.label("", 24)
var _choices := VBoxContainer.new()
var _typing: Tween
var _hide_hero := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_cam.top_level = true
	_cam.far = 900.0
	_cam.fov = 40.0
	add_child(_cam)
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(0.02, 0.016, 0.012, 0.0), Color(0.02, 0.016, 0.012, 0.72), Color(0.02, 0.016, 0.012, 0.95)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	shade.texture = t
	shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -380
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var top := ColorRect.new()
	top.color = Color(0.02, 0.016, 0.012)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 58
	add_child(top)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	v.offset_left = -430
	v.offset_right = 430
	v.offset_bottom = -26
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_role.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_name)
	head.add_child(_role)
	v.add_child(head)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(860, 0)
	v.add_child(_line)
	_choices.add_theme_constant_override("separation", 4)
	v.add_child(_choices)
	add_child(v)


## focus may be null: then the current camera is kept.
func start(tree: String, speaker: String, role: String, focus: Node3D) -> void:
	_tree = Raids.tree(tree) if tree.begins_with("raid:") else Kin.tree(tree) if tree.begins_with("kin:") else Visitors.tree(tree) if tree.begins_with("back:") else LongFoe.tree(tree) if tree.begins_with("foe:") else Kingdom.tree(tree) if tree.begins_with("king:") else Uprising.tree(tree) if tree.begins_with("plot:") else Crime.tree() if tree == "crime:charge" else Cases.tree(tree) if tree.begins_with("case:") else Allies.tree(tree) if tree.begins_with("ally:") else Tales.TREES[tree]
	_name.text = speaker
	_role.text = role
	_focus = focus
	visible = true
	if focus:
		_frame()
	_opened = true
	_show("start")


var _opened := false


func _frame() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_from = get_viewport().get_camera_3d()
	# Lying or crouching speakers have a lower face.
	var head := _focus.global_position + Vector3.UP * float(_focus.get_meta("head", _focus.get_meta("tall", 1.62)))
	var d := (hero.global_position - _focus.global_position) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	var side := d.cross(Vector3.UP)
	var eye := hero.global_position + d * 0.95 + side * 0.62 + Vector3.UP * 1.72
	# Someone on the ground is seen from above, without the hero in the way.
	if _focus.has_meta("head"):
		eye = head + d * 1.5 + side * 0.9 + Vector3.UP * 1.25
		_hide_hero = true
	var ray := PhysicsRayQueryParameters3D.create(head, eye)
	ray.exclude = [hero.get_rid()] if hero is CollisionObject3D else []
	var hit := hero.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and head.distance_to(hit.position) > 1.0:
		eye = hit.position.lerp(head, 0.12)
		_hide_hero = head.distance_to(eye) < head.distance_to(hero.global_position + Vector3.UP * 1.6)
	if _hide_hero:
		hero.visible = false
	hero.call("face", _focus.global_position)
	var goal := Transform3D(Basis(), eye).looking_at(head - Vector3.UP * 0.2 + side * 0.12)
	_cam.global_transform = _from.global_transform
	_cam.fov = _from.fov
	_cam.make_current()
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cam, "global_transform", goal, 0.75)
	tw.tween_property(_cam, "fov", 40.0, 0.75)


func _show(node: String) -> void:
	var n: Dictionary = _tree[node]
	_line.text = Story.fill(n["t"])
	_line.visible_ratio = 0.0
	UI.clear(_choices)
	Sound.say(_name.text, "greet" if _opened else "talk", null, -5.0)
	_opened = false
	_typing = create_tween()
	_typing.tween_property(_line, "visible_ratio", 1.0, _line.text.length() * 0.017)
	_typing.tween_callback(_offer.bind(n["c"]))


func _offer(list: Array) -> void:
	for i in list.size():
		var c: Array = list[i]
		var b := UI.button("%d   %s" % [i + 1, Story.fill(c[0])])
		b.custom_minimum_size = Vector2(860, 42)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", load("res://assets/fonts/AlegreyaSans-Bold.ttf"))
		b.disabled = c.size() > 3 and not Story.meets(c[3])
		b.focus_mode = Control.FOCUS_NONE
		b.modulate.a = 0.0
		b.pressed.connect(_choose.bind(c))
		_choices.add_child(b)
		b.create_tween().tween_property(b, "modulate:a", 0.5 if b.disabled else 1.0, 0.2).set_delay(i * 0.07)


func _choose(c: Array) -> void:
	var effects: Dictionary = c[2]
	Story.apply(effects)
	for key: String in TRAITS:
		if effects.has(key):
			Interactable.hud(self).toast("%s %+d" % [TRAITS[key], effects[key]])
	if effects.has("fame"):
		Interactable.hud(self).toast("Şöhret %+d" % effects["fame"])
	if c[1] != "":
		_show(c[1])
		return
	visible = false
	UI.clear(_choices)
	if _focus:
		var hero: Node3D = get_tree().get_first_node_in_group("player")
		hero.visible = true
		_hide_hero = false
		if is_instance_valid(_from):
			_from.make_current()
	finished.emit()


func _input(event: InputEvent) -> void:
	if not visible or Curtain.is_closed():
		return
	var key := event as InputEventKey
	var tap: bool = (key and key.pressed and not key.echo and key.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]) or (event is InputEventMouseButton and event.pressed)
	if tap and _line.visible_ratio < 1.0:
		_typing.custom_step(99.0)
		get_viewport().set_input_as_handled()
		return
	if key and key.pressed and not key.echo:
		var i := key.keycode - KEY_1
		if key.keycode in [KEY_E, KEY_SPACE, KEY_ENTER] and _choices.get_child_count() == 1:
			i = 0
		if i >= 0 and i < _choices.get_child_count() and not (_choices.get_child(i) as Button).disabled:
			(_choices.get_child(i) as Button).pressed.emit()
	if key:
		get_viewport().set_input_as_handled()
