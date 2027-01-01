class_name Structures

## Procedural Norse buildings, longship, dock and props.


static func _wood() -> Material: return Mats.textured("planks")
static func _dark() -> Material: return Mats.textured("planks", Color(0.5, 0.45, 0.42))
static func _thatch() -> Material: return Mats.textured("thatch", Color(1.1, 1.05, 0.95))
static func _iron() -> Material: return Mats.flat(Color(0.32, 0.33, 0.35), 0.5, 0.7)


static func _solid(root: Node3D, size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	body.position = at
	body.rotation.y = yaw
	root.add_child(body)


static func shield(kit: MeshKit, xf: Transform3D, color: Color, r := 0.42) -> void:
	var front := Mats.textured("planks", color)
	var rim := _iron()
	var n := 14
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := Vector3(cos(a) * r, sin(a) * r, 0)
		var q := Vector3(cos(b) * r, sin(b) * r, 0)
		var mid := Vector3(0, 0, 0.06)
		var mat: Material = front if (i / 2) % 2 == 0 else Mats.textured("planks", Color(2.0, 1.8, 1.5))
		kit.quad(mat, [xf * mid, xf * q, xf * p, xf * mid], [Vector2(0.5, 0.5), Vector2(q.x, q.y) + Vector2(0.5, 0.5), Vector2(p.x, p.y) + Vector2(0.5, 0.5), Vector2(0.5, 0.5)], Color.WHITE, xf.basis.z.normalized())
		kit.beam(rim, xf * p, xf * q, 0.045)
	kit.box(rim, xf * Transform3D(Basis(Vector3.FORWARD, PI / 4), Vector3(0, 0, 0.07)), Vector3(0.14, 0.14, 0.1))


## Longhouse along Z with its door at +Z. Roof ridge sags like a ship's keel.
static func longhouse(length: float, width: float, grand := false) -> Node3D:
	var root := Node3D.new()
	root.add_to_group("roof", true)
	var kit := MeshKit.new()
	var wall := 2.5 if grand else 2.0
	var ridge := wall + width * 0.62
	var w := width * 0.5
	var l := length * 0.5
	kit.box(Mats.textured("rock", Color.WHITE, 0.5, true), Transform3D(Basis(), Vector3(0, -0.2, 0)), Vector3(width + 0.4, 1.1, length + 0.4))
	for s: float in [-1.0, 1.0]:
		kit.box(_wood(), Transform3D(Basis(), Vector3(s * w, wall * 0.5 + 0.2, 0)), Vector3(0.2, wall, length))
		var posts := int(length / 2.2)
		for i in posts + 1:
			var z := -l + length * i / posts
			kit.beam(_dark(), Vector3(s * (w + 0.75), -0.4, z), Vector3(s * (w + 0.08), wall + 0.15, z), 0.2)
	var snow := MeshKit.new()
	# Roof: curved profile extruded along Z.
	var profile := [Vector2(0.0, ridge), Vector2(w * 0.35, ridge - (ridge - wall) * 0.44), Vector2(w * 0.72, ridge - (ridge - wall) * 0.78), Vector2(w + 0.95, wall - 0.28)]
	var segs := 8
	var over := l + 0.9
	for s: float in [-1.0, 1.0]:
		for i in segs:
			var z0 := lerpf(-over, over, float(i) / segs)
			var z1 := lerpf(-over, over, float(i + 1) / segs)
			for k in 3:
				var run := k * 0.45
				var pts: Array = []
				for e: Array in [[k, z0], [k, z1], [k + 1, z1], [k + 1, z0]]:
					var pr: Vector2 = profile[e[0]]
					var lift: float = pow(absf(e[1]) / over, 2.0) * 0.55 * (1.0 - e[0] / 3.0)
					pts.append(Vector3(pr.x * s, pr.y + lift, e[1]))
				var uv := [Vector2(z0 * 0.3, run), Vector2(z1 * 0.3, run), Vector2(z1 * 0.3, run + 0.45), Vector2(z0 * 0.3, run + 0.45)]
				var under: Array = pts.map(func(p: Vector3) -> Vector3: return p - Vector3(0, 0.26, 0))
				var flipped := uv.duplicate()
				flipped.reverse()
				# Snow lies on top, thicker towards the eaves, with a lip at the edge.
				var deep: Array = [0.1, 0.1, 0.1, 0.1]
				for e in 4:
					deep[e] = pts[e] + Vector3(0, 0.15, 0)
				if s >= 0.0:
					deep.reverse()
				snow.quad(Mats.snow(), deep, uv)
				if k == 2:
					var lip := [deep[2], deep[3], deep[3] - Vector3(0, 0.2, 0), deep[2] - Vector3(0, 0.2, 0)] if s < 0.0 else [deep[0], deep[1], deep[1] - Vector3(0, 0.2, 0), deep[0] - Vector3(0, 0.2, 0)]
					snow.quad(Mats.snow(), lip, uv)
					lip.reverse()
					snow.quad(Mats.snow(), lip, uv)
				if s < 0.0:
					under.reverse()
					kit.quad(_thatch(), pts, uv)
					kit.quad(_dark(), under, flipped)
				else:
					pts.reverse()
					kit.quad(_thatch(), pts, flipped)
					kit.quad(_dark(), under, uv)
				if k == 2:
					var a := Vector3(profile[3].x * s, profile[3].y - 0.13, z0)
					kit.box(_thatch(), Transform3D(Basis(), a + Vector3(0, 0, (z1 - z0) * 0.5)), Vector3(0.05, 0.28, z1 - z0), 2)
	kit.beam(_dark(), Vector3(0, ridge + 0.5, -over), Vector3(0, ridge + 0.08, -over * 0.45), 0.24)
	kit.beam(_dark(), Vector3(0, ridge + 0.08, -over * 0.45), Vector3(0, ridge + 0.08, over * 0.45), 0.24)
	kit.beam(_dark(), Vector3(0, ridge + 0.08, over * 0.45), Vector3(0, ridge + 0.5, over), 0.24)
	# Gables: walls, barge boards crossing into carved heads.
	for s: float in [-1.0, 1.0]:
		var z := s * l
		var steps := 10
		for i in steps:
			var x0 := lerpf(-w, w, float(i) / steps)
			var x1 := lerpf(-w, w, float(i + 1) / steps)
			var h := _roof_y(profile, maxf(absf(x0), absf(x1))) - 0.05
			kit.box(_wood(), Transform3D(Basis(), Vector3((x0 + x1) * 0.5, h * 0.5 + 0.1, z)), Vector3(x1 - x0, h, 0.2))
		for side: float in [-1.0, 1.0]:
			var zz := s * (over + 0.02)
			for k in 3:
				kit.beam(_dark(), Vector3(profile[k + 1].x * side, profile[k + 1].y + 0.42 * (1.0 - (k + 1) / 3.0), zz), Vector3(profile[k].x * side, profile[k].y + 0.5 * (1.0 - k / 3.0), zz), 0.13, 0.34)
			var base := Vector3(0, ridge + 0.5, zz)
			kit.tube(_dark(), [base, base + Vector3(-side * 0.45, 0.5, 0), base + Vector3(-side * 0.6, 1.0, 0), base + Vector3(-side * 0.95, 1.25, 0), base + Vector3(-side * 1.25, 1.1, 0)], [0.13, 0.13, 0.11, 0.13, 0.03], 6)
	# Door and frame.
	var dh := 2.3 if grand else 1.9
	var dw := 1.7 if grand else 1.1
	kit.box(Mats.textured("planks", Color(0.34, 0.27, 0.24)), Transform3D(Basis(), Vector3(0, dh * 0.5 + 0.3, l + 0.1)), Vector3(dw, dh, 0.1))
	for s: float in [-1.0, 1.0]:
		kit.box(_dark(), Transform3D(Basis(), Vector3(s * (dw * 0.5 + 0.12), dh * 0.5 + 0.3, l + 0.16)), Vector3(0.26, dh + 0.1, 0.22))
		kit.box(_iron(), Transform3D(Basis(), Vector3(0, dh * 0.5 + 0.3 + s * dh * 0.28, l + 0.17)), Vector3(dw, 0.07, 0.03))
	kit.box(_dark(), Transform3D(Basis(), Vector3(0, dh + 0.42, l + 0.18)), Vector3(dw + 0.8, 0.28, 0.28), 0)
	kit.box(Mats.textured("rock", Color.WHITE, 0.5, true), Transform3D(Basis(), Vector3(0, 0.05, l + 0.75)), Vector3(dw + 0.9, 0.42, 1.1))
	if grand:
		for s: float in [-1.0, 1.0]:
			shield(kit, Transform3D(Basis(), Vector3(s * 1.75, 2.1, l + 0.13)), Color(1.5, 0.45, 0.35) if s < 0.0 else Color(0.4, 0.7, 1.1), 0.46)
			shield(kit, Transform3D(Basis(), Vector3(s * 0.85, 3.45, l + 0.13)), Color(0.45, 0.75, 1.0) if s < 0.0 else Color(1.5, 0.45, 0.35), 0.4)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Mats.snow_cap(snow))
	_solid(root, Vector3(width + 0.5, 5.0, length + 0.4), Vector3(0, 2.0, 0))
	_solid(root, Vector3(width + 1.9, ridge - wall + 0.6, length + 1.8), Vector3(0, (ridge + wall) * 0.5, 0))
	root.add_child(smoke(Vector3(0, ridge + 0.3, 0), 0.8))
	return root


