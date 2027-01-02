class_name Toil

## How people move at their work: for every trade the way of the tool through
## one stroke, in the worker's own space (+Z ahead, +Y up, -X the right hand),
## told from the spot being worked on. CharacterRig lays arms, back and knees
## over it; whoever works turns the clock.

## clip: what the legs do. time: seconds for one stroke. hit: when it lands.
## long: from the grip to the working end. edge: where the edge or face looks.
## r: [t, working end, way from grip to end]; l: [t, left hand, its thumb],
## or haft: the left hand holds the tool this far from the right one.
## b: [t, back, knees, turn to the left]. A fourth entry makes it gather speed.
const KINDS := {
	"knife": {"clip": "Fixing_Kneeling", "time": 0.85, "hit": 0.45, "long": 0.24, "edge": Vector3(0, -1, 0.2),
		"r": [[0.0, Vector3(-0.17, 0.03, -0.02), Vector3(0.55, -0.45, 0.70)], [0.45, Vector3(0.02, -0.03, 0.02), Vector3(0.65, -0.35, 0.60)], [0.75, Vector3(0.14, 0.02, 0.0), Vector3(0.75, -0.25, 0.50)], [1.0, Vector3(-0.17, 0.03, -0.02), Vector3(0.55, -0.45, 0.70)]],
		"l": [[0.0, Vector3(0.17, 0.05, 0.0), Vector3(-0.6, 0.2, 0.7)], [0.55, Vector3(0.20, 0.15, -0.10), Vector3(-0.5, 0.4, 0.7)], [1.0, Vector3(0.17, 0.05, 0.0), Vector3(-0.6, 0.2, 0.7)]],
		"b": [[0.0, 0.10, 0.0, 0.05], [0.5, 0.18, 0.0, -0.06], [1.0, 0.10, 0.0, 0.05]]},
	"shovel": {"clip": "Idle", "time": 1.70, "hit": 0.30, "long": 1.10, "edge": Vector3(0, 0.3, -1), "haft": 0.52,
		"r": [[0.0, Vector3(0, 0.34, -0.06), Vector3(0.10, -0.86, 0.50)], [0.30, Vector3(0, -0.10, 0.0), Vector3(0.08, -0.84, 0.54), 1], [0.46, Vector3(0, -0.07, -0.02), Vector3(0.10, -0.58, 0.81)], [0.66, Vector3(0.10, 0.42, 0.02), Vector3(0.25, -0.30, 0.92)], [0.80, Vector3(0.72, 0.50, -0.10), Vector3(0.80, -0.22, 0.55), 1], [1.0, Vector3(0, 0.34, -0.06), Vector3(0.10, -0.86, 0.50)]],
		"b": [[0.0, 0.16, 0.05, 0.0], [0.30, 0.42, 0.20, 0.0, 1], [0.46, 0.44, 0.22, 0.0], [0.66, 0.20, 0.07, 0.10], [0.80, 0.14, 0.05, 0.55], [1.0, 0.16, 0.05, 0.0]]},
	"shears": {"clip": "Fixing_Kneeling", "time": 0.62, "hit": 0.5, "long": 0.25, "edge": Vector3(0, 1, 0),
		"r": [[0.0, Vector3(-0.10, 0.02, -0.03), Vector3(0.60, 0.05, 0.80)], [0.5, Vector3(0.03, 0.0, 0.02), Vector3(0.70, 0.0, 0.72)], [1.0, Vector3(-0.10, 0.02, -0.03), Vector3(0.60, 0.05, 0.80)]],
		"l": [[0.0, Vector3(0.20, 0.12, -0.04), Vector3(-0.7, 0.1, 0.7)], [0.5, Vector3(0.21, 0.17, -0.09), Vector3(-0.7, 0.3, 0.7)], [1.0, Vector3(0.20, 0.12, -0.04), Vector3(-0.7, 0.1, 0.7)]],
		"b": [[0.0, 0.06, 0.0, 0.0], [0.5, 0.11, 0.0, 0.05], [1.0, 0.06, 0.0, 0.0]]},
	"milk": {"clip": "Fixing_Kneeling", "time": 0.90, "hit": 0.25, "long": 0.0, "edge": Vector3(0, 0, 1),
		"r": [[0.0, Vector3(-0.05, 0.02, 0.0), Vector3(0, 1, 0.15)], [0.25, Vector3(-0.05, -0.05, 0.0), Vector3(0, 1, 0.15)], [0.5, Vector3(-0.05, 0.03, 0.0), Vector3(0, 1, 0.15)], [1.0, Vector3(-0.05, 0.02, 0.0), Vector3(0, 1, 0.15)]],
		"l": [[0.0, Vector3(0.05, 0.03, 0.0), Vector3(0, 1, 0.15)], [0.5, Vector3(0.05, 0.03, 0.0), Vector3(0, 1, 0.15)], [0.75, Vector3(0.05, -0.05, 0.0), Vector3(0, 1, 0.15)], [1.0, Vector3(0.05, 0.03, 0.0), Vector3(0, 1, 0.15)]],
		"b": [[0.0, 0.14, 0.0, 0.0], [1.0, 0.14, 0.0, 0.0]]},
	"sickle": {"clip": "Idle", "time": 1.05, "hit": 0.48, "long": 0.30, "edge": Vector3(1, 0, 0),
		"r": [[0.0, Vector3(-0.44, 0.10, 0.02), Vector3(0.05, -0.10, 1.0)], [0.28, Vector3(-0.50, 0.06, 0.06), Vector3(-0.15, -0.12, 1.0)], [0.55, Vector3(0.16, 0.0, -0.06), Vector3(0.75, -0.10, 0.65), 1], [0.75, Vector3(0.10, 0.10, -0.10), Vector3(0.5, 0.0, 0.85)], [1.0, Vector3(-0.44, 0.10, 0.02), Vector3(0.05, -0.10, 1.0)]],
		"l": [[0.0, Vector3(0.20, 0.34, 0.0), Vector3(0, 1, 0.1)], [0.28, Vector3(0.03, 0.30, 0.05), Vector3(0, 1, 0.1)], [0.55, Vector3(0.05, 0.30, 0.0), Vector3(0, 1, 0.1)], [0.78, Vector3(0.34, 0.52, -0.28), Vector3(0.3, 0.8, 0.3)], [1.0, Vector3(0.20, 0.34, 0.0), Vector3(0, 1, 0.1)]],
		"b": [[0.0, 0.50, 0.17, -0.10], [0.28, 0.56, 0.22, -0.16], [0.55, 0.56, 0.22, 0.14], [0.78, 0.34, 0.10, 0.22], [1.0, 0.50, 0.17, -0.10]]},
	"sow": {"clip": "Idle", "time": 0.95, "hit": 0.50, "long": 0.0, "edge": Vector3(1, 0, 0),
		"r": [[0.0, Vector3(0.16, 0.95, -0.44), Vector3(0.3, 0.3, 0.9)], [0.25, Vector3(0.16, 0.90, -0.42), Vector3(0.3, 0.3, 0.9)], [0.55, Vector3(-0.42, 1.02, -0.02), Vector3(-0.6, 0.1, 0.8), 1], [1.0, Vector3(0.16, 0.95, -0.44), Vector3(0.3, 0.3, 0.9)]],
		"l": [[0.0, Vector3(0.20, 0.88, -0.42), Vector3(-0.9, 0.1, 0.3)], [1.0, Vector3(0.20, 0.88, -0.42), Vector3(-0.9, 0.1, 0.3)]],
		"b": [[0.0, 0.10, 0.0, 0.14], [0.55, 0.13, 0.0, -0.16], [1.0, 0.10, 0.0, 0.14]]},
	"hammer": {"clip": "Idle", "time": 1.05, "hit": 0.46, "long": 0.30, "edge": Vector3(0, -1, 0),
		"r": [[0.0, Vector3(-0.03, 0.18, -0.08), Vector3(0.10, 0.25, 0.95)], [0.30, Vector3(-0.16, 0.66, -0.34), Vector3(0.02, 0.92, 0.25)], [0.46, Vector3(0, 0.03, 0), Vector3(0.14, -0.12, 0.98), 1], [0.56, Vector3(0, 0.09, 0), Vector3(0.14, 0.05, 0.98)], [0.66, Vector3(0, 0.035, 0), Vector3(0.14, -0.08, 0.98)], [1.0, Vector3(-0.03, 0.18, -0.08), Vector3(0.10, 0.25, 0.95)]],
		"l": [[0.0, Vector3(0.20, 0.06, -0.34), Vector3(-0.45, -0.1, 0.9)], [0.66, Vector3(0.20, 0.06, -0.34), Vector3(-0.45, -0.1, 0.9)], [0.82, Vector3(0.21, 0.09, -0.35), Vector3(-0.45, -0.05, 0.9)], [1.0, Vector3(0.20, 0.06, -0.34), Vector3(-0.45, -0.1, 0.9)]],
		"b": [[0.0, 0.16, 0.03, 0.0], [0.30, 0.04, 0.0, -0.20], [0.46, 0.30, 0.06, 0.08, 1], [1.0, 0.16, 0.03, 0.0]]},
	"split": {"clip": "Idle", "time": 1.55, "hit": 0.56, "long": 0.46, "edge": Vector3(0, -1, 0), "haft": -0.17,
		"r": [[0.0, Vector3(-0.05, 0.10, -0.10), Vector3(0.05, -0.30, 0.95)], [0.18, Vector3(-0.05, 0.14, -0.10), Vector3(0.05, -0.20, 0.97)], [0.42, Vector3(-0.06, 1.52, -0.72), Vector3(0.0, 0.62, -0.78)], [0.56, Vector3(0, 0.0, 0), Vector3(0.0, -0.18, 0.98), 1], [0.72, Vector3(0, 0.0, 0), Vector3(0.0, -0.18, 0.98)], [1.0, Vector3(-0.05, 0.10, -0.10), Vector3(0.05, -0.30, 0.95)]],
		"b": [[0.0, 0.30, 0.06, 0.0], [0.18, 0.28, 0.06, 0.0], [0.42, -0.14, 0.0, 0.0], [0.56, 0.58, 0.20, 0.0, 1], [0.72, 0.56, 0.20, 0.0], [1.0, 0.30, 0.06, 0.0]]},
	"mend": {"clip": "Sitting_Idle", "time": 1.9, "hit": 0.5, "long": 0.06, "edge": Vector3(0, -1, 0),
		"r": [[0.0, Vector3(-0.10, 0.08, -0.04), Vector3(0.7, -0.2, 0.5)], [0.3, Vector3(0.0, -0.02, 0.02), Vector3(0.8, -0.3, 0.4)], [0.6, Vector3(-0.15, 0.24, 0.02), Vector3(0.5, 0.3, 0.6)], [1.0, Vector3(-0.10, 0.08, -0.04), Vector3(0.7, -0.2, 0.5)]],
		"l": [[0.0, Vector3(0.11, 0.0, -0.02), Vector3(-0.8, 0.2, 0.4)], [0.5, Vector3(0.12, 0.04, -0.03), Vector3(-0.8, 0.2, 0.4)], [1.0, Vector3(0.11, 0.0, -0.02), Vector3(-0.8, 0.2, 0.4)]],
		"b": [[0.0, 0.16, 0.0, 0.0], [0.5, 0.20, 0.0, 0.03], [1.0, 0.16, 0.0, 0.0]]},
	"stir": {"clip": "Idle", "time": 1.7, "hit": 0.5, "long": 0.62, "edge": Vector3(1, 0, 0),
		"r": [[0.0, Vector3(0.0, 0.0, 0.10), Vector3(0.15, -0.90, 0.40)], [0.25, Vector3(0.10, 0.0, 0.0), Vector3(0.28, -0.90, 0.34)], [0.5, Vector3(0.0, 0.0, -0.10), Vector3(0.15, -0.94, 0.25)], [0.75, Vector3(-0.10, 0.0, 0.0), Vector3(0.02, -0.92, 0.34)], [1.0, Vector3(0.0, 0.0, 0.10), Vector3(0.15, -0.90, 0.40)]],
		"b": [[0.0, 0.34, 0.05, 0.0], [0.5, 0.30, 0.05, 0.05], [1.0, 0.34, 0.05, 0.0]]},
	"roast": {"clip": "Fixing_Kneeling", "time": 2.4, "hit": 0.5, "long": 0.66, "edge": Vector3(1, 0, 0),
		"r": [[0.0, Vector3(0.0, 0.0, 0.0), Vector3(0.10, -0.05, 1.0)], [0.5, Vector3(0.04, 0.03, 0.02), Vector3(0.16, 0.0, 1.0)], [1.0, Vector3(0.0, 0.0, 0.0), Vector3(0.10, -0.05, 1.0)]],
		"b": [[0.0, 0.02, 0.0, 0.0], [1.0, 0.02, 0.0, 0.0]]},
	"eat": {"clip": "Idle", "time": 1.1, "hit": 0.45, "long": 0.10, "edge": Vector3(0, 1, 0),
		"r": [[0.0, Vector3(-0.06, -0.34, 0.12), Vector3(0.5, 0.4, 0.5)], [0.35, Vector3(0.0, 0.0, 0.0), Vector3(0.55, 0.35, -0.55)], [0.6, Vector3(0.0, -0.01, 0.01), Vector3(0.55, 0.35, -0.55)], [1.0, Vector3(-0.06, -0.34, 0.12), Vector3(0.5, 0.4, 0.5)]],
		"b": [[0.0, 0.04, 0.0, 0.0], [0.45, 0.10, 0.0, 0.0], [1.0, 0.04, 0.0, 0.0]]},
}


