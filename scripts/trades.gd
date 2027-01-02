class_name Trades
extends Node3D

## Where the villagers earn their bread: every work place with its props, and
## what its owner does there, step by step. A villager goes to `stand` (x, z,
## yaw), plies the trade `n` strokes on `spot`, and moves on to the next step.

static var current: Trades

## who -> [step, ...]
## do: a trade from Toil; stand; spot; n; tool/aid: what makes the things held;
## tick(t): every frame; hit(): when the stroke lands; sound: [name, volume].
## load: carried on the shoulder on the way to this step.
var jobs: Dictionary = {}
var _terrain: Node
var _village: Node3D
var _heat := 1.0
var _bar: StandardMaterial3D
var _bellows: Node3D
var _sparks: CPUParticles3D
var _chips: CPUParticles3D
var _piece: Node3D
var _halves: Array[Node3D] = []


func _ready() -> void:
	current = self
	_terrain = get_node("../Terrain")
	_village = get_node("../Village")
	_smithy()
	_wood()
	_nets()
	_kitchen()
	_loom()
	_boat()
	_whetstone()
	_herbs()
	_planks()
	_feed()


func _exit_tree() -> void:
	if current == self:
		current = null


static func of(who: String) -> Array:
	return current.jobs.get(who, []) if current else []


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, _terrain.get_height(x, z), z)


## Things that never move go to the village, to be joined with the rest.
func _prop(kit: MeshKit, at: Transform3D, solid := Vector3.ZERO) -> Node3D:
	var root := Node3D.new()
	root.transform = at
	root.add_child(Mats.instance(kit.commit()))
	if solid != Vector3.ZERO:
		Structures._solid(root, solid, Vector3(0, solid.y * 0.5, 0))
	_village.add_child(root)
	return root


## Somebody standing at `from` and looking at `to`.
static func _facing(from: Vector3, to: Vector3) -> Vector3:
	return Vector3(from.x, from.z, atan2(from.x - to.x, from.z - to.z))


# --- Björn -----------------------------------------------------------------

func _smithy() -> void:
	var s := Transform3D(Basis(Vector3.UP, -1.35), _ground(13.5, 3.0))
	var coals: Vector3 = s * Vector3(-0.95, 0.90, -0.72)
	var anvil: Vector3 = s * Vector3(0.84, 0.86, 0.30)
	var at_fire: Vector3 = s * Vector3(-0.95, 0, 0.02)
	var at_anvil: Vector3 = s * Vector3(0.84, 0, 0.96)
	_bar = Mats.flat(Color(1.0, 0.36, 0.08), 0.8, 0.0, 2.2).duplicate()
	var kit := MeshKit.new()
	var leather := Mats.textured("hide", Color(0.55, 0.42, 0.34))
	kit.beam(Norse.timber(), Vector3(0, -0.72, -0.25), Vector3(0, 0.0, -0.25), 0.10)
	kit.box(Norse.timber(true), Transform3D(Basis(), Vector3(0, 0.02, 0)), Vector3(0.36, 0.05, 0.62), 2)
	kit.tube(Toil._iron(), [Vector3(0, 0.06, -0.28), Vector3(-0.12, 0.06, -0.50), Vector3(-0.34, 0.04, -0.60)], [0.035, 0.025, 0.02], 7)
	_prop(kit, s * Transform3D(Basis(), Vector3(0.06, 0.72, -0.78)))
	_bellows = Node3D.new()
	var up := MeshKit.new()
	up.tube(leather, [Vector3(0, 0.03, -0.26), Vector3(0, 0.07, -0.10), Vector3(0, 0.10, 0.12), Vector3(0, 0.08, 0.28)], [0.05, 0.13, 0.17, 0.08], 10)
	up.box(Norse.timber(true), Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.20, 0.02)), Vector3(0.34, 0.04, 0.58), 2)
	up.tube(Toil._ash(), [Vector3(0, 0.20, 0.20), Vector3(-0.10, 0.24, 0.42), Vector3(-0.42, 0.24, 0.56)], [0.018, 0.018, 0.018], 7)
	_bellows.add_child(Mats.instance(up.commit(), false))
	add_child(_bellows)
	_bellows.transform = s * Transform3D(Basis(), Vector3(0.06, 0.76, -0.78))
	_sparks = Structures._particles(anvil, 14, 0.45, 0.035, true, [Color(1, 0.9, 0.5, 1), Color(1, 0.55, 0.15, 1), Color(0.9, 0.2, 0.0, 0)], [1.0, 0.5])
	_sparks.one_shot = true
	_sparks.preprocess = 0.0
	_sparks.explosiveness = 1.0
	_sparks.emitting = false
	_sparks.direction = Vector3.UP
	_sparks.spread = 80.0
	_sparks.initial_velocity_min = 1.0
	_sparks.initial_velocity_max = 2.8
	_sparks.gravity = Vector3(0, -7.0, 0)
	add_child(_sparks)
	var fire := {"do": "heat", "stand": _facing(at_fire, coals), "spot": coals, "n": 5, "aid": func() -> Node3D: return _hot_tongs(),
		"tick": func(t: float) -> void:
			_heat = minf(_heat + 0.006, 1.0)
			_glow()
			_bellows.basis = s.basis * Basis(Vector3.RIGHT, 0.10 * cos(t * TAU))}
	var strike := {"do": "hammer", "stand": _facing(at_anvil, anvil), "spot": anvil, "n": 9, "tool": func() -> Node3D: return Toil.hammer(), "aid": func() -> Node3D: return _hot_tongs(),
		"sound": ["anvil", -7.0], "hit": func() -> void:
			_heat = maxf(_heat - 0.085, 0.0)
			_glow()
			_sparks.restart()}
	jobs["Bjorn"] = [fire, strike]