static func _roof_y(profile: Array, x: float) -> float:
	for k in 3:
		if x <= profile[k + 1].x:
			return lerpf(profile[k].y, profile[k + 1].y, (x - profile[k].x) / (profile[k + 1].x - profile[k].x))
	return profile[3].y


static func barrel() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(_wood(), [Vector3(0, 0, 0), Vector3(0, 0.25, 0), Vector3(0, 0.5, 0), Vector3(0, 0.75, 0), Vector3(0, 1.0, 0)], [0.29, 0.35, 0.37, 0.35, 0.29], 14, 0.5)
	kit.tube(Mats.textured("planks", Color(1.3, 1.2, 1.1)), [Vector3(0, 0.96, 0), Vector3(0, 0.965, 0)], [0.28, 0.005], 14)
	for h: Array in [[0.1, 0.33], [0.32, 0.37], [0.68, 0.37], [0.9, 0.33]]:
		kit.tube(_iron(), [Vector3(0, h[0] - 0.03, 0), Vector3(0, h[0] + 0.03, 0)], [h[1], h[1]], 14)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(0.62, 1.0, 0.62), Vector3(0, 0.5, 0))
	return root


static func crate(size := 0.8) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var h := size * 0.5
	kit.box(_wood(), Transform3D(Basis(), Vector3(0, h, 0)), Vector3.ONE * size * 0.94, 1, 0.8)
	for x: float in [-h, h]:
		for z: float in [-h, h]:
			kit.beam(_dark(), Vector3(x, 0, z), Vector3(x, size, z), 0.09)
	for y: float in [0.03, size]:
		for s: float in [-h, h]:
			kit.beam(_dark(), Vector3(-h, y, s), Vector3(h, y, s), 0.085)
			kit.beam(_dark(), Vector3(s, y, -h), Vector3(s, y, h), 0.085)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3.ONE * size, Vector3(0, h, 0))
	return root


