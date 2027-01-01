class_name Outfit

## Dresses the bare Quaternius mannequin as a Norse villager. Everything is
## authored in the rest pose and skinned to the same bones, so clothes, beard
## and helmet follow every animation.

const DEFAULT := {
	"skin": Color(0.66, 0.46, 0.35), "tunic": Color(0.24, 0.30, 0.33), "trim": Color(0.55, 0.42, 0.22),
	"trousers": Color(0.27, 0.22, 0.17), "boots": Color(0.16, 0.11, 0.08), "hair": Color(0.42, 0.26, 0.12),
	"beard": 1.0, "long_hair": false, "helmet": false, "fur": false, "cape": Color(0, 0, 0, 0), "hood": false, "apron": false,
}

static var _cache: Dictionary = {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _b := PackedInt32Array()
var _w := PackedFloat32Array()
var _i := PackedInt32Array()
var _bone: Dictionary = {}


static func apply(model: Node, options: Dictionary) -> void:
	var mi: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var key := str(options)
	if not _cache.has(key):
		var o := DEFAULT.duplicate()
		o.merge(options, true)
		_cache[key] = Outfit.new()._build(mi, o)
	mi.mesh = _cache[key]
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, null)


func _build(mi: MeshInstance3D, o: Dictionary) -> ArrayMesh:
	var skel: Skeleton3D = mi.get_node(mi.skeleton)
	for i in mi.skin.get_bind_count():
		var bone_name := String(mi.skin.get_bind_name(i))
		if bone_name == "":
			bone_name = skel.get_bone_name(mi.skin.get_bind_bone(i))
		_bone[bone_name] = i
	_body(mi.mesh, o)
	_face(o)
	_garments(o)
	var mesh := ArrayMesh.new()
	_flush(mesh, _cloth_material())
	if o.helmet:
		_helmet()
		_flush(mesh, Mats.flat(Color(0.42, 0.43, 0.45), 0.38, 0.75))
	return mesh


func _cloth_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = Mats.tex("cloth.jpg")
	m.albedo_color = Color(1.25, 1.25, 1.25)
	m.roughness = 0.95
	m.metallic_specular = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _flush(mesh: ArrayMesh, mat: Material) -> void:
	# Wind every triangle to agree with its normals, or its lighting inverts.
	for t in range(0, _i.size(), 3):
		var o := _v[_i[t]]
		if (_v[_i[t + 2]] - o).cross(_v[_i[t + 1]] - o).dot(_n[_i[t]] + _n[_i[t + 1]] + _n[_i[t + 2]]) < 0.0:
			var swap := _i[t + 1]
			_i[t + 1] = _i[t + 2]
			_i[t + 2] = swap
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_BONES] = _b
	a[Mesh.ARRAY_WEIGHTS] = _w
	a[Mesh.ARRAY_INDEX] = _i
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	_v.clear(); _n.clear(); _c.clear(); _uv.clear(); _b.clear(); _w.clear(); _i.clear()


## Recolors the mannequin by body part, smooths its panel seams and puffs out
## the clothed areas.
func _body(src: Mesh, o: Dictionary) -> void:
	var names: Dictionary = {}
	for k: String in _bone:
		names[_bone[k]] = k
	var smooth: Dictionary = {}
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		for i in a[Mesh.ARRAY_VERTEX].size():
			var key: Vector3 = a[Mesh.ARRAY_VERTEX][i].snappedf(0.004)
			smooth[key] = smooth.get(key, Vector3.ZERO) + a[Mesh.ARRAY_NORMAL][i]
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var base := _v.size()
		var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		for i in a[Mesh.ARRAY_VERTEX].size():
			var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
			var n: Vector3 = (smooth[p.snappedf(0.004)] as Vector3).normalized()
			var best := 0
			for k in 4:
				if a[Mesh.ARRAY_WEIGHTS][i * per + k] > a[Mesh.ARRAY_WEIGHTS][i * per + best]:
					best = k
				_b.append(a[Mesh.ARRAY_BONES][i * per + k])
				_w.append(a[Mesh.ARRAY_WEIGHTS][i * per + k])
			var part := _part(names[a[Mesh.ARRAY_BONES][i * per + best]], p)
			var grow: float = {"skin": 0.0, "tunic": 0.022, "trousers": 0.018, "boots": 0.016, "trim": 0.03}[part]
			if part == "trousers" and p.y > 0.66:
				grow = -0.02
			_v.append(p + n * grow)
			_n.append(n)
			_c.append(o[part])
			_uv.append(Vector2(p.x + p.z * 0.7, p.y) * 3.0)
		for i: int in a[Mesh.ARRAY_INDEX]:
			_i.append(base + i)


