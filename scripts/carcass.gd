class_name Carcass
extends InteractPoint

## Fallen game, and what the knife makes of it: the hide comes off stroke by
## stroke and is spread under the body, the meat is cut and laid on it, and
## what nobody can use stays behind for the ravens.

## kind -> strokes for the hide, strokes for the meat, half width, mid height.
const CUTS := {
	"deer": [4, 3, 0.19, 0.88], "doe": [4, 2, 0.18, 0.88], "fawn": [3, 1, 0.18, 0.88], "wolf": [4, 0, 0.14, 0.60],
	"bear": [6, 4, 0.34, 0.78], "hare": [2, 0, 0.06, 0.20], "sheep": [3, 2, 0.20, 0.55], "goat": [3, 2, 0.16, 0.55]}

var game: Deer
var kind := "deer"
## What the finished work gives; set by the hunt.
var reward := Callable()
var _day := 0
var _skin: ShaderMaterial
var _sheet: MeshInstance3D
var _bones: MeshInstance3D
var _cuts: Array[Node3D] = []
var _done := false
var _fore := -0.4
var _rump := 0.5
var _top := 1.1
var _low := 0.5


static func lay(d: Deer, what: String, text: String) -> Carcass:
	var c := Carcass.new()
	c.game = d
	c.kind = what
	c.prompt_text = text
	c.add_range(1.5 if what == "bear" else 1.15)
	c.toil = "knife"
	c.strokes = CUTS[what][0] + CUTS[what][1]
	c.work_time = 1.0
	return c


func _ready() -> void:
	add_to_group("carcass")
	_day = GameClock.day
	var joints: Dictionary = Beast.facts("doe" if kind == "fawn" else kind)["joints"]
	_fore = joints["neck_a"][2] + 0.02
	_rump = joints["hip_2"][2] + 0.10
	_top = joints["neck_a"][1] + 0.10
	_low = lerpf(joints["knee_0"][1], joints["hip_0"][1], 0.5)
	if kind == "bear":
		_low = 0.36
		_top = 1.32
	for m: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader.resource_path.ends_with("beast.gdshader"):
			_skin = m.material_override
	if _skin:
		_skin.set_shader_parameter("trunk", Vector3(_low, _top, _fore))
		_skin.set_shader_parameter("open", Vector2(_fore + 0.10, _rump - 0.30))
		if not Blood.shown:
			# No red: pale and dry, like something from a picture book.
			_skin.set_shader_parameter("meat", Vector3(0.40, 0.22, 0.17))
	spot = _where
	stand = _beside
	stroke = _cut
	kit = func() -> Array:
		var knife := Toil.tool("knife")
		Blood.smear(knife, clampf(begun * 0.25, 0.0, 0.9), 0.08, 0.34)
		return [knife, null]


func can_interact() -> bool:
	return not _done and is_instance_valid(game) and not game.is_processing()


## Along the belly for the hide, then deeper in for the meat.
func _where(_who: Node3D, n: int) -> Vector3:
	var hide: int = CUTS[kind][0]
	var f := (n + 0.5) / hide if n < hide else (n - hide + 0.5) / maxf(CUTS[kind][1], 1.0)
	var z := lerpf(_fore + 0.10, _rump - 0.06, f if n < hide else 1.0 - f)
	var y := lerpf(CUTS[kind][3] - 0.12, CUTS[kind][3] + 0.10, f) if n < hide else float(CUTS[kind][3])
	if kind == "bear":
		y += 0.16
	return game._body.global_transform * Vector3(game._side * CUTS[kind][2], y, z)


## Kneels at its back, where no legs are in the way.
func _beside(_who: Node3D, n: int) -> Vector3:
	var on := _where(null, n)
	var back: Vector3 = (game._body.global_basis.y * Vector3(1, 0, 1)).normalized()
	var p: Vector3 = on + back * {"hare": 0.50, "bear": 0.98}.get(kind, 0.66 + CUTS[kind][2] * 0.4)
	return Vector3(p.x, game._terrain.get_height(p.x, p.z), p.z)