static func signpost() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark", Color(1.3, 1.2, 1.1)), [Vector3(0, -0.4, 0), Vector3(0, 2.0, 0)], [0.09, 0.07], 7)
	kit.box(_wood(), Transform3D(Basis.from_euler(Vector3(0, 0.25, 0.04)), Vector3(0.28, 1.72, 0.04)), Vector3(0.95, 0.24, 0.05), 0, 1.2)
	kit.box(_wood(), Transform3D(Basis.from_euler(Vector3(0, -0.4, -0.03)), Vector3(-0.26, 1.38, 0.04)), Vector3(0.9, 0.22, 0.05), 0, 1.2)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(0.2, 2.0, 0.2), Vector3(0, 1.0, 0))
	return root


static func log_pile() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for row in 3:
		for i in 4 - row:
			var p := Vector3((i - (3 - row) * 0.5) * 0.44, 0.2 + row * 0.38, sin(i * 5.0 + row) * 0.08)
			kit.tube(Mats.textured("bark"), [p - Vector3(0, 0, 1.0), p + Vector3(0, 0, 1.0)], [0.22, 0.21], 9)
			for s: float in [-1.0, 1.0]:
				kit.tube(Mats.textured("planks", Color(1.7, 1.45, 1.15)), [p + Vector3(0, 0, s * 1.0), p + Vector3(0, 0, s * 1.005)], [0.2, 0.01], 9)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(1.8, 1.2, 2.0), Vector3(0, 0.5, 0))
	return root


