class_name Yard

## What the hero raises with his own axe: marked ground, frames that grow
## stage by stage, the small byre, the pier head and the hens' corner.


## A carved board on a stake, with a strip of red cloth so it shows from afar.
static func sign_post() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark", Color(1.3, 1.2, 1.1)), [Vector3(0, -0.5, 0), Vector3(0, 1.75, 0)], [0.07, 0.05], 7)
	kit.box(Structures._wood(), Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0, 1.28, 0.07)), Vector3(0.78, 0.42, 0.06), 0, 1.2)
	for i in 3:
		kit.box(Structures._dark(), Transform3D(Basis(Vector3.BACK, 0.5 - i * 0.5), Vector3(-0.2 + i * 0.2, 1.28, 0.105)), Vector3(0.03, 0.26, 0.015), 1)
	var red := Mats.textured("cloth", Color(0.72, 0.16, 0.12), 3.0)
	kit.box(red, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.11, 1.56, 0)), Vector3(0.2, 0.1, 0.012), 0)
	kit.box(red, Transform3D(Basis(Vector3.BACK, -0.9), Vector3(0.24, 1.47, 0.01)), Vector3(0.2, 0.08, 0.012), 0)
	root.add_child(Mats.instance(kit.commit()))
	return root


## Pegs with a rope between them. points are on the ground.
static func rope_ring(points: Array) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for i in points.size():
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i + 1) % points.size()]
		kit.tube(Mats.textured("bark", Color(1.6, 1.4, 1.1)), [a - Vector3(0, 0.3, 0), a + Vector3(0, 0.55, 0)], [0.05, 0.035], 6)
		var mid := (a + b) * 0.5 + Vector3(0, 0.34, 0)
		kit.tube(Mats.flat(Color(0.62, 0.52, 0.36)), [a + Vector3(0, 0.46, 0), mid, b + Vector3(0, 0.46, 0)], [0.014, 0.014, 0.014], 5)
	root.add_child(Mats.instance(kit.commit(), false))
	return root


## Timber brought to the spot; n grows with what was carried here.
static func stock(n: int) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var left := n
	for row in 4:
		for i in 5 - row:
			if left <= 0:
				break
			left -= 1
			var p := Vector3((i - (4 - row) * 0.5) * 0.3, 0.14 + row * 0.25, sin(i * 5.0 + row) * 0.1)
			kit.tube(Mats.textured("bark"), [p - Vector3(0, 0, 0.9), p + Vector3(0, 0, 0.9)], [0.15, 0.14], 8)
			for s: float in [-1.0, 1.0]:
				kit.tube(Mats.textured("planks", Color(1.7, 1.45, 1.15)), [p + Vector3(0, 0, s * 0.9), p + Vector3(0, 0, s * 0.905)], [0.135, 0.01], 8)
	if n > 0:
		root.add_child(Mats.instance(kit.commit()))
	return root


## The skeleton of a house, door at +Z. step 1: footing and posts. step 2:
## the rafters are up and the walls half planked.
static func frame(length: float, width: float, wall: float, step: int) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var w := width * 0.5
	var l := length * 0.5
	var ridge := wall + width * 0.62
	var raw := Mats.textured("planks", Color(1.35, 1.12, 0.85))
	kit.box(Mats.textured("rock", Color.WHITE, 0.5, true), Transform3D(Basis(), Vector3(0, -0.25, 0)), Vector3(width + 0.3, 0.9, length + 0.3))
	var bays := maxi(int(length / 1.8), 1)
	for i in bays + 1:
		var z := -l + length * i / bays
		for s: float in [-1.0, 1.0]:
			kit.beam(raw, Vector3(s * w, 0, z), Vector3(s * w, wall + 0.1, z), 0.17)
		if step >= 2:
			kit.beam(raw, Vector3(-w, wall + 0.1, z), Vector3(w, wall + 0.1, z), 0.15)
			for s: float in [-1.0, 1.0]:
				kit.beam(raw, Vector3(s * (w + 0.55), wall - 0.25, z), Vector3(0, ridge, z), 0.13)
	for s: float in [-1.0, 1.0]:
		kit.beam(raw, Vector3(0, 0, s * l), Vector3(0, wall + (0.0 if step < 2 else ridge - wall), s * l), 0.17)
		if step >= 2:
			kit.beam(raw, Vector3(s * w, wall + 0.1, -l), Vector3(s * w, wall + 0.1, l), 0.16)
			var rows := 5
			for r in rows:
				kit.box(Structures._wood(), Transform3D(Basis(), Vector3(s * w, 0.34 + r * 0.25, sin(r * 4.0 + s) * 0.06)), Vector3(0.09, 0.23, length - 0.1), 2)
			for r in 3:
				var z := lerpf(-l, l, (r + 0.6) / 3.0)
				kit.beam(Structures._dark(), Vector3(s * (w + 0.6), 0, z), Vector3(s * (w + 0.05), wall - 0.2, z), 0.11)
	if step >= 2:
		kit.beam(raw, Vector3(0, ridge, -l - 0.3), Vector3(0, ridge, l + 0.3), 0.17)
		for r in 4:
			kit.box(Structures._wood(), Transform3D(Basis(), Vector3(0, 0.34 + r * 0.25, -l)), Vector3(width - 0.1, 0.23, 0.09), 0)
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(width + 0.4, 4.0, length + 0.4), Vector3(0, 1.6, 0))
	return root


