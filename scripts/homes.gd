class_name Homes

## The neighbours' one-room houses, each furnished by the trade of whoever
## lives there. Same frame as the hero's own house in Interior, door at +Z.

## Half the room, half the house round it, the doorway and the ridge.
const ROOM := {"half": Vector2(2.8, 4.0), "out": Vector2(3.15, 4.35), "gap": Vector2(1.2, 2.0), "ridge": 4.05, "double": false, "top": 3.1}
const WALL := 2.3

## at: middle and heading of the house. build: how Norse raises it.
const VILLAGE := {
	"Torstein": {"at": Vector3(-16, -5, 1.25), "build": "reed", "into": "Torstein'in evine gir"},
	"Bjorn": {"at": Vector3(15, -9, -0.75), "build": "log", "into": "Björn'ün evine gir"},
	"Steinar": {"at": Vector3(-29, -17, 0.9), "build": "reed", "into": "Steinar'ın evine gir"},
	"Ragnhild": {"at": Vector3(-12.5, -17.5, 0.55), "build": "log", "into": "Ragnhild'in evine gir"},
	"Sigrid": {"at": Vector3(23.5, 1.5, -1.9), "build": "daub", "into": "Sigrid'in evine gir"},
}
## Colour of the boards, of the furs and of the cloth.
const LOOK := {
	"Torstein": [Color(0.80, 0.80, 0.78), Color(0.55, 0.52, 0.48), Color(0.30, 0.42, 0.50)],
	"Bjorn": [Color(0.74, 0.62, 0.52), Color(0.34, 0.26, 0.20), Color(0.50, 0.30, 0.16)],
	"Steinar": [Color(0.62, 0.52, 0.46), Color(0.20, 0.18, 0.17), Color(0.46, 0.10, 0.09)],
	"Ragnhild": [Color(0.96, 0.84, 0.70), Color(0.74, 0.66, 0.54), Color(0.58, 0.24, 0.36)],
	"Sigrid": [Color(1.0, 0.88, 0.70), Color(0.60, 0.44, 0.28), Color(0.74, 0.56, 0.22)],
	"Toke": [Color(1.25, 1.08, 0.82), Color(0.66, 0.56, 0.44), Color(0.34, 0.50, 0.36)],
}
## Something worth a closer look: words, where in the room, what it says.
const SIGHTS := {
	"Torstein": ["Küçük tekneye bak", Vector3(0.0, 0, -3.0), "Torstein oymuş. Yelkenine Tove'nin adını kazımış."],
	"Bjorn": ["Rafa bak", Vector3(1.55, 0, -1.9), "İki kupa yan yana. Biri yıllardır kullanılmamış. Kardeşininki."],
	"Steinar": ["Masaya bak", Vector3(1.2, 0, 0.6), "Dokuz kupa dizilmiş. Dokuzu da birini bekliyor."],
	"Ragnhild": ["Tezgâha bak", Vector3(-1.5, 0, 0.5), "Yarım bir kumaş. Kenarına küçük kurtlar işlemiş."],
	"Sigrid": ["El değirmenine bak", Vector3(-1.45, 0, 1.3), "Taşı hâlâ ılık. Az önce un çekilmiş."],
	"Toke": ["Beşiğe bak", Vector3(-1.2, 0, 0.9), "Yarım bir beşik. Kimseye bir şey söylememişler."],
}


## The house of `who` with a room that can be walked into. The node stands
## on the ground; `floor_y` is the height of the floor.
static func raise(who: String, build: String, into: String) -> Node3D:
	var root := Node3D.new()
	var shell := Structures.longhouse(ROOM.out.y * 2.0, ROOM.out.x * 2.0, false, build, ROOM)
	shell.position.y = -Dwelling.SILL
	root.add_child(shell)
	var d := Dwelling.create(ROOM, inside(who), into, "Dışarı çık")
	root.add_child(d)
	var s: Array = SIGHTS[who]
	var p := InteractPoint.create(s[0], 0.8, func() -> void: pass)
	p.action = func() -> void:
		var hero := p.get_tree().get_first_node_in_group("player")
		var line: String = s[2]
		if who == "Steinar" and not Folk.here(who):
			line = "Kupalar duruyor. Sahipleri gitti."
		Interactable.hud(p).bark(hero, line, 5.0)
	p.position = s[1]
	d.add_child(p)
	return root


## Highest ground under such a house: its floor must clear it.
static func floor_over(terrain: Node, at: Vector3) -> float:
	var turn := Basis(Vector3.UP, at.z)
	var top := -INF
	for i in range(-3, 4):
		for k in range(-4, 5):
			var p := turn * Vector3(i * 1.05, 0, k * 1.09)
			top = maxf(top, terrain.get_height(at.x + p.x, at.y + p.z))
	return top + 0.06


static func inside(who: String) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	_frame(kit, LOOK[who][0])
	_hearth(root, kit)
	match who:
		"Torstein": _fisher(root, kit)
		"Bjorn": _smith(root, kit)
		"Steinar": _rival(root, kit)
		"Ragnhild": _weaver(root, kit)
		"Sigrid": _farmer(root, kit)
		"Toke": _builder(root, kit)
	root.add_child(Mats.instance(kit.commit()))
	return root


# --- What every house has -----------------------------------------------

