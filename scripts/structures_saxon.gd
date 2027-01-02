class_name Saxon

## Stone church, walls, huts, graves and chests of the English coast.


static func _stone(tint := Color(1.25, 1.18, 1.05)) -> Material: return Norse.sheet("masonry", tint)
static func _dark() -> Material: return Mats.textured("planks", Color(0.5, 0.45, 0.42))


static func _block(kit: MeshKit, root: Node3D, size: Vector3, at: Vector3, mat: Material = null) -> void:
	if mat:
		kit.box(mat, Transform3D(Basis(), at), size)
	else:
		kit.box(_stone(), Transform3D(Basis(), at), size, 1, 1.0)
	Structures._solid(root, size, at)


static func _gable_roof(kit: MeshKit, w: float, l: float, wall: float, ridge: float, mat: Material) -> void:
	# Laid out on a slant so the courses run down both sides.
	var out := Vector2(ridge - wall, w).normalized()
	var eaves := Vector2(w + 0.6, wall - 0.6 * (ridge - wall) / w)
	var deep := Vector2(0, ridge).distance_to(eaves)
	var dark := Norse.timber()
	var n := maxi(int(l / 2.0), 2)
	for s: float in [-1.0, 1.0]:
		for i in n:
			var z0 := lerpf(-l * 0.5, l * 0.5, float(i) / n)
			var z1 := lerpf(-l * 0.5, l * 0.5, float(i + 1) / n)
			var at := func(t: float, off: float, z: float) -> Vector3:
				var p := Vector2(0, ridge + 0.14).lerp(eaves, t) + out * off
				return Vector3(p.x * s if t > 0.0 else 0.0, p.y, z)
			for r in 4:
				var t0 := r / 4.0
				var t1 := (r + 1) / 4.0
				Norse._slab(kit, mat, s, [at.call(t0, 0.0, z0), at.call(t0, 0.0, z1), at.call(t1, 0.1, z1), at.call(t1, 0.1, z0)], [Vector2(z0, t0 * deep), Vector2(z1, t0 * deep), Vector2(z1, t1 * deep), Vector2(z0, t1 * deep)], [Norse._tint(0.82), Norse._tint(0.82), Color.WHITE, Color.WHITE])
				var low := -0.2 if r == 3 else 0.0
				Norse._slab(kit, mat, s, [at.call(t1, 0.1, z0), at.call(t1, 0.1, z1), at.call(t1, low, z1), at.call(t1, low, z0)], [Vector2(z0, t1 * deep - 0.2), Vector2(z1, t1 * deep - 0.2), Vector2(z1, t1 * deep), Vector2(z0, t1 * deep)], [Norse._tint(0.66), Norse._tint(0.66), Norse._tint(0.38), Norse._tint(0.38)], Vector3(s, 0.7, 0).normalized())
			Norse._slab(kit, dark, -s, [at.call(0.0, -0.2, z0), at.call(0.0, -0.2, z1), at.call(1.0, -0.2, z1), at.call(1.0, -0.2, z0)], [Vector2(z0, 0) * 0.4, Vector2(z1, 0) * 0.4, Vector2(z1, deep) * 0.4, Vector2(z0, deep) * 0.4], [Norse._tint(0.75), Norse._tint(0.75), Norse._tint(0.75), Norse._tint(0.75)])
		for e: float in [-1.0, 1.0]:
			kit.beam(dark, Vector3(eaves.x * s, eaves.y, e * l * 0.5), Vector3(0, ridge + 0.1, e * l * 0.5), 0.14, 0.36)
	kit.beam(dark, Vector3(0, ridge + 0.2, -l * 0.5), Vector3(0, ridge + 0.2, l * 0.5), 0.2)