func _hot_tongs() -> Node3D:
	var t := Toil.tongs(true)
	(t.get_child(0) as MeshInstance3D).material_override = _bar
	return t


func _glow() -> void:
	_bar.albedo_color = Color(0.20, 0.15, 0.13).lerp(Color(1.0, 0.36, 0.08), _heat)
	_bar.emission = Color(0.9, 0.12, 0.02).lerp(Color(1.0, 0.45, 0.10), _heat)
	_bar.emission_energy_multiplier = 2.4 * _heat


# --- Gunnar ----------------------------------------------------------------

const BLOCK := Vector2(-5.9, -4.9)

func _wood() -> void:
	var at := _ground(BLOCK.x, BLOCK.y)
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark"), [Vector3(0, -0.2, 0), Vector3(0, 0.40, 0)], [0.36, 0.33], 12)
	kit.tube(Mats.textured("planks", Color(1.7, 1.45, 1.15)), [Vector3(0, 0.40, 0), Vector3(0, 0.405, 0)], [0.33, 0.01], 12)
	# What he has split so far lies all about.
	for i in 11:
		var a := i * 2.4 + 0.5
		var r := 0.72 + 0.11 * (i % 4)
		var o := _ground(at.x + cos(a) * r, at.z + sin(a) * r) - at
		if cos(a) * r > 0.3 and absf(sin(a) * r) < 0.5:
			continue
		_half(kit, Transform3D(Basis(Vector3.UP, a * 1.7) * Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, [0.0, 2.6, PI, 1.2][i % 4]), o + Vector3(0, 0.07, 0)))
	_prop(kit, Transform3D(Basis(), at), Vector3(0.62, 0.45, 0.62))
	_piece = Toil.log_(0.42, 0.115)
	_piece.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(0, 0.61, 0))
	add_child(_piece)
	for s: float in [-1.0, 1.0]:
		var one := MeshKit.new()
		_half(one, Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3.ZERO))
		var h := Mats.instance(one.commit(), false)
		h.hide()
		add_child(h)
		_halves.append(h)
	_chips = Structures._particles(at + Vector3(0, 0.6, 0), 9, 0.7, 0.05, false, [Color(0.85, 0.68, 0.45, 1), Color(0.8, 0.62, 0.4, 1), Color(0.8, 0.62, 0.4, 0)], [1.0, 0.8])
	_chips.one_shot = true
	_chips.preprocess = 0.0
	_chips.explosiveness = 1.0
	_chips.emitting = false
	_chips.direction = Vector3.UP
	_chips.spread = 60.0
	_chips.initial_velocity_min = 1.2
	_chips.initial_velocity_max = 2.6
	_chips.gravity = Vector3(0, -9.0, 0)
	add_child(_chips)
	var stand := _ground(at.x + 0.82, at.z + 0.10)
	var split := {"do": "split", "stand": _facing(stand, at), "spot": at + Vector3(0, 0.66, 0), "n": 6, "tool": func() -> Node3D: return CharacterRig.make_axe(),
		"sound": ["chop", -3.0], "hit": _cleave, "round": _set_up}
	var pile := Vector3(-8.2, 0, -6.6)
	var by := _ground(-6.9, -6.9)
	jobs["Gunnar"] = [split, {"do": "lay", "stand": _facing(by, pile), "spot": _ground(-7.5, -6.8) + Vector3(0, 0.55, 0), "n": 1, "load": "wood", "sound": ["land", -9.0]}]