static func _frame(kit: MeshKit, tone: Color) -> void:
	var w: float = ROOM.half.x
	var l: float = ROOM.half.y
	var ridge: float = ROOM.ridge
	var wood := Mats.textured("planks", tone)
	var dark := _dark()
	var thatch := Mats.textured("thatch", Color(0.6, 0.55, 0.48))
	kit.box(Mats.textured("planks", tone * Color(0.66, 0.62, 0.60)), Transform3D(Basis(), Vector3(0, -0.15, 0)), Vector3(w * 2 + 0.4, 0.3, l * 2 + 0.4), 2)
	var slope := atan2(ridge - WALL, w)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * (w + 0.1), WALL * 0.5, 0)), Vector3(0.2, WALL, l * 2))
		kit.box(thatch, Transform3D(Basis(Vector3.BACK, -s * slope), Vector3(s * w * 0.5, (ridge + WALL) * 0.5 + 0.1, 0)), Vector3(w / cos(slope) + 0.5, 0.2, l * 2 + 0.4), 0)
		for i in 4:
			var z := -l + 0.3 + i * (l * 2 - 0.6) / 3
			kit.beam(dark, Vector3(s * (w - 0.08), 0, z), Vector3(s * (w - 0.08), WALL, z), 0.17)
			kit.beam(dark, Vector3(s * (w - 0.05), WALL - 0.05, z), Vector3(0, ridge - 0.1, z), 0.14)
		kit.box(dark, Transform3D(Basis(), Vector3(s * 0.69, 1.02, l - 0.06)), Vector3(0.17, 2.05, 0.16))
	for i in 4:
		var z := -l + 0.3 + i * (l * 2 - 0.6) / 3
		kit.beam(dark, Vector3(-w, WALL, z), Vector3(w, WALL, z), 0.15)
	kit.beam(dark, Vector3(0, ridge - 0.12, -l), Vector3(0, ridge - 0.12, l), 0.18)
	kit.box(wood, Transform3D(Basis(), Vector3(0, ridge * 0.5, -l - 0.1)), Vector3(w * 2 + 0.4, ridge, 0.2))
	Interior._front(kit, wood, ROOM)
	kit.box(dark, Transform3D(Basis(), Vector3(0, 2.05, l - 0.06)), Vector3(1.55, 0.18, 0.16), 0)


static func _hearth(root: Node3D, kit: MeshKit) -> void:
	var stone := Mats.textured("rock", Color.WHITE, 0.7, true)
	for s: float in [-1.0, 1.0]:
		kit.box(stone, Transform3D(Basis(), Vector3(s * 0.48, 0.12, -0.3)), Vector3(0.2, 0.28, 1.4))
		kit.box(stone, Transform3D(Basis(), Vector3(0, 0.12, -0.3 + s * 0.68)), Vector3(1.14, 0.28, 0.2))
	kit.box(Mats.flat(Color(0.08, 0.07, 0.06)), Transform3D(Basis(), Vector3(0, 0.04, -0.3)), Vector3(0.85, 0.1, 1.2))
	for i in 3:
		kit.tube(Mats.textured("bark", Color(0.5, 0.45, 0.4)), [Vector3(-0.3, 0.13 + i * 0.05, -0.5 + i * 0.18), Vector3(0.3, 0.15 + i * 0.05, -0.18 - i * 0.1)], [0.07, 0.06], 7)
	var iron := _iron()
	kit.tube(iron, [Vector3(0, WALL, -0.3), Vector3(0, 1.2, -0.3)], [0.012, 0.012], 4)
	kit.tube(iron, [Vector3(0, 0.78, -0.3), Vector3(0, 0.84, -0.3), Vector3(0, 1.0, -0.3), Vector3(0, 1.14, -0.3)], [0.09, 0.2, 0.23, 0.18], 12)
	root.add_child(Structures.flames(Vector3(0, 0.22, -0.3), 0.52))
	root.add_child(Structures.fire_light(Vector3(0, 1.3, -0.2), 9.5, 2.3))
	Sound.loop_at("amb_fire", root, Vector3(0, 0.6, -0.3), 8.0, -1.0)
	Structures._solid(root, Vector3(1.15, 0.9, 1.6), Vector3(0, 0.2, -0.3))


static func _dark() -> Material:
	return Mats.textured("planks", Color(0.5, 0.45, 0.42))


static func _iron() -> Material:
	return Mats.flat(Color(0.2, 0.2, 0.21), 0.6, 0.6)


static func _cloth(c: Color) -> Material:
	return Mats.textured("cloth", c)


static func _clay() -> Material:
	return Mats.flat(Color(0.45, 0.27, 0.17), 0.8)


## Head towards -Z, `at` on the floor under its middle.
static func _bed(root: Node3D, kit: MeshKit, who: String, at: Vector3, size := Vector2(1.4, 2.2)) -> void:
	var dark := _dark()
	var h := size * 0.5
	kit.box(dark, Transform3D(Basis(), at + Vector3(0, 0.24, 0)), Vector3(size.x, 0.42, size.y))
	kit.box(Mats.textured("thatch", Color(1.1, 1.0, 0.8)), Transform3D(Basis(), at + Vector3(0, 0.48, 0)), Vector3(size.x - 0.12, 0.1, size.y - 0.12))
	kit.box(Mats.textured("fur", LOOK[who][1]), Transform3D(Basis(Vector3.RIGHT, 0.02), at + Vector3(0.02, 0.57, size.y * 0.13)), Vector3(size.x + 0.04, 0.12, size.y * 0.7))
	kit.box(_cloth(Color(0.85, 0.78, 0.64)), Transform3D(Basis(Vector3.RIGHT, -0.15), at + Vector3(0, 0.60, -h.y + 0.34)), Vector3(size.x * 0.64, 0.15, 0.4))
	kit.box(_cloth(LOOK[who][2]), Transform3D(Basis(Vector3.RIGHT, 0.02), at + Vector3(0.02, 0.645, size.y * 0.02)), Vector3(size.x + 0.05, 0.05, 0.34))
	for s: float in [-1.0, 1.0]:
		var x := s * (h.x - 0.05)
		kit.tube(dark, [at + Vector3(x, 0, -h.y + 0.04), at + Vector3(x, 1.0, -h.y + 0.04), at + Vector3(x, 1.18, -h.y + 0.12)], [0.07, 0.06, 0.03], 7)
	kit.box(dark, Transform3D(Basis(), at + Vector3(0, 0.78, -h.y + 0.04)), Vector3(size.x - 0.1, 0.34, 0.06), 0)
	Structures._solid(root, Vector3(size.x, 1.1, size.y), at + Vector3(0, 0.3, 0))


