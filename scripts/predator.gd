class_name Predator
extends Deer

## Wolf or bear. Keeps to itself until it has made up its mind about the hero;
## then it stalks, strikes, staggers and, if it is a wolf, loses heart.

signal angered(who: Predator)
signal enraged()

enum Act { ROAM, STALK, WINDUP, STRIKE, REEL, RUN }

static var _pelt: ShaderMaterial
static var _glint: StandardMaterial3D

var kind := "wolf"
var health := 34.0
var full_health := 34.0
var power := 9.0
## Half its length: blows land on the hide, not on the middle.
var girth := 0.55
## Length of the coat and weight of the limbs next to a wolf's; how far the
## pale of the paws runs up the legs.
var hair := 1.0
var brawn := 1.0
var sock := 0.0
var act := Act.ROAM
## Guard open after a parry; the next blow counts for much more.
var broken := false
var furious := false
## Set for a beast that will not run or wander off.
var stand_and_fight := false
var title := ""

var _clock := 0.0
var _cool := 1.5
var _hit_done := false
var _charge := false
var _orbit := 1.0 if randf() < 0.5 else -1.0
var _rear := 0.0
var _maw := 0.0
var _bow_low := 0.0
var _jaw := Node3D.new()
var _tail := Node3D.new()
var _mark := Label3D.new()
var _shove := Vector2.ZERO


func setup_as(what: String, hunt: Node3D, terrain: Node, at: Vector2, big := false) -> void:
	kind = what
	setup(hunt, terrain, at, big)
	add_to_group("game")
	add_to_group("beast")
	_mark.position.y = 1.5 if kind == "wolf" else 2.5
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.font_size = 96
	_mark.outline_size = 24
	_mark.pixel_size = 0.006
	_mark.font = UI.title_font()
	add_child(_mark)


func _stature(male: bool) -> float:
	hoofed = false
	shaggy = true
	if kind == "bear":
		title = "Ayı"
		health = 340.0
		power = 20.0
		girth = 1.0
		leg = 0.55
		chest = 0.85
		amble = 0.95
		dash = 8.2
		ears = 0.8
		voice = "bear"
		shy = 45.0
		full_health = health
		return 1.12
	title = "Kurt"
	leg = 0.55
	chest = 0.58
	amble = 1.3
	dash = 9.2
	ears = 1.15
	voice = "growl"
	shy = 30.0
	health = 48.0 if male else 36.0
	full_health = health
	return 1.1 if male else 1.0


# --- Looks --------------------------------------------------------------

static func _hair() -> ShaderMaterial:
	if _pelt == null:
		_pelt = ShaderMaterial.new()
		_pelt.shader = preload("res://assets/shaders/pelt.gdshader")
		_pelt.set_shader_parameter("strands", Mats.tex("strands.png"))
	return _pelt


## Loose hair over the same rings the skin was laid on, lying backwards.
static func _shag(rings: Array, count: int, length: float, back: Color, belly: Color, flow: Vector3, lift := 0.35) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = count * 7 + rings.size()
	if Mats.plain:
		count = count * 2 / 3
	for i in count:
		var f := rng.randf() * (rings.size() - 1.001)
		var k := int(f)
		var t := f - k
		var c: Vector3 = (rings[k][0] as Vector3).lerp(rings[k + 1][0], t)
		var w := lerpf(rings[k][1], rings[k + 1][1], t)
		var h := lerpf(rings[k][2], rings[k + 1][2], t)
		var along: Vector3 = (rings[k + 1][0] - rings[k][0]).normalized()
		var up := Vector3.RIGHT.cross(along).normalized()
		if up.y < 0.0 and absf(along.y) < 0.95:
			up = -up
		var a := rng.randf() * TAU
		var n := (Vector3.RIGHT * cos(a) / w + up * sin(a) / h).normalized()
		var root := c + Vector3.RIGHT * cos(a) * w * 0.96 + up * sin(a) * h * 0.96
		var long := length * rng.randf_range(0.7, 1.25)
		var run := (flow - n * flow.dot(n)).normalized()
		run = (run + Vector3(0, -0.35, 0) * (1.0 - absf(n.y))).normalized()
		var side := run.cross(n).normalized() * long * 0.36
		var tone := belly.lerp(back, smoothstep(-0.75, -0.1, sin(a))).lerp(Color(back.r * 1.35, back.g * 1.3, back.b * 1.2), rng.randf() * 0.5)
		var half := 0.5 * float(rng.randi() % 2)
		var tip := root + run * long + n * long * lift * 0.5
		var mid := root + run * long * 0.5 + n * long * lift * 0.5
		var q := [[root - side, 0.02, 0.0], [root + side, 0.48, 0.0], [mid + side, 0.48, 0.5], [mid - side, 0.02, 0.5], [tip + side * 0.5, 0.40, 1.0], [tip - side * 0.5, 0.10, 1.0]]
		for v: int in [0, 1, 2, 0, 2, 3, 3, 2, 4, 3, 4, 5]:
			st.set_color(tone.darkened(0.25 * (1.0 - q[v][2])))
			st.set_normal((n + Vector3(0, 0.15, 0)).normalized())
			st.set_uv(Vector2(half + q[v][1], q[v][2]))
			st.add_vertex(q[v][0])
	st.index()
	st.set_material(_hair())
	return Mats.instance(st.commit(), false)