## Half a split log standing on end: round bark and a pale flat face to +X.
static func _half(kit: MeshKit, xf: Transform3D) -> void:
	var bark := Mats.textured("bark")
	var pale := Mats.textured("planks", Color(1.9, 1.55, 1.15))
	var r := 0.115
	for i in 5:
		var q: Array = []
		for c: Array in [[i, -0.21], [i, 0.21], [i + 1, 0.21], [i + 1, -0.21]]:
			var a: float = PI * 0.5 + PI * c[0] / 5.0
			q.append(xf * Vector3(cos(a) * r, c[1], sin(a) * r))
		var m: float = PI * 0.5 + PI * (i + 0.5) / 5.0
		kit.quad(bark, q, [Vector2(i * 0.2, 1), Vector2(i * 0.2, 0), Vector2(i * 0.2 + 0.2, 0), Vector2(i * 0.2 + 0.2, 1)], Color.WHITE, xf.basis * Vector3(cos(m), 0, sin(m)))
	kit.quad(pale, [xf * Vector3(0, -0.21, -r), xf * Vector3(0, -0.21, r), xf * Vector3(0, 0.21, r), xf * Vector3(0, 0.21, -r)], [Vector2(0, 1), Vector2(0.3, 1), Vector2(0.3, 0), Vector2(0, 0)], Color.WHITE, xf.basis.x)
	for s: float in [-1.0, 1.0]:
		var end: Array = []
		for c: Array in [[0.0, -r], [-r * 0.85, -r * 0.5], [-r * 0.85, r * 0.5], [0.0, r]]:
			end.append(xf * Vector3(c[0], 0.21 * s, c[1]))
		if s < 0.0:
			end.reverse()
		kit.quad(pale, end, [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.3), Vector2(0, 0.3)], Color(0.9, 0.9, 0.9), xf.basis.y * s)


func _set_up() -> void:
	_piece.show()


## The axe goes through: two halves fly apart and roll out on the grass.
func _cleave() -> void:
	_piece.hide()
	_chips.restart()
	var from := _ground(BLOCK.x, BLOCK.y) + Vector3(0, 0.61, 0)
	for i in 2:
		var h := _halves[i]
		var s := -1.0 if i == 0 else 1.0
		var to := _ground(BLOCK.x - 0.06 + randf_range(-0.12, 0.12), BLOCK.y + s * randf_range(0.62, 0.82)) + Vector3(0, 0.07, 0)
		h.show()
		var turn := randf_range(-0.4, 0.4)
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			h.position = from.lerp(to, k) + Vector3(0, 0.55 * k * (1.0 - k), 0)
			h.basis = Basis(Vector3.UP, turn * k) * Basis(Vector3.RIGHT, s * PI * 0.5 * k) * Basis(Vector3.UP, -s * PI * 0.5), 0.0, 1.0, 0.42)


# --- Torstein --------------------------------------------------------------

static var _mesh_tex: ImageTexture

## Knotted twine, drawn once into a small picture.
static func net() -> StandardMaterial3D:
	if _mesh_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.45, 0.36, 0.25, 0.0))
		for y in 64:
			for x in 64:
				for d: int in [posmod(x + y, 32), posmod(x - y, 32)]:
					var off: int = mini(d, 32 - d)
					if off <= 2:
						img.set_pixel(x, y, Color(0.50, 0.41, 0.29, 1.0 if off < 2 else 0.55))
		img.generate_mipmaps()
		_mesh_tex = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _mesh_tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	return m


