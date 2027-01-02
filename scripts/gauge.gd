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


## One average for each place, so a slow corner can be told from a slow phone.
var _sums := {}


func _note(rate: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or get_tree().paused:
		return
	var at := player.global_position
	var where := "Sefer" if Journey.away() else "Ev içi" if at.y > 90.0 or at.y < -40.0 else "Meydan" if Vector2(at.x, at.z).length() < 26.0 else "Köy" if Vector2(at.x, at.z).length() < 70.0 else "Kır"
	if Sound.battle:
		where += " (dövüş)"
	var s: Array = _sums.get(where, [0.0, 0, 999.0])
	_sums[where] = [s[0] + rate, s[1] + 1, minf(s[2], rate)]


## What to read out after playing a while.
func report() -> String:
	var rows: Array[String] = []
	for where: String in _sums:
		var s: Array = _sums[where]
		rows.append("%s: ortalama %d, en düşük %d" % [where, roundi(s[0] / s[1]), roundi(s[2])])
	return "\n".join(rows)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_frames += 1
	_worst = maxf(_worst, delta)
	if _time < 1.0:
		return
	_note(_frames / _time)
	text = "%d kare/sn  ·  en uzun %d ms  ·  netlik %%%d" % [roundi(_frames / _time), roundi(_worst * 1000.0), roundi(get_viewport().scaling_3d_scale * 100.0)]
	_time = 0.0
	_frames = 0
	_worst = 0.0
