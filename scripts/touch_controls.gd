extends CanvasLayer

## Phone/tablet controls: drag left half to move, right half to look.

const R := 64.0
## Writing and buttons are drawn this much larger for a small screen.
const BIGGER := 1.25
## ...while the round buttons keep nearly their size under the thumbs.
const K := 0.88

var _on := false
var _move_id := -1
var _look_id := -1
var _origin := Vector2.ZERO
var _canvas := Control.new()
var _stick := Vector2.ZERO
var _buttons := {}
## Where each finger was last seen. The web build of Godot 4.3 mixes fingers up
## in `drag.relative`, which threw the camera around while walking.
var _last := {}
## The stick pushed well past its rim runs; no button needed for that.
const RUN_FROM := 1.45
const RUN_TO := 1.15
var _running := false
var _seen := ""


func _ready() -> void:
	add_to_group("touch_controls")
	# New gear brings new buttons.
	Hero.changed.connect(func() -> void: _canvas.queue_redraw())
	visible = false
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	_canvas.material = Stamp.glass()
	add_child(_canvas)
	if UI.touch():
		get_window().content_scale_factor = BIGGER
	if UI.touch():
		add_child(preload("res://scripts/phone_quality.gd").new())


func set_playing(on: bool) -> void:
	_on = on
	visible = on
	_canvas.queue_redraw()
	_release()


## Buttons come and go with what can be done; drawn again only then.
func _process(_delta: float) -> void:
	if not _on:
		return
	var now := str(_spots().keys(), _running)
	if now != _seen:
		_seen = now
		_canvas.queue_redraw()


func _run(on: bool) -> void:
	if on == _running:
		return
	_running = on
	_press("sprint", on)


func _release() -> void:
	_run(false)
	_move_id = -1
	_look_id = -1
	_last.clear()
	_stick = Vector2.ZERO
	for a: String in _buttons.values():
		Input.action_release(a)
	_buttons.clear()
	get_tree().call_group("player", "touch_move", Vector2.ZERO)


## Only what makes sense right now: three or four buttons in a fight.
func _spots() -> Dictionary:
	var s := _canvas.size
	var hero := get_tree().get_first_node_in_group("player")
	var map := get_tree().get_first_node_in_group("minimap")
	if map and map.is_visible_in_tree() and map.big:
		return {"map": [s * 0.5, 9999.0, ""]}
	var spots := {"pause": [Vector2(s.x * 0.5, 40), 26.0, "II"]}
	if hero and hero.get("armed") != null:
		var armed: bool = hero.armed
		var rides: bool = hero.mount != null
		var usable: bool = Interactable.hud(self).can_use() or _buttons.values().has("interact")
		if hero.boat != null:
			spots["sprint"] = [s - Vector2(238, 84), 46.0, "Asıl"]
			if usable:
				spots["interact"] = [s - Vector2(112, 128), 58.0, "Kullan"]
		elif armed:
			spots["attack"] = [s - Vector2(112, 128), 62.0, "Vur"]
			spots["guard"] = [s - Vector2(118, 272), 50.0, "Korun"]
			spots["jump"] = [s - Vector2(258, 92), 50.0, "Zıpla" if rides else "Yuvarlan"]
			if Hero.bow and Hero.arrows > 0:
				spots["bow"] = [s - Vector2(262, 226), 42.0, "Yay"]
			if usable:
				spots["interact"] = [s - Vector2(376, 128), 42.0, "Kullan"]
		else:
			spots["book"] = [Vector2(s.x * 0.5 + 72, 40), 26.0, "Saga"]
			if usable:
				spots["interact"] = [s - Vector2(112, 128), 62.0, "Kullan"]
			spots["jump"] = [s - Vector2(252, 84), 44.0, "Zıpla"]
			if not rides:
				spots["crouch"] = [s - Vector2(372, 84), 38.0, "Kalk" if hero.sneaking else "Eğil"]
			if Hero.bow:
				spots["guard"] = [s - Vector2(118, 272), 48.0, "Yay"]
			if Hero.has("falcon_out"):
				spots["falcon"] = [s - Vector2(252, 212), 40.0, "Şahin"]
	elif hero and hero.get("hauling") != null and hero.enabled:
		spots["interact"] = [s - Vector2(112, 128), 62.0, "Çek"]
	for a: String in spots:
		var corner := s if spots[a][0].y > 60.0 else Vector2(s.x * 0.5, 0)
		spots[a][0] = corner + (spots[a][0] - corner) * K
		spots[a][1] *= K
	if map and map.is_visible_in_tree():
		spots["map"] = [MiniMap.corner(s), MiniMap.SMALL * 0.45, ""]
	return spots