## Overturned rowing boat.
static func boat() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := 10
	for i in n:
		for s: float in [-1.0, 1.0]:
			for k in 4:
				var p: Array = []
				var uv: Array = []
				for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var t := lerpf(-1.0, 1.0, (i + o.x) / float(n))
					var u := (k + o.y) / 4.0
					var half := 0.72 * pow(maxf(1.0 - t * t, 0.0), 0.55)
					p.append(Vector3(s * half * pow(u, 0.6), 0.62 - 0.62 * pow(u, 1.8) + 0.1 * t * t, t * 2.1))
					uv.append(Vector2(u, t * 1.4))
				if s < 0.0:
					p.reverse()
					uv.reverse()
				p.reverse()
				uv.reverse()
				kit.quad(_wood(), p, uv)
	kit.beam(_dark(), Vector3(0, 0.72, -2.1), Vector3(0, 0.64, 0), 0.08)
	kit.beam(_dark(), Vector3(0, 0.64, 0), Vector3(0, 0.72, 2.1), 0.08)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(1.2, 1.2, 3.8), Vector3(0, 0.2, 0))
	return root


## Open-sided smithy.
static func smithy() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var snow := MeshKit.new()
	for x: float in [-2.0, 2.0]:
		for z: float in [-1.6, 1.6]:
			kit.beam(_dark(), Vector3(x, -0.4, z), Vector3(x, 2.5, z), 0.22)
			_solid(root, Vector3(0.3, 3, 0.3), Vector3(x, 1.2, z))
	for z: float in [-1.6, 1.6]:
		kit.beam(_dark(), Vector3(-2.5, 2.5, z), Vector3(2.5, 2.5, z), 0.2)
	for s: float in [-1.0, 1.0]:
		var p := [Vector3(-2.8, 3.9, 0), Vector3(2.8, 3.9, 0), Vector3(2.8, 2.25, s * 2.5), Vector3(-2.8, 2.25, s * 2.5)]
		var uv := [Vector2(0, 0), Vector2(1.7, 0), Vector2(1.7, 1.1), Vector2(0, 1.1)]
		var q: Array = p.duplicate()
		q.reverse()
		var uq := uv.duplicate()
		uq.reverse()
		kit.quad(_thatch() if s > 0.0 else _dark(), p, uv)
		kit.quad(_dark() if s > 0.0 else _thatch(), q, uq)
		var deep: Array = (p if s > 0.0 else q).map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0.12, 0))
		snow.quad(Mats.snow(), deep, uv)
	kit.beam(_dark(), Vector3(-3.0, 3.95, 0), Vector3(3.0, 3.95, 0), 0.22)
	kit.box(_wood(), Transform3D(Basis(), Vector3(0, 1.1, -1.65)), Vector3(4.0, 2.4, 0.12))
	_solid(root, Vector3(4.0, 3, 0.3), Vector3(0, 1.2, -1.65))
	var stone := Mats.textured("rock", Color.WHITE, 0.6, true)
	kit.box(stone, Transform3D(Basis(), Vector3(-0.9, 0.35, -0.9)), Vector3(1.5, 0.95, 1.0))
	kit.box(Mats.flat(Color(0.9, 0.2, 0.03), 1.0, 0.0, 1.0), Transform3D(Basis(), Vector3(-0.9, 0.83, -0.9)), Vector3(1.0, 0.04, 0.6))
	_solid(root, Vector3(1.5, 1.6, 1.0), Vector3(-0.9, 0.4, -0.9))
	kit.tube(Mats.textured("bark"), [Vector3(0.8, -0.1, 0.3), Vector3(0.8, 0.55, 0.3)], [0.3, 0.27], 10)
	kit.box(_iron(), Transform3D(Basis(), Vector3(0.8, 0.63, 0.3)), Vector3(0.24, 0.16, 0.2))
	kit.box(_iron(), Transform3D(Basis(), Vector3(0.84, 0.77, 0.3)), Vector3(0.64, 0.14, 0.2))
	_solid(root, Vector3(0.6, 1.2, 0.6), Vector3(0.8, 0.5, 0.3))
	for i in 3:
		shield(kit, Transform3D(Basis(), Vector3(-0.1 + i * 0.85, 1.65, -1.55)), [Color(1.4, 0.5, 0.35), Color(0.5, 0.75, 0.5), Color(0.5, 0.65, 1.0)][i], 0.36)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Mats.snow_cap(snow))
	root.add_child(fire_light(Vector3(-0.9, 1.5, -0.6), 5.0, 1.6))
	root.add_child(smoke(Vector3(-0.9, 1.2, -0.9), 0.5))
	return root


