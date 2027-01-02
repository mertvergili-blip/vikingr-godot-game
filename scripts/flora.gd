class_name Flora

## Procedural tree, rock and grass meshes, built once and shared.

static var _meshes: Dictionary = {}


static func conifer(variant: int, plain := false) -> ArrayMesh:
	var key := "conifer%d%s" % [variant, plain]
	if _meshes.has(key):
		return _meshes[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + variant
	var kit := MeshKit.new()
	var h: float = [8.5, 7.0, 10.5][variant]
	var spread: float = [2.3, 2.1, 2.5][variant]
	kit.tube(Mats.textured("bark"), [Vector3(0, -0.4, 0), Vector3(0, 0.3, 0), Vector3(0.05, h * 0.5, 0), Vector3(0, h * 0.96, 0)], [0.34, 0.23, 0.14, 0.02], 3 if plain else 7, 0.3)
	var leaf := Mats.foliage("conifer.png", Color(1.32, 1.28, 0.96), 0.07)
	# Dark upright cards in the heart of the tree, so no sky shows through.
	for k in 2 if plain else 3:
		var a := PI * k / (2.0 if plain else 3.0) + 0.4
		_card(kit, leaf, Vector3(0, h * 0.16, 0), Vector3(0.001, 1, 0), h * 0.82, spread * 0.80, 0.40, 0.3, a)
	# Boughs wind up the trunk, each a little lower or longer than the next;
	# set in rings they looked like a pile of umbrellas.
	var count := 46 if plain else 84
	for i in count:
		var t := (i + rng.randf_range(-0.6, 0.6)) / (count - 1)
		t = clampf(t, 0.0, 1.0)
		var y := lerpf(h * 0.17, h * 0.95, pow(t, 0.92))
		var a := i * 2.39996 + rng.randf_range(-0.3, 0.3)
		var l := (spread * 1.18 * (1.0 - t) + 0.34) * rng.randf_range(0.78, 1.12)
		var fall := lerpf(-0.50, 0.35, t) + rng.randf_range(-0.16, 0.16)
		var out := Vector3(cos(a), fall, sin(a)).normalized()
		_bough(kit, leaf, Vector3(0, y, 0), out, l, l * (0.95 if plain else 0.74), lerpf(0.72, 1.2, t) * rng.randf_range(0.88, 1.1), plain)
	_card(kit, leaf, Vector3(0, h * 0.86, 0), Vector3(0.02, 1, 0), 1.4, 0.6, 1.1, 1.0)
	_meshes[key] = kit.commit()
	return _meshes[key]


## Branch card split lengthwise along its spine, so it reads from every side.
static func _card(kit: MeshKit, mat: Material, at: Vector3, dir: Vector3, l: float, w: float, shade: float, sway: float, turn := 0.0) -> void:
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT.rotated(Vector3.UP, turn)
	var up := side.cross(dir)
	var tip := at + dir * l
	var n := (Vector3(at.x + dir.x, 0, at.z + dir.z).normalized() + Vector3.UP * 0.9).normalized()
	for s: float in [-1.0, 1.0]:
		var drop := side * s * w * 0.5 - up * w * 0.16
		var c := Color(shade, shade, shade, sway)
		kit.quad(mat, [at, tip, tip + drop, at + drop], [Vector2(0.5, 1), Vector2(0.5, 0), Vector2(0.5 + s * 0.5, 0), Vector2(0.5 + s * 0.5, 1)], c, n)


## A bough that hangs from the trunk and lifts again towards its tip. Dark at
## the trunk, light where the sun reaches it.
static func _bough(kit: MeshKit, mat: Material, at: Vector3, dir: Vector3, l: float, w: float, shade: float, plain: bool) -> void:
	if plain:
		_card(kit, mat, at, dir, l, w, shade, 1.0)
		return
	var side := dir.cross(Vector3.UP).normalized()
	var n := (Vector3(dir.x, 0, dir.z).normalized() + Vector3.UP * 0.9).normalized()
	# Spine: sags on its own weight, then lifts a little where it is light.
	var spine: Array = []
	for j in 4:
		var q := j / 3.0
		spine.append(at + dir * l * q + Vector3.UP * l * (-0.10 * sin(q * PI) + 0.07 * q * q))
	if Mats.plain:
		# A phone gets the same hang with a third of the pieces.
		for j in 2:
			var i0: int = [0, 2][j]
			var i1: int = [2, 3][j]
			var tone: float = shade * [0.72, 1.04][j]
			for s: float in [-1.0, 1.0]:
				var edge := side * s * w * 0.47 - Vector3.UP * w * 0.20
				kit.quad(mat, [spine[i0], spine[i1], spine[i1] + edge, spine[i0] + edge], [Vector2(0.5, 1.0 - i0 / 3.0), Vector2(0.5, 1.0 - i1 / 3.0), Vector2(0.5 + s * 0.5, 1.0 - i1 / 3.0), Vector2(0.5 + s * 0.5, 1.0 - i0 / 3.0)], Color(tone, tone, tone, 0.7), (n + side * s * 0.25).normalized())
	else:
		for j in 3:
			var q0 := j / 3.0
			var q1 := (j + 1) / 3.0
			var tone := shade * lerpf(0.58, 1.06, (q0 + q1) * 0.5)
			var c := Color(tone, tone, tone, lerpf(0.3, 1.0, q1))
			var low := Color(tone * 0.82, tone * 0.82, tone * 0.82, lerpf(0.3, 1.0, q1))
			var a: Vector3 = spine[j]
			var b: Vector3 = spine[j + 1]
			for s: float in [-1.0, 1.0]:
				# Flat near the spine, hanging at the edge.
				var half := side * s * w * 0.27 - Vector3.UP * w * 0.05
				var edge := side * s * w * 0.46 - Vector3.UP * w * 0.24
				var m := (n + side * s * 0.45).normalized()
				kit.quad(mat, [a, b, b + half, a + half], [Vector2(0.5, 1.0 - q0), Vector2(0.5, 1.0 - q1), Vector2(0.5 + s * 0.27, 1.0 - q1), Vector2(0.5 + s * 0.27, 1.0 - q0)], c, n)
				kit.quad(mat, [a + half, b + half, b + edge, a + edge], [Vector2(0.5 + s * 0.27, 1.0 - q0), Vector2(0.5 + s * 0.27, 1.0 - q1), Vector2(0.5 + s * 0.5, 1.0 - q1), Vector2(0.5 + s * 0.5, 1.0 - q0)], low, m)
	# Twigs that hang straight down, so a bough seen from the side is no sheet.
	var deep := Color(shade * 0.66, shade * 0.66, shade * 0.66, 0.6)
	var hang := Vector3.DOWN * w * 0.36
	kit.quad(mat, [spine[1], spine[3], spine[3] + hang * 0.5, spine[1] + hang], [Vector2(0.5, 0.72), Vector2(0.5, 0.06), Vector2(0.94, 0.06), Vector2(0.94, 0.72)], deep, n)


static func birch() -> ArrayMesh:
	if _meshes.has("birch"):
		return _meshes["birch"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var kit := MeshKit.new()
	var bark := Mats.textured("bark", Color(2.6, 2.6, 2.5))
	kit.tube(bark, [Vector3(0, -0.4, 0), Vector3(0.05, 1.5, 0), Vector3(0.2, 3.6, 0.1), Vector3(0.1, 6.0, 0)], [0.2, 0.15, 0.11, 0.03], 7, 0.3)
	var leaf := Mats.foliage("leaves.png", Color(1.15, 1.1, 0.8), 0.1)
	for i in 46:
		var a := rng.randf() * TAU
		var t := rng.randf()
		var r := sin(clampf(t, 0.08, 0.95) * PI) * 1.5 * sqrt(rng.randf())
		var c := Vector3(0.15 + cos(a) * r, 2.5 + t * 4.3, sin(a) * r)
		if i < 7:
			kit.tube(bark, [Vector3(0.12, c.y - 0.9, 0.05), c], [0.05, 0.015], 4)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * TAU, rng.randf() * TAU))
		var s := rng.randf_range(0.65, 1.05)
		var n := (c - Vector3(0.15, 3.6, 0)).normalized()
		var sh := lerpf(0.65, 1.15, t)
		kit.quad(leaf, [c + b * Vector3(-s, -s, 0), c + b * Vector3(-s, s, 0), c + b * Vector3(s, s, 0), c + b * Vector3(s, -s, 0)], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], Color(sh, sh, sh, 1.0), (n + Vector3.UP * 0.5).normalized())
	_meshes["birch"] = kit.commit()
	return _meshes["birch"]