static func at(rows: Array, t: float, column: int) -> Variant:
	t = clampf(t, 0.0, 1.0)
	for i in range(1, rows.size()):
		var b: Array = rows[i]
		if t <= b[0]:
			var a: Array = rows[i - 1]
			var k := inverse_lerp(a[0], b[0], t)
			# A blow gathers speed all the way; everything else eases in and out.
			k = k * k if typeof(b[-1]) == TYPE_INT else smoothstep(0.0, 1.0, k)
			if a[column] is Vector3:
				return (a[column] as Vector3).lerp(b[column], k)
			return lerpf(a[column], b[column], k)
	return rows[-1][column]


# --- Tools ---------------------------------------------------------------
# Every tool points up its own +Y with the grip at 0.

static func _iron() -> StandardMaterial3D:
	return Mats.flat(Color(0.33, 0.33, 0.34), 0.5, 0.75)


static func _bright() -> StandardMaterial3D:
	return Mats.flat(Color(0.66, 0.67, 0.69), 0.28, 0.85)


static func _ash() -> StandardMaterial3D:
	return Mats.textured("planks", Color(1.15, 0.86, 0.60))


static func tool(kind: String) -> Node3D:
	match kind:
		"knife": return CharacterRig.make_seax()
		"shovel": return shovel()
		"shears": return shears()
		"sickle": return sickle()
		"hammer": return hammer()
		"split": return CharacterRig.make_axe()
		"stir": return stick(0.66)
		"mend": return needle()
	return null


