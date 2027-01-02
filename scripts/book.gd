class_name Book
extends Control

## The hero's parchment: satchel, saga and self.

signal closed()

const TABS := {"bag": "Heybe", "saga": "Saga", "way": "Yol", "folk": "Köy", "self": "Ben"}
const TOOL_NAMES := {"axe": ["Babanın baltası", "Keskin balta", "Usta baltası"], "sickle": ["", "Demir orak"], "hook": ["", "Çift kanca"], "boots": ["", "Yumuşak çizme"]}

var _tab := "bag"
var _page := PanelContainer.new()
var _body := VBoxContainer.new()
var _tabs := HBoxContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	center.add_child(v)
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 6)
	v.add_child(_tabs)
	_page.add_theme_stylebox_override("panel", UI.parchment())
	_page.custom_minimum_size = Vector2(760, 470 if UI.touch() else 520)
	v.add_child(_page)
	_body.add_theme_constant_override("separation", 8)
	_page.add_child(_body)


func open(tab := "") -> void:
	if tab != "":
		_tab = tab
	visible = true
	Sound.play("page", -4.0)
	_refresh()


func close() -> void:
	if visible:
		visible = false
		Sound.play("page", -8.0)
		closed.emit()


func _turn(tab: String) -> void:
	_tab = tab
	Sound.play("page", -6.0)
	_refresh()


func _refresh() -> void:
	UI.clear(_tabs)
	for t: String in TABS:
		var b := UI.small_button(TABS[t], 112)
		b.add_theme_stylebox_override("normal", UI.button("", t == _tab).get_theme_stylebox("normal"))
		b.pressed.connect(_turn.bind(t))
		_tabs.add_child(b)
	var x := UI.small_button("Kapat", 110)
	x.pressed.connect(close)
	_tabs.add_child(x)
	UI.clear(_body)
	match _tab:
		"bag": _bag()
		"saga": _saga()
		"folk": _folk()
		"self": _self()
		"way": _way()


func _heading(text: String, sub: String) -> void:
	_body.add_child(UI.ink(text, 32, UI.RUST, true))
	if sub != "":
		_body.add_child(UI.ink(sub, 18, UI.INK_SOFT))
	_body.add_child(UI.divider(660))


func _bag() -> void:
	_heading("Heybe", _hunger())
	var v := _scroller()
	if Kitchen.inside() != "":
		v.add_child(_wrapped(Kitchen.inside(), 19, Color(0.20, 0.36, 0.14)))
	for l: String in Wounds.lines():
		v.add_child(_wrapped(l, 19, UI.RUST))
	if Wounds.open():
		var wrap := UI.small_button("Yaranı sar  (1 yün)", 300)
		wrap.disabled = Inventory.get_amount("wool") < 1
		wrap.pressed.connect(func() -> void:
			Wounds.bind()
			Sound.play("harvest", -10.0)
			get_tree().call_group("player", "show_wounds")
			_refresh.call_deferred())
		v.add_child(wrap)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for res: String in Interactable.hud(self).NAMES:
		var n: int = Inventory.get_amount(res)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		h.custom_minimum_size = Vector2(312, 52)
		h.add_child(UI.icon(res, 46))
		var l := UI.ink("%s  ×%d%s" % [Interactable.hud(self).NAMES[res], n, "  (%d iyi)" % Craft.fine(res) if Craft.fine(res) > 0 else ""], 22)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.modulate.a = 1.0 if n > 0 else 0.45
		if Hero.MEALS.has(res) and n > 0:
			var b := UI.small_button("İç" if res == "milk" else "Ye", 72)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(func() -> void:
				if res in ["meat", "fish"] and not Journey.away():
					close()
					Interactable.hud(self).toast("Çiğ yenmez. Köy ateşinde ya da evdeki ocakta kızart")
					return
				Hero.eat(res)
				_refresh.call_deferred())
			h.add_child(b)
		grid.add_child(h)
	var gear: Array[String] = []
	for t: String in TOOL_NAMES:
		var level: int = Perks.tools[t]
		if TOOL_NAMES[t][level] != "":
			gear.append(TOOL_NAMES[t][level])
	if Forge.axe() != "":
		gear.append(Craft.named("axe", Forge.weapon_name()))
	if Hero.shield:
		gear.append("%s%s kalkan%s" % [Craft.MADE[Craft.quality("shield")] + " " if Craft.quality("shield") > 0 else "", Forge.COLORS[Hero.flags.get("shield_color", "red")][0], ", demir çemberli" if Forge.rimmed() else ""])
	if Hero.sword:
		gear.append(Craft.named("sword", "Kılıç"))
	if Hero.bow:
		gear.append("Babanın yayı, %d ok" % Hero.arrows)
	if Hero.has("ring_found") and not Hero.has("ring_returned"):
		gear.append("Torvald'ın gümüş halkası")
	v.add_child(UI.divider(660))
	v.add_child(_wrapped("Üzerinde: " + ", ".join(gear), 20))
	if Hero.sword:
		var b := UI.small_button("Dövüşte: %s. Değiştir" % ("kılıç" if Forge.wields_sword() else Forge.weapon_name().to_lower()), 420)
		b.pressed.connect(func() -> void:
			Forge.swap()
			_refresh.call_deferred())
		v.add_child(b)