## A tree for the distance, all in one material: the trunk is a dark card.
static func far_tree(is_birch: bool) -> ArrayMesh:
	var key := "far%s" % is_birch
	if _meshes.has(key):
		return _meshes[key]
	var src := birch() if is_birch else conifer(0, true)
	var kit := MeshKit.new()
	var leaf: Material
	for s in src.get_surface_count():
		if src.surface_get_material(s) is ShaderMaterial:
			leaf = src.surface_get_material(s)
			kit._st(leaf).append_from(src, s, Transform3D())
	var tone := Color(1.5, 1.5, 1.5, 0.0) if is_birch else Color(0.28, 0.20, 0.15, 0.0)
	var top := 3.4 if is_birch else 2.8
	var spot := Vector2(0.5, 0.62)
	for side: Vector3 in [Vector3(0.17, 0, 0), Vector3(0, 0, 0.17)]:
		kit.quad(leaf, [-side - Vector3(0, 0.4, 0), -side * 0.7 + Vector3(0, top, 0), side * 0.7 + Vector3(0, top, 0), side - Vector3(0, 0.4, 0)], [spot, spot, spot, spot], tone, Vector3(0.3, 0.9, 0.3).normalized())
	_meshes[key] = kit.commit()
	return _meshes[key]


static func tree_mesh(kind: int, plain := false) -> ArrayMesh:
	return birch() if kind == 3 else conifer(kind, plain)