func _nets() -> void:
	var at := _ground(-4.6, 14.6)
	var kit := MeshKit.new()
	for z: float in [-1.5, 1.5]:
		var low := _ground(at.x, at.z + z).y - at.y
		for s: float in [-1.0, 1.0]:
			kit.beam(Norse.timber(), Vector3(s * 0.28, low - 0.1, z), Vector3(-s * 0.05, 1.72, z), 0.07)
	kit.tube(Toil._ash(), [Vector3(0, 1.62, -1.8), Vector3(0, 1.60, 1.8)], [0.035, 0.032], 7)
	_prop(kit, Transform3D(Basis(), at))
	Structures._solid(_village.get_child(-1), Vector3(0.4, 1.7, 3.3), Vector3(0, 0.85, 0))
	# The net hangs over the pole and runs out on the ground at his feet.
	var cloth := MeshKit.new()
	var skin := net()
	var cols := 9
	var rows := [Vector2(-0.16, 0.55), Vector2(-0.07, 1.20), Vector2(0.0, 1.655), Vector2(0.10, 1.25), Vector2(0.20, 0.80), Vector2(0.34, 0.50), Vector2(0.50, 0.16), Vector2(0.72, 0.03)]
	var point := func(i: int, j: int) -> Vector3:
		var f := float(i) / cols
		var r: Vector2 = rows[j]
		var sag := 0.0 if j == 2 else 0.10 * sin(f * 9.0 + j * 0.7)
		var p := Vector3(r.x + sag * 0.35, r.y + (sag * 0.25 if j < 6 else 0.0), lerpf(-1.45, 1.45, f) + 0.05 * sin(j * 2.1 + i))
		p.y += (_ground(at.x + p.x, at.z + p.z).y - at.y) * (1.0 if j > 5 else 0.0)
		return p
	for i in cols:
		for j in rows.size() - 1:
			cloth.quad(skin, [point.call(i, j), point.call(i, j + 1), point.call(i + 1, j + 1), point.call(i + 1, j)],
				[Vector2(i * 1.6, j * 1.9), Vector2(i * 1.6, j * 1.9 + 1.9), Vector2(i * 1.6 + 1.6, j * 1.9 + 1.9), Vector2(i * 1.6 + 1.6, j * 1.9)], Color.WHITE, Vector3(1, 0.3, 0).normalized())
	var hung := Mats.instance(cloth.commit(), false)
	hung.position = at
	hung.visibility_range_end = 45.0
	add_child(hung)
	var floats := MeshKit.new()
	for i in 9:
		var p: Vector3 = point.call(i, 7) + Vector3(0.03, 0.03, 0.1)
		floats.tube(Mats.textured("planks", Color(1.5, 1.2, 0.9)), [p - Vector3(0, 0, 0.05), p + Vector3(0, 0, 0.05)], [0.035, 0.035], 7)
	_prop(floats, Transform3D(Basis(), at))
	var feet := _ground(at.x + 0.84, at.z + 0.1)
	_stool(feet + Vector3(0.40, 0, 0))
	jobs["Torstein"] = [{"do": "mend", "stand": _facing(feet, at + Vector3(0, 0, 0.1)), "spot": Vector3(feet.x - 0.42, at.y + 0.83, feet.z), "n": 14, "tool": func() -> Node3D: return Toil.needle()}]


## A length of trunk to sit on, as high as a bench.
func _stool(at: Vector3) -> void:
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark"), [Vector3(0, -0.15, 0), Vector3(0, 0.48, 0)], [0.25, 0.23], 11)
	kit.tube(Mats.textured("planks", Color(1.7, 1.45, 1.15)), [Vector3(0, 0.48, 0), Vector3(0, 0.485, 0)], [0.23, 0.01], 11)
	_prop(kit, Transform3D(Basis(), _ground(at.x, at.z)))


# --- Sigrid ----------------------------------------------------------------

const POT := Vector2(5.2, -3.6)

