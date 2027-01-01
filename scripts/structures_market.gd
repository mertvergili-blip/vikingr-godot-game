class_name MarketKit
extends RefCounted

## Things only the neighbours have: stalls with their goods, fish racks, the
## signal fire, and ground worn bare by many feet.


static func _wood() -> Material: return Mats.textured("planks")
static func _dark() -> Material: return Mats.textured("planks", Color(0.5, 0.45, 0.42))
static func _bark() -> Material: return Mats.textured("bark", Color(1.0, 0.9, 0.8))


## Stall open towards +Z. Kinds: fur, food, iron, east.
static func stall(kind: String, color: Color) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for x: float in [-1.5, 1.5]:
		kit.tube(_bark(), [Vector3(x, -0.4, 0.75), Vector3(x, 2.15, 0.75)], [0.06, 0.05], 7)
		kit.tube(_bark(), [Vector3(x, -0.4, -0.95), Vector3(x, 2.65, -0.95)], [0.06, 0.05], 7)
		kit.beam(_dark(), Vector3(x, 2.1, 0.95), Vector3(x, 2.66, -1.1), 0.07)
	kit.beam(_dark(), Vector3(-1.7, 2.14, 0.75), Vector3(1.7, 2.14, 0.75), 0.07)
	kit.beam(_dark(), Vector3(-1.7, 2.62, -0.95), Vector3(1.7, 2.62, -0.95), 0.07)
	# Striped awning that sags between its poles and hangs over in front.
	var one := Mats.textured("cloth", color, 1.0)
	var two := Mats.textured("cloth", Color(0.92, 0.84, 0.68), 1.0)
	var at := func(u: float, v: float) -> Vector3:
		var drop := 0.0 if v < 0.86 else (v - 0.86) / 0.14 * 0.26
		return Vector3(lerpf(-1.85, 1.85, u), lerpf(2.74, 2.18, minf(v / 0.86, 1.0)) - sin(u * PI) * sin(minf(v / 0.86, 1.0) * PI) * 0.13 - drop - (0.05 * sin(u * 44.0) if v > 0.99 else 0.0), lerpf(-1.15, 1.02, minf(v / 0.86, 1.0)))
	var rows := [0.0, 0.29, 0.58, 0.86, 1.0]
	for c in 12:
		for r in 4:
			var p: Array = []
			var uv: Array = []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				p.append(at.call((c + o.x) / 12.0, rows[r + o.y]))
				uv.append(Vector2((c + o.x) * 0.35, rows[r + o.y] * 2.0))
			var q: Array = p.duplicate()
			q.reverse()
			var uq := uv.duplicate()
			uq.reverse()
			var mat := one if c % 2 == 0 else two
			kit.quad(mat, p, uv)
			kit.quad(mat, q, uq)
	# Counter on trestles.
	kit.box(_wood(), Transform3D(Basis(), Vector3(0, 0.86, 0.45)), Vector3(2.9, 0.06, 0.34), 0)
	kit.box(_wood(), Transform3D(Basis(), Vector3(0, 0.86, 0.10)), Vector3(2.9, 0.06, 0.34), 0)
	for x: float in [-1.15, 1.15]:
		kit.beam(_dark(), Vector3(x, 0.84, 0.28), Vector3(x - 0.1, -0.2, 0.58), 0.07)
		kit.beam(_dark(), Vector3(x, 0.84, 0.28), Vector3(x + 0.1, -0.2, -0.02), 0.07)
	match kind:
		"fur": _furs(kit)
		"food": _food(kit)
		"iron": _irons(kit)
		_: _east(kit)
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(3.0, 1.0, 0.8), Vector3(0, 0.5, 0.28))
	return root


## A hide with legs, hanging flat at z.
static func _hide(kit: MeshKit, mat: Material, x: float, top: float, z: float, w: float, h: float) -> void:
	var half := [0.20, 0.42, 0.30, 0.27, 0.32, 0.46, 0.16]
	for r in 6:
		for s: float in [-1.0, 1.0]:
			var y0 := top - h * r / 6.0
			var y1 := top - h * (r + 1) / 6.0
			var b0 := z + 0.03 * sin(r * 1.3)
			var b1 := z + 0.03 * sin((r + 1) * 1.3)
			var p := [Vector3(x, y0, b0 + 0.03), Vector3(x, y1, b1 + 0.03), Vector3(x + s * half[r + 1] * w, y1, b1), Vector3(x + s * half[r] * w, y0, b0)]
			var uv := [Vector2(0, r * 0.25), Vector2(0, r * 0.25 + 0.25), Vector2(0.5, r * 0.25 + 0.25), Vector2(0.5, r * 0.25)]
			var q: Array = p.duplicate()
			q.reverse()
			var uq := uv.duplicate()
			uq.reverse()
			kit.quad(mat, p, uv)
			kit.quad(mat, q, uq)