func _cut(n: int) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var hide: int = CUTS[kind][0]
	var at := _where(null, n)
	Sound.play_at("shear", at, -7.0)
	hero.soil(0.14)
	Blood.smear(hero.rig.tool(), clampf((n + 1) * 0.25, 0.0, 0.9), 0.08, 0.34)
	if n == 0 and kind != "hare":
		Blood.of(self).pool(game._body.global_transform * Vector3(0, CUTS[kind][3], 0.0), 2.3 if kind == "bear" else 1.5, 9.0)
	else:
		Blood.of(self).drop(at + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)), randf_range(0.10, 0.22))
	if n < hide:
		var t := create_tween()
		t.tween_method(func(k: float) -> void: _skin.set_shader_parameter("flayed", k), float(n) / hide, float(n + 1) / hide, 0.35)
		if kind != "hare":
			_spread((n + 1.0) / hide)
		return
	if _bones == null:
		_bones = Mats.instance(_rack())
		game._body.add_child(_bones)
	_skin.set_shader_parameter("stripped", (n - hide + 1.0) / CUTS[kind][1] * 0.95)
	Sound.play_at("hit0", at, -14.0)
	_put_meat(n - hide)


## The hide, inner side up, opening out under the body.
func _spread(k: float) -> void:
	var mid: Vector3 = game._body.global_transform * Vector3(0, CUTS[kind][3], (_fore + _rump) * 0.5)
	if _sheet == null:
		var size: Vector2 = Vector2(1.55, 1.25) * {"bear": 1.35, "wolf": 0.72, "fawn": 0.7, "sheep": 0.8, "goat": 0.75}.get(kind, 1.0)
		var y: float = game._terrain.get_height(mid.x, mid.z)
		var yaw: float = game.global_rotation.y + PI * 0.5
		_sheet = MeshInstance3D.new()
		_sheet.mesh = Blood.lie(game._terrain, Vector3(mid.x, y, mid.z), size, yaw, 10)
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/hide_sheet.gdshader")
		m.set_shader_parameter("fur", Mats.tex("fur.jpg"))
		m.set_shader_parameter("coat", {"wolf": Color(0.34, 0.32, 0.30), "bear": Color(0.16, 0.10, 0.07), "sheep": Color(0.75, 0.70, 0.62)}.get(kind, Color(0.42, 0.27, 0.16)))
		m.set_shader_parameter("bloody", 1.0 if Blood.shown else 0.0)
		_sheet.material_override = m
		_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sheet)
		_sheet.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, y + 0.045, mid.z))
		_sheet.scale = Vector3(0.45, 1, 0.45)
	var t := create_tween()
	t.tween_property(_sheet, "scale", Vector3(0.45 + 0.55 * k, 1, 0.45 + 0.55 * k), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _put_meat(n: int) -> void:
	for i in (3 if kind == "bear" else 2):
		var size := randf_range(0.085, 0.12) * (1.25 if kind == "bear" else 1.0)
		var m := Toil.meat(size)
		add_child(m)
		var back: Vector3 = (game._body.global_basis.y * Vector3(1, 0, 1)).normalized()
		var along: Vector3 = back.cross(Vector3.UP)
		var p: Vector3 = _sheet.global_position + back * randf_range(0.20, 0.34) + along * (-0.42 + n * 0.28 + i * 0.15)
		var y: float = game._terrain.get_height(p.x, p.z) + 0.05 + size * 0.45
		var from: Vector3 = _where(null, CUTS[kind][0] + n)
		m.global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), from)
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			m.global_position = from.lerp(Vector3(p.x, y, p.z), k) + Vector3.UP * sin(k * PI) * 0.12, 0.0, 1.0, 0.45)
		_cuts.append(m)