static func rock(variant: int, squash := Vector3(1.0, 0.7, 1.0), rough := false) -> ArrayMesh:
	var key := "rock%d%s%s" % [variant, squash, rough]
	if _meshes.has(key):
		return _meshes[key]
	var noise := FastNoiseLite.new()
	noise.seed = variant * 31 + 7
	noise.frequency = 0.55
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.42
	# A boulder: planes broken off a round stone, every edge worn down since.
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 17 + 3
	var cuts: Array = []
	var tilt := Vector3(rng.randf_range(-0.5, 0.5), 1, rng.randf_range(-0.5, 0.5)).normalized()
	for i in 13:
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.45, 0.75), rng.randf_range(-1, 1)).normalized()
		cuts.append([n, rng.randf_range(0.56, 0.86)])
	var across := 15 if rough else (22 if Mats.plain else 32)
	var up := 9 if rough else (13 if Mats.plain else 20)
	var pts: Array = []
	for r in up + 1:
		var row: Array = []
		for k in across:
			var a := TAU * k / across + 0.17 * r
			var b := PI * r / up
			var d := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
			var far := 1.0
			for c: Array in cuts:
				var into := d.dot(c[0])
				if into > 0.05:
					var hit: float = c[1] / into
					# Soft minimum: the corner between two faces is rounded.
					var h := clampf(0.5 + 0.5 * (far - hit) / 0.05, 0.0, 1.0)
					far = lerpf(far, hit, h) - 0.05 * h * (1.0 - h)
			far *= 1.16 + noise.get_noise_3dv(d * 1.6) * 0.34
			# Beds of harder and softer stone, tilted, and small breaks.
			far += 0.016 * sin((d * far).dot(tilt) * 21.0 + noise.get_noise_3dv(d * 2.0) * 4.0) + noise.get_noise_3dv(d * 7.0) * 0.045
			row.append(d * far * squash)
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One normal for every face; a corner is smooth only between faces that
	# hardly turn, so broken edges stay sharp.
	var faces := {}
	for r in up:
		for k in across:
			var q0: Array = [pts[r][k], pts[r][(k + 1) % across], pts[r + 1][(k + 1) % across], pts[r + 1][k]]
			for tri: Array in [[0, 2, 1], [0, 3, 2]]:
				var fn: Vector3 = (q0[tri[2]] - q0[tri[0]]).cross(q0[tri[1]] - q0[tri[0]])
				if fn.length() < 0.000001:
					continue
				for i: int in tri:
					var key3 := (q0[i] as Vector3).snapped(Vector3.ONE * 0.001)
					if not faces.has(key3):
						faces[key3] = []
					faces[key3].append(fn)
	for r in up:
		for k in across:
			var q := [pts[r][k], pts[r][(k + 1) % across], pts[r + 1][(k + 1) % across], pts[r + 1][k]]
			for c: int in 6:
				var tri: Array = [[0, 2, 1], [0, 3, 2]][c / 3]
				var v: Vector3 = q[tri[c % 3]]
				var own: Vector3 = (q[tri[2]] - q[tri[0]]).cross(q[tri[1]] - q[tri[0]])
				if own.length() < 0.000001:
					continue
				var nrm := Vector3.ZERO
				for fn: Vector3 in faces[v.snapped(Vector3.ONE * 0.001)]:
					if fn.normalized().dot(own.normalized()) > 0.86:
						nrm += fn
				st.set_normal(nrm.normalized())
				# Lichen and moss where rain lies, damp earth round the foot.
				var spot := noise.get_noise_3dv(v * 4.0 + Vector3.ONE * 9.0)
				var moss := smoothstep(0.72, 1.25, nrm.normalized().y + noise.get_noise_3dv(v * 2.2) * 1.3) * 0.62
				var foot := lerpf(0.40, 1.0, smoothstep(-0.30, 0.38, v.y / squash.y))
				var bare := Color(0.80, 0.80, 0.80).lerp(Color(1.12, 1.06, 0.94), smoothstep(-0.25, 0.3, spot))
				st.set_color(bare.lerp(Color(0.50, 0.60, 0.26), moss) * foot)
				st.add_vertex(v)
	st.set_material(Mats.textured("rock", Color(0.92, 0.91, 0.88), 0.8, true))
	_meshes[key] = st.commit()
	return _meshes[key]


