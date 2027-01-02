class_name Interior

## The hero's one-room house, seen from inside. Door at +Z.

const W := 3.4
const L := 4.9
const WALL := 2.3
const RIDGE := 4.4
## Half the room, half the house round it, the doorway and the ridge.
const HOME := {"half": Vector2(3.4, 4.9), "out": Vector2(3.75, 5.25), "gap": Vector2(1.25, 2.05), "ridge": 4.4, "double": false, "top": 3.15}
const HALL := {"half": Vector2(4.6, 8.5), "out": Vector2(4.95, 8.85), "gap": Vector2(1.8, 2.45), "ridge": 6.4, "double": true, "top": 4.35}


## Boards indoors. The picture of them is red at heart, which daylight hides
## and firelight does not: here the green and blue are brought back up.
static func plank(tone: Color) -> Material:
	return Mats.textured("planks", tone * Color(0.93, 1.13, 1.42))


## End wall with a doorway in it.
static func _front(kit: MeshKit, mat: Material, room: Dictionary) -> void:
	var w: float = room.half.x + 0.2
	var z: float = room.half.y + 0.1
	var gap: Vector2 = room.gap
	for s: float in [-1.0, 1.0]:
		kit.box(mat, Transform3D(Basis(), Vector3(s * (w + gap.x * 0.5) * 0.5, room.ridge * 0.5, z)), Vector3(w - gap.x * 0.5, room.ridge, 0.2))
	kit.box(mat, Transform3D(Basis(), Vector3(0, (room.ridge + gap.y) * 0.5, z)), Vector3(gap.x, room.ridge - gap.y, 0.2))


