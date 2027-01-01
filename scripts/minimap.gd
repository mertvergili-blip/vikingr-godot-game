class_name MiniMap
extends Control

## Small round map in the corner, north up. Tapping it, or M, spreads the
## whole fjord across the middle of the screen with its place names.

const SMALL := 150.0
## Metres across the small map.
const SPAN := 130.0
const PLACES := [[Vector2(0, -2), "Köyün"], [Vector2(48, 166), "Silfrvik"], [Vector2(-72, 100), "Hrafney"]]
## Names appear once the hero has been there.
const SEEN := ["", "seen_market", "seen_isle"]

var big := false
var goals: Array = []
var _sheet := ColorRect.new()
var _marks := Control.new()
## Rim and letter of the small map: one picture.
var _rim := TextureRect.new()
var _mat := ShaderMaterial.new()
var _hero: Node3D
var _font: Font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
var _next := 0.0


func _ready() -> void:
	add_to_group("minimap")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = load("res://assets/shaders/minimap.gdshader")
	_sheet.material = _mat
	for c: Control in [_sheet, _marks]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_marks.draw.connect(_draw_marks)
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rim.size = Vector2(SMALL, SMALL)
	_rim.material = Stamp.glass()
	_rim.texture = Stamp.of(self, "rim", _rim.size, _draw_rim)
	add_child(_rim)
	_lay_out()
	get_viewport().size_changed.connect(_lay_out)


## Middle of the small map on screen, for the finger that taps it.
static func corner(screen: Vector2) -> Vector2:
	return Vector2(screen.x - SMALL * 0.5 - 18.0, (96.0 if UI.touch() else 122.0) + SMALL * 0.5)


func _lay_out() -> void:
	var screen := get_viewport_rect().size
	var d := minf(screen.y - 60.0, 640.0) if big else SMALL
	var mid := screen * 0.5 if big else corner(screen)
	z_index = 20 if big else 0
	position = mid - Vector2(d, d) * 0.5
	size = Vector2(d, d)
	for c: Control in [_sheet, _marks]:
		c.position = Vector2.ZERO
		c.size = size
	_rim.visible = not big
	_mat.set_shader_parameter("rounded", 0.0 if big else 1.0)