## Small byre with a low door, wattle walls and a thatched roof. Door at +Z.
static func hut() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var w := 1.45
	var l := 1.7
	var wall := 1.55
	var ridge := 2.75
	kit.box(Mats.textured("rock", Color.WHITE, 0.5, true), Transform3D(Basis(), Vector3(0, -0.2, 0)), Vector3(w * 2 + 0.3, 0.8, l * 2 + 0.3))
	for s: float in [-1.0, 1.0]:
		for r in 6:
			Norse.timber_log(kit, Vector3(s * w, 0.3 + r * 0.24, -l - 0.18), Vector3(s * w, 0.3 + r * 0.24, l + 0.18), 0.135)
			Norse.timber_log(kit, Vector3(-w - 0.18, 0.42 + r * 0.24, -l), Vector3(w + 0.18, 0.42 + r * 0.24, -l), 0.135)
			if r == 5:
				Norse.timber_log(kit, Vector3(-w - 0.18, 0.42 + r * 0.24, l), Vector3(w + 0.18, 0.42 + r * 0.24, l), 0.135)
			else:
				Norse.timber_log(kit, Vector3(s * 0.52, 0.42 + r * 0.24, l), Vector3(s * (w + 0.18), 0.42 + r * 0.24, l), 0.135)
		for g in 4:
			var y := 1.85 + g * 0.22
			var half := w * (1.0 - (y - wall) / (ridge - wall)) + 0.06
			kit.box(Structures._wood(), Transform3D(Basis(), Vector3(0, y, s * l)), Vector3(half * 2.0, 0.23, 0.1), 0)
		kit.beam(Structures._dark(), Vector3(s * 0.5, 0.0, l + 0.1), Vector3(s * 0.5, 1.6, l + 0.1), 0.13)
	# Straw on the floor shows through the open door.
	kit.box(Mats.textured("thatch", Color(1.2, 1.1, 0.8)), Transform3D(Basis(), Vector3(0, 0.24, 0)), Vector3(w * 2 - 0.2, 0.1, l * 2 - 0.2), 0)
	var snow := MeshKit.new()
	var run := Vector2(w + 0.5, ridge - wall + 0.34)
	for s: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.BACK, -s * run.angle())
		var at := Vector3(s * (w + 0.5) * 0.5, (ridge + wall - 0.34) * 0.5 + 0.1, 0)
		for k in 3:
			var t := (k - 1.0) * run.length() / 3.0
			kit.box(Norse.sheet("straw"), Transform3D(turn * Basis(Vector3.BACK, s * 0.06), at + turn * Vector3(s * t, 0.03 * (1 - k), 0)), Vector3(run.length() / 3.0 + 0.12, 0.2, l * 2 + 0.8 - k * 0.04), 0, 1.0)
		kit.box(Structures._dark(), Transform3D(turn, at - turn * Vector3(0, 0.13, 0)), Vector3(run.length(), 0.05, l * 2 + 0.6), 0)
		snow.box(Mats.snow(), Transform3D(turn, at + turn * Vector3(0, 0.14, 0)), Vector3(run.length() + 0.05, 0.12, l * 2 + 0.84), 0)
		for z: float in [-l - 0.42, l + 0.42]:
			kit.beam(Structures._dark(), Vector3(s * (w + 0.52), wall - 0.3, z), Vector3(-s * 0.25, ridge + 0.42, z), 0.08, 0.16)
	kit.tube(Norse.sheet("straw", Color(0.9, 0.84, 0.76)), [Vector3(0, ridge + 0.14, -l - 0.4), Vector3(0, ridge + 0.14, l + 0.4)], [0.17, 0.17], 8, 1.0)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Mats.snow_cap(snow))
	Structures._solid(root, Vector3(w * 2 + 0.5, 3.4, l * 2 + 0.4), Vector3(0, 1.4, 0))
	return root