## Top of the board at 0.76.
static func _table(root: Node3D, kit: MeshKit, who: String, at: Vector3, size: Vector2) -> void:
	kit.box(Mats.textured("planks", LOOK[who][0]), Transform3D(Basis(), at + Vector3(0, 0.72, 0)), Vector3(size.x, 0.08, size.y), 2)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var p := at + Vector3(x * (size.x * 0.5 - 0.1), 0, z * (size.y * 0.5 - 0.14))
			kit.beam(_dark(), p, p + Vector3.UP * 0.7, 0.09)
	Structures._solid(root, Vector3(size.x, 1.2, size.y), at + Vector3(0, 0.5, 0))


static func _stool(kit: MeshKit, at: Vector3) -> void:
	kit.tube(Mats.textured("bark"), [at, at + Vector3.UP * 0.44], [0.19, 0.19], 9)
	kit.tube(Mats.textured("planks", Color(1.2, 1.1, 0.95)), [at + Vector3.UP * 0.44, at + Vector3.UP * 0.447], [0.19, 0.01], 9)


static func _shelf(kit: MeshKit, at: Vector3, size: Vector3) -> void:
	kit.box(_dark(), Transform3D(Basis(), at), size, 2 if size.z > size.x else 0)


static func _jug(kit: MeshKit, at: Vector3, s := 1.0) -> void:
	kit.tube(_clay(), [at, at + Vector3.UP * 0.13 * s, at + Vector3.UP * 0.28 * s, at + Vector3.UP * 0.33 * s], [0.07 * s, 0.13 * s, 0.06 * s, 0.08 * s], 10)


static func _cup(kit: MeshKit, at: Vector3, mat: Material) -> void:
	kit.tube(mat, [at, at + Vector3.UP * 0.02, at + Vector3.UP * 0.05, at + Vector3.UP * 0.13], [0.045, 0.02, 0.045, 0.055], 9)


static func _bowl(kit: MeshKit, at: Vector3) -> void:
	kit.tube(_dark(), [at, at + Vector3.UP * 0.07], [0.07, 0.14], 10)


static func _basket(kit: MeshKit, at: Vector3, r := 0.24, high := 0.3) -> void:
	kit.tube(Norse.sheet("wicker"), [at, at + Vector3.UP * high], [r * 0.85, r], 12)
	kit.tube(_dark(), [at + Vector3.UP * (high - 0.02), at + Vector3.UP * (high + 0.02)], [r + 0.015, r + 0.015], 12)


static func _sack(kit: MeshKit, at: Vector3, s := 1.0) -> void:
	kit.tube(_cloth(Color(0.80, 0.70, 0.52)), [at, at + Vector3(0, 0.06, 0) * s, at + Vector3(0.01, 0.3, 0) * s, at + Vector3(0.03, 0.52, 0.01) * s, at + Vector3(0.04, 0.58, 0.01) * s, at + Vector3(0.05, 0.68, 0.02) * s], [0.16 * s, 0.25 * s, 0.26 * s, 0.17 * s, 0.06 * s, 0.11 * s], 10)


static func _rug(kit: MeshKit, at: Vector3, size: Vector2, mat: Material) -> void:
	kit.box(mat, Transform3D(Basis(), at + Vector3.UP * 0.012), Vector3(size.x, 0.024, size.y), 2)


static func _axe(kit: MeshKit, xf: Transform3D, high := 0.8) -> void:
	kit.beam(Mats.textured("planks", Color(0.8, 0.66, 0.5)), xf * Vector3(0, 0, 0), xf * Vector3(0, high, 0), 0.035)
	kit.box(_steel(), xf * Transform3D(Basis(), Vector3(0.07, high - 0.07, 0)), Vector3(0.16, 0.09, 0.025))
	kit.box(_steel(), xf * Transform3D(Basis(), Vector3(0.16, high - 0.08, 0)), Vector3(0.05, 0.19, 0.016))


static func _steel() -> Material:
	return Mats.flat(Color(0.55, 0.57, 0.60), 0.35, 0.85)


static func _spear(kit: MeshKit, a: Vector3, b: Vector3) -> void:
	kit.beam(Mats.textured("planks", Color(0.8, 0.66, 0.5)), a, b, 0.035)
	var d := (b - a).normalized()
	kit.tube(_steel(), [b, b + d * 0.08, b + d * 0.28], [0.02, 0.045, 0.004], 4)


static func _put(root: Node3D, n: Node3D, at: Vector3, yaw := 0.0) -> void:
	n.position = at
	n.rotation.y = yaw
	root.add_child(n)


