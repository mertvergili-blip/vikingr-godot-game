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
		"b": [[0.0, 0.02, 0.0, 0.0], [1.0, 0.02, 0.0, 0.0]]},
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
	"fell": {"clip": "Idle", "time": 1.15, "hit": 0.55, "long": 0.44, "edge": Vector3(1, 0, 0), "haft": -0.17,
		"r": [[0.0, Vector3(-0.28, 0.04, -0.20), Vector3(0.05, 0.05, 1.0)], [0.36, Vector3(-0.86, 0.46, -0.84), Vector3(-0.72, 0.62, -0.30)], [0.55, Vector3(0, 0, 0), Vector3(0.42, -0.06, 0.90), 1], [0.70, Vector3(0, 0, 0), Vector3(0.42, -0.06, 0.90)], [1.0, Vector3(-0.28, 0.04, -0.20), Vector3(0.05, 0.05, 1.0)]],
		"b": [[0.0, 0.16, 0.05, -0.05], [0.36, 0.06, 0.03, -0.62], [0.55, 0.36, 0.12, 0.26, 1], [0.70, 0.36, 0.12, 0.24], [1.0, 0.16, 0.05, -0.05]]},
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
	"heat": {"clip": "Idle", "time": 1.5, "hit": 0.5, "long": 0.0, "edge": Vector3(1, 0, 0),
		"r": [[0.0, Vector3(-0.54, 0.26, -0.44), Vector3(-0.9, 0.1, 0.3)], [0.5, Vector3(-0.54, 0.06, -0.44), Vector3(-0.9, 0.1, 0.3)], [1.0, Vector3(-0.54, 0.26, -0.44), Vector3(-0.9, 0.1, 0.3)]],
		"l": [[0.0, Vector3(0.14, 0.12, -0.44), Vector3(-0.25, -0.25, 0.92)], [0.5, Vector3(0.15, 0.10, -0.43), Vector3(-0.25, -0.25, 0.92)], [1.0, Vector3(0.14, 0.12, -0.44), Vector3(-0.25, -0.25, 0.92)]],
		"b": [[0.0, 0.08, 0.0, -0.05], [0.5, 0.20, 0.05, -0.12], [1.0, 0.08, 0.0, -0.05]]},
	"lay": {"clip": "Idle", "time": 1.3, "hit": 0.5, "long": 0.0, "edge": Vector3(1, 0, 0),
		"r": [[0.0, Vector3(-0.12, 0.55, -0.20), Vector3(0.9, 0.2, 0.2)], [0.5, Vector3(-0.10, 0.10, 0.0), Vector3(0.9, 0.2, 0.2)], [1.0, Vector3(-0.15, 0.50, -0.20), Vector3(0.9, 0.2, 0.2)]],
		"l": [[0.0, Vector3(0.20, 0.50, -0.20), Vector3(-0.9, 0.2, 0.2)], [0.5, Vector3(0.15, 0.10, 0.0), Vector3(-0.9, 0.2, 0.2)], [1.0, Vector3(0.20, 0.50, -0.20), Vector3(-0.9, 0.2, 0.2)]],
		"b": [[0.0, 0.10, 0.0, 0.0], [0.5, 0.62, 0.22, 0.0], [1.0, 0.06, 0.0, 0.0]]},
	"slice": {"clip": "Idle", "time": 0.8, "hit": 0.45, "long": 0.20, "edge": Vector3(0, -1, 0),
		"r": [[0.0, Vector3(-0.02, 0.09, -0.02), Vector3(0.35, 0.05, 0.9)], [0.45, Vector3(0.0, 0.0, 0.03), Vector3(0.35, -0.15, 0.9)], [0.7, Vector3(0.0, 0.01, -0.04), Vector3(0.35, -0.10, 0.9)], [1.0, Vector3(-0.02, 0.09, -0.02), Vector3(0.35, 0.05, 0.9)]],
		"l": [[0.0, Vector3(0.13, 0.03, 0.0), Vector3(-0.8, 0.1, 0.5)], [1.0, Vector3(0.13, 0.03, 0.0), Vector3(-0.8, 0.1, 0.5)]],
		"b": [[0.0, 0.18, 0.02, 0.0], [0.45, 0.22, 0.02, 0.0], [1.0, 0.18, 0.02, 0.0]]},
	"weave": {"clip": "Idle", "time": 2.1, "hit": 0.8, "long": 0.06, "edge": Vector3(0, -1, 0),
		"r": [[0.0, Vector3(-0.34, -0.02, 0.0), Vector3(0.9, 0.2, 0.3)], [0.35, Vector3(0.05, -0.02, 0.03), Vector3(0.95, 0.1, 0.2)], [0.55, Vector3(-0.22, -0.06, 0.0), Vector3(0.8, 0.5, 0.2)], [0.70, Vector3(-0.15, -0.12, 0.0), Vector3(0.8, 0.5, 0.2)], [0.80, Vector3(-0.15, 0.05, 0.02), Vector3(0.8, 0.5, 0.2)], [1.0, Vector3(-0.34, -0.02, 0.0), Vector3(0.9, 0.2, 0.3)]],
		"l": [[0.0, Vector3(0.30, 0.0, 0.0), Vector3(-0.8, 0.5, 0.2)], [0.35, Vector3(0.14, -0.02, 0.0), Vector3(-0.9, 0.2, 0.2)], [0.55, Vector3(0.36, -0.02, -0.03), Vector3(-0.9, 0.3, 0.2)], [1.0, Vector3(0.30, 0.0, 0.0), Vector3(-0.8, 0.5, 0.2)]],
		"b": [[0.0, 0.06, 0.0, -0.06], [0.35, 0.09, 0.0, 0.06], [0.7, 0.10, 0.02, 0.0], [1.0, 0.06, 0.0, -0.06]]},
	"hone": {"clip": "Sitting_Idle", "time": 1.5, "hit": 0.4, "long": 0.0, "edge": Vector3(0, -1, 0),
		"r": [[0.0, Vector3(0.10, 0.07, -0.02), Vector3(0.15, 0.1, 0.95)], [0.45, Vector3(-0.30, 0.05, 0.02), Vector3(0.15, 0.1, 0.95)], [0.6, Vector3(-0.30, 0.11, 0.0), Vector3(0.15, 0.1, 0.95)], [1.0, Vector3(0.10, 0.07, -0.02), Vector3(0.15, 0.1, 0.95)]],
		"l": [[0.0, Vector3(0.26, 0.02, -0.04), Vector3(-1, -0.02, 0.10)], [1.0, Vector3(0.26, 0.02, -0.04), Vector3(-1, -0.02, 0.10)]],
		"b": [[0.0, 0.18, 0.0, 0.04], [0.45, 0.22, 0.0, -0.05], [1.0, 0.18, 0.0, 0.04]]},
	"grind": {"clip": "Fixing_Kneeling", "time": 1.1, "hit": 0.5, "long": 0.22, "edge": Vector3(1, 0, 0),
		"r": [[0.0, Vector3(0.0, 0.0, 0.04), Vector3(0.15, -0.95, 0.15)], [0.25, Vector3(0.04, 0.02, 0.0), Vector3(0.3, -0.95, 0.05)], [0.5, Vector3(0.0, 0.0, -0.04), Vector3(0.15, -0.95, 0.0)], [0.75, Vector3(-0.04, 0.02, 0.0), Vector3(0.0, -0.95, 0.05)], [1.0, Vector3(0.0, 0.0, 0.04), Vector3(0.15, -0.95, 0.15)]],
		"l": [[0.0, Vector3(0.15, 0.03, 0.0), Vector3(0, 0.7, 0.7)], [1.0, Vector3(0.15, 0.03, 0.0), Vector3(0, 0.7, 0.7)]],
		"b": [[0.0, 0.10, 0.0, 0.0], [0.5, 0.15, 0.0, 0.02], [1.0, 0.10, 0.0, 0.0]]},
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
		"split", "fell": return CharacterRig.make_axe()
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