## A wooden spade shod with iron, and a clod that rides on it.
static func shovel() -> Node3D:
	var kit := MeshKit.new()
	kit.tube(_ash(), [Vector3(0, -0.10, 0), Vector3(0, 0.40, 0), Vector3(0, 0.86, 0)], [0.018, 0.019, 0.021], 8)
	kit.tube(_ash(), [Vector3(0, -0.10, -0.065), Vector3(0, -0.10, 0.065)], [0.016, 0.016], 7)
	var wood := Mats.textured("planks", Color(0.95, 0.72, 0.50))
	kit.box(wood, Transform3D(Basis(), Vector3(0, 0.95, 0)), Vector3(0.026, 0.25, 0.19))
	kit.box(_iron(), Transform3D(Basis(), Vector3(0, 1.07, 0)), Vector3(0.030, 0.07, 0.20))
	kit.box(_bright(), Transform3D(Basis(), Vector3(0, 1.115, 0)), Vector3(0.010, 0.05, 0.18))
	var root := Mats.instance(kit.commit())
	var soil := MeshKit.new()
	soil.tube(Mats.textured("dirt", Color(0.62, 0.40, 0.28)), [Vector3(0.01, 0.84, 0), Vector3(0.035, 0.90, 0.01), Vector3(0.045, 1.00, -0.01), Vector3(0.02, 1.10, 0)], [0.02, 0.085, 0.095, 0.03], 7)
	var load_ := Mats.instance(soil.commit())
	load_.name = "Load"
	load_.visible = false
	root.add_child(load_)
	return root