## The broad end of the long pier, planks across.
static func pier_head(width: float, depth: float) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := int(width / 0.34)
	for i in n:
		kit.box(Structures._wood(), Transform3D(Basis(Vector3.UP, sin(i * 5.3) * 0.02), Vector3((i - (n - 1) * 0.5) * 0.34, sin(i * 3.7) * 0.012, depth * 0.5 + sin(i * 2.1) * 0.05)), Vector3(0.3, 0.09, depth), 2)
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [0.25, depth - 0.25]:
			var top := 0.95 if absf(x) > 0.5 and z > 1.0 else -0.05
			kit.tube(Mats.textured("bark", Color(0.8, 0.75, 0.7)), [Vector3(x * (width * 0.5 - 0.2), -8.5, z), Vector3(x * (width * 0.5 - 0.2), top, z)], [0.18, 0.15], 8)
	for z: float in [0.3, depth - 0.3]:
		kit.beam(Structures._dark(), Vector3(-width * 0.5 + 0.1, -0.16, z), Vector3(width * 0.5 - 0.1, -0.16, z), 0.2)
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(width, 0.3, depth), Vector3(0, -0.105, depth * 0.5))
	return root


## Posts in the water, later with the beams on them, for the unfinished pier.
static func piles(length: float, step: int) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for i in int(length / 2.6) + 1:
		for s: float in [-1.0, 1.0]:
			kit.tube(Mats.textured("bark", Color(0.9, 0.84, 0.76)), [Vector3(s * 1.2, -7.0, i * 2.6), Vector3(s * 1.2, 0.5, i * 2.6)], [0.16, 0.14], 7)
		if step >= 2:
			kit.beam(Structures._dark(), Vector3(-1.3, -0.16, i * 2.6), Vector3(1.3, -0.16, i * 2.6), 0.16)
	if step >= 2:
		for s: float in [-1.0, 1.0]:
			kit.beam(Structures._dark(), Vector3(s * 0.95, -0.05, 0), Vector3(s * 0.95, -0.05, length), 0.17)
	root.add_child(Mats.instance(kit.commit()))
	return root


## Two boxes of straw under a little roof.
static func nest() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.textured("bark"), [Vector3(s * 0.75, -0.3, -0.3), Vector3(s * 0.75, 1.25, -0.3)], [0.055, 0.05], 6)
		kit.tube(Mats.textured("bark"), [Vector3(s * 0.75, -0.3, 0.3), Vector3(s * 0.75, 1.0, 0.3)], [0.055, 0.05], 6)
	for x: float in [-0.72, 0.0, 0.72]:
		kit.box(Structures._wood(), Transform3D(Basis(), Vector3(x, 0.42, 0)), Vector3(0.05, 0.32, 0.62), 2)
	kit.box(Structures._wood(), Transform3D(Basis(), Vector3(0, 0.28, 0)), Vector3(1.48, 0.05, 0.62), 0)
	kit.box(Structures._wood(), Transform3D(Basis(), Vector3(0, 0.48, -0.3)), Vector3(1.48, 0.42, 0.05), 0)
	kit.box(Structures._wood(), Transform3D(Basis(), Vector3(0, 0.36, 0.3)), Vector3(1.48, 0.16, 0.05), 0)
	for s: float in [-1.0, 1.0]:
		kit.box(Norse.sheet("wicker"), Transform3D(Basis(), Vector3(s * 0.77, 0.68, 0)), Vector3(0.05, 0.72, 0.6), 1, 1.0)
	kit.box(Norse.sheet("wicker"), Transform3D(Basis(), Vector3(0, 0.82, -0.31)), Vector3(1.5, 0.62, 0.04), 1, 1.0)
	kit.box(Norse.sheet("straw"), Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 1.2, 0)), Vector3(1.85, 0.16, 1.0), 2, 1.0)
	kit.tube(Norse.sheet("straw", Color(0.9, 0.84, 0.76)), [Vector3(-0.95, 1.42, -0.46), Vector3(0.95, 1.42, -0.46)], [0.09, 0.09], 7, 1.0)
	var straw := Mats.textured("thatch", Color(1.35, 1.2, 0.8))
	for s: float in [-1.0, 1.0]:
		kit.tube(straw, [Vector3(s * 0.36, 0.3, 0), Vector3(s * 0.36, 0.42, 0), Vector3(s * 0.36, 0.43, 0), Vector3(s * 0.36, 0.36, 0)], [0.27, 0.27, 0.2, 0.02], 12)
	root.add_child(Mats.instance(kit.commit()))
	var snow := MeshKit.new()
	snow.box(Mats.snow(), Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 1.29, 0)), Vector3(1.86, 0.08, 1.02), 0)
	root.add_child(Mats.snow_cap(snow))
	Structures._solid(root, Vector3(1.6, 1.2, 0.7), Vector3(0, 0.6, 0))
	return root