static func _furs(kit: MeshKit) -> void:
	var tones := [Color(0.50, 0.34, 0.20), Color(0.62, 0.60, 0.58), Color(0.30, 0.20, 0.13)]
	for i in 3:
		_hide(kit, Mats.textured("fur", tones[i]), -1.0 + i * 1.0, 2.45, -0.88, 1.0, 1.35)
	for i in 4:
		kit.box(Mats.textured("fur", tones[i % 3]), Transform3D(Basis(Vector3.UP, 0.12 * sin(i * 2.0)), Vector3(-0.85, 0.94 + i * 0.075, 0.27)), Vector3(0.75, 0.07, 0.5), 2)
	for i in 3:
		var c: Color = [Color(0.9, 0.86, 0.76), Color(0.50, 0.20, 0.14), Color(0.22, 0.32, 0.42)][i]
		kit.tube(Mats.textured("cloth", c), [Vector3(0.05 + i * 0.28, 0.99, 0.05), Vector3(0.05 + i * 0.28, 0.99, 0.55)], [0.10, 0.10], 10)
		kit.tube(Mats.textured("cloth", c * 0.8), [Vector3(0.05 + i * 0.28, 0.99, 0.55), Vector3(0.05 + i * 0.28, 0.99, 0.552)], [0.10, 0.001], 10)


static func _fish(kit: MeshKit, at: Vector3, along: Vector3, size: float) -> void:
	var skin := Mats.flat(Color(0.42, 0.47, 0.50), 0.45, 0.2)
	var pts: Array = []
	for t: float in [-0.5, -0.38, -0.12, 0.15, 0.36, 0.44, 0.52]:
		pts.append(at + along * t * size)
	kit.tube(skin, pts, [0.006, 0.035, 0.055, 0.042, 0.016, 0.03, 0.004], 7)


static func _food(kit: MeshKit) -> void:
	for i in 7:
		_fish(kit, Vector3(-1.2 + i * 0.16, 0.94, 0.28), Vector3(0.15, 0, 1).normalized(), 0.5)
	# Bowls, loaves and a hanging ham or two.
	for i in 3:
		var c := Vector3(0.25 + i * 0.36, 0.89, 0.30)
		kit.tube(_dark(), [c, c + Vector3(0, 0.03, 0), c + Vector3(0, 0.11, 0)], [0.08, 0.13, 0.16], 12)
		for k in 6:
			var a := k * TAU / 6.0
			var egg := c + Vector3(cos(a) * 0.075, 0.115, sin(a) * 0.075)
			kit.tube(Mats.flat([Color(0.85, 0.74, 0.60), Color(0.66, 0.30, 0.10), Color(0.42, 0.10, 0.12)][i], 0.7), [egg + Vector3(0, -0.03, 0), egg, egg + Vector3(0, 0.03, 0)], [0.012, 0.032, 0.006], 7)
	for x: float in [-0.9, -0.35, 0.3, 0.95]:
		var top := Vector3(x, 2.56, -0.9)
		kit.tube(Mats.flat(Color(0.5, 0.4, 0.26)), [top, top - Vector3(0, 0.25, 0)], [0.008, 0.008], 4)
		kit.tube(Mats.flat(Color(0.34, 0.11, 0.07), 0.6), [top - Vector3(0, 0.24, 0), top - Vector3(0, 0.34, 0), top - Vector3(0, 0.55, 0), top - Vector3(0, 0.66, 0)], [0.02, 0.05, 0.10, 0.03], 8)


static func _irons(kit: MeshKit) -> void:
	var steel := Mats.flat(Color(0.52, 0.53, 0.54), 0.35, 0.75)
	for i in 5:
		kit.box(steel, Transform3D(Basis(Vector3.UP, 0.1 * sin(i * 3.0)), Vector3(-1.15 + i * 0.14, 0.91, 0.28)), Vector3(0.06, 0.04, 0.5), 2)
	for i in 3:
		var x := -0.2 + i * 0.45
		kit.tube(_wood(), [Vector3(x, 0.91, 0.0), Vector3(x + 0.05, 0.91, 0.58)], [0.02, 0.018], 6)
		kit.box(steel, Transform3D(Basis(), Vector3(x + 0.11, 0.915, 0.06)), Vector3(0.2, 0.03, 0.13), 0)
	# Oars and spear shafts lean at the back.
	for i in 4:
		var x := -1.1 + i * 0.3
		kit.tube(_wood(), [Vector3(x, 0.0, -0.55), Vector3(x + 0.1, 2.45, -0.9)], [0.025, 0.022], 6)
		if i < 2:
			kit.box(_wood(), Transform3D(Basis(Vector3.BACK, -0.04), Vector3(x + 0.085, 2.1, -0.86)), Vector3(0.15, 0.6, 0.025), 1)
		else:
			kit.tube(steel, [Vector3(x + 0.1, 2.42, -0.9), Vector3(x + 0.105, 2.55, -0.91), Vector3(x + 0.11, 2.75, -0.93)], [0.02, 0.04, 0.002], 4)
	Structures.shield(kit, Transform3D(Basis(), Vector3(0.85, 1.75, -0.88)), Color(0.35, 0.55, 0.9), 0.40)