func _build() -> void:
	add_child(_body)
	if kind == "bear":
		_build_bear()
		return
	var back := Color(0.45, 0.42, 0.38) if not GameClock.is_winter() else Color(0.62, 0.61, 0.59)
	_build_wolf(back.darkened(0.35) if stag else back, Color(0.70, 0.65, 0.57), Color(0.85, 0.55, 0.12))


func _eyes(kit: MeshKit, at: Vector3, r: float, glow: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var p := Vector3(s * at.x, at.y, at.z)
		var out := Vector3(s * 0.75, 0.15, -0.6).normalized()
		kit.tube(Mats.flat(Color(0.03, 0.02, 0.015), 0.7), [p - out * r, p, p + out * r * 0.35], [r * 1.5, r * 1.45, r], 8)
		if kind == "wolf":
			kit.tube(_shine(), [p + out * r * 0.55, p + out * r * 0.80], [r * 0.8, r * 0.2], 6)
		kit.tube(Mats.flat(glow, 0.6), [p + out * r * 0.3, p + out * r * 0.55, p + out * r * 0.75], [r * 0.95, r * 0.75, r * 0.05], 8)
		kit.tube(Mats.flat(Color(0.01, 0.01, 0.01), 0.45), [p + out * r * 0.7, p + out * r * 0.8], [r * 0.38, r * 0.05], 6)


## Wolves' eyes throw back what little light there is.
static func _shine() -> StandardMaterial3D:
	if _glint == null:
		_glint = StandardMaterial3D.new()
		_glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glint.albedo_color = Color(0.95, 0.80, 0.30)
	return _glint


func _teeth(kit: MeshKit, front: Vector3, wide: float, long: float, down: bool) -> void:
	var bone := Mats.flat(Color(0.86, 0.82, 0.70), 0.5)
	var d := -1.0 if down else 1.0
	for s: float in [-1.0, 1.0]:
		kit.tube(bone, [front + Vector3(s * wide, 0, 0.0), front + Vector3(s * wide, d * long * 0.6, -0.002), front + Vector3(s * wide, d * long, 0.004)], [long * 0.24, long * 0.17, 0.001], 6)
		for i in 3:
			var p := front + Vector3(s * wide * 1.08, 0, 0.03 + i * 0.022)
			kit.tube(bone, [p, p + Vector3(0, d * long * 0.42, 0)], [long * 0.16, 0.001], 5)


func _build_wolf(back: Color, belly: Color, eye: Color) -> void:
	var trunk := [[Vector3(0, 0.66, 0.44), 0.02, 0.03], [Vector3(0, 0.65, 0.41), 0.075, 0.09], [Vector3(0, 0.63, 0.30), 0.115, 0.135], [Vector3(0, 0.62, 0.14), 0.105, 0.125],
		[Vector3(0, 0.60, -0.03), 0.120, 0.160], [Vector3(0, 0.59, -0.18), 0.130, 0.190], [Vector3(0, 0.62, -0.31), 0.110, 0.170], [Vector3(0, 0.66, -0.39), 0.05, 0.08]]
	_body.add_child(_mesh(trunk, back, belly, 14))
	_body.add_child(_shag(trunk.slice(1, 7), int(190 / hair), 0.115 * hair, back, belly, Vector3(0, 0, 1)))
	_neck.position = Vector3(0, 0.66, -0.30)
	_body.add_child(_neck)
	var throat := [[Vector3(0, -0.06, 0.06), 0.08, 0.11], [Vector3(0, 0.02, -0.04), 0.108, 0.145], [Vector3(0, 0.11, -0.13), 0.096, 0.125], [Vector3(0, 0.18, -0.20), 0.075, 0.09]]
	_neck.add_child(_mesh(throat, back, belly, 12))
	_neck.add_child(_shag(throat, int(120 / hair), 0.13 * hair, back, belly, Vector3(0, -0.5, 1), 0.6))
	_head.position = Vector3(0, 0.185, -0.20)
	_neck.add_child(_head)
	_head.add_child(_mesh([[Vector3(0, 0.0, 0.07), 0.02, 0.02], [Vector3(0, 0.005, 0.045), 0.070, 0.066], [Vector3(0, 0.012, -0.02), 0.080, 0.072], [Vector3(0, 0.004, -0.075), 0.058, 0.053],
		[Vector3(0, -0.004, -0.115), 0.036, 0.034], [Vector3(0, -0.010, -0.185), 0.028, 0.025], [Vector3(0, -0.012, -0.222), 0.022, 0.020], [Vector3(0, -0.013, -0.232), 0.004, 0.004]], back.lightened(0.05), belly.lightened(0.1), 12))
	_head.add_child(_shag([[Vector3(0, 0.0, 0.05), 0.068, 0.064], [Vector3(0, -0.005, -0.01), 0.080, 0.070], [Vector3(0, -0.008, -0.05), 0.068, 0.058]], 46, 0.075 * hair, back, belly.lightened(0.15), Vector3(0, -0.2, 1), 0.7))
	var kit := MeshKit.new()
	_eyes(kit, Vector3(0.040, 0.030, -0.083), 0.0095 if kind == "wolf" else 0.0125, eye)
	kit.tube(Mats.flat(Color(0.03, 0.025, 0.025), 0.95), [Vector3(0, 0.0, -0.219), Vector3(0, 0.0, -0.236), Vector3(0, -0.001, -0.241)], [0.014, 0.013, 0.004], 8)
	if kind == "wolf":
		_teeth(kit, Vector3(0, -0.022, -0.208), 0.014, 0.024, true)
	_head.add_child(Mats.instance(kit.commit()))
	_jaw.position = Vector3(0, -0.030, -0.07)
	_head.add_child(_jaw)
	_jaw.add_child(_mesh([[Vector3(0, 0.0, 0.03), 0.034, 0.022], [Vector3(0, -0.004, -0.04), 0.027, 0.013], [Vector3(0, -0.002, -0.125), 0.017, 0.009], [Vector3(0, 0.0, -0.138), 0.003, 0.003]], belly, belly, 9))
	var low := MeshKit.new()
	low.box(Mats.flat(Color(0.45, 0.12, 0.12), 0.5), Transform3D(Basis(), Vector3(0, 0.008, -0.05)), Vector3(0.026, 0.006, 0.12))
	_teeth(low, Vector3(0, 0.006, -0.120), 0.011, 0.020, false)
	_jaw.add_child(Mats.instance(low.commit()))
	_add_ears(Vector3(0.046, 0.062, 0.018), 0.085, 0.030, 0.30, back, belly)
	_tail.position = Vector3(0, 0.66, 0.42)
	_body.add_child(_tail)
	var brush := _brush()
	_tail.add_child(_mesh(brush, back, back.lightened(0.1), 8))
	_tail.add_child(_shag(brush.slice(0, brush.size() - 1), int(40 / hair), 0.12 * hair, back, back, Vector3(0, -1, 0.3)))
	_add_legs(back.lerp(belly, sock), belly, [Vector3(0.078, 0.55, -0.24), Vector3(0.082, 0.58, 0.30)], brawn)


func _brush() -> Array:
	return [[Vector3.ZERO, 0.03, 0.03], [Vector3(0, -0.10, 0.07), 0.046, 0.046], [Vector3(0, -0.24, 0.13), 0.050, 0.050], [Vector3(0, -0.36, 0.15), 0.01, 0.01]]


func _build_bear() -> void:
	var back := Color(0.385, 0.305, 0.235)
	var belly := Color(0.30, 0.235, 0.18)
	var trunk := [[Vector3(0, 0.88, 0.86), 0.05, 0.06], [Vector3(0, 0.84, 0.80), 0.22, 0.24], [Vector3(0, 0.80, 0.60), 0.34, 0.37], [Vector3(0, 0.77, 0.30), 0.36, 0.37], [Vector3(0, 0.76, 0.0), 0.36, 0.38],
		[Vector3(0, 0.80, -0.28), 0.34, 0.42], [Vector3(0, 0.86, -0.48), 0.29, 0.38], [Vector3(0, 0.88, -0.64), 0.17, 0.22], [Vector3(0, 0.88, -0.70), 0.03, 0.04]]
	_body.add_child(_mesh(trunk, back, belly, 18))
	_body.add_child(_shag(trunk.slice(1, 8), 520, 0.17, back, belly, Vector3(0, 0, 1)))
	_neck.position = Vector3(0, 0.90, -0.55)
	_body.add_child(_neck)
	var throat := [[Vector3(0, -0.04, 0.10), 0.20, 0.26], [Vector3(0, 0.00, -0.05), 0.215, 0.25], [Vector3(0, 0.03, -0.20), 0.185, 0.205], [Vector3(0, 0.04, -0.30), 0.14, 0.15]]
	_neck.add_child(_mesh(throat, back, belly, 14))
	_neck.add_child(_shag(throat, 210, 0.18, back, belly, Vector3(0, -0.3, 1), 0.5))
	_head.position = Vector3(0, 0.045, -0.30)
	_neck.add_child(_head)
	var muzzle := Color(0.56, 0.44, 0.32)
	_head.add_child(_mesh([[Vector3(0, 0.0, 0.13), 0.03, 0.03], [Vector3(0, 0.01, 0.09), 0.165, 0.150], [Vector3(0, 0.03, 0.0), 0.195, 0.178], [Vector3(0, 0.03, -0.08), 0.170, 0.158], [Vector3(0, 0.0, -0.145), 0.105, 0.110]], back.lightened(0.04), belly, 16))
	_head.add_child(_mesh([[Vector3(0, -0.015, -0.10), 0.125, 0.105], [Vector3(0, -0.030, -0.155), 0.092, 0.078], [Vector3(0, -0.036, -0.215), 0.076, 0.062], [Vector3(0, -0.034, -0.255), 0.062, 0.050], [Vector3(0, -0.030, -0.272), 0.010, 0.010]], muzzle, muzzle.lightened(0.12), 14))
	_head.add_child(_shag([[Vector3(0, 0.0, 0.09), 0.160, 0.145], [Vector3(0, 0.02, 0.0), 0.190, 0.172], [Vector3(0, 0.02, -0.07), 0.168, 0.150], [Vector3(0, 0.0, -0.115), 0.135, 0.125]], 190, 0.100, back, belly, Vector3(0, -0.1, 1), 0.6))
	var kit := MeshKit.new()
	_eyes(kit, Vector3(0.072, 0.052, -0.150), 0.0125, Color(0.13, 0.06, 0.02))
	kit.tube(Mats.flat(Color(0.03, 0.025, 0.025), 0.95), [Vector3(0, -0.006, -0.246), Vector3(0, -0.006, -0.278), Vector3(0, -0.008, -0.287)], [0.036, 0.033, 0.010], 10)
	_teeth(kit, Vector3(0, -0.070, -0.232), 0.040, 0.044, true)
	_head.add_child(Mats.instance(kit.commit()))
	_jaw.position = Vector3(0, -0.080, -0.08)
	_head.add_child(_jaw)
	_jaw.add_child(_mesh([[Vector3(0, 0.0, 0.05), 0.095, 0.045], [Vector3(0, -0.008, -0.06), 0.068, 0.030], [Vector3(0, -0.004, -0.14), 0.050, 0.022], [Vector3(0, 0.0, -0.158), 0.006, 0.006]], muzzle.darkened(0.1), muzzle.darkened(0.2), 10))
	var low := MeshKit.new()
	low.box(Mats.flat(Color(0.42, 0.10, 0.10), 0.45), Transform3D(Basis(), Vector3(0, 0.016, -0.06)), Vector3(0.056, 0.010, 0.17))
	_teeth(low, Vector3(0, 0.014, -0.130), 0.034, 0.034, false)
	_jaw.add_child(Mats.instance(low.commit()))
	_add_ears(Vector3(0.140, 0.145, 0.04), 0.085, 0.056, 0.70, back, back.lightened(0.1))
	_add_legs(back, belly, [Vector3(0.21, 0.66, -0.42), Vector3(0.21, 0.64, 0.56)], 2.75)


func _add_ears(at: Vector3, tall: float, wide: float, out: float, back: Color, inner: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(s * at.x, at.y, at.z)
		ear.rotation = Vector3(-0.05, 0, -s * out)
		ear.add_child(_mesh([[Vector3(0, -0.01, 0), wide, 0.016], [Vector3(0, tall * 0.45, 0), wide * 0.92, 0.012], [Vector3(0, tall * 0.8, 0), wide * (0.45 if kind != "bear" else 0.75), 0.009], [Vector3(0, tall, 0), wide * (0.05 if kind != "bear" else 0.25), 0.004]], back, inner, 9))
		_head.add_child(ear)
		_ears.append(ear)


## at: front and hind hip. thick: how heavy the limb is next to a wolf's.
func _add_legs(back: Color, belly: Color, at: Array, thick: float) -> void:
	var bear := kind == "bear"
	for front: bool in [true, false]:
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = at[0 if front else 1]
			var hip := Node3D.new()
			hip.position = Vector3(s * p.x, p.y, p.z)
			_body.add_child(hip)
			var knee := Node3D.new()
			var half := p.y * 0.48
			knee.position = Vector3(0, -half, 0.0 if front or bear else 0.045)
			var up: Array = [[Vector3(0, 0.10 * thick * 0.7, 0), 0.03 * thick, 0.05 * thick], [Vector3(0, 0.0, 0), 0.050 * thick, 0.078 * thick * (1.0 if front else 1.15)], [Vector3(0, -half * 0.55, 0.0), 0.036 * thick, 0.052 * thick], [Vector3(0, -half - 0.02, knee.position.z), 0.025 * thick, 0.030 * thick]]
			hip.add_child(_mesh(up, back, back, 10))
			if bear:
				hip.add_child(_shag(up.slice(0, 4), 74, 0.15, back, back, Vector3(0, -1, 0.2)))
				knee.add_child(_shag([[Vector3(0, 0.05, 0), 0.070, 0.085], [Vector3(0, -half * 0.75, 0), 0.062, 0.072]], 40, 0.13, back, back, Vector3(0, -1, 0.2)))
			hip.add_child(knee)
			var low := p.y - half
			knee.add_child(_mesh([[Vector3(0, 0.03, 0), 0.024 * thick, 0.029 * thick], [Vector3(0, -low * 0.5, 0), 0.019 * thick * (1.15 if bear else 1.0), 0.022 * thick * (1.15 if bear else 1.0)], [Vector3(0, -low + 0.05 * thick * 0.7, 0), 0.020 * thick * (1.2 if bear else 1.0), 0.023 * thick * (1.2 if bear else 1.0)], [Vector3(0, -low + 0.02, -0.01), 0.02 * thick, 0.02 * thick]], back.darkened(0.2) if bear else belly.darkened(0.15), back.darkened(0.2) if bear else belly.darkened(0.15), 9))
			# Paw with toes and claws.
			var tone := back.darkened(0.3) if bear else belly.darkened(0.25)
			knee.add_child(_mesh([[Vector3(0, -low + 0.022 * thick, 0.035 * thick), 0.018 * thick, 0.014 * thick], [Vector3(0, -low + 0.022 * thick, 0.0), 0.032 * thick, 0.022 * thick], [Vector3(0, -low + 0.018 * thick, -0.04 * thick), 0.033 * thick, 0.018 * thick], [Vector3(0, -low + 0.012 * thick, -0.066 * thick), 0.016 * thick, 0.010 * thick]], tone, tone, 9))
			var claws := MeshKit.new()
			for c in 4:
				var x := (c - 1.5) * 0.015 * thick
				claws.tube(Mats.flat(Color(0.30, 0.25, 0.19), 0.4), [Vector3(x, -low + 0.016 * thick, -0.060 * thick), Vector3(x, -low + 0.015 * thick, -0.075 * thick), Vector3(x, -low + 0.003, -0.088 * thick)], [0.006 * thick, 0.005 * thick, 0.001], 5)
			knee.add_child(Mats.instance(claws.commit()))
			_legs.append([hip, knee, 0.0 if s > 0.0 else PI, front])


# --- Mind ---------------------------------------------------------------

func is_alive() -> bool:
	return state != State.DOWN


func angry() -> bool:
	return is_alive() and act != Act.ROAM and act != Act.RUN


func _process(delta: float) -> void:
	_t += delta
	if state == State.DOWN:
		_collapse(delta)
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var far := global_position.distance_to(hero.global_position)
	visible = far < 130.0
	if far > 115.0 and act == Act.ROAM:
		return
	_cool = maxf(_cool - delta, 0.0)
	_clock -= delta
	_steer -= delta
	var to := Vector2(hero.global_position.x - position.x, hero.global_position.z - position.z)
	var at_hero := atan2(-to.x, -to.y)
	var gap := to.length() - girth
	var want := 0.0
	var urgent := false
	match act:
		Act.ROAM:
			want = _roam(hero, far, delta)
		Act.STALK:
			urgent = true
			if not hero.is_alive() or hero.global_position.y > 200.0 or (far > 46.0 and not stand_and_fight):
				_calm_down()
			elif kind == "wolf" and Vector2(hero.position.x, hero.position.z).length() < shy - 3.0:
				# It will not follow into the firelight.
				_calm_down()
			elif kind == "wolf" and (_cool > 0.0 or _others_strike()):
				# Circle at a distance, now one way, now the other.
				if randf() < delta * 0.25:
					_orbit = -_orbit
				var ring := clampf((to.length() - 5.5) * 0.35, -1.0, 1.0)
				_steer_to(at_hero + _orbit * lerpf(1.45, 0.3, maxf(ring, 0.0)) + _orbit * maxf(-ring, 0.0) * 1.2)
				want = 2.6 if to.length() < 8.0 else 5.5
			elif gap > (2.6 if kind == "wolf" else 1.9):
				_steer_to(at_hero)
				want = dash * (0.75 if kind == "wolf" else (0.42 if gap < 8.0 else 0.8))
				if kind == "bear" and gap > 4.0 and gap < 9.0 and _cool <= 0.0 and (furious or randf() < delta * 0.8):
					_wind_up(0.75, true)
			else:
				_heading = at_hero
				if _cool <= 0.0:
					_wind_up(0.50 if kind == "wolf" else (0.62 if furious else 0.78), false)
		Act.WINDUP:
			urgent = true
			_heading = at_hero
			if _clock <= 0.0:
				act = Act.STRIKE
				_hit_done = false
				_clock = 1.15 if _charge else (0.42 if kind == "wolf" else 0.40)
				Sound.play_at("swing1", global_position, -6.0)
		Act.STRIKE:
			urgent = true
			if _charge or kind == "wolf":
				want = 9.5
				if _charge and _clock > 0.5:
					_heading = rotate_toward(_heading, at_hero, delta * 0.9)
				if gap < 0.5:
					want = 0.0
			elif gap > 0.7:
				want = 3.0
			_try_to_land(hero, to, gap)
			if _clock <= 0.0:
				act = Act.STALK
				_charge = false
				_orbit = -_orbit
				_cool = randf_range(1.5, 2.8) if kind == "wolf" else randf_range(0.45, 1.0) * (0.6 if furious else 1.0)
		Act.REEL:
			if _clock <= 0.0:
				broken = false
				_mark.text = ""
				act = Act.STALK
		Act.RUN:
			want = dash * (0.8 if health < full_health * 0.5 else 1.0)
			urgent = true
			if _steer <= 0.0:
				_steer = 0.22
				_heading = _way_out(hero.global_position)
			if _clock <= 0.0:
				act = Act.ROAM
				home = Vector2(position.x, position.z)
	if act in [Act.WINDUP, Act.STRIKE]:
		_speed = move_toward(_speed, want, delta * 40.0)
	_travel(want, delta, urgent, act == Act.WINDUP or act == Act.STALK)
	if _shove.length() > 0.02:
		var p := Vector2(position.x, position.z) + _shove * delta
		if _open(p) or not _open(Vector2(position.x, position.z)):
			position.x = p.x
			position.z = p.y
		_shove *= exp(-7.0 * delta)
	# Never stand inside the hero.
	if to.length() < girth * 0.85 and hero.is_alive():
		var off := -to.normalized() * (girth * 0.85 - to.length())
		position += Vector3(off.x, 0, off.y)


func _roam(hero: Node3D, far: float, delta: float) -> float:
	var here := Vector2(position.x, position.z)
	_listen(hero, far, delta)
	if _notice >= 0.9 and hero.global_position.y < 200.0:
		turn_on_hero()
		return 0.0
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(4.0, 9.0)
		_goal = home + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 11.0)
		state = State.WALK if _open(_goal) else State.GRAZE
	if state == State.WALK:
		_heading = atan2(here.x - _goal.x, here.y - _goal.y)
		if here.distance_to(_goal) > 0.6 and not _blocked(_heading, 1.8):
			return amble
		state = State.GRAZE
	elif state == State.ALERT:
		_heading = atan2(position.x - hero.global_position.x, position.z - hero.global_position.z)
		if _notice <= 0.0:
			state = State.GRAZE
	return 0.0


func _calm_down() -> void:
	act = Act.ROAM
	state = State.GRAZE
	_notice = 0.0
	_mark.text = ""
	home = home if _open(home) else Vector2(position.x, position.z)


## Beasts that noticed the hero make up their mind together.
func turn_on_hero(tell := true) -> void:
	if act != Act.ROAM or not is_alive():
		return
	act = Act.STALK
	state = State.ALERT
	_cool = randf_range(0.8, 2.6) if kind == "wolf" else 0.8
	_mark.text = "!"
	_mark.modulate = Color(1.0, 0.35, 0.25)
	create_tween().tween_callback(func() -> void:
		if not broken:
			_mark.text = "").set_delay(1.3)
	Sound.play_at(voice, global_position, 3.0)
	if tell:
		angered.emit(self)


## A startled beast does not bolt like a deer: it comes to see.
func scare(_from: Vector3) -> void:
	if act == Act.ROAM:
		_notice = maxf(_notice, 0.6)


func run_away(time := 9.0) -> void:
	if is_alive():
		act = Act.RUN
		state = State.FLEE
		broken = false
		_mark.text = ""
		_clock = time
		_steer = 0.0
		Sound.play_at("whine" if kind == "wolf" else voice, global_position, 0.0)


func _others_strike() -> bool:
	for b: Predator in get_tree().get_nodes_in_group("beast"):
		if b != self and b.act in [Act.WINDUP, Act.STRIKE]:
			return true
	return false


## Heads for an angle, or the nearest open one beside it.
func _steer_to(a: float) -> void:
	if _steer > 0.0:
		return
	_steer = 0.15
	var here := Vector2(position.x, position.z)
	for off: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		if not _blocked(a + off, 1.6 + girth) and _open(here + Vector2(-sin(a + off), -cos(a + off)) * 1.5):
			_heading = a + off
			return
	_heading = a


func _wind_up(time: float, charge: bool) -> void:
	act = Act.WINDUP
	_clock = time
	_charge = charge
	if kind == "bear" or randf() < 0.5:
		Sound.play_at(voice, global_position, 2.0 if charge else -3.0)


func _try_to_land(hero: Node3D, to: Vector2, gap: float) -> void:
	if _hit_done:
		return
	# Jaws meet, or the paw comes down, at one exact moment.
	var moment := gap < 1.0 if (_charge or kind == "wolf") else _clock <= 0.17
	if not moment:
		return
	_hit_done = true
	var ahead := Vector2(-sin(_yaw), -cos(_yaw)).dot(to.normalized())
	if gap < (1.15 if kind == "wolf" or _charge else 1.75) and ahead > 0.3 and hero.is_alive():
		hero.hit(power * (1.3 if _charge else 1.0), self)
		if _charge:
			_clock = minf(_clock, 0.2)


# --- Taking blows -------------------------------------------------------

func break_guard() -> void:
	reel(1.9)
	broken = true
	_mark.text = "Bitir!"
	_mark.modulate = Color(1.0, 0.3, 0.2)


func reel(time: float) -> void:
	if is_alive():
		act = Act.REEL
		_charge = false
		_clock = time
		_speed = 0.0


## A blow from a blade.
func hit(amount: float, from: Node3D) -> void:
	_take(amount * (2.6 if broken else 1.0), from, true)


## An arrow.
func shot(where: String, strength: float, _from: Vector3) -> void:
	arrows_in += 1
	_take((48.0 if where == "heart" else 24.0) * strength, get_tree().get_first_node_in_group("player"), false)


func _take(amount: float, from: Node3D, close: bool) -> void:
	if not is_alive():
		return
	health -= amount * (1.5 if act == Act.ROAM else 1.0)
	wounded = health < full_health * 0.5
	Sound.play_at("hit%d" % (randi() % 2), global_position, 0.0)
	_tufts_fly()
	var was_broken := broken
	broken = false
	_mark.text = ""
	var away := Vector2(position.x - from.global_position.x, position.z - from.global_position.z).normalized()
	_shove = away * (4.5 if kind == "wolf" else 1.4)
	_rear = maxf(_rear, 0.15)
	if health <= 0.0:
		_die()
		return
	if act == Act.ROAM:
		turn_on_hero()
		return
	if kind == "wolf":
		if health < full_health * 0.35 and not stand_and_fight and randf() < 0.6:
			run_away()
		elif act != Act.RUN:
			reel(0.45)
			Sound.play_at("whine", global_position, -5.0)
		return
	if not furious and health < full_health * 0.5:
		furious = true
		power *= 1.15
		enraged.emit()
		reel(1.1)
		Sound.play_at("bear", global_position, 5.0)
	elif was_broken or (close and act == Act.STALK and randf() < 0.4):
		reel(0.5)


func _tufts_fly() -> void:
	var p := Structures._particles(Vector3(0, chest, 0), 10, 0.6, 0.07, false, [Color(0.35, 0.27, 0.2, 0.9), Color(0.3, 0.06, 0.04, 0.8), Color(0.3, 0.2, 0.15, 0.0)], [1.0, 0.5])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -7, 0)
	add_child(p)
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func _die() -> void:
	_mark.text = ""
	remove_from_group("beast")
	Sound.play_at("whine" if kind == "wolf" else "bear", global_position, 0.0)
	super._die()


