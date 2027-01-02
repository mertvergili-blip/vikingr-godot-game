class_name Flora

## Trees and rocks come from tools/blend_woods.py, small plants are made here;
## all are built once and shared.

## Height of the picture a far tree is, from 0.3 below the ground.
const PICTURE := [9.2, 10.2, 11.2, 8.4]

static var _meshes: Dictionary = {}
## How far off a tree becomes a picture.
static var REACH: float = 34.0 if Mats.plain else 60.0


static func _part(part: String) -> ArrayMesh:
	if not _meshes.has(part):
		var scene: Node = (load("res://assets/props/woods.glb") as PackedScene).instantiate()
		for n: Node in scene.find_children("*", "MeshInstance3D", true, false):
			var mesh: ArrayMesh = (n as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				mesh.surface_set_material(i, _dress(mesh.surface_get_material(i).resource_name, n.name))
			_meshes[String(n.name)] = mesh
		scene.free()
	return _meshes[part]


static func _dress(what: String, part: String) -> Material:
	match what:
		"needles":
			return _green(false, 0.0)
		"leaves":
			return _green(true, 0.0) if part != "bush" else Mats.foliage("birch.png", Color(0.80, 0.90, 0.72), 0.05)
		"rock":
			return Mats.textured("rock", Color(1.0, 0.97, 0.92))
	return Norse._dress(what)


static func _green(is_birch: bool, reach: float) -> ShaderMaterial:
	var file := "birch.png" if is_birch else "needles.png"
	if reach < 0.0:
		file = "far_birch.png" if is_birch else "far_fir.png"
	return Mats.foliage(file, Color(1.10, 1.08, 1.0) if is_birch else Color(1.30, 1.27, 1.08), 0.08 if is_birch else 0.06, reach)


## Kinds: 0 and 2 spruce, 1 pine, 3 birch.
static func tree_mesh(kind: int) -> ArrayMesh:
	return _part("tree%d" % kind)


## Two triangles that the shader turns to the eye.
static func _picture(kind: int) -> ArrayMesh:
	var key := "picture%d" % kind
	if not _meshes.has(key):
		var high: float = PICTURE[kind]
		var w := high * 2.0 / 7.0
		var u0 := 0.0 if kind == 3 else kind / 3.0
		var u1 := 1.0 if kind == 3 else (kind + 1) / 3.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(_green(kind == 3, -REACH))
		var p := [Vector3(-w, -0.3, 0), Vector3(-w, high - 0.3, 0), Vector3(w, high - 0.3, 0), Vector3(w, -0.3, 0)]
		var uv := [Vector2(u0, 1), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[i])
			st.set_color(Color(1, 1, 1, 1.0 if i == 1 or i == 2 else 0.0))
			st.add_vertex(p[i])
		var m := st.commit()
		m.custom_aabb = AABB(Vector3(-w, -0.3, -w), Vector3(w * 2.0, high, w * 2.0))
		_meshes[key] = m
	return _meshes[key]


## Plants a wood, sets[kind] holding where each tree stands. Full trees are
## sorted into squares that are left out whole when far; the pictures of one
## kind are all drawn in one go. Hands back what was added.
static func wood(parent: Node3D, sets: Array, square := 44.0) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	for kind in sets.size():
		if sets[kind].is_empty():
			continue
		var squares := {}
		for t: Transform3D in sets[kind]:
			var key := Vector2i((Vector2(t.origin.x, t.origin.z) / square).floor())
			if not squares.has(key):
				squares[key] = []
			squares[key].append(t)
		for key: Vector2i in squares:
			var near := multimesh(tree_mesh(kind), squares[key])
			near.material_override = _green(kind == 3, REACH)
			near.visibility_range_end = REACH + 5.0 + square * 0.72
			near.visibility_range_end_margin = 4.0
			out.append(near)
		out.append(multimesh(_picture(kind), sets[kind]))
	for mi in out:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("wood")
		parent.add_child(mi)
	Eye.open(parent)
	return out


## A boulder about a metre across; far ones have fewer faces.
static func rock(variant: int, far := false) -> ArrayMesh:
	return _part("rock%d%s" % [variant, "_far" if far else ""])


## A standing stone two metres high about its middle.
static func stone(variant: int) -> ArrayMesh:
	return _part("stone%d" % variant)


## A low flat block, such as an altar.
static func slab() -> ArrayMesh:
	return _part("slab")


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


## Dwarf birch, knee high.
static func bush() -> ArrayMesh:
	return _part("bush")


## A trunk the wind threw years ago, half sunk, with the stubs of its boughs.
static func windfall() -> ArrayMesh:
	return _part("windfall")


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