static func _east(kit: MeshKit) -> void:
	var brass := Mats.flat(Color(0.62, 0.42, 0.14), 0.35, 0.7)
	var silver := Mats.flat(Color(0.74, 0.74, 0.72), 0.28, 0.8)
	# Spice bowls.
	for i in 5:
		var c := Vector3(-1.2 + i * 0.28, 0.89, 0.42)
		kit.tube(brass, [c, c + Vector3(0, 0.02, 0), c + Vector3(0, 0.07, 0)], [0.05, 0.09, 0.115], 12)
		kit.tube(Mats.textured("dirt", [Color(1.9, 0.85, 0.12), Color(1.3, 0.22, 0.08), Color(0.5, 0.28, 0.14), Color(1.5, 1.2, 0.5), Color(0.25, 0.30, 0.10)][i]), [c + Vector3(0, 0.06, 0), c + Vector3(0, 0.15, 0)], [0.105, 0.004], 12)
	# Jugs.
	for i in 3:
		var c := Vector3(-1.05 + i * 0.42, 0.89, 0.06)
		kit.tube(Mats.flat([Color(0.16, 0.30, 0.38), Color(0.55, 0.24, 0.12), Color(0.20, 0.32, 0.20)][i], 0.3), [c, c + Vector3(0, 0.10, 0), c + Vector3(0, 0.2, 0), c + Vector3(0, 0.27, 0), c + Vector3(0, 0.33, 0)], [0.05, 0.10, 0.085, 0.035, 0.05], 12)
	# Rings on a stick, beads and a pair of scales.
	kit.tube(_dark(), [Vector3(0.35, 0.89, 0.3), Vector3(0.35, 1.22, 0.3)], [0.03, 0.025], 7)
	for i in 4:
		var ring: Array = []
		var thick: Array = []
		for k in 13:
			var a := k * TAU / 12.0
			ring.append(Vector3(0.35 + cos(a) * 0.055, 0.95 + i * 0.05, 0.3 + sin(a) * 0.055))
			thick.append(0.011)
		kit.tube(silver, ring, thick, 6)
	kit.tube(brass, [Vector3(0.95, 0.89, 0.28), Vector3(0.95, 1.36, 0.28)], [0.018, 0.012], 6)
	kit.tube(brass, [Vector3(0.68, 1.33, 0.28), Vector3(1.22, 1.33, 0.28)], [0.01, 0.01], 5)
	for x: float in [0.69, 1.21]:
		kit.tube(brass, [Vector3(x, 1.33, 0.28), Vector3(x, 1.08, 0.28)], [0.003, 0.003], 4)
		kit.tube(brass, [Vector3(x, 1.06, 0.28), Vector3(x, 1.08, 0.28)], [0.03, 0.09], 10)
	# A patterned hanging.
	for i in 5:
		kit.box(Mats.textured("cloth", [Color(0.45, 0.08, 0.10), Color(0.80, 0.58, 0.18), Color(0.10, 0.22, 0.34), Color(0.80, 0.58, 0.18), Color(0.45, 0.08, 0.10)][i]), Transform3D(Basis(), Vector3(0, 2.3 - i * 0.24, -0.9)), Vector3(2.5, 0.24, 0.02), 0)


## Split fish drying on poles; runs along X.
static func fish_rack(length := 4.0) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for x: float in [-length * 0.5, length * 0.5]:
		for s: float in [-1.0, 1.0]:
			kit.tube(_bark(), [Vector3(x, -0.3, s * 0.75), Vector3(x, 2.25, -s * 0.12)], [0.055, 0.04], 6)
	for h: Array in [[2.02, 0.0], [1.35, 0.36], [1.35, -0.36]]:
		kit.tube(_bark(), [Vector3(-length * 0.5 - 0.25, h[0], h[1]), Vector3(length * 0.5 + 0.25, h[0], h[1])], [0.032, 0.028], 6)
		for i in int(length / 0.27):
			_fish(kit, Vector3(-length * 0.5 + 0.2 + i * 0.27, h[0] - 0.27, h[1]), Vector3(0.06 * sin(i * 2.3), -1, 0.05 * cos(i * 1.7)).normalized(), 0.5)
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(length, 1.8, 0.7), Vector3(0, 0.9, 0))
	return root