func _part(bone: String, p: Vector3) -> String:
	if bone.begins_with("upperarm") or bone.begins_with("spine") or bone.begins_with("clavicle"):
		return "tunic"
	if bone.begins_with("lowerarm"):
		var x := absf(p.x)
		return "trim" if x > 0.70 else ("tunic" if x < 0.60 else "boots")
	if bone == "pelvis":
		return "tunic" if p.y > 0.95 else "trousers"
	if bone.begins_with("thigh"):
		return "trousers"
	if bone.begins_with("calf"):
		return "boots" if p.y < 0.36 else "trousers"
	if bone.begins_with("foot") or bone.begins_with("ball"):
		return "boots"
	return "skin"


func _vertex(p: Vector3, n: Vector3, c: Color, weights: Array) -> void:
	_v.append(p)
	_n.append(n)
	_c.append(c)
	_uv.append(Vector2(p.x + p.z * 0.7, p.y) * 3.0)
	for k in 4:
		_b.append(_bone[weights[k][0]] if k < weights.size() else 0)
		_w.append(weights[k][1] if k < weights.size() else 0.0)


## shape: Callable(direction) -> offset from center.
func _blob(center: Vector3, shape: Callable, color: Color, weights: Array, seg := 14, rings := 9) -> void:
	var base := _v.size()
	for r in rings + 1:
		var phi := PI * r / rings
		for s in seg + 1:
			var th := TAU * s / seg
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var jitter := 1.0 - 0.12 * absf(sin(th * 7.0 + phi * 5.0))
			_vertex(center + shape.call(d), d, Color(color.r * jitter, color.g * jitter, color.b * jitter), weights)
	for r in rings:
		for s in seg:
			var i := base + r * (seg + 1) + s
			_i.append_array([i, i + 1, i + seg + 2, i, i + seg + 2, i + seg + 1])


## Rings of points joined into a sheet; each ring is [points, weights-callable].
func _sheet(rings: Array, color: Color, hem := Color(0, 0, 0, 0)) -> void:
	var base := _v.size()
	var cols: int = rings[0].size()
	for r in rings.size():
		for s in cols:
			var p: Vector3 = rings[r][s][0]
			var dx: Vector3 = rings[r][mini(s + 1, cols - 1)][0] - rings[r][maxi(s - 1, 0)][0]
			var dy: Vector3 = rings[mini(r + 1, rings.size() - 1)][s][0] - rings[maxi(r - 1, 0)][s][0]
			var n: Vector3 = dx.cross(dy).normalized()
			if n.dot(Vector3(p.x, 0, p.z)) < 0.0:
				n = -n
			_vertex(p, n, hem if hem.a > 0.0 and r >= rings.size() - 2 else color, rings[r][s][1])
	for r in rings.size() - 1:
		for s in cols - 1:
			var i := base + r * cols + s
			_i.append_array([i, i + 1, i + cols + 1, i, i + cols + 1, i + cols])


