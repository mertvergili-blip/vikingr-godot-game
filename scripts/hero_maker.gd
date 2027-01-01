class_name HeroMaker
extends PanelContainer

## Who are you? Name, father, looks and what was learned at home.

signal done()

const NAMES := {false: ["Eirik", "Leif", "Sigurd", "Ivar", "Torsten", "Ragnar"], true: ["Astrid", "Sigrid", "Ylva", "Thora", "Ragnhild", "Gudrun"]}
const FATHERS := ["Halfdan", "Orm", "Gunnar", "Ketil", "Hakon"]
const LESSONS := [["Sözünde durmayı", "honor"], ["İzlemeyi", "cunning"], ["Vurmayı", "might"]]

var _v := VBoxContainer.new()
var _name := LineEdit.new()
var _full := UI.label("", 19, UI.GOLD)
var _lesson := 0
var _typed := false


func _ready() -> void:
	add_theme_stylebox_override("panel", UI.carved())
	_v.add_theme_constant_override("separation", 6)
	add_child(_v)
	_v.add_child(UI.label("Sen kimsin?", 34, UI.GOLD, true))
	_v.add_child(_full)
	_name.text = Hero.hero_name
	_name.max_length = 14
	_name.custom_minimum_size = Vector2(200, 42)
	_name.add_theme_font_size_override("font_size", 22)
	_name.add_theme_stylebox_override("normal", UI.panel(0.6, 8))
	_name.add_theme_stylebox_override("focus", UI.panel(0.8, 8))
	_name.text_changed.connect(func(t: String) -> void:
		_typed = true
		Hero.hero_name = t.strip_edges() if t.strip_edges() != "" else NAMES[Hero.woman][0]
		_update())
	_row("Adın", [_name, _button("Başka ad", _next_name), _button("Başka baba", _next_father)])
	_row("Bedenin", [_button("Erkek", _body.bind(false)), _button("Kadın", _body.bind(true))])
	_row("Saçın", Hero.HAIR.map(func(c: Color) -> Control: return _swatch(c, "hair", Hero.HAIR.find(c))))
	_row("Kesimin", ["Kısa", "Kazınmış", "Uzun"].map(func(t: String) -> Control: return _button(t, Hero.set.bind("cut", ["Kısa", "Kazınmış", "Uzun"].find(t)))))
	_row("Giysin", Hero.CLOTH.map(func(c: Color) -> Control: return _swatch(c.lightened(0.15), "cloth", Hero.CLOTH.find(c))))
	_v.add_child(UI.label("Baban sana en çok neyi öğretti?", 19))
	var group := ButtonGroup.new()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for i in LESSONS.size():
		var b := UI.small_button(LESSONS[i][0], 158)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		b.pressed.connect(func() -> void: _lesson = i)
		h.add_child(b)
	_v.add_child(h)
	var go := UI.button("Hikâyene başla", true)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func() -> void:
		Hero.set(LESSONS[_lesson][1], int(Hero.get(LESSONS[_lesson][1])) + 1)
		done.emit())
	_v.add_child(go)
	_update()


func _row(text: String, items: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UI.label(text, 20)
	l.custom_minimum_size.x = 104
	h.add_child(l)
	for i: Control in items:
		h.add_child(i)
	_v.add_child(h)


func _button(text: String, action: Callable) -> Button:
	var b := UI.small_button(text, 132)
	b.pressed.connect(func() -> void:
		action.call()
		_update())
	return b


func _swatch(color: Color, what: String, index: int) -> Button:
	var b := UI.small_button("", 52)
	var s := UI.panel(1.0, 2)
	s.bg_color = color
	s.border_color = Color(UI.GOLD, 0.6)
	b.add_theme_stylebox_override("normal", s)
	var on: StyleBoxFlat = s.duplicate()
	on.set_border_width_all(3)
	on.border_color = Color.WHITE
	b.add_theme_stylebox_override("hover", on)
	b.add_theme_stylebox_override("pressed", on)
	b.pressed.connect(func() -> void:
		Hero.set(what, index)
		_update())
	return b


func _next_name() -> void:
	var list: Array = NAMES[Hero.woman]
	Hero.hero_name = list[(list.find(Hero.hero_name) + 1) % list.size()]
	_name.text = Hero.hero_name
	_typed = false


func _next_father() -> void:
	Hero.father = FATHERS[(FATHERS.find(Hero.father) + 1) % FATHERS.size()]


func _body(woman: bool) -> void:
	if Hero.woman == woman:
		return
	Hero.woman = woman
	Hero.cut = 2 if woman else 1
	if not _typed:
		Hero.hero_name = NAMES[woman][0]
		_name.text = Hero.hero_name


func _update() -> void:
	_full.text = Hero.full_name()
	get_tree().call_group("player", "dress")