## Pointed end wall above `low`, its face towards `out` along Z.
static func _gable(kit: MeshKit, mat: Material, w: float, low: float, ridge: float, z: float, out: float) -> void:
	var p := [Vector3(0, ridge, z), Vector3(0, ridge, z), Vector3(w, low, z), Vector3(-w, low, z)]
	Norse._slab(kit, mat, -out, p, p.map(func(v: Vector3) -> Vector2: return Vector2(v.x * out, -v.y)), [Norse._tint(0.6), Norse._tint(0.6), Color.WHITE, Color.WHITE])


## Hollow nave along Z, door at +Z; 9 wide, 18 long.
static func church() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var w := 4.5
	var l := 9.0
	var h := 5.0
	var ridge := 9.2
	_block(kit, root, Vector3(w * 2 + 1, 0.5, l * 2 + 1), Vector3(0, -0.12, 0), _stone(Color(0.9, 0.86, 0.8)))
	for s: float in [-1.0, 1.0]:
		# Side walls with tall, narrow window gaps.
		_block(kit, root, Vector3(0.7, 2.2, l * 2), Vector3(s * w, 1.2, 0))
		kit.box(_stone(), Transform3D(Basis(), Vector3(s * w, h - 0.35, 0)), Vector3(0.7, 0.9, l * 2), 1, 1.0)
		for i in 6:
			_block(kit, root, Vector3(0.7, 2.6, 2.1), Vector3(s * w, 3.3, -l + 1.05 + i * (l * 2 - 2.1) / 5.0))
			kit.box(_stone(Color(1.0, 0.95, 0.85)), Transform3D(Basis(), Vector3(s * (w + 0.5), 1.9, -l + 1.05 + i * (l * 2 - 2.1) / 5.0)), Vector3(0.6, 3.8, 0.7), 1, 1.0)
		_block(kit, root, Vector3(w - 1.0, h, 0.7), Vector3(s * (w + 1.0) * 0.5, h * 0.5, l))
	_block(kit, root, Vector3(w * 2, h, 0.7), Vector3(0, h * 0.5, -l))
	kit.box(_stone(), Transform3D(Basis(), Vector3(0, 4.0, l)), Vector3(2.2, 2.0, 0.7), 1, 1.0)
	for s: float in [-1.0, 1.0]:
		_gable(kit, _stone(), w, h - 0.1, ridge, s * (l + 0.33), s)
		_gable(kit, _stone(), w, h - 0.1, ridge, s * (l - 0.33), -s)
	_gable_roof(kit, w, l * 2 + 1.0, h - 0.1, ridge, Norse.sheet("shingle"))
	for i in 5:
		var z := -l + 1.8 + i * 3.6
		kit.beam(_dark(), Vector3(-w, h - 0.2, z), Vector3(w, h - 0.2, z), 0.24)
	# Cross over the door.
	kit.beam(_dark(), Vector3(0, ridge + 0.1, l), Vector3(0, ridge + 1.6, l), 0.15)
	kit.beam(_dark(), Vector3(-0.45, ridge + 1.15, l), Vector3(0.45, ridge + 1.15, l), 0.15)
	# Altar, candles, pews.
	_block(kit, root, Vector3(2.4, 1.0, 1.0), Vector3(0, 0.62, -l + 2.0), _stone(Color(1.5, 1.45, 1.35)))
	kit.box(Mats.textured("cloth", Color(0.62, 0.12, 0.10)), Transform3D(Basis(), Vector3(0, 1.14, -l + 2.0)), Vector3(1.2, 0.04, 1.06))
	var gold := Mats.flat(Color(0.95, 0.70, 0.25), 0.28, 0.9)
	kit.box(gold, Transform3D(Basis(), Vector3(0, 1.75, -l + 1.8)), Vector3(0.1, 1.1, 0.06))
	kit.box(gold, Transform3D(Basis(), Vector3(0, 1.95, -l + 1.8)), Vector3(0.6, 0.1, 0.06))
	for s: float in [-1.0, 1.0]:
		kit.tube(gold, [Vector3(s * 0.85, 1.12, -l + 2.0), Vector3(s * 0.85, 1.42, -l + 2.0)], [0.07, 0.03], 7)
		root.add_child(Structures.flames(Vector3(s * 0.85, 1.5, -l + 2.0), 0.13))
		for i in 4:
			_block(kit, root, Vector3(2.5, 0.5, 0.4), Vector3(s * 2.3, 0.4, -2.5 + i * 2.2), _dark())
	root.add_child(Structures.fire_light(Vector3(0, 2.4, -l + 3.0), 12.0, 3.0))
	root.add_child(Structures.fire_light(Vector3(0, 2.6, 2.5), 10.0, 2.2))
	root.add_child(Mats.instance(kit.commit()))
	return root


