extends CanvasLayer

## Title screen and pause menu. Owns mouse capture.

enum Mode { TITLE, PLAYING, PAUSED, PANEL }

const SETTINGS := "user://settings.cfg"

var mode := Mode.TITLE
var _shade := ColorRect.new()
var _box: VBoxContainer
var _orbit := Camera3D.new()
var _angle := 2.45
var _was_locked := false
var _saved := false
var _maker: HeroMaker
var _touch := false
var _sensitivity := 1.0
var _invert := false
var _gauge := false
var _music := 0.8
var _effects := 0.9
## Day (unix) of the last backup, and the page's own window for it.
var _kept := 0

var _calm := false
var _page: JavaScriptObject
var _on_code: JavaScriptObject


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu")
	_touch = UI.touch()
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		_sensitivity = cfg.get_value("controls", "sensitivity", 1.0)
		_invert = cfg.get_value("controls", "invert_y", false)
		_gauge = cfg.get_value("controls", "gauge", false)
		_music = cfg.get_value("audio", "music", 0.8)
		Blood.shown = cfg.get_value("view", "blood", true)
		_effects = cfg.get_value("audio", "effects", 0.9)
		_kept = cfg.get_value("save", "kept", 0)
		Hero.shaking = cfg.get_value("view", "shaking", 1.0)
		_calm = cfg.get_value("view", "calm", false)
		SaveGame.slot = clampi(int(cfg.get_value("save", "slot", 0)), 0, SaveGame.SLOTS - 1)
	Engine.max_fps = 30 if _calm else 0
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("vikingr")
	Sound.set_volume("Music", _music)
	Sound.set_volume("Effects", _effects)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	add_child(_orbit)
	_orbit.far = 900.0
	_orbit.fov = 55.0
	if Journey.arriving == "":
		_open.call_deferred(Mode.TITLE)
	else:
		_play.call_deferred()


func _player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _open(to: Mode) -> void:
	mode = to
	var title := to == Mode.TITLE
	if to == Mode.PAUSED:
		_saved = SaveGame.save()
	get_tree().paused = to == Mode.PAUSED
	_player().set_enabled(false)
	get_tree().call_group("hud", "set_playing", false)
	get_tree().call_group("touch_controls", "set_playing", false)
	Input.emulate_mouse_from_touch = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if title:
		_orbit.make_current()
	_build(title)


func _play() -> void:
	get_tree().paused = false
	_shade.visible = false
	if _box:
		_box.queue_free()
	_box = null
	_player().camera.make_current()
	_apply_settings()
	get_tree().call_group("hud", "set_playing", true)
	_take_control()


## A villager's window needs the pointer; the world keeps running behind it.
func open_panel() -> void:
	mode = Mode.PANEL
	_player().set_enabled(false)
	get_tree().call_group("touch_controls", "set_playing", false)
	Input.emulate_mouse_from_touch = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_panel() -> void:
	if mode == Mode.PANEL:
		_take_control()


## After a scene that hid the touch controls.
func resume_control() -> void:
	if mode == Mode.PLAYING:
		_take_control()


func _take_control() -> void:
	mode = Mode.PLAYING
	_player().set_enabled(true)
	get_tree().call_group("hud", "set_playing", true)
	get_tree().call_group("touch_controls", "set_playing", _touch)
	_was_locked = false
	# Otherwise every look-drag would also count as a left click (interact).
	Input.emulate_mouse_from_touch = not _touch
	if not _touch:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _apply_settings() -> void:
	_player().sensitivity = 0.0028 * _sensitivity
	_player().invert_y = _invert
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "sensitivity", _sensitivity)
	cfg.set_value("controls", "invert_y", _invert)
	cfg.set_value("controls", "gauge", _gauge)
	get_tree().call_group("gauge", "show_speed", _gauge)
	cfg.set_value("audio", "music", _music)
	cfg.set_value("view", "blood", Blood.shown)
	cfg.set_value("audio", "effects", _effects)
	cfg.set_value("save", "kept", _kept)
	cfg.set_value("save", "slot", SaveGame.slot)
	cfg.set_value("view", "shaking", Hero.shaking)
	cfg.set_value("view", "calm", _calm)
	cfg.save(SETTINGS)


func _continue_saved() -> void:
	if SaveGame.lacks_hero():
		# Saved before the hero had a name.
		_make_hero(func() -> void:
			SaveGame.continue_saved(true)
			_play())
		return
	SaveGame.continue_saved()
	_play()


func _start_new() -> void:
	Hero.reset()
	_make_hero(func() -> void:
		SaveGame.start_new()
		get_tree().call_group("life", "begin_story")
		_play())


func _make_hero(then: Callable) -> void:
	_box.queue_free()
	_box = null
	_shade.visible = false
	var at: Vector3 = _player().global_position
	_orbit.look_at_from_position(at + Vector3(1.15, 1.45, -3.3), at + Vector3(1.15, 1.0, 0))
	_maker = HeroMaker.new()
	add_child(_maker)
	_maker.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 40)
	_maker.grow_vertical = Control.GROW_DIRECTION_BOTH
	_maker.done.connect(func() -> void:
		_maker.queue_free()
		_maker = null
		then.call())