static func _light(root: Node3D, at: Vector3) -> void:
	# Firelight thrown back by wood and cloth: paler than the fire, steady.
	var fill := OmniLight3D.new()
	fill.position = at
	fill.light_color = Color(1.0, 0.84, 0.64)
	fill.light_energy = 2.3
	fill.omni_range = 8.5
	fill.omni_attenuation = 0.8
	root.add_child(fill)


# --- Whose it is --------------------------------------------------------

## Torstein and his granddaughter: nets, oars and a boat he carved for her.
static func _fisher(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Torstein", Vector3(-2.0, 0, -2.75))
	_bed(root, kit, "Torstein", Vector3(2.15, 0, -2.95), Vector2(1.1, 1.8))
	_light(root, Vector3(0.3, 2.0, -0.9))
	# Her doll on the small bed.
	kit.tube(_cloth(Color(0.72, 0.30, 0.22)), [Vector3(2.3, 0.63, -2.9), Vector3(2.3, 0.66, -2.72)], [0.04, 0.09], 7)
	kit.tube(_cloth(Color(0.9, 0.82, 0.68)), [Vector3(2.3, 0.67, -3.06), Vector3(2.3, 0.67, -3.0), Vector3(2.3, 0.67, -2.92), Vector3(2.3, 0.67, -2.88)], [0.02, 0.06, 0.055, 0.02], 7)
	# The boat: hull, mast and sail, on a shelf of its own.
	_shelf(kit, Vector3(0, 1.18, -3.84), Vector3(1.5, 0.06, 0.34))
	var pale := Mats.textured("planks", Color(1.3, 1.1, 0.85))
	kit.tube(pale, [Vector3(-0.5, 1.46, -3.82), Vector3(-0.36, 1.32, -3.82), Vector3(-0.1, 1.29, -3.82), Vector3(0.14, 1.29, -3.82), Vector3(0.38, 1.32, -3.82), Vector3(0.52, 1.46, -3.82)], [0.01, 0.06, 0.1, 0.1, 0.06, 0.01], 8)
	kit.beam(pale, Vector3(0, 1.3, -3.82), Vector3(0, 1.95, -3.82), 0.022)
	kit.box(_cloth(Color(0.86, 0.80, 0.66)), Transform3D(Basis(Vector3.UP, 0.1), Vector3(0, 1.72, -3.80)), Vector3(0.5, 0.36, 0.012))
	# Net over the left wall, with floats along its upper edge.
	var twine := Mats.textured("bark", Color(1.5, 1.3, 1.0))
	for i in 12:
		var z := -1.15 + i * 0.22
		for k in 6:
			var y0 := 2.02 - k * 0.2
			var bow := 0.10 * sin(PI * i / 11.0)
			kit.beam(twine, Vector3(-2.66 + k * 0.01, y0 - bow, z), Vector3(-2.65 + k * 0.01, y0 - 0.2 - bow, z + (0.11 if k % 2 == 0 else -0.11)), 0.012)
			if i < 11:
				kit.beam(twine, Vector3(-2.66 + k * 0.01, y0 - bow, z), Vector3(-2.65 + k * 0.01, y0 - 0.2 - bow, z + (0.11 if k % 2 == 0 else 0.33)), 0.012)
		if i % 2 == 0:
			kit.tube(pale, [Vector3(-2.62, 1.99, z), Vector3(-2.62, 2.07, z)], [0.05, 0.05], 7)
	# Coiled rope, baskets and a keg below it.
	for k in 3:
		var ring: Array = []
		var thick: Array = []
		for i in 13:
			var a := TAU * i / 12.0
			ring.append(Vector3(-2.25 + cos(a) * (0.27 - k * 0.02), 0.05 + k * 0.08, 0.35 + sin(a) * (0.27 - k * 0.02)))
			thick.append(0.042)
		kit.tube(twine, ring, thick, 6)
	_basket(kit, Vector3(-2.3, 0, 1.25), 0.28, 0.34)
	_put(root, Structures.barrel(), Vector3(-2.3, 0, 3.25))
	# Fish drying on a line over the table.
	_table(root, kit, "Torstein", Vector3(2.2, 0, 0.7), Vector2(0.95, 1.7))
	_bowl(kit, Vector3(2.15, 0.76, 0.4))
	_jug(kit, Vector3(2.35, 0.76, 1.15))
	_stool(kit, Vector3(1.4, 0, 1.15))
	kit.beam(twine, Vector3(2.35, 2.05, -1.0), Vector3(2.35, 2.05, 2.0), 0.014)
	var fish := Mats.flat(Color(0.50, 0.50, 0.47), 0.45, 0.25)
	for i in 8:
		var z := -0.75 + i * 0.36
		kit.tube(fish, [Vector3(2.35, 2.04, z), Vector3(2.35, 1.98, z), Vector3(2.35, 1.84, z), Vector3(2.35, 1.68, z), Vector3(2.35, 1.63, z)], [0.055, 0.012, 0.05, 0.045, 0.01], 6)
	for i in 2:
		var x := 2.66 - i * 0.14
		kit.beam(pale, Vector3(x - 0.15, 0, 3.0 + i * 0.16), Vector3(x, 1.75, 3.55 + i * 0.1), 0.045)
		kit.box(pale, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(x, 1.9, 3.58 + i * 0.1)), Vector3(0.03, 0.55, 0.15))