## Square bell tower; the rope hangs at its open south side.
static func tower() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		_block(kit, root, Vector3(0.6, 9, 3.4), Vector3(s * 1.5, 4.4, 0))
		kit.box(_stone(), Transform3D(Basis(), Vector3(s * 1.5, 10.5, 1.45)), Vector3(0.6, 3.2, 0.6), 1, 1.0)
		kit.box(_stone(), Transform3D(Basis(), Vector3(s * 1.5, 10.5, -1.45)), Vector3(0.6, 3.2, 0.6), 1, 1.0)
	_block(kit, root, Vector3(3.6, 9, 0.6), Vector3(0, 4.4, -1.5))
	kit.box(_stone(), Transform3D(Basis(), Vector3(0, 6.0, 1.5)), Vector3(3.0, 5.8, 0.6), 1, 1.0)
	for i in 5:
		kit.box(Mats.textured("planks", Color(0.5, 0.45, 0.44)), Transform3D(Basis(), Vector3(0, 12.2 + i * 0.5, 0)), Vector3(4.2 - i * 0.85, 0.52, 4.2 - i * 0.85))
	var bronze := Mats.flat(Color(0.62, 0.42, 0.18), 0.35, 0.85)
	kit.tube(bronze, [Vector3(0, 11.3, 0), Vector3(0, 11.0, 0), Vector3(0, 10.4, 0), Vector3(0, 10.1, 0)], [0.1, 0.38, 0.5, 0.7], 14)
	kit.tube(Mats.textured("bark", Color(1.6, 1.4, 1.1)), [Vector3(0, 10.1, 0), Vector3(0, 1.1, 0.2)], [0.025, 0.03], 5)
	root.add_child(Mats.instance(kit.commit()))
	return root


## Free-standing wall between two ground points, with a capped top.
static func wall(a: Vector3, b: Vector3, height := 2.6) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := maxi(int(a.distance_to(b) / 2.4), 1)
	var yaw := atan2(b.x - a.x, b.z - a.z)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var len := a.distance_to(b) / n + 0.05
		var h := height + sin(i * 2.7) * 0.12
		kit.box(_stone(), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, h * 0.5 - 0.5, 0)), Vector3(0.7, h + 1.0, len), 1, 1.0)
		kit.box(_stone(Color(0.95, 0.9, 0.82)), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, h + 0.05, 0)), Vector3(0.92, 0.2, len), 1, 1.0)
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(0.75, height + 3.0, a.distance_to(b)), (a + b) * 0.5 + Vector3(0, height * 0.5, 0), yaw)
	return root


## Broken stones where the west wall has fallen in.
static func rubble(a: Vector3, b: Vector3) -> Node3D:
	var root := Node3D.new()
	for i in 12:
		var r := Mats.instance(Flora.rock(i % 3))
		r.position = a.lerp(b, (i + 0.5) / 12.0) + Vector3(sin(i * 5.1) * 0.9, 0.0, 0)
		r.scale = Vector3.ONE * (0.25 + 0.16 * absf(sin(i * 2.3)))
		r.rotation.y = i * 1.3
		root.add_child(r)
	return root