static func hall() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var wood := plank(Color(0.95, 0.85, 0.75))
	var dark := plank(Color(0.5, 0.45, 0.42))
	var thatch := Mats.textured("thatch", Color(0.6, 0.55, 0.48))
	kit.box(plank(Color(0.62, 0.52, 0.45)), Transform3D(Basis(), Vector3(0, -0.15, 0)), Vector3(W * 2 + 0.4, 0.3, L * 2 + 0.4), 2)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * (W + 0.1), WALL * 0.5, 0)), Vector3(0.2, WALL, L * 2))
		var slope := atan2(RIDGE - WALL, W)
		kit.box(thatch, Transform3D(Basis(Vector3.BACK, -s * slope), Vector3(s * W * 0.5, (RIDGE + WALL) * 0.5 + 0.1, 0)), Vector3(W / cos(slope) + 0.5, 0.2, L * 2 + 0.4), 0)
		for i in 5:
			var z := -L + 0.3 + i * (L * 2 - 0.6) / 4
			kit.beam(dark, Vector3(s * (W - 0.08), 0, z), Vector3(s * (W - 0.08), WALL, z), 0.18)
			kit.beam(dark, Vector3(s * (W - 0.05), WALL - 0.05, z), Vector3(0, RIDGE - 0.1, z), 0.15)
	for i in 5:
		var z := -L + 0.3 + i * (L * 2 - 0.6) / 4
		kit.beam(dark, Vector3(-W, WALL, z), Vector3(W, WALL, z), 0.16)
	kit.beam(dark, Vector3(0, RIDGE - 0.12, -L), Vector3(0, RIDGE - 0.12, L), 0.2)
	kit.box(wood, Transform3D(Basis(), Vector3(0, RIDGE * 0.5, -L - 0.1)), Vector3(W * 2 + 0.4, RIDGE, 0.2))
	_front(kit, wood, HOME)
	for s: float in [-1.0, 1.0]:
		kit.box(dark, Transform3D(Basis(), Vector3(s * 0.72, 1.05, L - 0.06)), Vector3(0.18, 2.1, 0.16))
	kit.box(dark, Transform3D(Basis(), Vector3(0, 2.14, L - 0.06)), Vector3(1.62, 0.18, 0.16), 0)
	# Bed with furs.
	var fur := Mats.textured("fur", Color(0.60, 0.46, 0.34))
	kit.box(dark, Transform3D(Basis(), Vector3(-2.45, 0.28, -3.3)), Vector3(1.5, 0.5, 2.5))
	kit.box(Mats.textured("thatch", Color(1.1, 1.0, 0.8)), Transform3D(Basis(), Vector3(-2.45, 0.56, -3.3)), Vector3(1.36, 0.12, 2.36))
	kit.box(fur, Transform3D(Basis(Vector3.RIGHT, 0.02), Vector3(-2.42, 0.66, -2.95)), Vector3(1.48, 0.13, 1.7))
	kit.box(Mats.textured("cloth", Color(0.85, 0.78, 0.64)), Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(-2.45, 0.70, -4.15)), Vector3(0.95, 0.18, 0.5))
	for x: float in [-3.15, -1.75]:
		kit.tube(dark, [Vector3(x, 0, -4.5), Vector3(x, 1.15, -4.5), Vector3(x + 0.05, 1.35, -4.42)], [0.08, 0.07, 0.03], 7)
	# Table, stools, bowl, jug.
	kit.box(wood, Transform3D(Basis(), Vector3(2.45, 0.78, 0.4)), Vector3(1.0, 0.08, 2.1), 2)
	for z: float in [-0.5, 1.3]:
		for x: float in [2.1, 2.8]:
			kit.beam(dark, Vector3(x, 0, z), Vector3(x, 0.76, z), 0.1)
	for z: float in [-0.1, 0.95]:
		kit.tube(Mats.textured("bark"), [Vector3(1.55, 0, z), Vector3(1.55, 0.46, z)], [0.2, 0.2], 9)
		kit.tube(wood, [Vector3(1.55, 0.46, z), Vector3(1.55, 0.465, z)], [0.2, 0.01], 9)
	var clay := Mats.flat(Color(0.45, 0.27, 0.17), 0.8)
	kit.tube(clay, [Vector3(2.5, 0.82, -0.2), Vector3(2.5, 0.95, -0.2), Vector3(2.5, 1.1, -0.2), Vector3(2.5, 1.15, -0.2)], [0.07, 0.13, 0.06, 0.08], 10)
	kit.tube(wood, [Vector3(2.4, 0.82, 0.55), Vector3(2.4, 0.9, 0.55)], [0.08, 0.15], 10)
	# Hanging cloth, shelf and father's shield.
	for i in 6:
		var x := -3.28
		kit.box(Mats.textured("cloth", Color(0.55, 0.16, 0.12) if i % 2 == 0 else Color(0.85, 0.78, 0.62)), Transform3D(Basis(), Vector3(x, 1.35, -0.6 + i * 0.32)), Vector3(0.03, 1.5, 0.32))
	kit.box(wood, Transform3D(Basis(), Vector3(3.15, 1.6, -2.6)), Vector3(0.4, 0.06, 1.9), 2)
	for i in 4:
		kit.tube(clay, [Vector3(3.15, 1.63, -3.3 + i * 0.45), Vector3(3.15, 1.78, -3.3 + i * 0.45), Vector3(3.15, 1.9, -3.3 + i * 0.45)], [0.07, 0.11, 0.06], 8)
	Structures.shield(kit, Transform3D(Basis(), Vector3(0, 1.75, -L + 0.06)), Color(1.5, 0.42, 0.32), 0.52)
	# Hearth.
	var stone := Mats.textured("rock", Color.WHITE, 0.7, true)
	for s: float in [-1.0, 1.0]:
		kit.box(stone, Transform3D(Basis(), Vector3(s * 0.55, 0.12, 0.2)), Vector3(0.22, 0.3, 1.9))
		kit.box(stone, Transform3D(Basis(), Vector3(0, 0.12, 0.2 + s * 0.95)), Vector3(1.3, 0.3, 0.22))
	kit.box(Mats.flat(Color(0.08, 0.07, 0.06)), Transform3D(Basis(), Vector3(0, 0.04, 0.2)), Vector3(0.95, 0.1, 1.7))
	for i in 3:
		kit.tube(Mats.textured("bark", Color(0.5, 0.45, 0.4)), [Vector3(-0.35, 0.14 + i * 0.05, 0.0 + i * 0.2), Vector3(0.35, 0.16 + i * 0.05, 0.35 - i * 0.1)], [0.08, 0.07], 7)
	var iron := Mats.flat(Color(0.2, 0.2, 0.21), 0.6, 0.6)
	kit.tube(iron, [Vector3(0, WALL, 0.2), Vector3(0, 1.25, 0.2)], [0.012, 0.012], 4)
	kit.tube(iron, [Vector3(0, 0.82, 0.2), Vector3(0, 0.88, 0.2), Vector3(0, 1.05, 0.2), Vector3(0, 1.2, 0.2)], [0.1, 0.22, 0.25, 0.2], 12)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Structures.flames(Vector3(0, 0.25, 0.2), 0.6))
	root.add_child(Structures.fire_light(Vector3(0, 1.3, 0.2), 11.0, 2.3))
	root.add_child(Structures.fire_light(Vector3(-1.9, 1.7, -3.2), 5.0, 1.1))
	var chest := Structures.crate(0.6)
	chest.position = Vector3(2.8, 0, -2.4)
	root.add_child(chest)
	var keg := Structures.barrel()
	keg.position = Vector3(2.8, 0, 3.9)
	root.add_child(keg)
	Sound.loop_at("amb_fire", root, Vector3(0, 0.6, 0.2), 9.0, 0.0)
	# Furniture; walls and floor belong to the house itself.
	Structures._solid(root, Vector3(1.5, 1.2, 2.5), Vector3(-2.45, 0.3, -3.3))
	Structures._solid(root, Vector3(1.0, 1.2, 2.1), Vector3(2.45, 0.5, 0.4))
	Structures._solid(root, Vector3(1.3, 0.9, 2.1), Vector3(0, 0.2, 0.2))
	return root