static func trough() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		kit.box(Structures._wood(), Transform3D(Basis(Vector3.BACK, -s * 0.5), Vector3(s * 0.17, 0.2, 0)), Vector3(0.05, 0.3, 1.2), 2)
		kit.box(Structures._wood(), Transform3D(Basis(), Vector3(0, 0.19, s * 0.58)), Vector3(0.42, 0.28, 0.05), 0)
		kit.box(Structures._dark(), Transform3D(Basis(), Vector3(0, 0.05, s * 0.4)), Vector3(0.5, 0.1, 0.09), 0)
	kit.box(Structures._wood(), Transform3D(Basis(), Vector3(0, 0.08, 0)), Vector3(0.22, 0.04, 1.15), 2)
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(0.5, 0.5, 1.25), Vector3(0, 0.2, 0))
	return root


static func egg_mesh() -> Mesh:
	var kit := MeshKit.new()
	kit.tube(Mats.flat(Color(0.90, 0.80, 0.66), 0.55), [Vector3(0, -0.034, 0), Vector3(0, -0.030, 0), Vector3(0, -0.016, 0), Vector3(0, 0.0, 0), Vector3(0, 0.018, 0), Vector3(0, 0.034, 0), Vector3(0, 0.041, 0)], [0.002, 0.013, 0.025, 0.027, 0.022, 0.011, 0.001], 12)
	return kit.commit()


static func fire_basket(at: Vector3) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(Structures._iron(), [Vector3(0, -0.05, 0), Vector3(0, 0.12, 0), Vector3(0, 0.3, 0)], [0.05, 0.1, 0.17], 8)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Structures.flames(Vector3(0, 0.32, 0), 0.38))
	root.add_child(Structures.fire_light(Vector3(0, 0.7, 0), 6.0, 0.9))
	root.position = at
	return root


## Silver rings on the haft of a well made axe, twice as many for a master's.
static func bands(quality: int) -> Node3D:
	var kit := MeshKit.new()
	var silver := Mats.flat(Color(0.86, 0.85, 0.80), 0.25, 0.85)
	for i in 1 + quality:
		kit.tube(silver, [Vector3(0, 0.13 + i * 0.055, 0), Vector3(0, 0.155 + i * 0.055, 0)], [0.0205, 0.0205], 9)
	return Mats.instance(kit.commit(), false)


## A turf roof on posts: w and l are half sizes, ridge along Z.
static func _cover(kit: MeshKit, snow: MeshKit, w: float, l: float, wall: float, ridge: float, cover: String) -> void:
	var run := Vector2(w + 0.5, ridge - wall + 0.34)
	for s: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.BACK, -s * run.angle())
		var at := Vector3(s * (w + 0.5) * 0.5, (ridge + wall - 0.34) * 0.5 + 0.1, 0)
		for k in 3:
			var t := (k - 1.0) * run.length() / 3.0
			kit.box(Norse.sheet(cover), Transform3D(turn * Basis(Vector3.BACK, s * 0.06), at + turn * Vector3(s * t, 0.03 * (1 - k), 0)), Vector3(run.length() / 3.0 + 0.12, 0.18, l * 2 + 0.8 - k * 0.04), 0, 1.0)
		kit.box(Structures._dark(), Transform3D(turn, at - turn * Vector3(0, 0.12, 0)), Vector3(run.length(), 0.05, l * 2 + 0.6), 0)
		snow.box(Mats.snow(), Transform3D(turn, at + turn * Vector3(0, 0.13, 0)), Vector3(run.length() + 0.05, 0.12, l * 2 + 0.84), 0)
		for z: float in [-l - 0.42, l + 0.42]:
			kit.beam(Norse.timber(), Vector3(s * (w + 0.52), wall - 0.3, z), Vector3(-s * 0.25, ridge + 0.42, z), 0.08, 0.17)
	kit.beam(Structures._dark(), Vector3(0, ridge + 0.12, -l - 0.4), Vector3(0, ridge + 0.12, l + 0.4), 0.16)