static func hut(length := 6.0, width := 4.4) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var daub := Norse.sheet("daub")
	var w := width * 0.5
	var l := length * 0.5
	kit.box(daub, Transform3D(Basis(), Vector3(0, 0.95, 0)), Vector3(width, 2.2, length), 1, 1.0)
	Structures._solid(root, Vector3(width, 2.2, length), Vector3(0, 0.95, 0))
	for s: float in [-1.0, 1.0]:
		for i in 4:
			kit.beam(_dark(), Vector3(s * (w + 0.03), -0.2, -l + i * length / 3.0), Vector3(s * (w + 0.03), 2.05, -l + i * length / 3.0), 0.16)
		_gable(kit, daub, w, 1.95, 4.3, s * l, s)
		kit.beam(_dark(), Vector3(s * w * 0.55, 0, l + 0.04), Vector3(s * w * 0.55, 2.0, l + 0.04), 0.12)
	kit.box(_dark(), Transform3D(Basis(), Vector3(0, 0.85, l + 0.05)), Vector3(1.0, 1.8, 0.08))
	_gable_roof(kit, w + 0.35, length + 1.0, 1.8, 4.5, Norse.sheet("reed", Color(1.25, 1.15, 1.0)))
	Structures._solid(root, Vector3(width + 1.0, 2.0, length + 1.0), Vector3(0, 3.1, 0))
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Structures.smoke(Vector3(0, 4.5, 0), 0.6))
	return root


static func grave(tall := false) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var h := 1.7 if tall else 1.0
	kit.box(_stone(), Transform3D(Basis(), Vector3(0, h * 0.5 - 0.1, 0)), Vector3(0.18, h + 0.2, 0.13), 1, 1.0)
	kit.box(_stone(), Transform3D(Basis(), Vector3(0, h * 0.72, 0)), Vector3(h * 0.5, 0.17, 0.13), 1, 1.0)
	kit.box(Mats.textured("dirt"), Transform3D(Basis(), Vector3(0, 0.03, 0.95)), Vector3(0.75, 0.2, 1.6))
	root.add_child(Mats.instance(kit.commit()))
	return root


## Iron-bound chest; child "Lid" swings open.
static func chest() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var wood := Mats.textured("planks", Color(0.75, 0.55, 0.4))
	var iron := Mats.flat(Color(0.62, 0.47, 0.22), 0.4, 0.8)
	kit.box(wood, Transform3D(Basis(), Vector3(0, 0.25, 0)), Vector3(0.95, 0.5, 0.6), 0)
	for x: float in [-0.36, 0.36]:
		kit.box(iron, Transform3D(Basis(), Vector3(x, 0.25, 0)), Vector3(0.08, 0.52, 0.63))
	kit.box(Mats.flat(Color(0.95, 0.72, 0.28), 0.3, 0.85), Transform3D(Basis(), Vector3(0, 0.49, 0)), Vector3(0.8, 0.05, 0.46))
	root.add_child(Mats.instance(kit.commit()))
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0, 0.5, -0.3)
	var k := MeshKit.new()
	k.box(wood, Transform3D(Basis(), Vector3(0, 0.09, 0.3)), Vector3(0.97, 0.18, 0.62), 0)
	for x: float in [-0.36, 0.36]:
		k.box(iron, Transform3D(Basis(), Vector3(x, 0.09, 0.3)), Vector3(0.09, 0.2, 0.65))
	k.box(iron, Transform3D(Basis(), Vector3(0, 0.02, 0.62)), Vector3(0.14, 0.18, 0.05))
	lid.add_child(Mats.instance(k.commit()))
	root.add_child(lid)
	Structures._solid(root, Vector3(0.95, 0.8, 0.6), Vector3(0, 0.3, 0))
	return root