func _input(event: InputEvent) -> void:
	if not _on:
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed:
			_last[touch.index] = touch.position
			for a: String in _spots():
				if touch.position.distance_to(_spots()[a][0]) < _spots()[a][1] * 1.15:
					_buttons[touch.index] = a
					_press(a, true)
					return
			if touch.position.x < _canvas.size.x * 0.45 and _move_id < 0:
				_move_id = touch.index
				_origin = touch.position
			elif _look_id < 0:
				_look_id = touch.index
		else:
			_last.erase(touch.index)
			if _buttons.has(touch.index):
				_press(_buttons[touch.index], false)
				_buttons.erase(touch.index)
			if touch.index == _move_id:
				_move_id = -1
				_stick = Vector2.ZERO
				_run(false)
				get_tree().call_group("player", "touch_move", _stick)
			if touch.index == _look_id:
				_look_id = -1
	var drag := event as InputEventScreenDrag
	if drag:
		var moved: Vector2 = drag.position - _last.get(drag.index, drag.position)
		_last[drag.index] = drag.position
		if drag.index == _move_id:
			var far := (drag.position - _origin).length() / R
			var hero := get_tree().get_first_node_in_group("player")
			if hero and hero.get("boat") == null:
				_run(far > (RUN_TO if _running else RUN_FROM))
			_stick = ((drag.position - _origin) / R).limit_length(1.0)
			get_tree().call_group("player", "touch_move", _stick if _stick.length() > 0.15 else Vector2.ZERO)
		elif drag.index == _look_id or _buttons.get(drag.index, "") in ["guard", "bow"]:
			# The thumb that holds the bow string also aims.
			get_tree().call_group("player", "look", moved * 1.7 * BIGGER)
	_canvas.queue_redraw()


func _press(action: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)


func _draw_controls() -> void:
	var c := _origin if _move_id >= 0 else Vector2(122, _canvas.size.y - 122)
	_button(c, R, "", Color(0, 0, 0, 0.28), 0.5)
	if _running:
		_button(c, R * RUN_FROM, "", Color(UI.GOLD, 0.10), 0.7)
	_button(c + _stick * R * (RUN_FROM if _running else 1.0), 30.0, "", Color(UI.GOLD, 0.7) if _running else Color(UI.TEXT, 0.55), 0.0)
	var spots := _spots()
	for a: String in spots:
		if a == "map":
			continue
		var s: Array = spots[a]
		_button(s[0], s[1], s[2], Color(0.45, 0.13, 0.09, 0.8) if a in _buttons.values() else Color(0, 0, 0, 0.4), 0.6)


## Every button is one picture, made the first time it is needed.
func _button(at: Vector2, r: float, word: String, fill: Color, rim: float) -> void:
	# Room for a word that is wider than its button.
	var half := Vector2(maxf(r, 54.0) if word != "" else r, r) + Vector2(3, 3)
	var pic := Stamp.of(self, "button%s%.1f%s" % [word, r, fill], half * 2.0, func(sheet: Control) -> void:
		sheet.draw_circle(half, r, fill)
		if rim > 0.0:
			sheet.draw_arc(half, r, 0, TAU, 48, Color(UI.GOLD, rim), 2.0, true)
		if word != "":
			var font: Font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
			var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			sheet.draw_string(font, half + Vector2(-w * 0.5, 7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.TEXT))
	_canvas.draw_texture_rect(pic, Rect2(at - half, half * 2.0), false)