static func hammer() -> Node3D:
	var kit := MeshKit.new()
	kit.tube(_ash(), [Vector3(0, -0.10, 0), Vector3(0, 0.05, 0), Vector3(0, 0.33, 0)], [0.017, 0.015, 0.014], 8)
	kit.box(_iron(), Transform3D(Basis(), Vector3(0.0, 0.30, 0)), Vector3(0.125, 0.052, 0.052))
	kit.box(_bright(), Transform3D(Basis(), Vector3(0.066, 0.30, 0)), Vector3(0.012, 0.046, 0.046))
	return Mats.instance(kit.commit())


## Two reins and two jaws. `hot` puts a glowing bar between them.
static func tongs(hot := false) -> Node3D:
	var kit := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		kit.tube(_iron(), [Vector3(s * 0.020, -0.10, 0), Vector3(s * 0.016, 0.10, 0), Vector3(0, 0.20, s * 0.006), Vector3(-s * 0.018, 0.25, 0), Vector3(-s * 0.010, 0.36, 0)], [0.007, 0.008, 0.009, 0.008, 0.006], 6)
	var root := Mats.instance(kit.commit())
	if hot:
		var bar := MeshKit.new()
		bar.box(Mats.flat(Color(1.0, 0.36, 0.08), 0.8, 0.0, 2.2), Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(0.030, 0.24, 0.018))
		root.add_child(Mats.instance(bar.commit(), false))
	return root


