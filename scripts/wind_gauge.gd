class_name WindGauge
extends Control

## Where the wind blows from and where the yard stands. Haul until the yard
## lies in the green; in a storm the same pull takes the sail in.

const R := 92.0
const SPAN := 1.15

var wind := 0.0
var yard := 0.0
var reefing := false
var reef := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_CENTER_BOTTOM)
	offset_left = -R
	offset_right = R
	offset_top = -R - 44.0
	offset_bottom = -20.0


func show_state(at_wind: float, at_yard: float, in_storm: bool, done: float) -> void:
	if absf(at_wind - wind) + absf(at_yard - yard) + absf(done - reef) < 0.004 and in_storm == reefing:
		return
	wind = at_wind
	yard = at_yard
	reefing = in_storm
	reef = done
	queue_redraw()


func _draw() -> void:
	var c := Vector2(R, R + 8.0)
	var font: Font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	if reefing:
		draw_arc(c, R - 14.0, -PI * 0.5 - SPAN, -PI * 0.5 + SPAN, 40, Color(0, 0, 0, 0.55), 20.0, true)
		if reef > 0.0:
			draw_arc(c, R - 14.0, -PI * 0.5 - SPAN, -PI * 0.5 - SPAN + SPAN * 2.0 * reef, 40, UI.GOLD, 13.0, true)
		_word(font, c + Vector2(0, -24), "Yelkeni topla" if reef < 1.0 else "Yelken toplandı", UI.TEXT)
		return
	draw_arc(c, R - 14.0, -PI * 0.5 - SPAN, -PI * 0.5 + SPAN, 40, Color(0, 0, 0, 0.55), 20.0, true)
	var mid := -PI * 0.5 + wind * SPAN
	draw_arc(c, R - 14.0, maxf(mid - 0.26, -PI * 0.5 - SPAN), minf(mid + 0.26, -PI * 0.5 + SPAN), 16, Color(0.42, 0.68, 0.34, 0.95), 14.0, true)
	var at := Vector2.from_angle(-PI * 0.5 + yard * SPAN)
	draw_line(c + at * 26.0, c + at * (R - 3.0), Color(0, 0, 0, 0.6), 8.0, true)
	draw_line(c + at * 26.0, c + at * (R - 3.0), UI.GOLD, 4.0, true)
	draw_circle(c + at * (R - 3.0), 6.0, UI.GOLD)
	var good := absf(wind - yard) * SPAN < 0.26
	_word(font, c + Vector2(0, 4), "Yelken dolu" if good else "Yelkeni çek", Color(0.66, 0.86, 0.55) if good else UI.TEXT)


func _word(font: Font, at: Vector2, text: String, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string_outline(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0, 0, 0, 0.7))
	draw_string(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)