func _kitchen() -> void:
	var at := _ground(POT.x, POT.y)
	var kit := MeshKit.new()
	var iron := Mats.flat(Color(0.10, 0.10, 0.105), 0.55, 0.5)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		kit.beam(Norse.timber(), Vector3(cos(a) * 0.85, -0.1, sin(a) * 0.85), Vector3(-cos(a) * 0.06, 2.05, -sin(a) * 0.06), 0.07)
	kit.tube(iron, [Vector3(0, 1.92, 0), Vector3(0, 1.08, 0)], [0.011, 0.011], 5)
	var ring: Array = []
	for k in 9:
		var a := PI * k / 8.0
		ring.append(Vector3(cos(a) * 0.30, 0.86 + sin(a) * 0.24, 0))
	kit.tube(iron, ring, range(9).map(func(_k: int) -> float: return 0.010), 5)
	kit.tube(iron, [Vector3(0, 0.40, 0), Vector3(0, 0.43, 0), Vector3(0, 0.54, 0), Vector3(0, 0.70, 0), Vector3(0, 0.84, 0), Vector3(0, 0.89, 0), Vector3(0, 0.89, 0), Vector3(0, 0.78, 0)], [0.03, 0.18, 0.31, 0.345, 0.30, 0.325, 0.29, 0.28], 16)
	# Broth with the good bits floating in it.
	kit.tube(Mats.flat(Color(0.17, 0.10, 0.045), 0.3), [Vector3(0, 0.801, 0), Vector3(0, 0.80, 0)], [0.001, 0.285], 14)
	for i in 8:
		var a := i * 2.4
		var r := 0.05 + 0.023 * i
		kit.tube(Mats.flat([Color(0.72, 0.36, 0.12), Color(0.36, 0.15, 0.08), Color(0.55, 0.60, 0.24)][i % 3], 0.5), [Vector3(cos(a) * r, 0.795, sin(a) * r), Vector3(cos(a) * r, 0.815, sin(a) * r), Vector3(cos(a) * r, 0.82, sin(a) * r)], [0.028, 0.024, 0.002], 6)
	for i in 9:
		var a := TAU * i / 9.0
		kit.tube(Mats.textured("rock", Color(0.75, 0.72, 0.68)), [Vector3(cos(a) * 0.52, -0.05, sin(a) * 0.52), Vector3(cos(a) * 0.52, 0.06, sin(a) * 0.52), Vector3(cos(a) * 0.51, 0.13, sin(a) * 0.51)], [0.12, 0.115, 0.03], 7)
	for i in 4:
		var a := i * 1.57 + 0.3
		kit.tube(Mats.textured("bark", Color(0.5, 0.45, 0.4)), [Vector3(cos(a) * 0.40, 0.03, sin(a) * 0.40), Vector3(cos(a) * -0.05, 0.20, sin(a) * -0.05)], [0.05, 0.04], 6)
	_prop(kit, Transform3D(Basis(), at), Vector3(0.9, 0.9, 0.9))
	var fire := Structures.flames(at + Vector3(0, 0.10, 0), 0.5)
	fire.visibility_range_end = 45.0
	add_child(fire)
	var steam := Structures._particles(at + Vector3(0, 0.92, 0), 7, 2.2, 0.5, false, [Color(0.9, 0.9, 0.92, 0.0), Color(0.9, 0.9, 0.92, 0.26), Color(0.9, 0.9, 0.92, 0.0)], [0.6, 2.0])
	steam.direction = Vector3.UP
	steam.spread = 8.0
	steam.gravity = Vector3(0.1, 0.2, 0)
	steam.initial_velocity_min = 0.3
	steam.initial_velocity_max = 0.6
	steam.visibility_range_end = 30.0
	add_child(steam)
	# A board with what goes in next.
	var feet := _ground(at.x + 0.80, at.z + 0.12)
	var board := _ground(at.x + 0.75, at.z - 1.25)
	var table := MeshKit.new()
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.2, 0.2]:
			table.beam(Norse.timber(), Vector3(x, -0.1, z), Vector3(x * 0.92, 0.76, z * 0.8), 0.07)
	table.box(Norse.timber(true), Transform3D(Basis(), Vector3(0, 0.79, 0)), Vector3(1.25, 0.06, 0.52), 2)
	for i in 5:
		var o := Vector3(-0.48 + i * 0.09, 0.86, -0.10 + 0.07 * (i % 2))
		table.tube(Mats.flat([Color(0.78, 0.36, 0.10), Color(0.80, 0.76, 0.62)][i % 2], 0.7), [o + Vector3(-0.01, 0, -0.11), o, o + Vector3(0, 0.0, 0.09)], [0.004, 0.028, 0.022], 7)
	table.tube(Mats.textured("planks", Color(1.25, 0.95, 0.7)), [Vector3(0.42, 0.82, 0), Vector3(0.42, 0.90, 0), Vector3(0.42, 0.90, 0), Vector3(0.42, 0.84, 0)], [0.09, 0.14, 0.125, 0.07], 12)
	_prop(table, Transform3D(Basis(), board), Vector3(1.2, 0.85, 0.5))
	var joint := Toil.meat(0.10, 0.0)
	joint.position = board + Vector3(0.08, 0.87, 0)
	joint.rotation = Vector3(0, 0.6, PI * 0.5)
	joint.visibility_range_end = 20.0
	add_child(joint)
	var cook := _ground(board.x, board.z + 0.62)
	jobs["Sigrid"] = [{"do": "stir", "stand": _facing(feet, at), "spot": at + Vector3(0.10, 0.74, 0), "n": 9, "tool": func() -> Node3D: return Toil.stick(0.66)},
		{"do": "slice", "stand": _facing(cook, board), "spot": board + Vector3(0.08, 0.90, 0.04), "n": 8, "tool": func() -> Node3D: return CharacterRig.make_seax()}]


