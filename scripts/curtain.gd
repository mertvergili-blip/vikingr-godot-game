extends CanvasLayer

## Black curtain over everything: scene changes, sleep and told passages.

signal _skipped()

var _black := ColorRect.new()
var _text := UI.label("", 30)
var _hint := UI.label("Geçmek için tıkla", 16, UI.MUTED)
var _telling := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black.color = Color(0.015, 0.012, 0.01)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	_black.visible = false
	add_child(_black)
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.offset_left = 160
	_text.offset_right = -160
	_black.add_child(_text)
	_black.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 36)
	_hint.visible = false


func is_closed() -> bool:
	return _black.visible


func close(time := 0.6) -> void:
	_text.text = ""
	_black.visible = true
	await create_tween().tween_property(_black, "modulate:a", 1.0, time).finished


func open(time := 1.0) -> void:
	_text.text = ""
	await create_tween().tween_property(_black, "modulate:a", 0.0, time).finished
	_black.visible = false


## Shows lines one after another on the closed curtain.
func tell(lines: Array) -> void:
	_telling = true
	_hint.visible = true
	for line: String in lines:
		_text.text = Story.fill(line)
		_text.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_text, "modulate:a", 1.0, 0.7)
		tw.tween_interval(1.4 + line.length() * 0.035)
		tw.tween_property(_text, "modulate:a", 0.0, 0.5)
		tw.tween_callback(_skipped.emit)
		await _skipped
		tw.kill()
	_telling = false
	_hint.visible = false
	_text.text = ""
	_text.modulate.a = 1.0


func _input(event: InputEvent) -> void:
	if not _black.visible:
		return
	if _telling and event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch):
		_skipped.emit()
	if not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