## A joint of meat or a fish on a stick; `done` runs from raw to roasted.
static func spit(what := "meat", done := 0.0) -> Node3D:
	var root := stick(0.60)
	root.add_child(joint(what, done))
	return root


## The same broken off short, for the hand that eats it.
static func bite(what: String) -> Node3D:
	var root := stick(0.14)
	var lump := joint(what, 1.0)
	lump.position.y = 0.13
	root.add_child(lump)
	return root


static func joint(what: String, done: float) -> Node3D:
	var lump := meat(0.085, done) if what == "meat" else fish(done)
	lump.position.y = 0.62
	lump.name = "Meat"
	return lump


## Nose up along the stick.
static func fish(done := 0.0) -> Node3D:
	var kit := MeshKit.new()
	var back := Mats.flat(Color(0.30, 0.36, 0.38).lerp(Color(0.30, 0.17, 0.07), done), 0.5)
	kit.tube(back, [Vector3(0, -0.13, 0), Vector3(0, -0.10, 0), Vector3(0, 0.0, 0), Vector3(0, 0.08, 0), Vector3(0, 0.13, 0)], [0.010, 0.016, 0.040, 0.032, 0.006], 8)
	for s: float in [-1.0, 1.0]:
		kit.quad(back, [Vector3(0, -0.12, 0), Vector3(0, -0.20, s * 0.045), Vector3(0, -0.18, 0), Vector3(0, -0.12, 0)], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Color.WHITE, Vector3.RIGHT)
	return Mats.instance(kit.commit())