func toggle() -> void:
	big = not big
	_lay_out()
	Sound.play("page", -8.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("map") or (big and event.is_action_pressed("ui_cancel")):
		toggle()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_hero = get_tree().get_first_node_in_group("player")
	var ground := get_tree().get_first_node_in_group("terrain") as Terrain
	visible = _hero != null and ground != null and not Journey.away() and not Indoors.holds(_hero.global_position) and not get_parent().get_parent().solemn
	if not visible:
		if big:
			toggle()
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.12 if Mats.plain else 0.05
	_mat.set_shader_parameter("land", ground.chart())
	_mat.set_shader_parameter("winter", 1.0 if GameClock.is_winter() else 0.0)
	_mat.set_shader_parameter("middle", _middle() / Terrain.SIZE + Vector2(0.5, 0.5))
	_mat.set_shader_parameter("span", _span() / Terrain.SIZE)
	_marks.queue_redraw()


func _span() -> float:
	return 330.0 if big else SPAN


func _middle() -> Vector2:
	return Vector2(0, 40) if big else Vector2(_hero.global_position.x, _hero.global_position.z)


## World place to a point on the sheet; kept on the rim when `hold`.
func _spot(p: Vector2, hold := false) -> Vector2:
	var q := (p - _middle()) / _span() * size.x
	if hold:
		if big:
			q = q.clamp(-size * 0.5 + Vector2(10, 10), size * 0.5 - Vector2(10, 10))
		else:
			q = q.limit_length(size.x * 0.5 - 9.0)
	return q + size * 0.5


func _inside(q: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(-6.0).has_point(q) if big else q.distance_to(size * 0.5) < size.x * 0.5 - 6.0


func _draw_marks() -> void:
	# A drawing ordered just before the scene changed.
	if not is_instance_valid(_hero):
		return
	var k := 1.5 if big else 1.0
	for h: Vector3 in _houses():
		var q := _spot(Vector2(h.x, h.y))
		if _inside(q):
			_marks.draw_set_transform(q, -h.z, Vector2.ONE * k)
			_marks.draw_rect(Rect2(-2.4, -4.0, 4.8, 8.0), Color(0.13, 0.08, 0.05))
			_marks.draw_rect(Rect2(-1.4, -3.0, 2.8, 6.0), Color(0.62, 0.45, 0.24))
			_marks.draw_set_transform(Vector2.ZERO)
	var boat := get_tree().get_first_node_in_group("rowboat") as Node3D
	if boat and boat.visible and _hero.get("boat") == null:
		var q := _spot(Vector2(boat.global_position.x, boat.global_position.z))
		if _inside(q):
			_arrow(q, boat.global_rotation.y, 5.0 * k, Color(0.95, 0.90, 0.78), true)
	for g: Array in goals:
		if g[0].is_empty() or not is_instance_valid(g[0][0]):
			continue
		var at: Vector3 = g[0][0].global_position
		if Indoors.holds(at):
			continue
		var q := _spot(Vector2(at.x, at.z), true)
		_marks.draw_circle(q, 5.2 * k, Color(0.05, 0.04, 0.03, 0.85))
		_marks.draw_circle(q, 3.6 * k, g[1])
	_arrow(_spot(Vector2(_hero.global_position.x, _hero.global_position.z), true), _hero.boat.rotation.y if _hero.get("boat") else _hero.rig.global_rotation.y, 7.5 * k, Color(1.0, 0.97, 0.88), false)
	if big:
		for i in PLACES.size():
			if SEEN[i] != "" and not Hero.has(SEEN[i]):
				continue
			_word(_spot(PLACES[i][0]) + Vector2(0, -26), PLACES[i][1], 22)
		var frame := Rect2(Vector2.ZERO, size)
		_marks.draw_rect(frame, Color(0.10, 0.07, 0.04), false, 6.0)
		_marks.draw_rect(frame.grow(-4.0), UI.GOLD, false, 1.5)
		_word(Vector2(size.x * 0.5, size.y - 14), "Kapatmak için dokun" if UI.touch() else "M ile kapat", 17)
		_word(Vector2(size.x * 0.5, 28), "K", 22)


func _draw_rim(sheet: Control) -> void:
	var c := sheet.size * 0.5
	sheet.draw_arc(c, c.x - 2.5, 0, TAU, 96, Color(0.10, 0.07, 0.04), 5.0, true)
	sheet.draw_arc(c, c.x - 2.0, 0, TAU, 96, UI.GOLD, 1.6, true)
	_word(Vector2(c.x, 17), "K", 15, sheet)


func _word(at: Vector2, text: String, points: int, on: Control = _marks) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	on.draw_string_outline(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 6, Color(0.05, 0.04, 0.03, 0.85))
	on.draw_string(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, UI.TEXT)


## Points along -Z turned by yaw; `slim` for a boat.
func _arrow(q: Vector2, yaw: float, r: float, color: Color, slim: bool) -> void:
	var tip := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-tip.y, tip.x)
	var shape := PackedVector2Array([q + tip * r * 1.2, q + side * r * 0.45, q - tip * r * 1.1, q - side * r * 0.45] if slim else [q + tip * r * 1.1, q + side * r * 0.75 - tip * r * 0.8, q - tip * r * 0.35, q - side * r * 0.75 - tip * r * 0.8])
	_marks.draw_colored_polygon(shape, color)
	shape.append(shape[0])
	_marks.draw_polyline(shape, Color(0.05, 0.04, 0.03, 0.9), 1.6, true)


## Every roof, as x, z and turn.
func _houses() -> Array:
	return get_tree().get_nodes_in_group("roof").map(func(n: Node3D) -> Vector3: return Vector3(n.global_position.x, n.global_position.z, n.global_rotation.y))
