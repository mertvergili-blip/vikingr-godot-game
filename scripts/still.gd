class_name Still
extends Control

## Shows a block of writing as one picture. Every letter on the screen is a
## draw of its own for the graphics chip, and the words by the portrait alone
## cost more than the village behind them. Here they are drawn once and then
## only again when something in them has changed.

var _view := SubViewport.new()
var _pic := TextureRect.new()
var _what: Control
## Keeps to the right edge of its picture.
var rightward := false
var _seen := 0
var _next := 0.0
## Draws still owed: pictures inside need a few frames to be ready.
var _owed := 3


static func of(what: Control) -> Still:
	var s := Still.new()
	s._what = what
	return s


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.disable_3d = true
	_view.transparent_bg = true
	_view.size_2d_override_stretch = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_view.add_child(_what)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.texture = _view.get_texture()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# The picture is already mixed with its own clearness.
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_pic.material = mat
	add_child(_pic)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.12
	_pic.visible = _what.visible
	var now := _mark(_what, 17)
	var sharp: float = get_viewport().get_screen_transform().get_scale().x
	var need := _what.get_combined_minimum_size().ceil()
	# Grows in steps, so a longer word does not mean a new picture each time.
	need = (need / 64.0).ceil() * 64.0
	now = hash([now, sharp, need])
	if now == _seen and _owed <= 0:
		return
	if now != _seen:
		_owed = maxi(_owed, 2)
	_seen = now
	_owed -= 1
	_view.size_2d_override = Vector2i(need)
	_view.size = Vector2i((need * sharp).ceil())
	_what.size = _what.get_combined_minimum_size()
	_pic.size = need
	if rightward:
		_what.position.x = need.x - _what.size.x
	custom_minimum_size = need
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## For things that change without a word changing.
func again(times := 8) -> void:
	_owed = times


## One number for all that can be seen in here.
func _mark(c: Node, sum: int) -> int:
	var item := c as CanvasItem
	if item and not item.visible:
		return hash(sum)
	if c is Label:
		sum = hash([sum, c.text])
	elif c is ProgressBar:
		sum = hash([sum, int(c.value * 60.0)])
	if item:
		sum = hash([sum, int(item.modulate.a * 12.0)])
	for k in c.get_children():
		sum = _mark(k, sum)
	return sum