static func sickle() -> Node3D:
	var kit := MeshKit.new()
	kit.tube(_ash(), [Vector3(0, -0.085, 0), Vector3(0, -0.06, 0), Vector3(0, 0.04, 0), Vector3(0, 0.07, 0)], [0.008, 0.018, 0.015, 0.011], 8)
	# The blade leaves the handle, swings out and hooks back.
	for i in 12:
		var q: Array = []
		for c: Array in [[i, 0], [i, 1], [i + 1, 1], [i + 1, 0]]:
			var f: float = c[0] / 12.0
			var a := lerpf(-0.35, 2.75, f)
			var r: float = 0.155 - c[1] * 0.030 * sin(PI * clampf(f * 0.95 + 0.08, 0.0, 1.0))
			q.append(Vector3(0.155 - cos(a) * r - 0.005, 0.12 + sin(a) * r, 0))
		for s: float in [-1.0, 1.0]:
			var p := q.duplicate()
			if s < 0.0:
				p.reverse()
			kit.quad(_bright(), p, [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Color.WHITE, Vector3(0, 0.15, s).normalized())
	return Mats.instance(kit.commit())


## Sheep shears: one spring, two blades that close on each other.
static func shears() -> Node3D:
	var root := Node3D.new()
	for s: float in [-1.0, 1.0]:
		var kit := MeshKit.new()
		kit.tube(_iron(), [Vector3(0, -0.09, 0), Vector3(s * 0.030, -0.065, 0), Vector3(s * 0.034, 0.0, 0), Vector3(s * 0.016, 0.085, 0)], [0.007, 0.007, 0.007, 0.006], 6)
		kit.box(_bright(), Transform3D(Basis(Vector3.BACK, s * 0.07), Vector3(s * 0.010, 0.165, s * 0.003)), Vector3(0.030, 0.17, 0.004))
		var half := Mats.instance(kit.commit())
		half.name = "Left" if s < 0.0 else "Right"
		root.add_child(half)
	return root


static func stick(long: float) -> Node3D:
	var kit := MeshKit.new()
	kit.tube(_ash(), [Vector3(0, -0.12, 0), Vector3(0, long * 0.9, 0), Vector3(0, long, 0)], [0.012, 0.014, 0.022], 7)
	return Mats.instance(kit.commit())


## A joint of meat on a stick; `done` runs from raw to roasted.
static func spit(done := 0.0) -> Node3D:
	var root := stick(0.60)
	var lump := meat(0.085, done)
	lump.position.y = 0.62
	lump.name = "Meat"
	root.add_child(lump)
	return root


static func needle() -> Node3D:
	var kit := MeshKit.new()
	kit.box(Mats.flat(Color(0.80, 0.74, 0.60), 0.5), Transform3D(Basis(), Vector3(0, 0.05, 0)), Vector3(0.018, 0.16, 0.004))
	return Mats.instance(kit.commit())


static func bucket(milk := 0.0) -> Node3D:
	var kit := MeshKit.new()
	var wood := Mats.textured("planks", Color(1.10, 0.84, 0.60), 2.0)
	var n := 14
	for i in n:
		var q: Array = []
		var inner: Array = []
		for c: Array in [[i, 0], [i, 1], [i + 1, 1], [i + 1, 0]]:
			var a: float = TAU * c[0] / n
			var r: float = lerpf(0.115, 0.145, c[1])
			q.append(Vector3(cos(a) * r, c[1] * 0.25, sin(a) * r))
			inner.append(Vector3(cos(a) * (r - 0.014), 0.012 + c[1] * 0.238, sin(a) * (r - 0.014)))
		var mid: float = TAU * (i + 0.5) / n
		var out := Vector3(cos(mid), 0, sin(mid))
		kit.quad(wood, q, [Vector2(i * 0.3, 0.5), Vector2(i * 0.3, 0), Vector2(i * 0.3 + 0.28, 0), Vector2(i * 0.3 + 0.28, 0.5)], Color.WHITE, out)
		inner.reverse()
		kit.quad(wood, inner, [Vector2(i * 0.3, 0.5), Vector2(i * 0.3, 0), Vector2(i * 0.3 + 0.28, 0), Vector2(i * 0.3 + 0.28, 0.5)], Color(0.55, 0.5, 0.45), -out)
	for y: float in [0.05, 0.19]:
		var r := lerpf(0.118, 0.148, y / 0.25)
		var ring: Array = []
		for k in 17:
			ring.append(Vector3(cos(k * TAU / 16.0) * r, y, sin(k * TAU / 16.0) * r))
		kit.tube(_iron(), ring, range(17).map(func(_k: int) -> float: return 0.006), 5)
	var bow: Array = []
	for k in 9:
		var a := PI * k / 8.0
		bow.append(Vector3(cos(a) * 0.145, 0.245 - sin(a) * 0.05, 0.13 * sin(a) + 0.02))
	kit.tube(_iron(), bow, range(9).map(func(_k: int) -> float: return 0.005), 5)
	var root := Mats.instance(kit.commit())
	var top := MeshKit.new()
	top.tube(Mats.flat(Color(0.93, 0.90, 0.82), 0.35), [Vector3(0, 0.001, 0), Vector3.ZERO], [0.001, 0.126], 14)
	var white := Mats.instance(top.commit(), false)
	white.name = "Milk"
	white.position.y = lerpf(0.02, 0.20, milk)
	white.visible = milk > 0.0
	root.add_child(white)
	return root


static var _flesh := {}


## A cut of meat with a rind of fat.
static func meat(size: float, done := 0.0) -> Node3D:
	var red := Color(0.33, 0.055, 0.035).lerp(Color(0.25, 0.115, 0.05), done)
	var fat := Color(0.66, 0.50, 0.38).lerp(Color(0.50, 0.30, 0.13), done)
	var kit := MeshKit.new()
	var wet := Mats.flat(red, 0.62)
	kit.tube(wet, [Vector3(0, -size, 0), Vector3(size * 0.1, -size * 0.7, 0), Vector3(0, 0, size * 0.1), Vector3(-size * 0.1, size * 0.65, 0), Vector3(0, size, 0)], [0.004, size * 0.55, size * 0.72, size * 0.5, 0.004], 9)
	kit.tube(Mats.flat(fat, 0.5), [Vector3(size * 0.28, -size * 0.55, 0), Vector3(size * 0.36, 0, size * 0.06), Vector3(size * 0.20, size * 0.5, 0)], [size * 0.16, size * 0.44, size * 0.14], 7)
	return Mats.instance(kit.commit())
