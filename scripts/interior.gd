class_name Interior

## The hero's one-room house, seen from inside. Door at +Z.

const W := 3.4
const L := 4.9
const WALL := 2.3
const RIDGE := 4.4


static func hall() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var wood := Mats.textured("planks", Color(0.95, 0.85, 0.75))
	var dark := Mats.textured("planks", Color(0.5, 0.45, 0.42))
	var thatch := Mats.textured("thatch", Color(0.6, 0.55, 0.48))
	kit.box(Mats.textured("planks", Color(0.62, 0.52, 0.45)), Transform3D(Basis(), Vector3(0, -0.15, 0)), Vector3(W * 2 + 0.4, 0.3, L * 2 + 0.4), 2)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * (W + 0.1), WALL * 0.5, 0)), Vector3(0.2, WALL, L * 2))
		kit.box(wood, Transform3D(Basis(), Vector3(0, RIDGE * 0.5, s * (L + 0.1))), Vector3(W * 2 + 0.4, RIDGE, 0.2))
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
	# Door.
	kit.box(Mats.textured("planks", Color(0.36, 0.28, 0.24)), Transform3D(Basis(), Vector3(0, 1.0, L - 0.04)), Vector3(1.15, 2.0, 0.1))
	for s: float in [-1.0, 1.0]:
		kit.box(dark, Transform3D(Basis(), Vector3(s * 0.66, 1.05, L - 0.06)), Vector3(0.18, 2.1, 0.16))
	kit.box(dark, Transform3D(Basis(), Vector3(0, 2.12, L - 0.06)), Vector3(1.5, 0.18, 0.16), 0)
	# Bed with furs.
	var fur := Mats.textured("cloth", Color(0.52, 0.42, 0.33))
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
	# Solid shell and furniture.
	Structures._solid(root, Vector3(W * 2 + 2, 1.0, L * 2 + 2), Vector3(0, -0.5, 0))
	for s: float in [-1.0, 1.0]:
		Structures._solid(root, Vector3(1.0, 6, L * 2 + 2), Vector3(s * (W + 0.5), 2.5, 0))
		Structures._solid(root, Vector3(W * 2 + 2, 6, 1.0), Vector3(0, 2.5, s * (L + 0.5)))
	Structures._solid(root, Vector3(W * 2, 0.5, L * 2), Vector3(0, 3.4, 0))
	Structures._solid(root, Vector3(1.5, 1.2, 2.5), Vector3(-2.45, 0.3, -3.3))
	Structures._solid(root, Vector3(1.0, 1.2, 2.1), Vector3(2.45, 0.5, 0.4))
	Structures._solid(root, Vector3(1.3, 0.9, 2.1), Vector3(0, 0.2, 0.2))
	return root