## A wall of pointed trunks between two ground points.
static func palisade(a: Vector3, b: Vector3, height := 3.4) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var bark := Mats.textured("bark", Color(1.15, 1.0, 0.85))
	var long := a.distance_to(b)
	var n := maxi(int(long / 0.44), 1)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var h := height + 0.22 * sin(i * 2.3) + 0.12 * sin(i * 5.1)
		var lean := Vector3(0.05 * sin(i * 1.7), 0, 0.05 * cos(i * 3.1))
		kit.tube(bark, [p - Vector3.UP * 0.5, p + lean + Vector3.UP * (h - 0.45), p + lean + Vector3.UP * h], [0.235, 0.215, 0.02], 6)
	for y: float in [1.1, 2.4]:
		kit.beam(_dark(), a + Vector3.UP * y, b + Vector3.UP * y, 0.56)
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(0.6, height + 3.0, long), (a + b) * 0.5 + Vector3.UP * height * 0.5, atan2(b.x - a.x, b.z - a.z))
	return root


## Two barred leaves, 4 m wide, standing across X.
static func gate() -> Node3D:
	var root := Node3D.new()
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.name = "Left" if s < 0.0 else "Right"
		leaf.position.x = s * 2.0
		var kit := MeshKit.new()
		for i in 5:
			kit.box(_dark(), Transform3D(Basis(), Vector3(-s * (0.2 + i * 0.4), 1.5, 0)), Vector3(0.38, 3.2, 0.14), 1)
		for y: float in [0.6, 2.4]:
			kit.box(Structures._iron(), Transform3D(Basis(), Vector3(-s * 1.0, y, 0.09)), Vector3(1.9, 0.13, 0.04), 0)
		leaf.add_child(Mats.instance(kit.commit()))
		root.add_child(leaf)
	Structures._solid(root, Vector3(4.0, 6.0, 0.5), Vector3(0, 2.0, 0))
	return root


## A cage of stakes, 3 by 3 m, its door towards +Z.
static func cage() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for i in 24:
		var k := i % 6 * 0.5 - 1.5
		var at: Vector3 = [Vector3(k, 0, -1.5), Vector3(1.5, 0, k), Vector3(-k, 0, 1.5), Vector3(-1.5, 0, -k)][i / 6]
		kit.tube(Mats.textured("bark"), [at - Vector3.UP * 0.3, at + Vector3.UP * 2.0], [0.05, 0.045], 6)
	for y: float in [0.5, 2.0]:
		for q: Array in [[-1, -1, 1, -1], [1, -1, 1, 1], [1, 1, -1, 1], [-1, 1, -1, -1]]:
			kit.beam(_dark(), Vector3(q[0] * 1.5, y, q[1] * 1.5), Vector3(q[2] * 1.5, y, q[3] * 1.5), 0.09)
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(3.1, 2.4, 3.1), Vector3(0, 1.0, 0))
	return root


## A round house of dry stone under turf, as the windy islands build.
static func roundhouse(r := 3.0) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := 18
	for i in n:
		var a := (i + 0.5) / n * TAU
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.2:
			continue
		for row in 4:
			var at := Vector3(cos(a) * r, 0.05 + row * 0.45, sin(a) * r)
			kit.box(_stone(Color(0.88, 0.9, 0.9) * (0.9 + 0.12 * sin(i * 3.7 + row * 2.0))), Transform3D(Basis(Vector3.UP, -a + 0.05 * sin(i * 2.0 + row)), at), Vector3(0.66, 0.48, TAU * r / n + 0.05), 1, 1.0)
	kit.box(_dark(), Transform3D(Basis(), Vector3(0, 0.8, r - 0.1)), Vector3(1.0, 1.7, 0.1), 0)
	kit.tube(Mats.textured("turf", Color(1.1, 1.1, 0.95)), [Vector3(0, 1.55, 0), Vector3(0, 2.3, 0), Vector3(0, 3.0, 0), Vector3(0, 3.35, 0)], [r + 0.5, r * 0.72, r * 0.3, 0.05], 20)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Structures.smoke(Vector3(0, 3.5, 0), 0.5))
	Structures._solid(root, Vector3(r * 1.9, 3.0, r * 1.5), Vector3(0, 1.3, 0))
	Structures._solid(root, Vector3(r * 1.5, 3.0, r * 1.9), Vector3(0, 1.3, 0))
	return root