func _face(o: Dictionary) -> void:
	var head := [["Head", 1.0]]
	var hair: Color = o.hair
	for s: float in [-1.0, 1.0]:
		_blob(Vector3(s * 0.034, 1.705, 0.083), func(d: Vector3) -> Vector3: return d * Vector3(0.017, 0.011, 0.012), Color(0.9, 0.88, 0.84), head, 8, 6)
		_blob(Vector3(s * 0.034, 1.705, 0.0925), func(d: Vector3) -> Vector3: return d * 0.0062, Color(0.06, 0.09, 0.12), head, 6, 5)
		_blob(Vector3(s * 0.036, 1.728, 0.088), func(d: Vector3) -> Vector3: return d * Vector3(0.026, 0.0065, 0.012), hair * 0.8, head, 8, 5)
		_blob(Vector3(s * 0.088, 1.69, 0.0), func(d: Vector3) -> Vector3: return d * Vector3(0.012, 0.03, 0.02), o.skin, head, 7, 6)
	_blob(Vector3(0, 1.682, 0.098), func(d: Vector3) -> Vector3: return d * Vector3(0.015 + 0.006 * maxf(-d.y, 0.0), 0.03, 0.022), o.skin * 0.97, head, 8, 7)
	_blob(Vector3(0, 1.632, 0.09), func(d: Vector3) -> Vector3: return d * Vector3(0.026, 0.007, 0.01), Color(0.5, 0.27, 0.22), head, 8, 5)
	if o.beard > 0.0:
		var b: float = o.beard
		_blob(Vector3(0, 1.615, 0.055), func(d: Vector3) -> Vector3:
			var v := d * Vector3(0.082, 0.05, 0.062)
			if d.y < 0.0:
				v.y *= 1.0 + 1.7 * b
				v.x *= 1.0 + d.y * 0.45
			elif absf(d.x) < 0.55 and d.z > 0.0:
				v.y *= 0.15
			return v, hair, head, 16, 10)
		for s: float in [-1.0, 1.0]:
			_blob(Vector3(s * 0.022, 1.648, 0.096), func(d: Vector3) -> Vector3: return d * Vector3(0.03, 0.011, 0.014) + Vector3(0, -absf(d.x * s + 1.0) * 0.006, 0), hair, head, 8, 5)
	if not o.hood:
		_blob(Vector3(0, 1.735, -0.012), func(d: Vector3) -> Vector3:
			var v := d * Vector3(0.106, 0.118, 0.125)
			if d.y < 0.35:
				v.z = minf(v.z, 0.035)
			if d.y < 0.0:
				v.y *= 1.25
			return v, hair, head, 16, 12)
	if o.long_hair:
		_blob(Vector3(0, 1.57, -0.085), func(d: Vector3) -> Vector3: return d * Vector3(0.095, 0.2, 0.045), hair, [["Head", 0.55], ["neck_01", 0.25], ["spine_03", 0.2]], 12, 9)