static func campfire() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for i in 6:
		var a := TAU * i / 6
		kit.tube(Mats.textured("bark", Color(0.6, 0.55, 0.5)), [Vector3(cos(a) * 0.75, 0.05, sin(a) * 0.75), Vector3(cos(a) * -0.05, 0.55, sin(a) * -0.05)], [0.1, 0.07], 6)
	root.add_child(Mats.instance(kit.commit()))
	for i in 11:
		var a := TAU * i / 11
		var r := Mats.instance(Flora.rock(i % 3))
		r.position = Vector3(cos(a) * 1.15, 0.05, sin(a) * 1.15)
		r.scale = Vector3.ONE * 0.24
		r.rotation.y = a * 3.0
		root.add_child(r)
	root.add_child(flames(Vector3(0, 0.15, 0), 1.0))
	root.add_child(smoke(Vector3(0, 1.4, 0), 0.7))
	root.add_child(fire_light(Vector3(0, 1.3, 0), 13.0, 2.2))
	_solid(root, Vector3(1.9, 1.0, 1.9), Vector3(0, 0.3, 0))
	return root


static func bench() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark"), [Vector3(-1.1, 0.25, 0), Vector3(1.1, 0.25, 0)], [0.27, 0.25], 9)
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.textured("planks", Color(1.7, 1.5, 1.2)), [Vector3(s * 1.1, 0.25, 0), Vector3(s * 1.105, 0.25, 0)], [0.25, 0.01], 9)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(2.2, 0.55, 0.5), Vector3(0, 0.25, 0))
	return root


static func dock(length: float) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := int(length / 0.34)
	for i in n:
		kit.box(_wood(), Transform3D(Basis(Vector3.UP, sin(i * 7.3) * 0.03), Vector3(sin(i * 3.1) * 0.05, sin(i * 5.7) * 0.012, i * 0.34)), Vector3(2.5, 0.09, 0.3), 0)
	for i in int(length / 2.6) + 1:
		for s: float in [-1.0, 1.0]:
			kit.tube(Mats.textured("bark", Color(0.8, 0.75, 0.7)), [Vector3(s * 1.2, -7.0, i * 2.6), Vector3(s * 1.2, 0.55, i * 2.6)], [0.16, 0.14], 7)
	for s: float in [-1.0, 1.0]:
		kit.beam(_dark(), Vector3(s * 0.95, -0.14, 0), Vector3(s * 0.95, -0.14, length - 0.3), 0.18)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(2.5, 0.3, length), Vector3(0, -0.105, length * 0.5 - 0.17))
	return root


## Keeps the sea out of the ship's hull, wherever it floats now.
static func keep_dry(ship: Node3D, sea: ShaderMaterial) -> void:
	sea.set_shader_parameter("to_hull", ship.global_transform.affine_inverse())
	sea.set_shader_parameter("has_hull", 1.0)