# --- Ragnhild --------------------------------------------------------------

func _loom() -> void:
	var at := _ground(-6.7, -11.9)
	var turned := Transform3D(Basis(Vector3.UP, 0.9), at)
	var kit := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		kit.beam(Norse.timber(), Vector3(s * 0.72, -0.15, 0.22), Vector3(s * 0.72, 1.95, -0.10), 0.09)
		kit.beam(Norse.timber(), Vector3(s * 0.72, -0.15, -0.62), Vector3(s * 0.72, 1.55, -0.06), 0.08)
	kit.tube(Toil._ash(), [Vector3(-0.90, 1.90, -0.06), Vector3(0.90, 1.90, -0.06)], [0.05, 0.05], 9)
	kit.tube(Toil._ash(), [Vector3(-0.78, 0.98, 0.16), Vector3(0.78, 0.98, 0.16)], [0.022, 0.022], 7)
	# Finished cloth above, bare threads with their stones below.
	var wool := Mats.textured("cloth", Color(0.62, 0.17, 0.13), 1.5)
	var band := Mats.textured("cloth", Color(1.0, 0.80, 0.42), 1.5)
	for part: Array in [[1.86, 1.62, wool], [1.62, 1.56, band], [1.56, 1.36, wool]]:
		var q := [Vector3(-0.60, part[0], lerpf(0.10, -0.07, part[0] / 1.9) + 0.03), Vector3(-0.60, part[1], lerpf(0.10, -0.07, part[1] / 1.9) + 0.03), Vector3(0.60, part[1], lerpf(0.10, -0.07, part[1] / 1.9) + 0.03), Vector3(0.60, part[0], lerpf(0.10, -0.07, part[0] / 1.9) + 0.03)]
		kit.quad(part[2], q, [Vector2(0, 0), Vector2(0, 0.3), Vector2(1.2, 0.3), Vector2(1.2, 0)], Color.WHITE, Vector3(0, 0.1, 1).normalized())
		var back := q.duplicate()
		back.reverse()
		kit.quad(part[2], back, [Vector2(0, 0), Vector2(0, 0.3), Vector2(1.2, 0.3), Vector2(1.2, 0)], Color.WHITE, Vector3(0, 0, -1))
	var thread := Mats.flat(Color(0.70, 0.62, 0.48))
	var stone := Mats.flat(Color(0.36, 0.27, 0.21))
	for i in 19:
		var x := -0.58 + i * 0.0645
		kit.tube(thread, [Vector3(x, 1.37, 0.035), Vector3(x, 0.98, 0.14 if i % 2 else 0.02), Vector3(x, 0.34, 0.10 if i % 2 else -0.02)], [0.005, 0.005, 0.005], 3)
		if i % 2 == 0:
			kit.tube(stone, [Vector3(x - 0.02, 0.27, 0.04), Vector3(x + 0.02, 0.27, 0.04)], [0.05, 0.05], 8)
	_prop(kit, turned, Vector3.ZERO)
	Structures._solid(_village.get_child(-1), Vector3(1.6, 1.9, 0.5), Vector3(0, 0.95, -0.2))
	var feet: Vector3 = turned * Vector3(0, 0, 0.66)
	jobs["Ragnhild"] = [{"do": "weave", "stand": _facing(feet, turned.origin), "spot": turned * Vector3(0, 1.30, 0.09), "n": 10, "tool": func() -> Node3D: return Toil.needle()}]


# --- Freydis, Steinar, Auður, Toke, Dalla ------------------------------------