## Björn: a wall of iron, a bench to work at and two cups.
static func _smith(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Bjorn", Vector3(-1.95, 0, -2.75), Vector2(1.5, 2.3))
	_light(root, Vector3(0.6, 2.0, -0.7))
	_rug(kit, Vector3(0.2, 0, -2.6), Vector2(1.4, 1.9), Mats.textured("fur", Color(0.30, 0.22, 0.17)))
	# Weapons over the workbench.
	_table(root, kit, "Bjorn", Vector3(2.25, 0, 0.5), Vector2(0.95, 2.3))
	kit.beam(_dark(), Vector3(2.68, 1.95, -0.7), Vector3(2.68, 1.95, 1.8), 0.08)
	for i in 4:
		_axe(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2.62, 1.12 - 0.05 * (i % 2), 1.5 - i * 0.42)), 0.78 - 0.1 * (i % 2))
	for i in 2:
		var z := -0.25 - i * 0.28
		kit.box(_steel(), Transform3D(Basis(), Vector3(2.64, 1.35, z)), Vector3(0.014, 0.82, 0.055))
		kit.box(_iron(), Transform3D(Basis(), Vector3(2.64, 1.78, z)), Vector3(0.03, 0.035, 0.2))
		kit.beam(Mats.textured("bark"), Vector3(2.64, 1.78, z), Vector3(2.64, 1.93, z), 0.035)
	# Hammer, tongs, bars and a helmet half done.
	kit.beam(Mats.textured("bark"), Vector3(2.0, 0.79, 0.2), Vector3(2.35, 0.79, 0.05), 0.035)
	kit.box(_iron(), Transform3D(Basis(Vector3.UP, 0.4), Vector3(2.38, 0.81, 0.04)), Vector3(0.09, 0.09, 0.19))
	for i in 5:
		kit.box(_iron(), Transform3D(Basis(Vector3.UP, 0.05 * (i % 3)), Vector3(2.15 + i % 3 * 0.09, 0.785 + i / 3 * 0.05, 1.3)), Vector3(0.06, 0.045, 0.46))
	kit.tube(_steel(), [Vector3(2.3, 0.76, 0.66), Vector3(2.3, 0.86, 0.66), Vector3(2.3, 0.96, 0.66), Vector3(2.3, 1.02, 0.66)], [0.135, 0.135, 0.09, 0.01], 12)
	for s: float in [-1.0, 1.0]:
		kit.beam(_iron(), Vector3(2.05, 0.785, 0.86 + s * 0.05), Vector3(2.5, 0.785, 0.92 - s * 0.05), 0.022)
	# The shelf with the two cups.
	_shelf(kit, Vector3(2.6, 1.30, -2.1), Vector3(0.34, 0.06, 1.3))
	_cup(kit, Vector3(2.58, 1.33, -1.95), _steel())
	_cup(kit, Vector3(2.58, 1.33, -2.2), Mats.flat(Color(0.34, 0.31, 0.26), 0.9, 0.2))
	_jug(kit, Vector3(2.6, 1.33, -2.55), 0.8)
	_put(root, Structures.crate(0.62), Vector3(2.35, 0, -2.15), 0.06)
	# Shields and ale along the other wall.
	for i in 3:
		Structures.shield(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.72, 1.55, -0.75 + i * 1.05)), [Color(0.5, 0.45, 0.42), Color(1.4, 0.55, 0.28), Color(0.45, 0.62, 0.72)][i], 0.42)
	_put(root, Structures.barrel(), Vector3(-2.35, 0, 1.5))
	_put(root, Structures.barrel(), Vector3(-2.35, 0, 2.25), 0.7)
	_cup(kit, Vector3(-2.3, 1.0, 1.5), _dark())
	_stool(kit, Vector3(-1.35, 0, 0.55))
	_stool(kit, Vector3(1.35, 0, 0.9))
	Structures.shield(kit, Transform3D(Basis(), Vector3(0.9, 1.75, -3.94)), Color(1.4, 0.55, 0.28), 0.5)


