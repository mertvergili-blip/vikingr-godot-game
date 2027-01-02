class_name UI

## Shared look of the interface.

const GOLD := Color(0.87, 0.71, 0.42)
const TEXT := Color(0.93, 0.89, 0.81)
const MUTED := Color(0.93, 0.89, 0.81, 0.62)
const RED := Color(0.78, 0.27, 0.20)
const INK := Color(0.20, 0.13, 0.08)
const INK_SOFT := Color(0.20, 0.13, 0.08, 0.68)
const RUST := Color(0.50, 0.15, 0.08)

static var _title: FontVariation


static func title_font() -> Font:
	if _title == null:
		_title = FontVariation.new()
		_title.base_font = load("res://assets/fonts/Cinzel.ttf")
		_title.variation_opentype = {"wght": 700}
	return _title


static func panel(alpha := 0.72, pad := 12, border := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.055, 0.047, 0.04, alpha)
	s.set_corner_radius_all(5)
	s.set_content_margin_all(pad)
	if border:
		s.set_border_width_all(1)
		s.border_color = Color(GOLD, 0.32)
	return s


static func label(text: String, size := 18, color := TEXT, title := false) -> Label:
	var l := Label.new()
	l.text = text
	if size < 26 and touch():
		# Nothing smaller than a phone's own small print.
		size = roundi(lerpf(21.0, 26.0, clampf((size - 17) / 9.0, 0.0, 1.0)))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("shadow_offset_y", 1)
	if title:
		l.add_theme_font_override("font", title_font())
	return l


static func bar(color: Color, width: float, height := 7.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.0
	b.custom_minimum_size = Vector2(width, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b


static func icon(resource: String, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/icons/%s.png" % resource)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	return t


static func _sliced(file: String, margin: float, pad: Vector2) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/%s.png" % file)
	s.set_texture_margin_all(margin)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s


## Carved wooden frame for the big windows.
static func carved() -> StyleBoxTexture:
	var s := _sliced("panel", 48.0, Vector2(44, 36))
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return s


static func parchment() -> StyleBoxTexture:
	return _sliced("parchment", 40.0, Vector2(46, 34))


## Dark strip that fades out at both ends, for text over the world.
static func strip(alpha := 0.62) -> StyleBoxTexture:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
	var dark := Color(0.03, 0.025, 0.02)
	g.colors = PackedColorArray([Color(dark, 0.0), Color(dark, alpha), Color(dark, alpha), Color(dark, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.height = 4
	var s := StyleBoxTexture.new()
	s.texture = t
	s.content_margin_left = 64
	s.content_margin_right = 64
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s


static func divider(width := 300.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/divider.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(width, 22)
	return t


static func button(text: String, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 52)
	b.add_theme_font_override("font", title_font())
	b.add_theme_font_size_override("font_size", 20)
	var file := "button_main" if primary else "button"
	var normal := _sliced(file, 15.0, Vector2(16, 6))
	var hover := _sliced(file + "_hover", 15.0, Vector2(16, 6))
	for state: String in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, normal)
	for state: String in ["hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, hover)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(TEXT, 0.6))
	b.mouse_entered.connect(Sound.play.bind("hover", -10.0))
	b.pressed.connect(Sound.play.bind("click", -6.0))
	return b


static func small_button(text: String, width := 104.0) -> Button:
	var b := button(text)
	b.custom_minimum_size = Vector2(width, 46 if touch() else 36)
	b.add_theme_font_size_override("font_size", 20 if touch() else 15)
	b.focus_mode = Control.FOCUS_NONE
	return b


## Text on parchment: dark, without the shadow used over the world.
static func ink(text: String, size := 19, color := INK, title := false) -> Label:
	var l := label(text, size, color, title)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return l


static func clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


static func clickthrough(root: Node) -> void:
	for c in root.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## Fingers instead of keys?
static func touch() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_environment("VIKINGR_TOUCH")


static func keycap(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.9, 0.86, 0.77)
	s.set_corner_radius_all(5)
	s.border_width_bottom = 3
	s.border_color = Color(0.55, 0.49, 0.39)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 2
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", load("res://assets/fonts/AlegreyaSans-Bold.ttf"))
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Color(0.12, 0.09, 0.06))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p