## The same for the hero's own rowing boat.
static func keep_boat_dry(boat: Node3D, sea: ShaderMaterial) -> void:
	sea.set_shader_parameter("to_boat", boat.global_transform.affine_inverse())
	sea.set_shader_parameter("has_boat", 1.0)


static func longship() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var hull := Mats.textured("planks", Color(0.85, 0.72, 0.6))
	var half := 6.6
	var n := 18
	var ribs: Array = []
	for i in n + 1:
		var t := lerpf(-1.0, 1.0, float(i) / n)
		var beam_w := 1.55 * pow(maxf(1.0 - t * t, 0.0), 0.6) + 0.04
		var sheer := 0.95 + 1.1 * pow(absf(t), 3.2)
		var keel := -0.75 + 0.95 * pow(absf(t), 4.0)
		var rib: Array = []
		for k in 6:
			var u := float(k) / 5.0
			rib.append(Vector3(beam_w * pow(u, 0.5), lerpf(keel, sheer, pow(u, 1.7)), t * half))
		ribs.append(rib)
	for i in n:
		for k in 5:
			for s: float in [-1.0, 1.0]:
				var m := Vector3(s, 1, 1)
				var p := [ribs[i][k] * m, ribs[i][k + 1] * m, ribs[i + 1][k + 1] * m, ribs[i + 1][k] * m]
				var uv := [Vector2(k * 0.17, i * 0.3), Vector2(k * 0.17 + 0.17, i * 0.3), Vector2(k * 0.17 + 0.17, i * 0.3 + 0.3), Vector2(k * 0.17, i * 0.3 + 0.3)]
				var q: Array = p.duplicate()
				q.reverse()
				var uq := uv.duplicate()
				uq.reverse()
				kit.quad(hull if s > 0.0 else _dark(), p, uv)
				kit.quad(_dark() if s > 0.0 else hull, q, uq)
	for s: float in [-1.0, 1.0]:
		for i in n:
			kit.beam(_dark(), ribs[i][5] * Vector3(s, 1, 1), ribs[i + 1][5] * Vector3(s, 1, 1), 0.12)
		for i in 7:
			var r: Vector3 = ribs[5 + i + (1 if i > 3 else 0)][5]
			var xf := Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3((r.x + 0.1) * s, r.y - 0.1, -2.7 + i * 0.9))
			shield(kit, xf, [Color(1.5, 0.42, 0.32), Color(0.4, 0.65, 1.0), Color(1.5, 1.05, 0.4)][i % 3], 0.38)
		# Stem and stern curl up into carved ends.
		var e := Vector3(0, 1.95, s * half)
		kit.tube(_dark(), [Vector3(0, 0.1, s * (half - 0.25)), Vector3(0, 1.1, s * (half + 0.1)), e + Vector3(0, 0.3, s * 0.25), e + Vector3(0, 1.1, s * 0.25), e + Vector3(0, 1.6, s * 0.45), e + Vector3(0, 1.62, s * 0.95), e + Vector3(0, 1.45, s * 1.25)], [0.12, 0.15, 0.15, 0.14, 0.2, 0.15, 0.06], 7)
	for i in 7:
		var z := -3.9 + i * 1.3
		kit.box(_wood(), Transform3D(Basis(), Vector3(0, 0.5, z)), Vector3(2.5, 0.08, 0.3), 0)
	kit.box(_wood(), Transform3D(Basis(), Vector3(0, 0.02, 0)), Vector3(1.9, 0.06, 9.5), 2)
	kit.tube(Mats.textured("bark", Color(1.3, 1.2, 1.1)), [Vector3(0, -0.4, 0), Vector3(0, 7.4, 0)], [0.15, 0.09], 8)
	kit.tube(_dark(), [Vector3(-3.0, 6.7, 0.15), Vector3(3.0, 6.7, 0.15)], [0.08, 0.08], 6)
	# Striped, wind-filled sail.
	var red := Mats.textured("cloth", Color(0.62, 0.13, 0.10), 1.0)
	var cream := Mats.textured("cloth", Color(1.0, 0.93, 0.78), 1.0)
	for c in 8:
		for r in 6:
			var p: Array = []
			var uv: Array = []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := (c + o.x) / 8.0
				var v := (r + o.y) / 6.0
				p.append(Vector3(lerpf(-2.8, 2.8, u), 6.65 - v * 4.2, 0.2 + sin(u * PI) * sin(v * PI * 0.85) * 1.0))
				uv.append(Vector2(u * 6.0, v * 5.0))
			var q: Array = p.duplicate()
			q.reverse()
			var mat: Material = red if c % 2 == 0 else cream
			kit.quad(mat, p, uv)
			kit.quad(mat, q, uv)
	for s: float in [-1.0, 1.0]:
		kit.beam(_dark(), Vector3(0, 7.2, 0), Vector3(0, 2.2, s * (half - 0.2)), 0.03)
		kit.beam(_dark(), Vector3(0, 7.0, 0), Vector3(s * 1.5, 1.0, -0.8), 0.03)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(2.9, 2.6, 12.6), Vector3(0, 0.3, 0))
	return root