## Steinar: the best bed, the longest table and nobody at it yet.
static func _rival(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Steinar", Vector3(0, 0, -2.75), Vector2(1.9, 2.3))
	_light(root, Vector3(0.3, 2.1, -0.9))
	var red := _cloth(LOOK["Steinar"][2])
	var black := _cloth(Color(0.14, 0.13, 0.14))
	for s: float in [-1.0, 1.0]:
		for i in 4:
			kit.box(red if i % 2 == 0 else black, Transform3D(Basis(), Vector3(s * (1.35 + i * 0.3), 1.35, -3.96)), Vector3(0.3, 1.7, 0.03))
		kit.tube(_dark(), [Vector3(s * 1.08, 0, -1.55), Vector3(s * 1.08, 1.5, -1.55), Vector3(s * 1.12, 1.75, -1.48), Vector3(s * 1.06, 1.82, -1.34)], [0.07, 0.06, 0.06, 0.02], 7)
	Structures.shield(kit, Transform3D(Basis(), Vector3(0, 2.0, -3.94)), Color(0.35, 0.33, 0.34), 0.55)
	# The table with nine cups and the one tall chair.
	_table(root, kit, "Steinar", Vector3(2.2, 0, 0.6), Vector2(1.0, 2.9))
	var silver := Mats.flat(Color(0.75, 0.74, 0.70), 0.3, 0.9)
	for i in 9:
		_cup(kit, Vector3(1.95 + (i % 2) * 0.48, 0.76, -0.6 + i * 0.30), silver)
	_jug(kit, Vector3(2.2, 0.76, 0.3), 1.2)
	kit.box(_dark(), Transform3D(Basis(), Vector3(2.2, 0.26, 2.55)), Vector3(0.66, 0.5, 0.55))
	kit.box(_dark(), Transform3D(Basis(), Vector3(2.2, 0.85, 2.84)), Vector3(0.66, 1.5, 0.08))
	kit.box(Mats.textured("fur", LOOK["Steinar"][1]), Transform3D(Basis(), Vector3(2.2, 0.54, 2.53)), Vector3(0.62, 0.07, 0.5))
	for s: float in [-1.0, 1.0]:
		kit.tube(_dark(), [Vector3(2.2 + s * 0.34, 0, 2.84), Vector3(2.2 + s * 0.34, 1.7, 2.84), Vector3(2.2 + s * 0.38, 1.9, 2.76)], [0.05, 0.05, 0.02], 7)
	Structures._solid(root, Vector3(0.7, 1.4, 0.7), Vector3(2.2, 0.6, 2.62))
	# Spears, shields and chests: enough for more than one man.
	for i in 6:
		_spear(kit, Vector3(-2.35, 0.02, 0.1 + i * 0.2), Vector3(-2.62, 2.0, 0.1 + i * 0.2))
	kit.beam(_dark(), Vector3(-2.6, 1.3, -0.05), Vector3(-2.6, 1.3, 1.25), 0.08)
	for i in 2:
		Structures.shield(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.72, 1.5, -1.25 + i * 3.35)), Color(0.35, 0.33, 0.34) if i == 0 else Color(1.3, 0.34, 0.28), 0.46)
	for i in 2:
		var at := Vector3(-2.25, 0, -1.25 + i * 3.3)
		kit.box(_dark(), Transform3D(Basis(), at + Vector3(0, 0.26, 0)), Vector3(0.62, 0.52, 1.0), 2)
		for z: float in [-0.34, 0.0, 0.34]:
			kit.box(Mats.flat(Color(0.62, 0.47, 0.2), 0.4, 0.8), Transform3D(Basis(), at + Vector3(0, 0.265, z)), Vector3(0.65, 0.54, 0.05))
		Structures._solid(root, Vector3(0.66, 0.9, 1.04), at + Vector3(0, 0.3, 0))
	_rug(kit, Vector3(0.1, 0, 1.7), Vector2(1.5, 1.9), Mats.textured("fur", Color(0.24, 0.22, 0.21)))