func _garments(o: Dictionary) -> void:
	# Tunic skirt: follows pelvis at the top, each thigh towards the hem.
	var rows: Array = []
	for t: float in [0.0, 0.2, 0.4, 0.6, 0.8, 0.94, 0.95, 1.0]:
		var row: Array = []
		for s in 21:
			var a := TAU * s / 20
			var fold := 1.0 + 0.05 * t * sin(a * 7.0)
			var p := Vector3(cos(a) * lerpf(0.162, 0.232, t) * fold, lerpf(1.02, 0.60, t), sin(a) * lerpf(0.145, 0.215, t) * fold)
			var leg := minf(t * 1.5, 0.85)
			var side := smoothstep(-0.09, 0.09, p.x)
			row.append([p, [["pelvis", 1.0 - leg], ["thigh_l", leg * side], ["thigh_r", leg * (1.0 - side)]]])
		rows.append(row)
	_sheet(rows, o.tunic, o.trim)
	var belt: Array = []
	for r in 2:
		var row: Array = []
		for s in 21:
			var a := TAU * s / 20
			row.append([Vector3(cos(a) * 0.172, 1.035 - r * 0.05, sin(a) * 0.15), [["pelvis", 0.6], ["spine_01", 0.4]]])
		belt.append(row)
	_sheet(belt, o.boots * 0.9)
	_blob(Vector3(0, 1.01, 0.152), func(d: Vector3) -> Vector3: return d * Vector3(0.03, 0.028, 0.012), Color(0.72, 0.56, 0.25), [["pelvis", 0.6], ["spine_01", 0.4]], 8, 6)
	var collar := [["spine_03", 0.6], ["neck_01", 0.4]]
	_blob(Vector3(0, 1.5, -0.02), func(d: Vector3) -> Vector3: return d * Vector3(0.105, 0.03, 0.1), o.trim, collar, 12, 6)
	if o.apron:
		var rs: Array = []
		for r in 6:
			var t := r / 5.0
			var row: Array = []
			for s in 7:
				var u := s / 6.0 - 0.5
				var w := [["spine_02", 1.0 - t], ["pelvis", t]] if t < 0.55 else [["pelvis", 0.6], ["thigh_l", 0.2], ["thigh_r", 0.2]]
				row.append([Vector3(u * lerpf(0.2, 0.34, t), lerpf(1.36, 0.58, t), lerpf(0.165, 0.215, t) - u * u * 0.2), w])
			rs.append(row)
		_sheet(rs, Color(0.25, 0.15, 0.09))
	if o.fur:
		for k in 15:
			var a := lerpf(-2.5, 2.5, k / 14.0)
			var p := Vector3(sin(a) * 0.185, 1.49 - absf(sin(a)) * 0.015, -cos(a) * 0.115 - 0.01)
			_blob(p, func(d: Vector3) -> Vector3: return d * Vector3(0.062, 0.05, 0.062) * (1.0 + 0.2 * sin(d.x * 20.0 + d.y * 17.0)), Color(0.36, 0.30, 0.24), [["spine_03", 0.65], ["clavicle_l" if p.x > 0 else "clavicle_r", 0.35]], 9, 7)
	if o.cape.a > 0.0:
		var rs: Array = []
		for r in 9:
			var t := r / 8.0
			var row: Array = []
			for s in 13:
				var u := s / 12.0 * 2.0 - 1.0
				var wide := lerpf(0.19, 0.33, t)
				var p := Vector3(u * wide, lerpf(1.49, 0.42, t), -0.15 - 0.09 * t + u * u * 0.09 + 0.018 * t * sin(u * 11.0))
				var w := [["spine_03", 1.0]] if t < 0.3 else ([["spine_02", 0.5], ["pelvis", 0.5]] if t < 0.55 else [["pelvis", 0.64], ["thigh_l", 0.18], ["thigh_r", 0.18]])
				row.append([p, w])
			rs.append(row)
		_sheet(rs, o.cape, o.trim)
	if o.hood:
		_blob(Vector3(0, 1.715, -0.02), func(d: Vector3) -> Vector3:
			var v := d * Vector3(0.125, 0.145, 0.14)
			if d.z > 0.25:
				v.z = 0.045 + d.z * 0.02
				if d.y < 0.62:
					v *= Vector3(1.05, 1.0, 1.0)
			return v, o.cape if o.cape.a > 0.0 else o.tunic, [["Head", 1.0]], 18, 12)


func _helmet() -> void:
	var head := [["Head", 1.0]]
	_blob(Vector3(0, 1.755, -0.004), func(d: Vector3) -> Vector3:
		var v := d * Vector3(0.118, 0.125, 0.135)
		v.y = maxf(v.y, -0.012)
		return v, Color.WHITE, head, 18, 12)
	_blob(Vector3(0, 1.752, -0.004), func(d: Vector3) -> Vector3: return d * Vector3(0.126, 0.014, 0.143), Color.WHITE, head, 18, 6)
	_blob(Vector3(0, 1.715, 0.128), func(d: Vector3) -> Vector3: return d * Vector3(0.011, 0.05, 0.007), Color.WHITE, head, 8, 6)
	_blob(Vector3(0, 1.79, 0.0), func(d: Vector3) -> Vector3: return d * Vector3(0.012, 0.1, 0.14), Color.WHITE, head, 12, 8)