## What goes to the mouth, held at 0 and eaten from the far end.
static func morsel(res: String) -> Node3D:
	var kit := MeshKit.new()
	match res:
		"milk":
			var wood := Mats.textured("planks", Color(0.95, 0.78, 0.58), 2.0)
			kit.tube(wood, [Vector3(0, -0.045, 0), Vector3(0, -0.04, 0), Vector3(0, 0.055, 0), Vector3(0, 0.050, 0)], [0.005, 0.036, 0.042, 0.034], 10)
			kit.tube(Mats.flat(Color(0.93, 0.90, 0.82), 0.4), [Vector3(0, 0.038, 0), Vector3(0, 0.040, 0)], [0.034, 0.002], 10)
		"egg":
			kit.tube(Mats.flat(Color(0.86, 0.76, 0.62), 0.5), [Vector3(0, 0.0, 0), Vector3(0, 0.012, 0), Vector3(0, 0.035, 0), Vector3(0, 0.058, 0), Vector3(0, 0.066, 0)], [0.003, 0.018, 0.024, 0.014, 0.003], 9)
		_:
			# A flat round of barley bread, torn on one side.
			kit.tube(Mats.textured("dirt", Color(1.9, 1.35, 0.85)), [Vector3(0, 0.055, -0.018), Vector3(0, 0.055, -0.014), Vector3(0, 0.055, 0.012), Vector3(0, 0.055, 0.018)], [0.01, 0.070, 0.066, 0.01], 11)
	return Mats.instance(kit.commit())


static func needle() -> Node3D:
	var kit := MeshKit.new()
	kit.box(Mats.flat(Color(0.80, 0.74, 0.60), 0.5), Transform3D(Basis(), Vector3(0, 0.05, 0)), Vector3(0.018, 0.16, 0.004))
	return Mats.instance(kit.commit())


## A bag of seed, held against the belly.
static func pouch() -> Node3D:
	var kit := MeshKit.new()
	var sack := Mats.textured("cloth", Color(0.95, 0.78, 0.55), 2.0)
	kit.tube(sack, [Vector3(0, -0.20, 0), Vector3(0, -0.15, 0), Vector3(0, -0.05, 0), Vector3(0, 0.04, 0), Vector3(0, 0.07, 0)], [0.02, 0.10, 0.115, 0.075, 0.095], 11)
	kit.tube(Mats.flat(Color(0.78, 0.62, 0.30)), [Vector3(0, 0.060, 0), Vector3(0, 0.072, 0)], [0.088, 0.005], 11)
	return Mats.instance(kit.commit())


static func nail() -> Node3D:
	var kit := MeshKit.new()
	kit.tube(_iron(), [Vector3(0, -0.02, 0), Vector3(0, 0.05, 0)], [0.004, 0.006], 5)
	return Mats.instance(kit.commit())


## A bound sheaf of corn lying on its side, along +Z.
static func sheaf() -> Node3D:
	var kit := MeshKit.new()
	var straw := Mats.textured("thatch", Color(1.5, 1.2, 0.65), 1.5)
	kit.tube(straw, [Vector3(0, 0.09, -0.46), Vector3(0, 0.09, -0.44), Vector3(0, 0.08, 0), Vector3(0, 0.11, 0.30), Vector3(0, 0.12, 0.48)], [0.02, 0.115, 0.070, 0.12, 0.06], 9)
	kit.tube(Mats.flat(Color(0.62, 0.46, 0.20)), [Vector3(0, 0.08, -0.02), Vector3(0, 0.08, 0.02)], [0.076, 0.076], 9)
	for i in 10:
		var a := i * 2.4
		var o := Vector3(cos(a) * 0.08, 0.11 + sin(a) * 0.05, 0.34 + 0.03 * (i % 4))
		kit.tube(Mats.flat(Color(0.86, 0.68, 0.33)), [o, o + Vector3(cos(a) * 0.02, sin(a) * 0.02, 0.10), o + Vector3(cos(a) * 0.05, sin(a) * 0.04, 0.20)], [0.006, 0.014, 0.002], 5)
	return Mats.instance(kit.commit())