## Crossed upright quads (grass tufts, wheat).
static func tuft(file: String, size: float, tint: Color, sway := 0.1) -> ArrayMesh:
	var key := "%s%s%s" % [file, size, tint]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(Mats.foliage(file, tint, sway))
	for k in 2:
		var side := Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5)) * size * 0.5
		var p := [-side, -side + Vector3.UP * size, side + Vector3.UP * size, side]
		var uv := [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			var top := i == 1 or i == 2
			var s := 1.15 if top else 0.42
			st.set_normal(Vector3.UP)
			st.set_uv(uv[i])
			st.set_color(Color(s, s, s, 1.0 if top else 0.0))
			st.add_vertex(p[i])
	_meshes[key] = st.commit()
	return _meshes[key]


## Fronds that rise from one point and bend over.
static func fern() -> ArrayMesh:
	if _meshes.has("fern"):
		return _meshes["fern"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var kit := MeshKit.new()
	var mat := Mats.foliage("fern.png", Color(0.95, 1.0, 0.78), 0.05)
	for i in 9:
		var a := i * 2.4 + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP)
		var l := rng.randf_range(0.62, 0.95)
		var lift := rng.randf_range(0.42, 0.70) if i < 6 else 0.85
		var tone := rng.randf_range(0.82, 1.12)
		var was := Vector3(0, -0.04, 0)
		for j in 3:
			var q := (j + 1) / 3.0
			var now := out * l * q * (0.8 if i < 6 else 0.5) + Vector3.UP * l * (lift * sin(q * 2.1) - 0.10 * q)
			var w := 0.16
			var s0 := tone * lerpf(0.45, 1.1, j / 3.0)
			kit.quad(mat, [was - side * w, now - side * w, now + side * w, was + side * w], [Vector2(0, 1.0 - j / 3.0), Vector2(0, 1.0 - q), Vector2(1, 1.0 - q), Vector2(1, 1.0 - j / 3.0)], Color(s0, s0, s0, q), (Vector3.UP + out * 0.4).normalized())
			was = now
	_meshes["fern"] = kit.commit()
	return _meshes["fern"]


## A low juniper-like shrub of leafy twigs.
static func bush() -> ArrayMesh:
	if _meshes.has("bush"):
		return _meshes["bush"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var kit := MeshKit.new()
	var leaf := Mats.foliage("leaves.png", Color(0.68, 0.78, 0.58), 0.05)
	for i in 15:
		var a := i * 2.4
		var t := (i + 0.5) / 15.0
		var c := Vector3(cos(a) * 0.52 * sqrt(1.0 - t * 0.8), 0.18 + 0.62 * t, sin(a) * 0.52 * sqrt(1.0 - t * 0.8))
		var n := (c - Vector3(0, 0.15, 0)).normalized()
		var side := n.cross(Vector3.UP).normalized() if absf(n.y) < 0.95 else Vector3.RIGHT
		var up := side.cross(n).rotated(n, rng.randf() * TAU)
		side = up.cross(n)
		var s := rng.randf_range(0.34, 0.48)
		var sh := lerpf(0.55, 1.15, t) * rng.randf_range(0.9, 1.1)
		kit.quad(leaf, [c - side * s - up * s, c - side * s + up * s, c + side * s + up * s, c + side * s - up * s], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], Color(sh, sh, sh, 0.6), (n + Vector3.UP * 0.4).normalized())
	_meshes["bush"] = kit.commit()
	return _meshes["bush"]


## A trunk the wind threw years ago, half sunk, with the stubs of its boughs.
static func windfall() -> ArrayMesh:
	if _meshes.has("windfall"):
		return _meshes["windfall"]
	var kit := MeshKit.new()
	var bark := Mats.textured("bark", Color(0.86, 0.84, 0.74))
	kit.tube(bark, [Vector3(-1.9, 0.16, 0), Vector3(-0.7, 0.17, 0.06), Vector3(0.8, 0.13, -0.03), Vector3(2.1, 0.06, 0.05)], [0.25, 0.22, 0.18, 0.13], 9, 0.5)
	kit.tube(Mats.textured("planks", Color(1.0, 0.80, 0.56)), [Vector3(-1.9, 0.16, 0), Vector3(-1.84, 0.16, 0)], [0.235, 0.02], 9)
	for b: Array in [[-0.9, 0.5, 0.42, 0.25], [0.1, 0.42, -0.36, 0.5], [1.0, 0.36, 0.28, 0.2]]:
		kit.tube(bark, [Vector3(b[0], 0.2, 0), Vector3(b[0] + b[3], b[1], b[2])], [0.05, 0.02], 5)
	_meshes["windfall"] = kit.commit()
	return _meshes["windfall"]


## A loose clump of small meadow flowers.
static func flowers(petal: Color) -> ArrayMesh:
	var key := "flowers%s" % petal
	if _meshes.has(key):
		return _meshes[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = petal.to_rgba32()
	var kit := MeshKit.new()
	var stem := Mats.flat(Color(0.20, 0.30, 0.10))
	var bloom := Mats.flat(petal, 0.8)
	var heart := Mats.flat(Color(0.85, 0.62, 0.15), 0.8)
	for i in 7:
		var at := Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
		var top := at + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(0.16, 0.34), rng.randf_range(-0.05, 0.05))
		kit.tube(stem, [at, top], [0.006, 0.004], 3)
		for k in 5:
			var a := TAU * k / 5.0
			var out := Vector3(cos(a), 0.35, sin(a)) * 0.042
			var side := Vector3(-sin(a), 0, cos(a)) * 0.019
			kit.quad(bloom, [top, top + out * 0.6 - side, top + out, top + out * 0.6 + side], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color.WHITE, Vector3.UP)
		kit.tube(heart, [top, top + Vector3.UP * 0.014], [0.014, 0.004], 5)
	_meshes[key] = kit.commit()
	return _meshes[key]


## One gull, wings spread along x; the shader makes it fly.
static func gull() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := [
		[Vector3(0, 0, -0.34), Vector3(0.09, 0.03, 0.05), Vector3(0, 0, 0.42)], [Vector3(0, 0, -0.34), Vector3(0, 0, 0.42), Vector3(-0.09, 0.03, 0.05)],
		[Vector3(0.05, 0.02, -0.16), Vector3(0.55, 0.05, -0.12), Vector3(0.05, 0.02, 0.14)], [Vector3(0.55, 0.05, -0.12), Vector3(0.5, 0.04, 0.08), Vector3(0.05, 0.02, 0.14)],
		[Vector3(0.55, 0.05, -0.12), Vector3(1.1, 0.0, 0.12), Vector3(0.5, 0.04, 0.08)],
	]
	for t: Array in tris.duplicate():
		if t[1].x > 0.1:
			tris.append(t.map(func(v: Vector3) -> Vector3: return Vector3(-v.x, v.y, v.z)))
	for t: Array in tris:
		for v: Vector3 in t:
			st.set_normal(Vector3.UP)
			st.set_color(Color(0.16, 0.17, 0.19) if absf(v.x) > 0.9 else Color(0.86, 0.88, 0.9))
			st.add_vertex(v)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/gull.gdshader")
	st.set_material(m)
	return st.commit()


static func multimesh(mesh: Mesh, xforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	return mi
