extends Label

## Pictures a second, for whoever wants to know how smoothly the game runs.

var _time := 0.0
var _frames := 0
var _worst := 0.0


func _ready() -> void:
	add_to_group("gauge")
	visible = false
	add_theme_font_size_override("font_size", 18)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_theme_constant_override("outline_size", 4)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	position += Vector2(250, -30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_speed(on: bool) -> void:
	visible = on


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_frames += 1
	_worst = maxf(_worst, delta)
	if _time < 1.0:
		return
	text = "%d kare/sn  ·  en uzun %d ms  ·  netlik %%%d" % [roundi(_frames / _time), roundi(_worst * 1000.0), roundi(get_viewport().scaling_3d_scale * 100.0)]
	_time = 0.0
	_frames = 0
	_worst = 0.0