## Stone ring and stacked logs of the signal fire.
static func beacon() -> Node3D:
	var root := Node3D.new()
	for k in 9:
		var a := k * TAU / 9.0
		var stone := Mats.instance(Flora.rock(k % 3, Vector3(1.0, 0.8, 1.0)))
		stone.position = Vector3(cos(a) * 1.35, 0.1, sin(a) * 1.35)
		stone.rotation.y = a * 2.0
		stone.scale = Vector3.ONE * 0.36
		root.add_child(stone)
	var kit := MeshKit.new()
	for level in 5:
		for s: float in [-1.0, 1.0]:
			var w := 0.85 - level * 0.07
			var a := Vector3(-w, 0.15 + level * 0.22, s * w * 0.75)
			var b := Vector3(w, 0.15 + level * 0.22, s * w * 0.75)
			if level % 2 == 1:
				a = Vector3(a.z, a.y, a.x)
				b = Vector3(b.z, b.y, b.x)
			kit.tube(_bark(), [a, b], [0.11, 0.10], 8)
	var logs := Mats.instance(kit.commit())
	logs.name = "Logs"
	root.add_child(logs)
	Structures._solid(root, Vector3(2.2, 1.4, 2.2), Vector3(0, 0.6, 0))
	return root


## Pole with a long streaming pennant.
static func banner(color: Color) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(_bark(), [Vector3(0, -0.5, 0), Vector3(0, 5.2, 0)], [0.07, 0.045], 7)
	kit.beam(_dark(), Vector3(0, 4.95, 0), Vector3(0.95, 4.95, 0), 0.05)
	var mat := Mats.textured("cloth", color)
	for i in 6:
		var p: Array = []
		for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var v := (i + o.y) / 6.0
			var tip := 1.0 - 0.5 * maxf(v - 0.8, 0.0) * 5.0 * absf(o.x - 0.5) * 2.0
			p.append(Vector3(0.08 + o.x * 0.84 * 1.0, 4.95 - v * 1.9 * tip, 0.10 * sin(v * 5.0 + o.x)))
		var uv := [Vector2(0, i * 0.3), Vector2(0.8, i * 0.3), Vector2(0.8, i * 0.3 + 0.3), Vector2(0, i * 0.3 + 0.3)]
		var q: Array = p.duplicate()
		q.reverse()
		var uq := uv.duplicate()
		uq.reverse()
		kit.quad(mat, p, uv)
		kit.quad(mat, q, uq)
	root.add_child(Mats.instance(kit.commit()))
	return root


## Bare earth laid over the grass along [from, to, half width] stretches.
static func trodden(terrain: Node, ways: Array, area: Rect2) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Mats.tex("dirt.jpg")
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.metallic_specular = 0.05
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# The ground is drawn in triangles of this size; matching them keeps the
	# earth lying flat on it.
	var step := Terrain.SIZE / Terrain.RES / 4.0
	var from := (area.position / step).floor()
	var size := (area.size / step).ceil()
	var wear := func(i: int, k: int) -> Array:
		var p := (from + Vector2(i, k)) * step
		var v := 0.0
		for w: Array in ways:
			var off := p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) + sin(p.x * 2.1) * cos(p.y * 1.7) * 0.35
			v = maxf(v, 1.0 - smoothstep(w[2] * 0.6, w[2] * 1.5, off))
		return [Vector3(p.x, terrain.get_height(p.x, p.y) + 0.035, p.y), v]
	var grid: Array = []
	for k in int(size.y) + 1:
		for i in int(size.x) + 1:
			grid.append(wear.call(i, k))
	var n := int(size.x) + 1
	for k in int(size.y):
		for i in int(size.x):
			var c := k * n + i
			if maxf(maxf(grid[c][1], grid[c + 1][1]), maxf(grid[c + n][1], grid[c + n + 1][1])) < 0.02:
				continue
			for v: int in [c, c + 1, c + n, c + 1, c + n + 1, c + n]:
				st.set_color(Color(0.98, 0.90, 0.78, grid[v][1]))
				st.set_uv(Vector2(grid[v][0].x, grid[v][0].z) * 0.33)
				st.add_vertex(grid[v][0])
	st.set_material(mat)
	return Mats.instance(st.commit(), false)