func _hunger() -> String:
	if Hero.food < 15.0:
		return "Karnın boş. Sıcak bir yemek günü değiştirir."
	if Hero.food < 45.0:
		return "Karnın gurulduyor."
	return "Tok ve hazırsın."


func _wrapped(text: String, font: int, color := UI.INK) -> Label:
	var l := UI.ink(text, font, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 660
	return l


func _saga() -> void:
	_heading("%s sagası" % Hero.hero_name, "%s. %s." % [Hero.full_name(), GameClock.date()])
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(668, 305 if UI.touch() else 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	if Hero.saga.is_empty():
		v.add_child(UI.ink("Henüz yazılacak bir şey yapmadın.", 21, UI.INK_SOFT))
	for e: Array in Hero.saga:
		var h := HBoxContainer.new()
		var d := UI.ink("%d. yıl\n%s" % [GameClock.year(e[0]), GameClock.SEASONS[GameClock.season(e[0])]], 15, UI.RUST, true)
		d.custom_minimum_size.x = 104
		d.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(d)
		var l := _wrapped(e[1], 21)
		l.custom_minimum_size.x = 540
		h.add_child(l)
		v.add_child(h)
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = 100000


func _folk() -> void:
	_heading("Köy", "%s Ambarda %d yiyecek, %d odun var." % [HighSeat.temper_word() + ". " + Allies.standing() if Hero.has("chief") else "Kim seni nasıl biliyor.", Folk.food, Folk.wood])
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(668, 305 if UI.touch() else 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	scroll.add_child(v)
	for who: String in Folk.everyone():
		var h := HBoxContainer.new()
		var left := VBoxContainer.new()
		left.custom_minimum_size.x = 176
		left.add_theme_constant_override("separation", -3)
		left.add_child(UI.ink(Folk.label(who), 21, UI.INK, true))
		var mood := Folk.mood(who)
		var good := mood in ["Dost", "Yakın"]
		left.add_child(UI.ink("%s, %d yaşında%s" % [mood, Folk.age(who), ", hasta" if Folk.is_ill(who) else ""], 17, Color(0.20, 0.36, 0.14) if good else UI.RUST if mood in ["Soğuk", "Küskün"] else UI.INK_SOFT))
		h.add_child(left)
		var right := VBoxContainer.new()
		right.add_theme_constant_override("separation", -2)
		var known := Folk.known(who)
		if known.is_empty():
			known = [["Seni daha tanımıyor.", true, 0]]
		for m: Array in known.slice(0, 2):
			var l := _wrapped(m[0], 18, UI.INK if m[1] else UI.RUST)
			l.custom_minimum_size.x = 470
			right.add_child(l)
		h.add_child(right)
		v.add_child(h)
		v.add_child(UI.divider(600))
	for who: String in Folk.dead:
		v.add_child(UI.ink("%s, %d yaşında öldü" % [Folk.label(who), Folk.dead[who][1]], 18, UI.INK_SOFT))


func _self() -> void:
	_heading(Hero.full_name(), "%s, %d yaşında" % [Fame.get_title() + (", " + Calling.title() if Calling.title() != "" else ""), Folk.hero_age()])
	_meter("Şöhretin", float(Fame.player_fame), Fame.next_goal(), Color(0.62, 0.42, 0.13))
	if Uprising.fate() == "":
		_meter("Steinar'ın şöhreti", Fame.steinar_fame, Fame.next_goal(), UI.RUST)
	_body.add_child(UI.divider(660))
	for row: Array in [["Onur", Hero.honor, "Sözünde durmak, güçsüzü korumak"], ["Kurnazlık", Hero.cunning, "Başkasının görmediğini görmek"], ["Cesaret", Hero.might, "Her cesaret puanı vuruşunu güçlendirir"]]:
		var h := HBoxContainer.new()
		var n := UI.ink(row[0], 22)
		n.custom_minimum_size.x = 130
		h.add_child(n)
		var c := UI.ink(str(row[1]), 26, UI.RUST, true)
		c.custom_minimum_size.x = 60
		h.add_child(c)
		h.add_child(UI.ink(row[2], 18, UI.INK_SOFT))
		_body.add_child(h)
	_body.add_child(UI.divider(660))
	var say := "Köy seni henüz tanımıyor."
	if Hero.honor >= 5:
		say = "Köyde adın saygıyla anılıyor."
	elif Hero.honor <= -2:
		say = "Arkandan fısıldaşıyorlar. İyi şeyler değil."
	elif Hero.raids > 0:
		say = "Batıya gidip dönen biri olarak tanınıyorsun."
	_body.add_child(_wrapped(say, 21))
	if not Wounds.scars().is_empty():
		_body.add_child(_wrapped("Üzerinde %d yara izi var." % Wounds.scars().size(), 19, UI.INK_SOFT))
	for line: String in Kin.lines():
		_body.add_child(_wrapped(line, 19, UI.INK_SOFT))
	_body.add_child(_wrapped("Freydis müttefikin." if Perks.allied else "Henüz seninle birlikte ant içen yok.", 21))


func _scroller() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(668, 305 if UI.touch() else 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	scroll.add_child(v)
	return v


func _way() -> void:
	var w := Calling.way()
	if w == "":
		_heading("Yolun", "Üç yol var. Birini seç, sonra istersen değiştirirsin.")
	else:
		_heading(Calling.WAYS[w]["n"], Calling.WAYS[w]["say"])
	var v := _scroller()
	if w != "":
		var t := Calling.today()
		var need: int = Calling.DAYS[t[1]][1]
		v.add_child(UI.ink(("✓  Bugünün işi bitti" if int(t[2]) >= need else "Bugün: %s  (%d/%d, +5 altın)" % [Calling.DAYS[t[1]][0], t[2], need]), 21, UI.RUST))
		for s: Array in Calling.steps(w):
			var ok := Calling.done(s)
			var l := UI.ink("%s  %s%s" % ["✓" if ok else "·", s[0], "  (%d/%d)" % [s[1], s[2]] if not ok and int(s[2]) > 1 else ""], 20, UI.INK_SOFT if ok else UI.INK)
			v.add_child(l)
		v.add_child(_wrapped("Sonunda: %s. Meydana adına taş dikilir." % Calling.WAYS[w]["gift"], 18, UI.INK_SOFT))
	for other: String in Calling.WAYS:
		if other == w:
			continue
		var h := HBoxContainer.new()
		var l := _wrapped("%s. %s" % [Calling.WAYS[other]["n"], Calling.WAYS[other]["say"]], 19, UI.INK if w == "" else UI.INK_SOFT)
		l.custom_minimum_size.x = 500
		h.add_child(l)
		var b := UI.small_button("Seç" if w == "" else "Değiştir", 120)
		b.pressed.connect(func() -> void:
			Calling.choose(other)
			_refresh.call_deferred())
		h.add_child(b)
		v.add_child(h)
	v.add_child(UI.divider(600))
	v.add_child(UI.ink("Ellerinin bildiği", 24, UI.RUST, true))
	var known := Craft.NAMES.keys()
	known.sort_custom(func(a: String, b: String) -> bool: return Craft.practice(a) > Craft.practice(b))
	for c: String in known:
		var r := Craft.rank(c)
		var h := HBoxContainer.new()
		var l := UI.ink("%s: %s" % [Craft.NAMES[c], Craft.title(c)], 19)
		l.custom_minimum_size.x = 290
		h.add_child(l)
		var top: int = Craft.STEPS[mini(r + 1, 3)]
		var b := UI.bar(Color(0.62, 0.42, 0.13), 330, 9)
		b.value = 1.0 if r == 3 else clampf(inverse_lerp(Craft.STEPS[r], top, Craft.practice(c)), 0.0, 1.0)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		v.add_child(h)
		v.add_child(UI.ink("    " + Craft.GIVES[c], 16, UI.INK_SOFT))


func _meter(text: String, value: float, top: float, color: Color) -> void:
	var h := HBoxContainer.new()
	var l := UI.ink("%s  %d / %d" % [text, int(value), int(top)], 20)
	l.custom_minimum_size.x = 290
	h.add_child(l)
	var b := UI.bar(color, 360, 10)
	b.value = clampf(value / top, 0.0, 1.0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	_body.add_child(h)
