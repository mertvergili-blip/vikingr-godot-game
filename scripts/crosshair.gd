class_name Crosshair
extends Control

## The bow's sight: a ring that closes as the string comes back.

var _raised := 0.0
var _drawn := 0.0
var _arrows := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_aim(raised: float, drawn: float, arrows: int) -> void:
	if raised <= 0.0 and _raised <= 0.0:
		return
	_raised = raised
	_drawn = drawn
	_arrows = arrows
	queue_redraw()


func _draw() -> void:
	if _raised <= 0.0:
		return
	var c := size * 0.5
	var ready := _drawn >= 1.0
	var ink := Color(UI.GOLD if ready else UI.TEXT, 0.9 * _raised)
	var shade := Color(0, 0, 0, 0.45 * _raised)
	var r := lerpf(46.0, 13.0, _drawn)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		draw_arc(c, r, a - 0.5, a + 0.5, 12, shade, 5.0, true)
		draw_arc(c, r, a - 0.5, a + 0.5, 12, ink, 2.5, true)
	draw_circle(c, 3.6, shade)
	draw_circle(c, 2.2, ink)
	var font: Font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	var text := "%d ok" % _arrows
	var at := c + Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x * 0.5, 78)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, shade)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
