class_name ServicePanel
extends PanelContainer

## Window for dealing with a villager. The villager supplies the rows; they
## are rebuilt after every deal so prices and limits stay current.
##
## Row: {icon, title, detail, buttons: [[text, enabled, Callable], ...]}

signal closed()

var _npc: Node
var _name := UI.label("", 26, UI.GOLD, true)
var _role := UI.label("", 17, UI.MUTED)
var _text := UI.label("", 20)
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()


func _ready() -> void:
	add_to_group("service_panel")
	add_theme_stylebox_override("panel", UI.carved())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_role.size_flags_vertical = Control.SIZE_SHRINK_END
	_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name)
	head.add_child(_role)
	var close_button := UI.small_button("Kapat", 110)
	close_button.pressed.connect(close)
	head.add_child(close_button)
	v.add_child(head)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 660
	v.add_child(_text)
	_rows.add_theme_constant_override("separation", 4)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_rows)
	v.add_child(_scroll)
	visible = false


func open(npc: Node) -> void:
	_npc = npc
	_name.text = npc.npc_name
	_role.text = npc.npc_title
	_refresh()
	visible = true
	if not npc is RaidPlan and not npc is Kitchen:
		Sound.say(npc.npc_name, "greet", null, -5.0)


func close() -> void:
	if not visible:
		return
	visible = false
	_npc.panel_closed()
	closed.emit()


func _refresh() -> void:
	_text.text = _npc.panel_text()
	UI.clear(_rows)
	for row: Dictionary in _npc.services():
		_rows.add_child(_make_row(row))
	# Long lists scroll instead of running off a phone screen.
	_scroll.custom_minimum_size = Vector2(660, minf(_rows.get_combined_minimum_size().y, 330.0))


func _make_row(row: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel(0.45, 4))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	card.add_child(h)
	if row["icon"] != "":
		h.add_child(UI.icon(row["icon"], 32))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UI.label(row["title"], 19))
	if row["detail"] != "":
		v.add_child(UI.label(row["detail"], 16, UI.MUTED))
	h.add_child(v)
	for b: Array in row["buttons"]:
		var button := UI.small_button(b[0])
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = not b[1]
		button.modulate.a = 1.0 if b[1] else 0.45
		button.pressed.connect(func() -> void:
			b[2].call()
			_refresh.call_deferred())
		h.add_child(button)
	return card