static func wattle_fence(a: Vector3, b: Vector3) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := maxi(int(a.distance_to(b) / 1.5), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		kit.tube(Mats.textured("bark"), [p + Vector3(0, -0.5, 0), p + Vector3(0, 1.15, 0)], [0.085, 0.07], 6)
	for h: float in [0.35, 0.65, 0.95]:
		for i in n:
			var p := a.lerp(b, float(i) / n) + Vector3(0, h + sin(i * 4.0 + h * 9.0) * 0.04, 0)
			var q := a.lerp(b, float(i + 1) / n) + Vector3(0, h + sin(i * 5.0 + 4.0 + h * 9.0) * 0.04, 0)
			kit.tube(Mats.textured("bark", Color(1.3, 1.2, 1.1)), [p, q], [0.045, 0.04], 5)
	root.add_child(Mats.instance(kit.commit()))
	var d := b - a
	_solid(root, Vector3(0.25, 2.4, d.length()), (a + b) * 0.5 + Vector3(0, 0.6, 0), atan2(d.x, d.z))
	return root


static func rune_stone(height: float, seed_value: int) -> Node3D:
	var root := Node3D.new()
	var mi := Mats.instance(Flora.rock(seed_value % 3, Vector3(0.42, 1.0, 0.24)))
	mi.scale = Vector3.ONE * height * 0.62
	mi.position.y = height * 0.42
	root.add_child(mi)
	_solid(root, Vector3(height * 0.5, height, height * 0.35), Vector3(0, height * 0.5, 0))
	return root


static func fire_light(at: Vector3, radius: float, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.set_script(load("res://scripts/fire_light.gd"))
	l.position = at
	l.omni_range = radius
	l.light_energy = energy
	l.light_color = Color(1.0, 0.58, 0.25)
	return l


static func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.95, 0.5)
	return t


static func _particles(at: Vector3, amount: int, life: float, size: float, additive: bool, colors: Array, scales: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_dot()
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray(colors)
	p.color_ramp = g
	var c := Curve.new()
	c.max_value = 4.0
	c.add_point(Vector2(0, scales[0]))
	c.add_point(Vector2(1, scales[1]))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func flames(at: Vector3, size: float) -> CPUParticles3D:
	var p := _particles(at, 26, 0.8, 0.75 * size, true, [Color(1, 0.75, 0.3, 0.0), Color(1, 0.42, 0.1, 0.75), Color(0.7, 0.08, 0.0, 0.0)], [1.0, 0.25])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28 * size
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = 0.9 * size
	p.initial_velocity_max = 1.9 * size
	return p


static func smoke(at: Vector3, size: float) -> CPUParticles3D:
	var p := _particles(at, 16, 6.0, 1.0 * size, false, [Color(0.45, 0.45, 0.47, 0.0), Color(0.5, 0.5, 0.52, 0.2), Color(0.62, 0.64, 0.67, 0.0)], [0.8, 3.6])
	p.direction = Vector3.UP
	p.spread = 9.0
	p.gravity = Vector3(0.18, 0.06, 0.05)
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.1
	return p