func struck(a: Vector3, b: Vector3, ease: float) -> String:
	if state == State.DOWN:
		return ""
	var spots: Array = [[_neck.position + _neck.basis * (_head.position + Vector3(0, 0, -0.08)), 0.13, "heart"], [Vector3(0, 0.60, -0.20), 0.20, "heart"], [Vector3(0, 0.62, 0.10), 0.19, "body"], [Vector3(0, 0.62, 0.32), 0.17, "body"]]
	if kind == "bear":
		spots = [[_neck.position + _neck.basis * (_head.position + Vector3(0, 0, -0.10)), 0.19, "heart"], [Vector3(0, 0.82, -0.35), 0.42, "body"], [Vector3(0, 0.78, 0.15), 0.40, "body"], [Vector3(0, 0.80, 0.60), 0.36, "body"]]
	for s: Array in spots:
		var c: Vector3 = _body.global_transform * s[0]
		if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < (s[1] + ease) * size:
			return s[2]
	return ""


# --- Movement of the body ----------------------------------------------

func _move_limbs(delta: float) -> void:
	super._move_limbs(delta)
	var ease := 1.0 - exp(-10.0 * delta)
	var bear := kind == "bear"
	var wind := act == Act.WINDUP
	var strike := act == Act.STRIKE
	# The bear gets up on its hind legs to strike; the wolf gathers itself low.
	var up := 0.0
	if bear and not _charge:
		up = 1.0 if wind else (0.35 if strike else 0.0)
	if act == Act.REEL and _clock > 0.5:
		up = 0.25 if bear else 0.0
	_rear = lerpf(_rear, up, 1.0 - exp(-(6.0 if wind else 13.0) * delta))
	_bow_low = lerpf(_bow_low, 1.0 if (wind and (not bear or _charge)) else 0.0, ease)
	var tilt := _rear * (0.95 if bear else 0.2)
	_body.rotation.x += tilt - _bow_low * 0.10
	# Pivot at the hind feet.
	var pivot := Vector3(0, _legs[2][0].position.y, _legs[2][0].position.z)
	var turned := Basis(Vector3.RIGHT, tilt) * pivot
	_body.position.y += pivot.y - turned.y - _bow_low * 0.10
	_body.position.z = pivot.z - turned.z
	for i in [2, 3]:
		_legs[i][0].rotation.x -= tilt * 0.95
	if bear and _rear > 0.05:
		for i in 2:
			var swipe := 0.0
			if strike:
				swipe = sin(clampf(1.0 - _clock / 0.40, 0.0, 1.0) * PI) * (1.8 if i == 0 else 0.5)
			_legs[i][0].rotation.x = lerpf(_legs[i][0].rotation.x, 0.9 + swipe * 0.4, _rear)
			_legs[i][0].rotation.z = (1.0 if i == 0 else -1.0) * (0.55 * _rear - swipe * 0.8)
			_legs[i][1].rotation.x = lerpf(_legs[i][1].rotation.x, -0.9 + swipe * 0.5, _rear)
	else:
		for i in 2:
			_legs[i][0].rotation.z = lerpf(_legs[i][0].rotation.z, 0.0, ease)
	if not bear and strike and _clock > 0.1:
		_body.position.y += sin(clampf(1.0 - _clock / 0.42, 0.0, 1.0) * PI) * 0.35
	var hot := act in [Act.STALK, Act.WINDUP, Act.STRIKE]
	_maw = lerpf(_maw, 0.62 if wind or (strike and not _hit_done) else (0.16 if hot else 0.05), ease)
	_jaw.rotation.x = -_maw
	if act != Act.ROAM:
		# Head low and level, eyes on the hero.
		_neck.rotation.x = lerpf(_neck.rotation.x, (-0.50 if not bear else -0.12) - _pitch * 0.6 - tilt * 0.55 + _maw * 0.2, ease)
		_head.rotation.x = lerpf(_head.rotation.x, 0.38 if not bear else 0.0, ease)
		for e in _ears:
			e.rotation.x = lerpf(e.rotation.x, -0.9, ease)
	elif state == State.GRAZE and fmod(_t, 13.0) > 3.0:
		# Nose to the ground, not grazing.
		_neck.rotation.x = lerpf(_neck.rotation.x, -1.0 if not bear else -0.55, ease)
		_head.rotation.x = lerpf(_head.rotation.x, 0.3, ease)
	_tail.rotation.x = lerpf(_tail.rotation.x, 0.85 if hot else (-0.25 if act == Act.RUN else 0.1 + sin(_t * 1.4) * 0.05), ease)
	_tail.rotation.y = sin(_t * 2.0) * 0.12


func _collapse(delta: float) -> void:
	super._collapse(delta)
	_jaw.rotation.x = -0.25
	if kind == "bear":
		var k := _fall * _fall * (3.0 - 2.0 * _fall)
		_body.rotation = Vector3(0, 0, _side * k * 1.35)
		_body.position = Vector3(_side * k * 0.62, k * 0.02, 0)