## The ships' winter house: open to the sea at +Z, a boat on rollers inside.
static func boathouse() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var snow := MeshKit.new()
	var w := 2.1
	var l := 3.6
	var wall := 1.7
	var ridge := 3.6
	for s: float in [-1.0, 1.0]:
		Norse.stones(kit, Vector3(s * w, 0.05, -l), Vector3(s * w, 0.05, l), 0.26, s)
		for i in 5:
			var z := lerpf(-l, l, i / 4.0)
			kit.beam(Norse.timber(), Vector3(s * w, -0.3, z), Vector3(s * w, wall + 0.1, z), 0.2)
			kit.beam(Norse.timber(), Vector3(s * (w + 0.1), wall, z), Vector3(0, ridge, z), 0.12)
		for r in 5:
			kit.box(Norse.timber(r % 2 == 0), Transform3D(Basis(), Vector3(s * w, 0.42 + r * 0.28, 0)), Vector3(0.08, 0.27, l * 2), 2)
		Structures._solid(root, Vector3(0.4, 3.0, l * 2 + 0.3), Vector3(s * w, 1.2, 0))
	for r in 11:
		var y := 0.42 + r * 0.28
		var half := w if y < wall else w * maxf(1.0 - (y - wall) / (ridge - wall), 0.05)
		kit.box(Norse.timber(r % 2 == 1), Transform3D(Basis(), Vector3(0, y, -l)), Vector3(half * 2.0, 0.27, 0.08), 0)
	Structures._solid(root, Vector3(w * 2.0, 3.0, 0.4), Vector3(0, 1.2, -l))
	for i in 5:
		kit.tube(Mats.textured("bark"), [Vector3(-1.1, 0.12, -l + 1.0 + i * 1.4), Vector3(1.1, 0.12, -l + 1.0 + i * 1.4)], [0.10, 0.10], 8)
	# Coils and a spare oar against the wall.
	kit.tube(Norse.timber(true), [Vector3(w - 0.35, 0.3, -2.4), Vector3(w - 0.3, 1.5, 1.6)], [0.035, 0.03], 7)
	kit.box(Norse.timber(true), Transform3D(Basis(Vector3.RIGHT, -0.29), Vector3(w - 0.3, 1.6, 1.95)), Vector3(0.03, 0.18, 0.8), 2)
	_cover(kit, snow, w, l, wall, ridge, "turf")
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Mats.snow_cap(snow))
	var hull := Structures.boat()
	hull.position = Vector3(-0.1, 0.42, 0.3)
	root.add_child(hull)
	return root