## Starting over erases the save, so the button asks once more first.
func _confirm_new(button: Button) -> void:
	if button.has_meta("asked"):
		_start_new()
		return
	button.set_meta("asked", true)
	button.text = "Kayıt silinsin mi?"


func _build(title: bool) -> void:
	_shade.visible = true
	_shade.color = Color(0.02, 0.02, 0.03, 0.30 if title else 0.6)
	if _box:
		_box.queue_free()
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_box)
	if title:
		_box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		_box.offset_left = 84
		_box.add_child(UI.label("VIKINGR", 88, UI.TEXT, true))
		_box.add_child(UI.label("Reisliğe giden yol", 26, UI.GOLD))
		_box.add_child(_gap(18))
	else:
		_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_box.grow_vertical = Control.GROW_DIRECTION_BOTH
		var l := UI.label("Duraklatıldı", 40, UI.TEXT, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(l)
	var side := Control.SIZE_SHRINK_BEGIN if title else Control.SIZE_SHRINK_CENTER
	var saved := title and SaveGame.has_save()
	var play := UI.button("Oyuna başla" if title and not saved else "Devam et", true)
	play.size_flags_horizontal = side
	play.pressed.connect(_play if not title else (_continue_saved if saved else _start_new))
	_box.add_child(play)
	if saved:
		var fresh := UI.button("Yeni oyun")
		fresh.size_flags_horizontal = side
		fresh.pressed.connect(_confirm_new.bind(fresh))
		_box.add_child(fresh)
	if title:
		_box.add_child(_slots())
	if _page:
		_box.add_child(_backup_row(title, saved, side))
	var note := ""
	if not OS.is_userfs_persistent():
		note = "Bu tarayıcı kayda izin vermiyor; ilerlemen sayfa kapanınca silinir."
	elif not title and Journey.away():
		note = "Sefer sürerken kayıt alınmaz. Çıkarsan yelken açtığın ana dönersin."
	elif not title:
		note = "İlerlemen kaydedildi" if _saved else "Kaydedilemedi"
	if note != "":
		var l := UI.label(note, 17, UI.GOLD)
		l.size_flags_horizontal = side
		_box.add_child(l)
	_box.add_child(_controls_card(title))
	play.grab_focus()


## Safari may clear what a site has stored after a week without a visit, so the
## save can be taken out of the browser and put back.
func _backup_row(title: bool, saved: bool, side: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_horizontal = side
	if saved or not title:
		var days := (int(Time.get_unix_time_from_system()) - _kept) / 86400
		var keep := UI.button("Kaydını yedekle" + ("" if days < 3 else "  (hiç yedeğin yok)" if _kept == 0 else "  (son yedek %d gün önce)" % days))
		keep.pressed.connect(func() -> void:
			_page.backup(SaveGame.to_code())
			_kept = int(Time.get_unix_time_from_system())
			keep.text = "Kaydını yedekle"
			_apply_settings())
		row.add_child(keep)
	if title:
		var back := UI.button("Yedeği geri yükle")
		back.pressed.connect(func() -> void:
			_on_code = JavaScriptBridge.create_callback(_put_back)
			_page.restore(_on_code))
		row.add_child(back)
	return row


## Three lives side by side; the lit one is played.
func _slots() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for i in SaveGame.SLOTS:
		var who := SaveGame.who(i)
		var b := _small("%d  ·  %s" % [i + 1, who if who != "" else "boş"], func() -> String:
			SaveGame.slot = i
			_apply_settings()
			_build.call_deferred(true)
			return "")
		b.modulate = Color.WHITE if i == SaveGame.slot else Color(1, 1, 1, 0.5)
		row.add_child(b)
	return row


## A small button that changes something and then says how it stands.
func _small(text: String, change: Callable) -> Button:
	var b := UI.button(text)
	b.custom_minimum_size = Vector2(130, 44 if _touch else 34)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func() -> void:
		var now: String = change.call()
		if now != "":
			b.text = now)
	return b


func _level_text() -> String:
	return "Zorluk: " + ["Kolay", "Normal", "Sert"][Hero.level()]


func _shake_text() -> String:
	return "Sarsıntı: " + ("Açık" if Hero.shaking > 0.0 else "Kapalı")


func _calm_text() -> String:
	return "Pil dostu: " + ("Açık" if _calm else "Kapalı")


func _put_back(args: Array) -> void:
	if not SaveGame.from_code(str(args[0])):
		_page.say("Bu kod okunamadı. Tamamını yapıştırdığından emin ol.")
		return
	_page.shut()
	_build(true)


func _slider(text: String, from: float, to: float, value: float, changed: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := UI.label(text, 18)
	l.custom_minimum_size.x = 168
	row.add_child(l)
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(220, 26)
	slider.value_changed.connect(changed)
	row.add_child(slider)
	return row


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _controls_card(title: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel(0.66, 16))
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if title else Control.SIZE_SHRINK_CENTER
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	if _touch:
		v.add_child(UI.label("Sol taraf: yürü, halkanın dışına it: koş   ·   Sağ taraf: etrafa bak", 18))
	else:
		for row: Array in [[["W", "A", "S", "D"], "Yürü"], [["Shift", "Boşluk"], "Koş, zıpla"], [["E"], "Konuş, kullan (ağaçta basılı tut)"], [["Fare"], "Etrafa bak, tekerlekle yakınlaş"], [["Tab"], "Heybe ve saga"], [["C"], "Eğil, sessizce yürü"], [["Sağ tık"], "Yayı ger, bırakınca at"], [["Sol tık"], "Vur, basılı tut: ağır vuruş (sağ tık: korun, Boşluk: yuvarlan)"], [["V"], "Şahini gönder, geri çağır"], [["Esc"], "Duraklat"]]:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 5)
			var keys := HBoxContainer.new()
			keys.custom_minimum_size.x = 168
			for k: String in row[0]:
				keys.add_child(UI.keycap(k))
			h.add_child(keys)
			h.add_child(UI.label(row[1], 18))
			v.add_child(h)
	if not title:
		v.add_child(_slider("Müzik", 0.0, 1.0, _music, func(x: float) -> void:
			_music = x
			Sound.set_volume("Music", x)))
		v.add_child(_slider("Efektler", 0.0, 1.0, _effects, func(x: float) -> void:
			_effects = x
			Sound.set_volume("Effects", x)
			Sound.play("click", -6.0)))
		v.add_child(_slider("Bakış hassasiyeti", 0.3, 2.5, _sensitivity, func(x: float) -> void: _sensitivity = x))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		var inv_label := UI.label("Dikey bakış", 18)
		inv_label.custom_minimum_size.x = 168
		r.add_child(inv_label)
		var inv := UI.button("Ters" if _invert else "Normal")
		inv.custom_minimum_size = Vector2(130, 34)
		inv.add_theme_font_size_override("font_size", 15)
		inv.pressed.connect(func() -> void:
			_invert = not _invert
			inv.text = "Ters" if _invert else "Normal")
		r.add_child(inv)
		var speed := UI.button("Hız göstergesi: " + ("Açık" if _gauge else "Kapalı"))
		speed.custom_minimum_size = Vector2(190, 34)
		speed.add_theme_font_size_override("font_size", 15)
		speed.pressed.connect(func() -> void:
			_gauge = not _gauge
			speed.text = "Hız göstergesi: " + ("Açık" if _gauge else "Kapalı"))
		r.add_child(speed)
		v.add_child(r)
		var blood := UI.button(_blood_text())
		blood.custom_minimum_size = Vector2(130, 34)
		blood.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		blood.add_theme_font_size_override("font_size", 15)
		blood.pressed.connect(func() -> void:
			Blood.shown = not Blood.shown
			blood.text = _blood_text()
			if not Blood.shown:
				Blood.clear(self)
				_player().wipe())
		r.add_child(blood)
		var more := HBoxContainer.new()
		more.add_theme_constant_override("separation", 12)
		more.add_child(_small(_level_text(), func() -> String:
			Hero.flags["level"] = (Hero.level() + 1) % 3
			SaveGame.request()
			return _level_text()))
		more.add_child(_small(_shake_text(), func() -> String:
			Hero.shaking = 0.0 if Hero.shaking > 0.0 else 1.0
			return _shake_text()))
		more.add_child(_small(_calm_text(), func() -> String:
			_calm = not _calm
			Engine.max_fps = 30 if _calm else 0
			return _calm_text()))
		v.add_child(more)
		var speeds := _speed_report() if _gauge else ""
		if speeds != "":
			v.add_child(UI.label(speeds, 17, UI.GOLD))
	return card


func _speed_report() -> String:
	var g := get_tree().get_first_node_in_group("gauge")
	return g.report() if g else ""


func _blood_text() -> String:
	return "Kan: açık" if Blood.shown else "Kan: kapalı"


func _process(delta: float) -> void:
	if mode == Mode.TITLE and _maker == null:
		_angle += delta * 0.025
		var c := Vector3(0, 3.4, -3)
		_orbit.look_at_from_position(c + Vector3(sin(_angle) * 27.0, 8.5, cos(_angle) * 27.0) * 1.0, c + Vector3(0, 0.5, 0))
	elif mode == Mode.PLAYING and not _touch and not Curtain.is_closed():
		# Browsers release the pointer on Esc without telling the game.
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_was_locked = true
		elif _was_locked:
			_open(Mode.PAUSED)


func _unhandled_input(event: InputEvent) -> void:
	# Browsers may refuse to lock the pointer until the next click.
	if mode == Mode.PLAYING and not _touch and event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if mode == Mode.PANEL:
		if event.is_action_pressed("pause") or event.is_action_pressed("book") or (event is InputEventKey and event.is_action_pressed("interact")):
			get_tree().call_group("hud", "close_panel")
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("book") and mode == Mode.PLAYING:
		get_tree().call_group("hud", "open_book")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		if mode == Mode.PLAYING:
			_open(Mode.PAUSED)
		elif mode == Mode.PAUSED:
			_play()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.PLAYING and OS.has_feature("web"):
		_open(Mode.PAUSED)
