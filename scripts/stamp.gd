class_name Stamp
extends SubViewport

## Something drawn once and then used as a picture: round buttons, the rim of
## the map. Writing and smooth circles cost the graphics chip a draw for every
## letter and stroke if they are made anew in each frame.

static var _made: Dictionary = {}


## Draws with `how(canvas)` on a sheet of `size` the first time `key` is asked
## for. The picture is already mixed with its own clearness: show it with
## `glass()`.
static func of(host: Node, key: String, size: Vector2, how: Callable) -> Texture2D:
	var sharp: float = host.get_viewport().get_screen_transform().get_scale().x
	key = "%s|%s|%.2f" % [key, size, sharp]
	if _made.has(key) and is_instance_valid(_made[key]):
		return _made[key].get_texture()
	var s := Stamp.new()
	s.disable_3d = true
	s.transparent_bg = true
	s.size = Vector2i((size * sharp).ceil())
	s.size_2d_override = Vector2i(size.ceil())
	s.size_2d_override_stretch = true
	s.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := Control.new()
	sheet.size = size
	sheet.draw.connect(func() -> void: how.call(sheet))
	s.add_child(sheet)
	host.add_child(s)
	_made[key] = s
	return s.get_texture()


static func glass() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return m