## Drives tarred wool between the strakes of the upturned boat.
func _boat() -> void:
	var hull := Transform3D(Basis(Vector3.UP, 0.9), _ground(-7.4, _terrain.shore_z(3.0) - 4.6))
	var feet: Vector3 = hull * Vector3(1.02, 0, 0.3)
	var seam: Vector3 = hull * Vector3(0.42, 0.62, 0.3)
	jobs["Freydis"] = [{"do": "hammer", "stand": _facing(feet, seam), "spot": seam, "n": 11, "tool": func() -> Node3D: return Toil.hammer(), "sound": ["step_wood", -4.0]}]


func _whetstone() -> void:
	var feet := _ground(-23.6, -6.2)
	_stool(feet + Vector3(0, 0, -0.40))
	jobs["Steinar"] = [{"do": "hone", "stand": Vector3(feet.x, feet.z, PI), "spot": feet + Vector3(0.0, 0.74, 0.34), "n": 12, "tool": func() -> Node3D: return _stone(), "aid": func() -> Node3D: return CharacterRig.make_sword()}]


static func _stone() -> Node3D:
	var kit := MeshKit.new()
	kit.box(Mats.flat(Color(0.42, 0.43, 0.42), 0.8), Transform3D(Basis(), Vector3(0, 0.04, 0)), Vector3(0.022, 0.16, 0.035))
	return Mats.instance(kit.commit())


func _herbs() -> void:
	var at := _ground(26.6, -6.2)
	var kit := MeshKit.new()
	kit.tube(Mats.textured("rock", Color(1.1, 1.08, 1.0)), [Vector3(0, -0.02, 0), Vector3(0, 0.05, 0), Vector3(0, 0.19, 0), Vector3(0, 0.19, 0), Vector3(0, 0.08, 0)], [0.10, 0.13, 0.165, 0.13, 0.05], 13)
	kit.tube(Mats.flat(Color(0.25, 0.36, 0.12)), [Vector3(0, 0.131, 0), Vector3(0, 0.13, 0)], [0.001, 0.10], 10)
	for i in 7:
		var o := Vector3(0.34 + 0.03 * i, 0.03, -0.10 + 0.04 * (i % 3))
		kit.tube(Mats.flat([Color(0.34, 0.48, 0.18), Color(0.55, 0.42, 0.62)][i % 2]), [o, o + Vector3(0.03, 0.02, 0.16), o + Vector3(0.05, 0.01, 0.26)], [0.006, 0.016, 0.002], 5)
	_prop(kit, Transform3D(Basis(), at))
	var feet := _ground(at.x, at.z + 0.62)
	jobs["Audur"] = [{"do": "grind", "stand": _facing(feet, at), "spot": at + Vector3(0, 0.15, 0), "n": 12, "tool": func() -> Node3D: return Toil.stick(0.26)}]


## Toke pins planks on a trestle.
func _planks() -> void:
	var at := _ground(7.4, 16.4)
	var kit := MeshKit.new()
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.25, 0.25]:
			kit.beam(Norse.timber(), Vector3(x, -0.15, z * 1.3), Vector3(x, 0.72, z * 0.4), 0.08)
		kit.beam(Norse.timber(), Vector3(x, 0.72, -0.32), Vector3(x, 0.72, 0.32), 0.10)
	for i in 3:
		kit.box(Norse.timber(true), Transform3D(Basis(Vector3.UP, 0.02 * i), Vector3(0.05 * i, 0.795, -0.2 + i * 0.2)), Vector3(2.5, 0.045, 0.185), 0)
	_prop(kit, Transform3D(Basis(), at), Vector3(2.3, 0.8, 0.5))
	var feet := _ground(at.x + 0.2, at.z + 0.78)
	jobs["Toke"] = [{"do": "hammer", "stand": _facing(feet, at + Vector3(0.2, 0, 0)), "spot": at + Vector3(0.2, 0.84, 0.16), "n": 8, "tool": func() -> Node3D: return Toil.hammer(), "aid": func() -> Node3D: return Toil.nail(), "sound": ["step_wood", -3.0]}]


func _feed() -> void:
	var feet := _ground(3.6, 11.4)
	jobs["Dalla"] = [{"do": "sow", "stand": Vector3(feet.x, feet.z, 0.6), "spot": feet, "n": 6, "aid": func() -> Node3D: return Toil.pouch()}]