## The chieftain's hall: a long hearth, two long tables and the high seat.
const HW := 4.6
const HL := 8.5


static func great_hall() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var wood := plank(Color(0.92, 0.80, 0.68))
	var dark := plank(Color(0.5, 0.43, 0.38))
	var thatch := Mats.textured("thatch", Color(0.55, 0.5, 0.43))
	var wall := 3.0
	var ridge := 6.4
	kit.box(Mats.textured("dirt", Color(0.75, 0.68, 0.6)), Transform3D(Basis(), Vector3(0, -0.15, 0)), Vector3(HW * 2 + 0.4, 0.3, HL * 2 + 0.4), 2)
	var slope := atan2(ridge - wall, HW)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * (HW + 0.1), wall * 0.5, 0)), Vector3(0.2, wall, HL * 2))
		kit.box(thatch, Transform3D(Basis(Vector3.BACK, -s * slope), Vector3(s * HW * 0.5, (ridge + wall) * 0.5 + 0.1, 0)), Vector3(HW / cos(slope) + 0.5, 0.2, HL * 2 + 0.4), 0)
	for i in 7:
		var z := -HL + 0.35 + i * (HL * 2 - 0.7) / 6
		for s: float in [-1.0, 1.0]:
			kit.beam(dark, Vector3(s * (HW - 0.1), 0, z), Vector3(s * (HW - 0.1), wall, z), 0.2)
			kit.beam(dark, Vector3(s * (HW - 0.05), wall - 0.05, z), Vector3(0, ridge - 0.1, z), 0.17)
			if i % 2 == 1:
				# Carved pillars carry the roof, with a ring of colour.
				kit.tube(dark, [Vector3(s * 1.75, 0, z), Vector3(s * 1.75, 0.35, z), Vector3(s * 1.75, 0.45, z), Vector3(s * 1.75, 4.9, z)], [0.20, 0.20, 0.15, 0.13], 9)
				for k in 3:
					kit.tube(Mats.textured("cloth", [Color(0.62, 0.15, 0.10), Color(0.80, 0.62, 0.28), Color(0.18, 0.30, 0.42)][k]), [Vector3(s * 1.75, 1.5 + k * 0.16, z), Vector3(s * 1.75, 1.62 + k * 0.16, z)], [0.157, 0.155], 9)
		kit.beam(dark, Vector3(-HW, wall, z), Vector3(HW, wall, z), 0.18)
	kit.beam(dark, Vector3(0, ridge - 0.12, -HL), Vector3(0, ridge - 0.12, HL), 0.24)
	kit.box(wood, Transform3D(Basis(), Vector3(0, ridge * 0.5, -HL - 0.1)), Vector3(HW * 2 + 0.4, ridge, 0.2))
	_front(kit, wood, HALL)
	for s: float in [-1.0, 1.0]:
		kit.box(dark, Transform3D(Basis(), Vector3(s * 1.01, 1.25, HL - 0.06)), Vector3(0.22, 2.5, 0.18))
	kit.box(dark, Transform3D(Basis(), Vector3(0, 2.56, HL - 0.06)), Vector3(2.3, 0.22, 0.18), 0)
	# Tables with food, benches behind them.
	var clay := Mats.flat(Color(0.45, 0.27, 0.17), 0.8)
	var bread := Mats.flat(Color(0.62, 0.42, 0.22), 0.9)
	var roast := Mats.flat(Color(0.36, 0.17, 0.09), 0.55)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * 2.72, 0.76, 0.2)), Vector3(0.85, 0.08, 9.6), 2)
		kit.box(dark, Transform3D(Basis(), Vector3(s * 3.62, 0.46, 0.2)), Vector3(0.42, 0.07, 9.6), 2)
		for i in 5:
			var z := -4.3 + i * 2.25
			kit.beam(dark, Vector3(s * 2.45, 0, z), Vector3(s * 2.72, 0.74, z), 0.1)
			kit.beam(dark, Vector3(s * 3.0, 0, z), Vector3(s * 2.72, 0.74, z), 0.1)
			kit.beam(dark, Vector3(s * 3.62, 0, z), Vector3(s * 3.62, 0.44, z), 0.14)
		for i in 8:
			var z := -4.0 + i * 1.2
			kit.tube(wood, [Vector3(s * 2.95, 0.80, z), Vector3(s * 2.95, 0.90, z)], [0.045, 0.055], 8)
			match (i + int(s)) % 3:
				0: kit.tube(bread, [Vector3(s * 2.6, 0.80, z + 0.1), Vector3(s * 2.6, 0.87, z + 0.1), Vector3(s * 2.6, 0.91, z + 0.1)], [0.13, 0.12, 0.02], 9)
				1:
					kit.tube(wood, [Vector3(s * 2.6, 0.80, z), Vector3(s * 2.6, 0.83, z)], [0.20, 0.23], 12)
					kit.tube(roast, [Vector3(s * 2.48, 0.90, z), Vector3(s * 2.56, 0.90, z), Vector3(s * 2.68, 0.90, z), Vector3(s * 2.74, 0.90, z)], [0.03, 0.09, 0.08, 0.02], 9)
				_: kit.tube(clay, [Vector3(s * 2.62, 0.80, z), Vector3(s * 2.62, 0.92, z), Vector3(s * 2.62, 1.05, z), Vector3(s * 2.62, 1.10, z)], [0.06, 0.11, 0.05, 0.07], 10)
	# High seat on a step, its posts carved into heads.
	kit.box(wood, Transform3D(Basis(), Vector3(0, 0.12, -HL + 1.3)), Vector3(3.4, 0.24, 2.3), 2)
	kit.box(dark, Transform3D(Basis(), Vector3(0, 0.52, -HL + 0.95)), Vector3(1.5, 0.55, 0.75))
	kit.box(dark, Transform3D(Basis(), Vector3(0, 1.35, -HL + 0.55)), Vector3(1.5, 1.4, 0.10))
	kit.box(Mats.textured("cloth", Color(0.52, 0.42, 0.33)), Transform3D(Basis(Vector3.RIGHT, 0.03), Vector3(0, 0.82, -HL + 1.0)), Vector3(1.36, 0.08, 0.8))
	for s: float in [-1.0, 1.0]:
		kit.tube(dark, [Vector3(s * 0.82, 0, -HL + 0.6), Vector3(s * 0.82, 2.2, -HL + 0.6), Vector3(s * 0.86, 2.55, -HL + 0.7), Vector3(s * 0.80, 2.62, -HL + 0.98), Vector3(s * 0.80, 2.50, -HL + 1.1)], [0.10, 0.09, 0.10, 0.07, 0.02], 8)
		for i in 3:
			Structures.shield(kit, Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * (HW - 0.06), 1.95, -4.6 + i * 4.6)), [Color(1.5, 0.42, 0.32), Color(0.45, 0.75, 1.0), Color(1.3, 1.1, 0.6)][i], 0.48)
		for i in 2:
			for k in 4:
				kit.box(Mats.textured("cloth", Color(0.55, 0.16, 0.12) if k % 2 == 0 else Color(0.85, 0.78, 0.62)), Transform3D(Basis(), Vector3(s * (HW - 0.03), 1.55, -2.85 + i * 4.6 + k * 0.34)), Vector3(0.03, 1.9, 0.34))
		Structures.shield(kit, Transform3D(Basis(), Vector3(s * 2.2, 2.3, -HL + 0.06)), Color(1.5, 0.42, 0.32), 0.5)
	# The long fire.
	var stone := Mats.textured("rock", Color.WHITE, 0.7, true)
	for s: float in [-1.0, 1.0]:
		kit.box(stone, Transform3D(Basis(), Vector3(s * 0.62, 0.12, 0.2)), Vector3(0.24, 0.32, 5.4))
		kit.box(stone, Transform3D(Basis(), Vector3(0, 0.12, 0.2 + s * 2.7)), Vector3(1.48, 0.32, 0.24))
	kit.box(Mats.flat(Color(0.08, 0.07, 0.06)), Transform3D(Basis(), Vector3(0, 0.04, 0.2)), Vector3(1.1, 0.1, 5.3))
	for i in 9:
		kit.tube(Mats.textured("bark", Color(0.5, 0.45, 0.4)), [Vector3(-0.4, 0.14 + i % 2 * 0.06, -2.1 + i * 0.55), Vector3(0.4, 0.17, -1.9 + i * 0.5)], [0.08, 0.07], 7)
	root.add_child(Mats.instance(kit.commit()))
	for i in 3:
		root.add_child(Structures.flames(Vector3(0, 0.25, -1.6 + i * 1.8), 0.62))
	root.add_child(Structures.fire_light(Vector3(0, 2.1, -2.2), 17.0, 4.2))
	root.add_child(Structures.fire_light(Vector3(0, 2.1, 3.0), 17.0, 4.0))
	root.add_child(Structures.fire_light(Vector3(0, 2.9, -5.2), 9.0, 2.6))
	# Light thrown back by wood and faces: paler than the fire itself.
	for z: float in [-4.5, 4.5]:
		var fill := OmniLight3D.new()
		fill.position = Vector3(0, 3.2, z)
		fill.light_color = Color(1.0, 0.88, 0.70)
		fill.light_energy = 1.5
		fill.omni_range = 12.0
		fill.omni_attenuation = 0.8
		root.add_child(fill)
	for x: float in [-1.0, 1.0]:
		var keg := Structures.barrel()
		keg.position = Vector3(x * 3.9, 0, 7.4)
		root.add_child(keg)
	Sound.loop_at("amb_fire", root, Vector3(0, 0.6, 0.2), 14.0, 1.0)
	for s: float in [-1.0, 1.0]:
		Structures._solid(root, Vector3(1.5, 1.2, 9.8), Vector3(s * 3.15, 0.5, 0.2))
	Structures._solid(root, Vector3(1.5, 1.0, 5.7), Vector3(0, 0.2, 0.2))
	Structures._solid(root, Vector3(1.8, 1.8, 1.2), Vector3(0, 0.9, -HL + 0.8))
	return root