## Four legs and a roofed platform above the thatch. step 1 and 2 on the way.
static func tower(step: int) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var snow := MeshKit.new()
	var wood := Norse.timber() if step == 3 else Mats.textured("planks", Color(1.35, 1.12, 0.85))
	var top := 6.0 if step > 1 else 3.2
	var leg := func(x: float, z: float, y: float) -> Vector3: return Vector3(x * lerpf(1.55, 1.1, y / 6.0), y, z * lerpf(1.55, 1.1, y / 6.0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.beam(wood, leg.call(x, z, 0.0) + Vector3(0, -0.5, 0), leg.call(x, z, top), 0.22)
			Structures._solid(root, Vector3(0.4, 3.0, 0.4), Vector3(x * 1.5, 1.2, z * 1.5))
	for k in (3 if step > 1 else 1):
		var a := 0.5 + k * 1.9
		for s: float in [-1.0, 1.0]:
			kit.beam(wood, leg.call(-1.0, s, a), leg.call(1.0, s, a + 1.7), 0.10)
			kit.beam(wood, leg.call(s, 1.0, a), leg.call(s, -1.0, a + 1.7), 0.10)
	if step > 1:
		for i in 9:
			kit.box(Structures._wood(), Transform3D(Basis(), Vector3(-1.32 + i * 0.33, 6.05, 0)), Vector3(0.31, 0.08, 2.9), 2)
	if step == 3:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				kit.beam(wood, Vector3(x * 1.3, 6.0, z * 1.3), Vector3(x * 1.3, 8.1, z * 1.3), 0.14)
			for y: float in [6.55, 7.0]:
				kit.beam(wood, Vector3(x * 1.36, y, -1.36), Vector3(x * 1.36, y, 1.36), 0.09)
				# Open where the ladder comes up.
				kit.beam(wood, Vector3(x * 0.42, y, 1.36), Vector3(x * 1.36, y, 1.36), 0.09)
			Structures._solid(root, Vector3(0.1, 2.0, 2.9), Vector3(x * 1.38, 7.1, 0))
			# Solid to people, clear to the camera.
			(root.get_child(-1) as StaticBody3D).collision_layer = 2
			Structures._solid(root, Vector3(2.9, 2.0, 0.1), Vector3(0, 7.1, x * 1.38))
			# Solid to people, clear to the camera.
			(root.get_child(-1) as StaticBody3D).collision_layer = 2
		for y: float in [6.55, 7.0]:
			kit.beam(wood, Vector3(-1.36, y, -1.36), Vector3(1.36, y, -1.36), 0.09)
		Structures._solid(root, Vector3(2.9, 0.1, 2.9), Vector3(0, 6.04, 0))
		_cover(kit, snow, 1.35, 1.35, 8.0, 9.2, "reed")
		for s: float in [-1.0, 1.0]:
			kit.beam(Norse.timber(true), Vector3(s * 0.26, -0.1, 2.3), Vector3(s * 0.26, 6.6, 1.5), 0.08)
		for i in 15:
			var y := 0.3 + i * 0.42
			kit.beam(Norse.timber(true), Vector3(-0.26, y, 2.27 - y * 0.12), Vector3(0.26, y, 2.27 - y * 0.12), 0.055)
		for i: int in [0, 2]:
			Structures.shield(kit, Transform3D(Basis(), Vector3(-0.85 + i * 0.85, 6.75, 1.44)), [Color(1.4, 0.5, 0.35), Color(0.5, 0.65, 1.0), Color(1.4, 0.5, 0.35)][i], 0.36)
	root.add_child(Mats.instance(kit.commit()))
	if step == 3:
		root.add_child(Mats.snow_cap(snow))
	return root


## Clay dome under a roof on posts, a kneading table and fish on the smoke rack.
static func bakehouse() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var snow := MeshKit.new()
	var w := 1.75
	var l := 1.7
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.beam(Norse.timber(), Vector3(x * w, -0.4, z * l), Vector3(x * w, 2.15, z * l), 0.19)
			Structures._solid(root, Vector3(0.3, 3.0, 0.3), Vector3(x * w, 1.2, z * l))
		kit.beam(Norse.timber(), Vector3(x * w, 2.1, -l), Vector3(x * w, 2.1, l), 0.16)
	for r in 5:
		kit.box(Norse.timber(r % 2 == 0), Transform3D(Basis(), Vector3(0, 0.3 + r * 0.28, -l)), Vector3(w * 2.0, 0.27, 0.08), 0)
	Structures._solid(root, Vector3(w * 2.0, 3.0, 0.3), Vector3(0, 1.2, -l))
	# The oven: stones below, a dome of clay, a mouth with embers.
	var at := Vector3(-0.5, 0, -0.75)
	kit.box(Norse.sheet("stones"), Transform3D(Basis(), at + Vector3(0, 0.25, 0)), Vector3(1.7, 0.75, 1.5), 1, 1.0)
	var clay := Mats.textured("dirt", Color(1.9, 1.35, 1.0), 1.0)
	var rings: Array = []
	var wide: Array = []
	for i in 8:
		var a := i * PI * 0.5 / 7.0
		rings.append(at + Vector3(0, 0.60 + sin(a) * 0.78, -0.08))
		wide.append(maxf(cos(a) * 0.72, 0.03))
	kit.tube(clay, rings, wide, 16, 1.0)
	kit.tube(clay, [at + Vector3(0, 1.25, -0.2), at + Vector3(0, 1.75, -0.25)], [0.16, 0.13], 9)
	kit.box(Mats.flat(Color(0.03, 0.02, 0.02)), Transform3D(Basis(), at + Vector3(0, 0.82, 0.55)), Vector3(0.50, 0.40, 0.16))
	kit.box(Mats.flat(Color(0.95, 0.28, 0.04), 1.0, 0.0, 1.6), Transform3D(Basis(), at + Vector3(0, 0.67, 0.60)), Vector3(0.42, 0.07, 0.10))
	kit.tube(clay, [at + Vector3(-0.32, 0.62, 0.62), at + Vector3(-0.28, 0.98, 0.62), at + Vector3(0, 1.12, 0.60), at + Vector3(0.28, 0.98, 0.62), at + Vector3(0.32, 0.62, 0.62)], [0.07, 0.07, 0.075, 0.07, 0.07], 7)
	Structures._solid(root, Vector3(1.7, 2.0, 1.5), at + Vector3(0, 0.7, 0))
	# Table with loaves.
	kit.box(Norse.timber(true), Transform3D(Basis(), Vector3(1.25, 0.78, 0.35)), Vector3(0.62, 0.07, 1.7), 2)
	for z: float in [-0.35, 1.05]:
		kit.beam(Norse.timber(), Vector3(1.05, 0, z), Vector3(1.05, 0.76, z), 0.08)
		kit.beam(Norse.timber(), Vector3(1.45, 0, z), Vector3(1.45, 0.76, z), 0.08)
	Structures._solid(root, Vector3(0.62, 1.2, 1.7), Vector3(1.25, 0.5, 0.35))
	var crust := Mats.textured("dirt", Color(2.0, 1.25, 0.65))
	for i in 5:
		var p := Vector3(1.15 + (i % 2) * 0.24, 0.815, -0.25 + i * 0.28)
		kit.tube(crust, [p, p + Vector3(0, 0.02, 0), p + Vector3(0, 0.07, 0), p + Vector3(0, 0.095, 0)], [0.10, 0.125, 0.095, 0.01], 10)
	# Split fish hung in the smoke.
	kit.tube(Norse.timber(true), [Vector3(-w, 1.95, 0.9), Vector3(w, 1.95, 0.9)], [0.025, 0.025], 6)
	var flesh := Mats.flat(Color(0.52, 0.30, 0.14), 0.7)
	for i in 7:
		var x := -1.4 + i * 0.27
		kit.tube(flesh, [Vector3(x, 1.95, 0.9), Vector3(x, 1.86, 0.9), Vector3(x, 1.68, 0.9), Vector3(x, 1.52, 0.9), Vector3(x, 1.44, 0.9)], [0.008, 0.022, 0.045, 0.018, 0.03], 6)
	_cover(kit, snow, w, l, 2.15, 3.25, "reed")
	# Keeps the eye of the camera under the roof or well above it.
	Structures._solid(root, Vector3(w * 2.0 + 0.8, 0.9, l * 2.0 + 0.8), Vector3(0, 2.65, 0))
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Mats.snow_cap(snow))
	root.add_child(Structures.fire_light(at + Vector3(0, 0.9, 1.0), 3.0, 0.8))
	return root


## A standing stone with the sign of the way that was walked, cut and painted.
static func way_stone(way: String) -> Node3D:
	var root := Structures.rune_stone(2.5, 4)
	var kit := MeshKit.new()
	var red := Mats.flat(Color(0.62, 0.13, 0.08), 0.9)
	var z := 0.44
	match way:
		"sword":
			kit.box(red, Transform3D(Basis(), Vector3(0, 1.35, z)), Vector3(0.07, 0.95, 0.03))
			kit.box(red, Transform3D(Basis(), Vector3(0, 1.02, z)), Vector3(0.36, 0.07, 0.03))
		"sea":
			for i in 5:
				var a := PI * (i + 0.5) / 5.0
				kit.box(red, Transform3D(Basis(Vector3.BACK, a + PI * 0.5), Vector3(cos(a) * 0.3, 1.2 - sin(a) * 0.2, z)), Vector3(0.24, 0.06, 0.03))
			kit.box(red, Transform3D(Basis(), Vector3(0, 1.4, z)), Vector3(0.05, 0.75, 0.03))
			kit.box(red, Transform3D(Basis(), Vector3(0, 1.55, z)), Vector3(0.38, 0.34, 0.025))
		_:
			for s: float in [-1.0, 1.0]:
				kit.box(red, Transform3D(Basis(Vector3.BACK, s * 0.7), Vector3(-s * 0.17, 1.6, z)), Vector3(0.07, 0.5, 0.03))
				kit.box(red, Transform3D(Basis(), Vector3(s * 0.24, 1.2, z)), Vector3(0.06, 0.5, 0.03))
			kit.box(red, Transform3D(Basis(), Vector3(0, 0.96, z)), Vector3(0.52, 0.06, 0.03))
	root.add_child(Mats.instance(kit.commit(), false))
	return root


## Iron pot on a chain under three poles, or a flat stone with dough on it.
static func pot(flat: bool) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var iron := Mats.flat(Color(0.16, 0.16, 0.17), 0.6, 0.5)
	if flat:
		kit.tube(Mats.textured("rock", Color(0.6, 0.58, 0.56)), [Vector3(0, 0.50, 0), Vector3(0, 0.51, 0), Vector3(0, 0.55, 0), Vector3(0, 0.555, 0)], [0.02, 0.27, 0.27, 0.02], 14)
		for i in 3:
			var p := Vector3(cos(i * TAU / 3.0) * 0.13, 0.555, sin(i * TAU / 3.0) * 0.13)
			kit.tube(Mats.textured("dirt", Color(2.3, 1.8, 1.2)), [p, p + Vector3(0, 0.01, 0), p + Vector3(0, 0.035, 0), p + Vector3(0, 0.045, 0)], [0.07, 0.10, 0.085, 0.01], 10)
		for a: float in [0.4, 2.5, 4.6]:
			kit.tube(Mats.textured("rock"), [Vector3(cos(a) * 0.2, 0.0, sin(a) * 0.2), Vector3(cos(a) * 0.2, 0.5, sin(a) * 0.2)], [0.07, 0.05], 6)
	else:
		kit.tube(iron, [Vector3(0, 0.38, 0), Vector3(0, 0.40, 0), Vector3(0, 0.50, 0), Vector3(0, 0.62, 0), Vector3(0, 0.70, 0), Vector3(0, 0.70, 0), Vector3(0, 0.63, 0)], [0.03, 0.15, 0.225, 0.235, 0.20, 0.185, 0.19], 14)
		kit.tube(Mats.flat(Color(0.52, 0.34, 0.16), 0.4), [Vector3(0, 0.655, 0), Vector3(0, 0.66, 0)], [0.19, 0.01], 14)
		for i in 6:
			kit.box(Mats.flat([Color(0.70, 0.36, 0.14), Color(0.80, 0.74, 0.52), Color(0.34, 0.20, 0.12)][i % 3], 0.6), Transform3D(Basis.from_euler(Vector3(i, i * 2.0, 0)), Vector3(cos(i * 1.05) * 0.11, 0.662, sin(i * 1.05) * 0.11)), Vector3(0.05, 0.03, 0.04))
		for s: float in [-1.0, 1.0]:
			kit.tube(iron, [Vector3(s * 0.2, 0.68, 0), Vector3(s * 0.14, 0.90, 0), Vector3(0, 1.0, 0)], [0.008, 0.008, 0.008], 5)
		kit.tube(iron, [Vector3(0, 1.0, 0), Vector3(0, 1.62, 0)], [0.007, 0.007], 5)
		for a: float in [0.5, 2.6, 4.7]:
			kit.tube(Mats.textured("bark", Color(1.2, 1.05, 0.9)), [Vector3(cos(a) * 0.62, 0.0, sin(a) * 0.62), Vector3(-cos(a) * 0.05, 1.78, -sin(a) * 0.05)], [0.03, 0.022], 6)
	root.add_child(Mats.instance(kit.commit()))
	return root


## A wooden bowl of something hot, held at 0.
static func bowl() -> Node3D:
	var kit := MeshKit.new()
	var wood := Mats.textured("planks", Color(0.95, 0.72, 0.50), 2.0)
	kit.tube(wood, [Vector3(0, -0.03, 0), Vector3(0, -0.028, 0), Vector3(0, 0.0, 0), Vector3(0, 0.035, 0), Vector3(0, 0.03, 0)], [0.005, 0.035, 0.06, 0.072, 0.064], 11)
	kit.tube(Mats.flat(Color(0.52, 0.34, 0.16), 0.4), [Vector3(0, 0.022, 0), Vector3(0, 0.024, 0)], [0.063, 0.003], 11)
	return Mats.instance(kit.commit())