## Spine, ribs and hips, with scraps left on them.
func _rack() -> ArrayMesh:
	var kit := MeshKit.new()
	var bone := Mats.flat(Color(0.72, 0.60, 0.50), 0.55)
	var raw := Mats.flat(Color(0.30, 0.055, 0.035) if Blood.shown else Color(0.45, 0.28, 0.22), 0.65)
	var w: float = CUTS[kind][2]
	var ridge := _top - (0.24 if kind == "bear" else 0.13)
	var pts: Array = []
	var thick: Array = []
	for i in 12:
		pts.append(Vector3(0, ridge + sin(i * PI / 11.0) * -0.03, lerpf(_fore - 0.04, _rump + 0.04, i / 11.0)))
		thick.append(0.024 if i % 2 == 0 else 0.017)
	kit.tube(bone, pts, thick, 6)
	var deep: float = (ridge - CUTS[kind][3]) * 2.0 + 0.16
	for i in 8:
		var z := lerpf(_fore + 0.06, lerpf(_fore, _rump, 0.66), i / 7.0)
		var long := deep * (1.0 - 0.45 * absf(i - 2.5) / 5.0)
		for s: float in [-1.0, 1.0]:
			var rib: Array = []
			for k in 6:
				var a := k / 5.0
				rib.append(Vector3(s * sin(a * PI * 0.86) * w * 0.92, ridge - a * long, z + a * 0.05))
			kit.tube(raw if (i + int(s)) % 5 == 0 else bone, rib, [0.011, 0.012, 0.011, 0.010, 0.009, 0.006], 5)
	for s: float in [-1.0, 1.0]:
		kit.tube(raw, [Vector3(0, ridge, _rump - 0.06), Vector3(s * w * 0.6, ridge - 0.08, _rump - 0.02), Vector3(s * w * 0.62, ridge - 0.22, _rump - 0.02)], [0.03, 0.055, 0.03], 7)
	kit.tube(raw, [Vector3(0, ridge - 0.03, _fore), Vector3(0, ridge - 0.05, _fore + 0.3), Vector3(0, ridge - 0.045, _rump - 0.1)], [0.02, 0.034, 0.03], 6)
	return kit.commit()


## Everything worth having goes along; the rest stays where it is.
func interact(_player: Node) -> void:
	_done = true
	prompt_text = ""
	reward.call()
	game.remove_meta("spoil")
	game.remove_from_group("spoils")
	if kind == "hare":
		# Taken whole, by the hind legs.
		Blood.of(self).drop(global_position, 0.22)
		game.queue_free()
		queue_free()
		return
	_roll_up()
	_wait_for_ravens()


## The hide is rolled from one side, slung over the shoulder and gone.
func _roll_up() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var roll := bundle(kind)
	add_child(roll)
	var from := _sheet.global_position + Vector3.UP * 0.10
	roll.global_transform = Transform3D(_sheet.global_basis.orthonormalized(), from)
	roll.scale = Vector3.ONE * 0.2
	var t := create_tween()
	t.tween_property(_sheet, "scale", Vector3(1.0, 1, 0.05), 0.55)
	t.parallel().tween_property(roll, "scale", Vector3.ONE, 0.55)
	t.tween_callback(_sheet.hide)
	t.tween_method(func(k: float) -> void:
		var to: Vector3 = hero.global_position + Vector3.UP * 1.2
		roll.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 0.3
		roll.scale = Vector3.ONE * (1.0 - 0.55 * k)
		for i in _cuts.size():
			_cuts[i].global_position = _cuts[i].global_position.lerp(to, k * 0.35)
			_cuts[i].scale = Vector3.ONE * (1.0 - 0.8 * k), 0.0, 1.0, 0.45)
	t.tween_callback(func() -> void:
		roll.queue_free()
		for m in _cuts:
			m.queue_free()
		_cuts.clear())


static func bundle(what: String) -> Node3D:
	var coat: Color = {"wolf": Color(0.55, 0.52, 0.50), "bear": Color(0.30, 0.20, 0.14), "sheep": Color(1.1, 1.05, 0.95)}.get(what, Color(0.80, 0.52, 0.32))
	var kit := MeshKit.new()
	var fur := Mats.textured("fur", coat * 1.6, 2.0)
	kit.tube(fur, [Vector3(-0.36, 0, 0), Vector3(-0.35, 0, 0), Vector3(0, 0.01, 0), Vector3(0.35, 0, 0), Vector3(0.36, 0, 0)], [0.02, 0.095, 0.11, 0.095, 0.02], 11)
	for x: float in [-0.18, 0.18]:
		kit.tube(Mats.flat(Color(0.30, 0.20, 0.12)), [Vector3(x - 0.012, 0, 0), Vector3(x + 0.012, 0, 0)], [0.112, 0.112], 11)
	return Mats.instance(kit.commit())


## Gone by the next morning, once nobody is looking.
func _wait_for_ravens() -> void:
	while is_inside_tree():
		await get_tree().create_timer(4.0, false).timeout
		if not is_inside_tree():
			return
		var hero: Node3D = get_tree().get_first_node_in_group("player")
		if GameClock.day != _day and hero and hero.global_position.distance_to(global_position) > 30.0:
			if is_instance_valid(game):
				game.queue_free()
			queue_free()
			return