## One log along X, with pale cut ends.
static func log_(long: float, r: float, bark := "bark") -> Node3D:
	var kit := MeshKit.new()
	kit.tube(Mats.textured(bark, Color(0.80, 0.77, 0.66) if bark == "birchbark" else Color.WHITE), [Vector3(-long * 0.5, 0, 0), Vector3(long * 0.5, 0, 0)], [r, r * 0.94], 9, 0.5)
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.textured("planks", Color(1.7, 1.45, 1.15)), [Vector3(s * long * 0.5, 0, 0), Vector3(s * (long * 0.5 + 0.004), 0, 0)], [r * 0.95, 0.005], 9)
	return Mats.instance(kit.commit())


## Firewood tied together, lying along Z, for the shoulder.
static func bundle() -> Node3D:
	var kit := MeshKit.new()
	for p: Array in [[-0.07, 0.0, 0.07, 0.02], [0.07, 0.005, 0.066, -0.03], [0.0, 0.115, 0.068, 0.0], [-0.12, 0.10, 0.05, -0.05], [0.12, 0.11, 0.052, 0.04]]:
		kit.tube(Mats.textured("bark"), [Vector3(p[0], p[1], -0.46 + p[3]), Vector3(p[0], p[1], 0.46 + p[3])], [p[2], p[2] * 0.93], 8, 0.5)
		for s: float in [-1.0, 1.0]:
			kit.tube(Mats.textured("planks", Color(1.7, 1.45, 1.15)), [Vector3(p[0], p[1], s * 0.46 + p[3]), Vector3(p[0], p[1], s * 0.463 + p[3])], [p[2] * 0.95, 0.004], 8)
	for z: float in [-0.25, 0.25]:
		var ring: Array = []
		for k in 13:
			var a := TAU * k / 12.0
			ring.append(Vector3(cos(a) * 0.165, 0.055 + sin(a) * 0.135, z))
		kit.tube(Mats.flat(Color(0.55, 0.43, 0.26)), ring, range(13).map(func(_k: int) -> float: return 0.009), 5)
	return Mats.instance(kit.commit())


## A hole in the ground `wide` metres from middle to rim; its depth is a
## shader value, so it can be dug deeper without building anything anew.
static func pit(wide: float) -> MeshInstance3D:
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * wide * 2.5
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/pit.gdshader")
	m.render_priority = 2
	m.set_shader_parameter("soil", Mats.tex("dirt.jpg"))
	m.set_shader_parameter("wide", wide)
	var mi := MeshInstance3D.new()
	mi.mesh = disc
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Loose earth thrown up in a heap.
static func heap(rust := false) -> Node3D:
	var kit := MeshKit.new()
	kit.tube(Mats.textured("dirt", Color(0.72, 0.50, 0.38)), [Vector3(0, -0.05, 0), Vector3(0.01, 0.06, 0.02), Vector3(-0.02, 0.19, -0.01), Vector3(0.01, 0.27, 0.0)], [0.50, 0.40, 0.20, 0.03], 11, 0.6)
	for i in 9:
		var a := i * 2.4
		var r := 0.22 + 0.10 * (i % 3)
		var s := 0.03 + 0.012 * (i % 4)
		var o := Vector3(cos(a) * r, 0.20 - r * 0.33, sin(a) * r)
		kit.tube(Mats.textured("dirt", Color(0.60, 0.42, 0.32)), [o - Vector3(0, s, 0), o, o + Vector3(0, s, 0)], [0.005, s * 1.2, 0.005], 6)
	return Mats.instance(kit.commit())


static func bucket(milk := 0.0) -> Node3D:
	var kit := MeshKit.new()
	var wood := Mats.textured("planks", Color(0.95, 0.80, 0.62), 2.0)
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


## A cut of meat with a rind of fat.
static func meat(size: float, done := 0.0) -> Node3D:
	var red := Color(0.33, 0.055, 0.035).lerp(Color(0.25, 0.115, 0.05), done)
	var fat := Color(0.66, 0.50, 0.38).lerp(Color(0.50, 0.30, 0.13), done)
	var kit := MeshKit.new()
	var wet := Mats.flat(red, 0.62)
	kit.tube(wet, [Vector3(0, -size, 0), Vector3(size * 0.1, -size * 0.7, 0), Vector3(0, 0, size * 0.1), Vector3(-size * 0.1, size * 0.65, 0), Vector3(0, size, 0)], [0.004, size * 0.55, size * 0.72, size * 0.5, 0.004], 9)
	kit.tube(Mats.flat(fat, 0.5), [Vector3(size * 0.28, -size * 0.55, 0), Vector3(size * 0.36, 0, size * 0.06), Vector3(size * 0.20, size * 0.5, 0)], [size * 0.16, size * 0.44, size * 0.14], 7)
	return Mats.instance(kit.commit())