## Ragnhild: the loom by the wall, dyed wool everywhere, and Ulf's corner.
static func _weaver(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Ragnhild", Vector3(-2.0, 0, -2.75))
	_bed(root, kit, "Ragnhild", Vector3(2.15, 0, -2.95), Vector2(1.1, 1.8))
	_light(root, Vector3(-1.2, 1.9, 1.5))
	# Warp-weighted loom, leaning on the left wall.
	var wood := Mats.textured("planks", Color(0.9, 0.74, 0.58))
	for z: float in [-0.45, 1.45]:
		kit.beam(wood, Vector3(-2.05, 0, z), Vector3(-2.55, 2.1, z), 0.1)
	kit.tube(wood, [Vector3(-2.5, 2.0, -0.6), Vector3(-2.5, 2.0, 1.6)], [0.06, 0.06], 8)
	kit.beam(wood, Vector3(-2.18, 0.85, -0.5), Vector3(-2.18, 0.85, 1.5), 0.05)
	var lean := Basis(Vector3.BACK, -atan2(0.5, 2.1))
	kit.box(_cloth(LOOK["Ragnhild"][2]), Transform3D(lean * Basis(), Vector3(-2.35, 1.62, 0.5)), Vector3(0.022, 0.72, 1.6))
	for i in 3:
		kit.box(_cloth([Color(0.86, 0.72, 0.36), Color(0.90, 0.84, 0.70), Color(0.24, 0.36, 0.48)][i]), Transform3D(lean * Basis(), Vector3(-2.345 + i * 0.04, 1.62 - i * 0.17, 0.5)), Vector3(0.03, 0.05, 1.6))
	var yarn := _cloth(Color(0.92, 0.88, 0.78))
	for i in 20:
		var z := -0.27 + i * 0.081
		kit.beam(yarn, Vector3(-2.27, 1.28, z), Vector3(-2.05, 0.3, z), 0.01)
		if i % 2 == 0:
			kit.tube(_clay(), [Vector3(-2.05, 0.2, z), Vector3(-2.05, 0.3, z)], [0.05, 0.045], 7)
	Structures._solid(root, Vector3(0.7, 1.4, 2.1), Vector3(-2.35, 0.6, 0.5))
	_stool(kit, Vector3(-1.35, 0, 1.15))
	# Dyed cloth hung to dry under the beams.
	kit.beam(Mats.textured("bark"), Vector3(2.45, 2.12, -1.35), Vector3(2.45, 2.12, 2.0), 0.04)
	for i in 5:
		var c: Color = [Color(0.58, 0.18, 0.16), Color(0.80, 0.62, 0.24), Color(0.22, 0.34, 0.46), Color(0.36, 0.44, 0.24), Color(0.56, 0.26, 0.40)][i]
		kit.box(_cloth(c), Transform3D(Basis(Vector3.BACK, 0.03 * (i % 2)), Vector3(2.46, 1.62 + 0.08 * (i % 3), -1.0 + i * 0.64)), Vector3(0.03, 1.0 - 0.16 * (i % 3), 0.5))
	# Wool in baskets and balls of yarn on a low table.
	_table(root, kit, "Ragnhild", Vector3(2.25, 0, 0.9), Vector2(0.85, 1.5))
	for i in 6:
		var c: Color = [Color(0.58, 0.18, 0.16), Color(0.90, 0.84, 0.70), Color(0.22, 0.34, 0.46), Color(0.80, 0.62, 0.24), Color(0.36, 0.44, 0.24), Color(0.56, 0.26, 0.40)][i]
		var at := Vector3(2.05 + (i % 2) * 0.3, 0.76, 0.45 + i * 0.17)
		kit.tube(_cloth(c), [at, at + Vector3.UP * 0.03, at + Vector3.UP * 0.08, at + Vector3.UP * 0.13, at + Vector3.UP * 0.16], [0.02, 0.065, 0.08, 0.065, 0.02], 8)
	for i in 2:
		var at := Vector3(-2.25 + i * 0.08, 0, 2.25 + i * 0.75)
		_basket(kit, at, 0.3, 0.32)
		kit.tube(yarn, [at + Vector3.UP * 0.26, at + Vector3.UP * 0.40, at + Vector3.UP * 0.5], [0.27, 0.22, 0.05], 10)
	# What Ulf fights wolves with.
	kit.beam(wood, Vector3(1.75, 0.66, -2.4), Vector3(2.35, 0.66, -2.9), 0.045)
	kit.beam(wood, Vector3(1.82, 0.67, -2.58), Vector3(1.96, 0.67, -2.42), 0.04)
	Structures.shield(kit, Transform3D(Basis(), Vector3(2.15, 1.5, -3.94)), Color(1.2, 0.95, 0.35), 0.3)


## Sigrid, Gunnar and Leif: a laid table, grain, herbs and his antlers.
static func _farmer(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Sigrid", Vector3(-1.9, 0, -2.75), Vector2(1.6, 2.2))
	_bed(root, kit, "Sigrid", Vector3(2.15, 0, -2.95), Vector2(1.1, 1.8))
	_light(root, Vector3(1.2, 1.9, 1.4))
	_table(root, kit, "Sigrid", Vector3(2.15, 0, 0.8), Vector2(0.95, 2.0))
	var bread := Mats.flat(Color(0.62, 0.42, 0.22), 0.9)
	for i in 3:
		_bowl(kit, Vector3(2.0 + (i % 2) * 0.24, 0.76, 0.1 + i * 0.6))
		_stool(kit, Vector3(1.35, 0, 0.15 + i * 0.62))
	kit.tube(bread, [Vector3(2.3, 0.76, 0.42), Vector3(2.3, 0.83, 0.42), Vector3(2.3, 0.88, 0.42)], [0.15, 0.14, 0.03], 10)
	_jug(kit, Vector3(2.4, 0.76, 1.55))
	# Hand mill on a block, flour round it.
	kit.tube(Mats.textured("bark"), [Vector3(-2.2, 0, 1.3), Vector3(-2.2, 0.5, 1.3)], [0.34, 0.32], 11)
	var stone := Mats.textured("rock", Color(1.1, 1.08, 1.02), 0.9, true)
	kit.tube(stone, [Vector3(-2.2, 0.5, 1.3), Vector3(-2.2, 0.6, 1.3)], [0.32, 0.32], 14)
	kit.tube(stone, [Vector3(-2.2, 0.61, 1.3), Vector3(-2.2, 0.70, 1.3), Vector3(-2.2, 0.72, 1.3)], [0.27, 0.27, 0.06], 14)
	kit.beam(_dark(), Vector3(-2.02, 0.7, 1.42), Vector3(-2.02, 0.92, 1.42), 0.04)
	kit.tube(Mats.flat(Color(0.93, 0.89, 0.78), 1.0), [Vector3(-2.2, 0.502, 1.3), Vector3(-2.2, 0.53, 1.3)], [0.36, 0.33], 14)
	Structures._solid(root, Vector3(0.66, 1.1, 0.66), Vector3(-2.2, 0.4, 1.3))
	for i in 4:
		_sack(kit, Vector3(-2.4 + (i % 2) * 0.5, 0, 2.2 + i / 2 * 0.55), 0.95 - 0.1 * (i % 2))
	Structures._solid(root, Vector3(0.9, 0.9, 1.1), Vector3(-2.25, 0.3, 2.45))
	_put(root, Structures.barrel(), Vector3(-2.35, 0, -0.9))
	_put(root, Structures.barrel(), Vector3(-2.35, 0, -0.15), 0.5)
	# Herbs and onions under the beam.
	var twine := Mats.textured("bark", Color(1.5, 1.3, 1.0))
	kit.beam(twine, Vector3(-2.4, 2.1, -1.2), Vector3(-2.4, 2.1, 2.3), 0.02)
	for i in 9:
		var z := -1.0 + i * 0.38
		if i % 3 == 2:
			for k in 4:
				var y := 2.02 - k * 0.1
				kit.tube(Mats.flat(Color(0.74, 0.46, 0.22), 0.6), [Vector3(-2.4, y + 0.05, z), Vector3(-2.38, y, z), Vector3(-2.4, y - 0.05, z)], [0.01, 0.055, 0.01], 7)
		else:
			kit.tube(Mats.flat([Color(0.36, 0.42, 0.20), Color(0.52, 0.46, 0.24)][i % 2], 1.0), [Vector3(-2.4, 2.1, z), Vector3(-2.4, 1.98, z), Vector3(-2.4, 1.72, z)], [0.012, 0.03, 0.10], 7)
	# Gunnar's side: antlers, bow and a stretched hide.
	var horn := Mats.flat(Color(0.72, 0.64, 0.50), 0.7)
	kit.box(_dark(), Transform3D(Basis(), Vector3(0.25, 1.75, -3.95)), Vector3(0.3, 0.38, 0.06))
	for s: float in [-1.0, 1.0]:
		var c := Vector3(0.25, 1.85, -3.9)
		kit.tube(horn, [c + Vector3(s * 0.05, 0, 0), c + Vector3(s * 0.28, 0.16, 0.14), c + Vector3(s * 0.42, 0.45, 0.16), c + Vector3(s * 0.34, 0.72, 0.1)], [0.035, 0.03, 0.024, 0.006], 6)
		kit.tube(horn, [c + Vector3(s * 0.3, 0.2, 0.14), c + Vector3(s * 0.34, 0.36, 0.3)], [0.022, 0.005], 5)
		kit.tube(horn, [c + Vector3(s * 0.41, 0.42, 0.16), c + Vector3(s * 0.58, 0.58, 0.2)], [0.02, 0.005], 5)
	kit.tube(_dark(), [Vector3(2.66, 1.0, 2.7), Vector3(2.52, 1.4, 2.7), Vector3(2.52, 1.7, 2.7), Vector3(2.66, 2.1, 2.7)], [0.012, 0.022, 0.022, 0.012], 6)
	kit.beam(twine, Vector3(2.66, 1.0, 2.7), Vector3(2.66, 2.1, 2.7), 0.008)
	kit.box(Mats.textured("fur", Color(0.58, 0.38, 0.22)), Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(2.74, 1.45, -1.1)), Vector3(0.03, 1.1, 0.8))


## Toke and Dalla: new wood, shavings on the floor, something half built.
static func _builder(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Toke", Vector3(-1.95, 0, -2.75), Vector2(1.6, 2.2))
	_light(root, Vector3(-1.0, 1.9, 1.4))
	var fresh := Mats.textured("planks", Color(1.45, 1.22, 0.90))
	# The cradle: two end boards on runners, one side still missing.
	var c := Vector3(-1.95, 0, 0.9)
	for z: float in [-0.42, 0.42]:
		kit.box(fresh, Transform3D(Basis(), c + Vector3(0, 0.44, z)), Vector3(0.52, 0.46, 0.05), 0)
		kit.tube(fresh, [c + Vector3(-0.36, 0.14, z), c + Vector3(-0.18, 0.05, z), c + Vector3(0.18, 0.05, z), c + Vector3(0.36, 0.14, z)], [0.03, 0.035, 0.035, 0.03], 6)
		kit.beam(fresh, c + Vector3(0, 0.05, z), c + Vector3(0, 0.25, z), 0.06)
	kit.box(fresh, Transform3D(Basis(), c + Vector3(0, 0.26, 0)), Vector3(0.48, 0.04, 0.84), 2)
	kit.box(fresh, Transform3D(Basis(Vector3.BACK, 0.12), c + Vector3(-0.27, 0.44, 0)), Vector3(0.04, 0.36, 0.84), 2)
	Structures._solid(root, Vector3(0.75, 0.9, 1.0), c + Vector3(0, 0.3, 0))
	# The missing side leans on the wall among its shavings.
	kit.box(fresh, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(-2.66, 0.24, 2.0)), Vector3(0.04, 0.44, 0.84), 2)
	for i in 22:
		var a := i * 2.4
		kit.box(fresh, Transform3D(Basis.from_euler(Vector3(0.3 * sin(i * 1.7), a, 0.5)), c + Vector3(cos(a) * (0.35 + i * 0.022), 0.02, sin(a) * (0.35 + i * 0.022) + 0.3)), Vector3(0.11, 0.008, 0.04))
	# Workbench with plane, adze and a carved stem for a new boat.
	_table(root, kit, "Toke", Vector3(2.2, 0, 0.6), Vector2(0.95, 2.2))
	kit.tube(fresh, [Vector3(2.15, 0.84, -0.3), Vector3(2.2, 0.84, 0.3), Vector3(2.25, 0.9, 0.7), Vector3(2.3, 1.12, 1.02), Vector3(2.3, 1.32, 0.98), Vector3(2.28, 1.28, 0.84)], [0.08, 0.08, 0.075, 0.06, 0.05, 0.015], 8)
	_axe(kit, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(2.55, 0.79, 1.4)), 0.5)
	for i in 4:
		kit.box(fresh, Transform3D(Basis(Vector3.BACK, 0.16), Vector3(2.58 - i * 0.06, 0.95, -1.5 - i * 0.04)), Vector3(0.04, 1.9, 0.22))
	# Dalla's baskets, eggs in the first one.
	for i in 2:
		_basket(kit, Vector3(1.75 + i * 0.62, 0, -3.35), 0.27, 0.26)
	for i in 6:
		var at := Vector3(1.75 + cos(i * 1.05) * 0.12, 0.24, -3.35 + sin(i * 1.05) * 0.12)
		kit.tube(Mats.flat(Color(0.93, 0.86, 0.74), 0.6), [at, at + Vector3.UP * 0.03, at + Vector3.UP * 0.07, at + Vector3.UP * 0.1], [0.01, 0.036, 0.033, 0.008], 7)
	_shelf(kit, Vector3(1.9, 1.35, -3.84), Vector3(1.4, 0.06, 0.32))
	for i in 3:
		_jug(kit, Vector3(1.45 + i * 0.42, 1.38, -3.84), 0.75 + 0.1 * i)
	_put(root, Structures.barrel(), Vector3(-2.3, 0, 3.2))
	_stool(kit, Vector3(1.35, 0, 0.3))
	_rug(kit, Vector3(-0.3, 0, -2.6), Vector2(1.3, 1.7), Mats.textured("fur", LOOK["Toke"][1]))
