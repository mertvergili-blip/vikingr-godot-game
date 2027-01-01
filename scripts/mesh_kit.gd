class_name MeshKit
extends RefCounted

## Small mesh builder: collects boxes, tubes and sheets per material and bakes
## them into one ArrayMesh. Triangles are wound clockwise (Godot front faces).

var _tools: Dictionary = {}


func _st(mat: Material) -> SurfaceTool:
	if not _tools.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		_tools[mat] = st
	return _tools[mat]


## Corners a, b, c, d go clockwise as seen from the visible side.
func quad(mat: Material, p: Array, uv: Array, color := Color.WHITE, normal := Vector3.ZERO) -> void:
	var st := _st(mat)
	var n: Vector3 = normal if normal != Vector3.ZERO else (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.set_color(color)
		st.add_vertex(p[i])


## grain: the box axis (0..2) that the texture's vertical direction follows.
func box(mat: Material, xf: Transform3D, size: Vector3, grain := 1, uv_scale := 0.4) -> void:
	var h := size * 0.5
	for axis in 3:
		var ua := (axis + 1) % 3
		var va := (axis + 2) % 3
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var p: Array = []
			var uv: Array = []
			for k: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var v := Vector3.ZERO
				v[axis] = h[axis] * s
				v[ua] = h[ua] * k.x
				v[va] = h[va] * k.y
				p.append(xf * v)
				var t := Vector2(v[ua], v[va]) if va == grain else Vector2(v[va], v[ua])
				uv.append(t * uv_scale + Vector2(xf.origin.x + xf.origin.z, xf.origin.y) * 0.37)
			if s < 0.0:
				p.reverse()
				uv.reverse()
			p.reverse()
			uv.reverse()
			quad(mat, p, uv, Color.WHITE, (xf.basis * n).normalized())


func beam(mat: Material, a: Vector3, b: Vector3, w: float, d := -1.0) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	box(mat, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), Vector3(w, a.distance_to(b), d if d > 0.0 else w))


## Tube through points with per-point radii.
func tube(mat: Material, pts: Array, radii: Array, sides := 8, uv_v := 0.6, color := Color.WHITE) -> void:
	var st := _st(mat)
	var rings: Array = []
	var run := 0.0
	for i in pts.size():
		var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(dir)
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		var ring: Array = []
		for s in sides + 1:
			var a := TAU * s / sides
			var n := x * cos(a) + z * sin(a)
			ring.append([pts[i] + n * radii[i], n, Vector2(float(s) / sides, run * uv_v)])
		rings.append(ring)
	for i in rings.size() - 1:
		for s in sides:
			var q := [rings[i][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i + 1][s]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[k][1])
				st.set_uv(q[k][2])
				st.set_color(color)
				st.add_vertex(q[k][0])


func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for mat: Material in _tools:
		var st: SurfaceTool = _tools[mat]
		st.index()
		st.generate_tangents()
		st.commit(mesh)
	return mesh
