class_name Outfit

## Builds a whole villager over the Quaternius skeleton: a sculpted head, bare
## hands, sewn clothes and hair. Everything is laid out in the rest pose and
## takes its bone weights from the mannequin underneath, so it follows every
## animation. Three surfaces: skin, garments, hair.

const DEFAULT := {
	"skin": Color(0.80, 0.60, 0.49), "tunic": Color(0.24, 0.30, 0.33), "trim": Color(0.55, 0.42, 0.22),
	"trousers": Color(0.27, 0.22, 0.17), "boots": Color(0.20, 0.13, 0.085), "hair": Color(0.42, 0.26, 0.12),
	"beard": 1.0, "long_hair": false, "helmet": false, "fur": false, "cape": Color(0, 0, 0, 0), "hood": false, "apron": false,
	"woman": false, "child": false, "years": 30,
	# armor: 0 cloth, 1 quilted leather, 2 mail on the shoulders as well.
	"armor": 0, "leather": Color(0.43, 0.27, 0.16),
	# crest: shaved sides, the top tied back. braid: rings in the beard.
	"crest": false, "braid": false,
	# pelt: a whole bear hide for a cloak. tattoo: "claw" or "knot" beside the eye and over the ear.
	"pelt": false, "tattoo": "", "marked": false,
}
const WOOL := 0.0
const BAND := 1.0
const LEATHER := 2.0
const STEEL := 3.0
const WRAP := 4.0
const BRASS := 5.0
const QUILT := 6.0
const MAIL := 7.0
const PELT := 8.0
const GOLD := Color(0.80, 0.60, 0.28)
const FUR := Color(0.37, 0.28, 0.21)

static var _cache: Dictionary = {}
static var _cells: Dictionary = {}
static var _known: Dictionary = {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _b := PackedInt32Array()
var _w := PackedFloat32Array()
var _i := PackedInt32Array()
var _t := PackedFloat32Array()
var _bone: Dictionary = {}
var _rng := RandomNumberGenerator.new()


static func apply(model: Node, options: Dictionary) -> MeshInstance3D:
	return _put(model.find_children("*", "MeshInstance3D", true, false)[0], options)


## Only the cloak or the bear's hide, to go over a body from Cast.
static func cover(mi: MeshInstance3D, options: Dictionary) -> void:
	var o := {"over": true}
	for k: String in ["pelt", "cape", "trim"]:
		if options.has(k):
			o[k] = options[k]
	_put(mi, o)


static func _put(mi: MeshInstance3D, options: Dictionary) -> MeshInstance3D:
	var key := str(options) + str(Mats.plain)
	if not _cache.has(key):
		var o := DEFAULT.duplicate()
		o.merge(options, true)
		_cache[key] = Outfit.new()._build(mi, o)
	mi.mesh = _cache[key]
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, mi.mesh.surface_get_material(i).duplicate())
	return mi


func _build(mi: MeshInstance3D, o: Dictionary) -> ArrayMesh:
	var skel: Skeleton3D = mi.get_node(mi.skeleton)
	var names: Dictionary = {}
	for i in mi.skin.get_bind_count():
		var bone_name := String(mi.skin.get_bind_name(i))
		if bone_name == "":
			bone_name = skel.get_bone_name(mi.skin.get_bind_bone(i))
		_bone[bone_name] = i
		names[i] = bone_name
	_rng.seed = hash(str(o))
	if _cells.is_empty():
		_learn(mi.mesh)
	var mesh := ArrayMesh.new()
	if o.has("over"):
		if o.cape.a > 0.0 and not o.pelt:
			_cape(o)
			_flush(mesh, _shader("garment"))
		if o.pelt:
			_bearskin()
			# The body underneath already wears a thick fur collar.
			for i in _v.size():
				var up := smoothstep(0.95, 1.35, _v[i].y)
				_v[i].x *= 1.0 + 0.17 * up
				_v[i].z = -0.03 + (_v[i].z + 0.03) * (1.0 + 0.32 * up)
				_v[i].y += 0.025 * up
			_flush(mesh, _shader("hair"))
		return mesh
	var sculpt := Sculpt.of(o)
	_body(mi.mesh, names, o, "skin")
	_head(sculpt, o)
	_flush(mesh, _shader("skin"))
	_body(mi.mesh, names, o, "boots")
	_clothes(o)
	_extras(sculpt, o)
	if o.fur and not o.pelt:
		_mantle()
	_flush(mesh, _shader("garment"))
	_hair(sculpt, o)
	if o.pelt:
		_bearskin()
	elif o.fur:
		_fur()
	if _v.size() > 0:
		_flush(mesh, _shader("hair"))
	return mesh


static func _shader(file: String) -> ShaderMaterial:
	var key := "person_" + file
	if not Mats._cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/%s.gdshader" % file)
		if file == "garment":
			m.set_shader_parameter("weave", Mats.tex("cloth.jpg"))
			m.set_shader_parameter("pelt", Mats.tex("fur.jpg"))
			m.set_shader_parameter("noise_tex", Mats.tex("noise.jpg"))
			m.set_shader_parameter("fine", not Mats.plain)
		elif file == "hair":
			m.set_shader_parameter("strands", Mats.tex("strands.png"))
		Mats._cache[key] = m
	return Mats._cache[key]


func _flush(mesh: ArrayMesh, mat: Material) -> void:
	# Wind every triangle to agree with its normals, or its lighting inverts.
	for t in range(0, _i.size(), 3):
		var o := _v[_i[t]]
		if (_v[_i[t + 2]] - o).cross(_v[_i[t + 1]] - o).dot(_n[_i[t]] + _n[_i[t + 1]] + _n[_i[t + 2]]) < 0.0:
			var swap := _i[t + 1]
			_i[t + 1] = _i[t + 2]
			_i[t + 2] = swap
	# The tangent carries "up" through every pose, for lips and eyelids.
	_t.resize(_v.size() * 4)
	for i in _v.size():
		_t[i * 4 + 1] = 1.0
		_t[i * 4 + 3] = 1.0
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TANGENT] = _t
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_BONES] = _b
	a[Mesh.ARRAY_WEIGHTS] = _w
	a[Mesh.ARRAY_INDEX] = _i
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	_v.clear(); _n.clear(); _c.clear(); _uv.clear(); _uv2.clear(); _b.clear(); _w.clear(); _i.clear(); _t.clear()


# --- weights -----------------------------------------------------------------

## Sorts the mannequin's vertices into small cells to look weights up by place.
func _learn(src: Mesh) -> void:
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		for i in a[Mesh.ARRAY_VERTEX].size():
			var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
			var cell := Vector3i((p / 0.05).floor())
			if not _cells.has(cell):
				_cells[cell] = []
			var w: Array = []
			for k in 4:
				w.append([a[Mesh.ARRAY_BONES][i * per + k], a[Mesh.ARRAY_WEIGHTS][i * per + k]])
			_cells[cell].append([p, w])


## Blend of the weights found around a point: bone index and share, four at most.
func _near(p: Vector3) -> Array:
	var key := p.snappedf(0.002)
	if _known.has(key):
		return _known[key]
	var sum: Dictionary = {}
	var cell := Vector3i((p / 0.05).floor())
	for reach in [1, 2, 4]:
		for x in range(-reach, reach + 1):
			for y in range(-reach, reach + 1):
				for z in range(-reach, reach + 1):
					for e: Array in _cells.get(cell + Vector3i(x, y, z), []):
						var d := p.distance_squared_to(e[0])
						var f := 1.0 / (d * d + 0.0000008)
						for k: Array in e[1]:
							if k[1] > 0.0:
								sum[k[0]] = sum.get(k[0], 0.0) + f * k[1]
		if not sum.is_empty():
			break
	var list: Array = []
	for b: int in sum:
		list.append([b, sum[b]])
	list.sort_custom(func(l: Array, r: Array) -> bool: return l[1] > r[1])
	list = list.slice(0, 4)
	var total := 0.0
	for k: Array in list:
		total += k[1]
	for k: Array in list:
		k[1] /= total
	_known[key] = list
	return list


func _named(w: Array) -> Array:
	return w.map(func(k: Array) -> Array: return [_bone[k[0]], k[1]])


func _vertex(p: Vector3, n: Vector3, c: Color, w: Array, uv := Vector2.ZERO, uv2 := Vector2.ZERO) -> void:
	_v.append(p)
	_n.append(n)
	_c.append(c)
	_uv.append(uv)
	_uv2.append(uv2)
	for k in 4:
		_b.append(w[k][0] if k < w.size() else 0)
		_w.append(w[k][1] if k < w.size() else 0.0)


# --- shapes ------------------------------------------------------------------

## A grid of [point, color, weights, uv, uv2]; `closed` joins its two sides.
func _grid(rows: Array, closed: bool) -> void:
	var base := _v.size()
	var cols: int = rows[0].size()
	for r in rows.size():
		for s in cols:
			var left: int = s - 1 if s > 0 else (cols - 2 if closed else 0)
			var right: int = s + 1 if s < cols - 1 else (1 if closed else cols - 1)
			var dx: Vector3 = rows[r][right][0] - rows[r][left][0]
			var dy: Vector3 = rows[mini(r + 1, rows.size() - 1)][s][0] - rows[maxi(r - 1, 0)][s][0]
			var n := dx.cross(dy)
			if n.length_squared() < 1e-14:
				n = Vector3.UP * (1.0 if r > 0 else -1.0)
			var q: Array = rows[r][s]
			_vertex(q[0], n.normalized(), q[1], q[2], q[3], q[4])
	# Normals must point away from the middle of the grid.
	var mid := Vector3.ZERO
	for i in range(base, _v.size()):
		mid += _v[i]
	mid /= _v.size() - base
	var vote := 0.0
	for i in range(base, _v.size()):
		vote += _n[i].dot(_v[i] - mid)
	if vote < 0.0:
		for i in range(base, _v.size()):
			_n[i] = -_n[i]
	for r in rows.size() - 1:
		for s in cols - 1:
			var i := base + r * cols + s
			_i.append_array([i, i + 1, i + cols + 1, i, i + cols + 1, i + cols])


## Tube through rings of [center, radius across, radius front, radius back].
## `axis` is the plane of the rings: "y" for body and legs, "x" for sleeves.
func _tube(rings: Array, color: Color, kind: float, axis := "y", folds := 0.0, seg := 18, fixed: Array = []) -> void:
	var rows: Array = []
	var along := 0.0
	var total := 0.0
	for r in range(1, rings.size()):
		total += rings[r][0].distance_to(rings[r - 1][0])
	for r in rings.size():
		if r > 0:
			along += rings[r][0].distance_to(rings[r - 1][0])
		var row: Array = []
		var c: Vector3 = rings[r][0]
		for s in seg + 1:
			var a := TAU * s / seg
			var wrinkle := 1.0 + folds * sin(a * 3.0 + r * 2.1) * (0.5 + 0.5 * sin(r * 1.7 + a))
			var side: float = sin(a) * rings[r][1] * wrinkle
			var deep: float = cos(a) * (rings[r][2] if cos(a) > 0.0 else rings[r][3]) * wrinkle
			var p := c + (Vector3(side, 0, deep) if axis == "y" else Vector3(0, side, deep))
			var round: float = a / TAU * (rings[r][1] + rings[r][2]) * PI
			var uv := Vector2(round * 4.0, along * 4.0)
			if kind == BAND or kind == LEATHER:
				uv.y = along / maxf(total, 0.001)
			row.append([p, color, fixed if not fixed.is_empty() else _near(p), uv, Vector2(0, kind)])
		rows.append(row)
	_grid(rows, true)


## shape: Callable(direction) -> offset from center.
func _blob(center: Vector3, shape: Callable, color: Color, w: Array, uv2 := Vector2.ZERO, seg := 12, rings := 8) -> void:
	var rows: Array = []
	for r in rings + 1:
		var phi := PI * r / rings
		var row: Array = []
		for s in seg + 1:
			var th := TAU * s / seg
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			row.append([center + shape.call(d), color, w, Vector2(th / TAU, phi / PI) if uv2.y > 0.0 else Vector2.ZERO, uv2])
		rows.append(row)
	_grid(rows, true)


## Strip of strands through `path`; each normal says which way it faces.
func _lock(path: Array, normals: Array, width: float, color: Color, weights: Array, loose := 0.0, half := 0, tips := 1.0) -> void:
	var base := _v.size()
	var shade := _rng.randf_range(0.82, 1.14)
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var along: Vector3 = path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var n: Vector3 = normals[i]
		var side := along.cross(n).normalized() * width * 0.5 * lerpf(1.0, minf(tips, 1.0), t)
		var w: Array = weights[i] if weights.size() > 1 else weights[0]
		var lit := shade if tips == 1.0 else shade * lerpf(0.90, 1.04, t)
		var c := Color(color.r * lit, color.g * lit, color.b * lit)
		for k in 2:
			_vertex(path[i] + side * (k * 2 - 1), n, c, w, Vector2(half * 0.5 + 0.02 + k * 0.46, t), Vector2(loose * t, 0))
	for i in path.size() - 1:
		var q := base + i * 2
		_i.append_array([q, q + 1, q + 3, q, q + 3, q + 2])


# --- bare skin ---------------------------------------------------------------

## Hands for the skin, feet for the shoes; the rest of the mannequin is gone.
func _body(src: Mesh, names: Dictionary, o: Dictionary, part: String) -> void:
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		var keep: Dictionary = {}
		var merged: Dictionary = {}
		for i in a[Mesh.ARRAY_VERTEX].size():
			var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
			var best := 0
			var w: Array = []
			for k in 4:
				w.append([a[Mesh.ARRAY_BONES][i * per + k], a[Mesh.ARRAY_WEIGHTS][i * per + k]])
				if w[k][1] > w[best][1]:
					best = k
			var bone: String = names[w[best][0]]
			var foot := p.y < 0.17 and (bone.begins_with("foot") or bone.begins_with("ball") or bone.begins_with("calf"))
			var hand := absf(p.x) > 0.685
			if not (hand if part == "skin" else foot):
				continue
			# The mannequin is far finer than it needs to be: join close points.
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][i]
			var spot := p.snappedf(0.009 if Mats.plain else 0.0065)
			if merged.has(spot):
				keep[i] = merged[spot]
				_n[keep[i]] += n
				continue
			keep[i] = _v.size()
			merged[spot] = _v.size()
			if part == "skin":
				var knuckle := smoothstep(0.80, 0.90, absf(p.x))
				_vertex(p, n, (o.skin as Color).lerp(Color(0.66, 0.36, 0.28), 0.10 + 0.14 * knuckle), w)
			else:
				_vertex(p + n * 0.011, n, o.boots, w, Vector2((p.x + p.z) * 4.0, p.y * 4.0), Vector2(0, LEATHER))
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			if keep.has(idx[t]) and keep.has(idx[t + 1]) and keep.has(idx[t + 2]):
				var q := [keep[idx[t]], keep[idx[t + 1]], keep[idx[t + 2]]]
				if q[0] != q[1] and q[1] != q[2] and q[0] != q[2]:
					_i.append_array(q)
		for i: int in merged.values():
			_n[i] = _n[i].normalized()


func _head(s: Sculpt, o: Dictionary) -> void:
	var w := _named([["Head", 1.0]])
	var skin: Color = o.skin
	if o.years > 55 or s.woman:
		skin = skin.lerp(Color(0.88, 0.71, 0.62), 0.35)
	var cols := 30 if Mats.plain else 48
	var tall := 30 if Mats.plain else 46
	var rows: Array = []
	for r in tall + 1:
		var q := float(r) / tall
		# Most rows go to the face, few to the scalp.
		var y := lerpf(-0.118, 0.050, q / 0.80) if q < 0.80 else lerpf(0.050, 0.128, sin((q - 0.80) / 0.20 * PI * 0.5))
		var row: Array = []
		for k in cols + 1:
			var u := k * 2.0 / cols - 1.0
			var turn := signf(u) * pow(absf(u), 1.55) * PI
			var p := s.at(turn, y)
			var x := absf(p.x)
			var c := skin
			var jaw := 0.0
			var smile := 0.0
			if cos(turn) > 0.0:
				# Blood shows at the cheeks, nose and lids; lips are darker.
				c = c.lerp(Color(0.80, 0.42, 0.34), 0.26 * Sculpt._g(x, y, 0.044, -0.018, 0.022, 0.016) + 0.24 * Sculpt._g(x, y, 0.0, -0.026, 0.014, 0.014))
				c = c.lerp(Color(0.50, 0.30, 0.25), 0.34 * Sculpt._g(x, y, 0.029, 0.010, 0.020, 0.014))
				c = c.lerp(Color(0.74, 0.38, 0.33) if s.woman else Color(0.66, 0.40, 0.33), 0.70 * clampf(Sculpt._g(x, y, 0.0, -0.0565, 0.0235, 0.0095) * 1.6 - 0.35, 0.0, 1.0))
				c = c.lerp(Color(0.20, 0.08, 0.07), 0.80 * Sculpt._g(x, y, 0.0, -0.0565, 0.0235, 0.0022))
				c = c.lerp(Color(0.25, 0.12, 0.10), 0.8 * Sculpt._g(x, y, 0.0075, -0.0365, 0.0042, 0.0026))
				jaw = smoothstep(-0.0555, -0.0605, y) * (1.0 - smoothstep(0.040, 0.062, x))
				smile = Sculpt._g(x, y, 0.025, -0.055, 0.016, 0.012)
			# Under the chin and behind the ears the light runs out.
			c = c * lerpf(0.62, 1.0, smoothstep(-0.118, -0.088, y))
			if o.beard > 0.0 and absf(turn) < 1.5:
				var cheek := lerpf(-0.072, -0.030, smoothstep(0.35, 1.2, absf(turn)))
				var hide := smoothstep(cheek + 0.012, cheek - 0.006, y) * (1.0 - Sculpt._g(x, y, 0.0, -0.058, 0.020, 0.010))
				c = c.lerp((o.hair as Color) * 0.62, hide * 0.85)
			if not o.hood:
				var line := Sculpt.hairline(turn) + 0.003 * sin(turn * 23.0)
				c = c.lerp((o.hair as Color) * 0.80, smoothstep(line - 0.008, line + 0.010, y) * (0.92 if not o.crest else lerpf(0.42, 0.92, smoothstep(0.060, 0.050, x) * smoothstep(0.045, 0.075, y))))
			c.a = 1.0
			row.append([Sculpt.CENTER + p, c, w, Vector2(jaw, smile), Vector2.ZERO])
		rows.append(row)
	_grid(rows, true)
	if o.tattoo != "":
		_tattoo(s, o.tattoo, skin, w)
	if o.marked:
		_tattoo(s, "blood", skin, w)
	# Neck, buried in the collar below and the skull above.
	var shade := skin * 0.80
	shade.a = 1.0
	var neck: Array = []
	for ring: Array in [[1.495, -0.050, 0.074, 0.3], [1.535, -0.040, 0.060, 0.15], [1.575, -0.030, 0.056, 0.0], [1.625, -0.022, 0.056, -0.5], [1.66, -0.02, 0.05, -1.0]]:
		var bind: Array = [["neck_01", 1.0 - absf(ring[3])], ["spine_03" if ring[3] > 0.0 else "Head", absf(ring[3])]]
		var row: Array = []
		for k in 17:
			var a := TAU * k / 16
			row.append([Vector3(sin(a) * ring[2], ring[0], ring[1] + cos(a) * ring[2] * 1.05), shade, _named(bind), Vector2.ZERO, Vector2.ZERO])
		neck.append(row)
	_grid(neck, true)
	var iris := fposmod(float(hash(o.tunic.to_html())) * 0.000137, 1.0)
	for side: float in [-1.0, 1.0]:
		var at := Sculpt.CENTER + Sculpt.EYE * Vector3(side, 1, 1)
		var rows2: Array = []
		for r in 9:
			var phi := PI * 0.62 * r / 8.0
			var row: Array = []
			for k in 15:
				var th := TAU * k / 14
				var d := Vector3(sin(phi) * cos(th), sin(phi) * sin(th), cos(phi))
				row.append([at + d * Sculpt.EYE_R, skin * 0.93, w, Vector2(d.x * side, d.y), Vector2(iris, 1.0)])
			rows2.append(row)
		_grid(rows2, true)
		if not o.hood:
			_blob(Sculpt.CENTER + Vector3(side * 0.0765, -0.004, -0.008), func(d: Vector3) -> Vector3:
				var v := d * Vector3(0.010, 0.030 * (1.0 if d.y > 0.0 else 0.85), 0.018 * (1.0 + 0.25 * d.y))
				v.z -= v.y * 0.25
				# The shell is hollow towards the front.
				if d.x * side > 0.0:
					v.x -= side * 0.0075 * exp(-(d.y * d.y * 5.0 + pow(d.z - 0.15, 2.0) * 5.0))
				return v + Vector3(side * 0.004, 0, 0), skin.lerp(Color(0.72, 0.34, 0.27), 0.22), w, Vector2.ZERO, 14, 10)


## Soot pricked under the skin: blue-black lines that follow the face.
func _tattoo(s: Sculpt, kind: String, skin: Color, w: Array) -> void:
	var soot := skin.lerp(Color(0.10, 0.13, 0.17), 0.80)
	soot.a = 1.0
	var lines: Array = []
	if kind == "blood":
		# Sprinkled from the twig at an offering: three strokes down the other side.
		soot = Color(0.30, 0.02, 0.015)
		for i in 3:
			var line: Array = []
			for k in 7:
				var q := k / 6.0
				line.append([-0.48 - i * 0.16 - 0.03 * sin(q * 4.0), lerpf(0.052 - i * 0.007, -0.012 - i * 0.010, q), 0.0026 * (1.0 - q * 0.6)])
			lines.append(line)
	elif kind == "claw":
		# Four claws of a bear, from the brow past the eye to the cheek.
		for i in 4:
			var line: Array = []
			for k in 9:
				var q := k / 8.0
				line.append([0.66 + i * 0.17 + 0.16 * q - 0.10 * sin(q * PI), lerpf(0.050 - i * 0.004, -0.030 + i * 0.007, q), 0.0023 * sin((q * 0.85 + 0.12) * PI)])
			lines.append(line)
	else:
		# Two strands that never end, over the brow and back along the temple.
		for i in 2:
			for side: float in [-1.0, 1.0]:
				var line: Array = []
				for k in 25:
					var q := k / 24.0
					line.append([side * lerpf(0.10, 1.35, q), lerpf(0.043, 0.030, q) + sin(q * 15.0 + i * PI) * 0.0065, 0.0013])
				lines.append(line)
	for line: Array in lines:
		var rows: Array = []
		for k in line.size():
			var here: Vector3 = s.at(line[k][0], line[k][1])
			var next: Vector3 = s.at(line[mini(k + 1, line.size() - 1)][0], line[mini(k + 1, line.size() - 1)][1])
			var last: Vector3 = s.at(line[maxi(k - 1, 0)][0], line[maxi(k - 1, 0)][1])
			var out := (here * Vector3(1, 0.3, 1)).normalized()
			var across := (next - last).cross(out).normalized() * float(line[k][2])
			var row: Array = []
			for c: float in [-1.0, 1.0]:
				row.append([Sculpt.CENTER + here + across * c + out * 0.0011, soot, w, Vector2.ZERO, Vector2.ZERO])
			rows.append(row)
		_grid(rows, true)


# --- clothes -----------------------------------------------------------------

func _clothes(o: Dictionary) -> void:
	var wool: Color = o.tunic
	var bust := 0.014 if o.woman or (o.long_hair and o.beard <= 0.0) else 0.0
	# Bloused over the belt, close at the neck.
	_tube([
		[Vector3(0, 1.020, 0), 0.150, 0.124, 0.120], [Vector3(0, 1.050, 0), 0.160, 0.140, 0.124],
		[Vector3(0, 1.085, 0), 0.163, 0.150, 0.122], [Vector3(0, 1.140, 0), 0.158, 0.146, 0.114],
		[Vector3(0, 1.210, 0), 0.160, 0.142, 0.120], [Vector3(0, 1.290, 0), 0.176, 0.143 + bust, 0.146],
		[Vector3(0, 1.360, 0), 0.187, 0.140 + bust, 0.168], [Vector3(0, 1.420, 0), 0.190, 0.126, 0.176],
		[Vector3(0, 1.470, 0), 0.178, 0.104, 0.174], [Vector3(0, 1.505, -0.012), 0.150, 0.074, 0.146],
		[Vector3(0, 1.528, -0.025), 0.112, 0.062, 0.110], [Vector3(0, 1.540, -0.032), 0.083, 0.064, 0.080]], wool, WOOL, "y", 0.035, 28)
	_tube([[Vector3(0, 1.520, -0.027), 0.104, 0.078, 0.100], [Vector3(0, 1.538, -0.031), 0.088, 0.074, 0.084], [Vector3(0, 1.556, -0.034), 0.074, 0.070, 0.069], [Vector3(0, 1.550, -0.034), 0.066, 0.060, 0.060]], o.trim, BAND, "y", 0.0, 24)
	# Opening down the chest with a woven edge.
	var slit: Array = []
	for r in 5:
		var t := r / 4.0
		var row: Array = []
		for k in 3:
			var p := Vector3((k - 1) * 0.013, lerpf(1.535, 1.395, t), lerpf(0.046, 0.139 + bust, pow(t, 0.55)) + 0.005)
			row.append([p, o.trim, _near(p), Vector2(t * 0.55, k * 0.5), Vector2(0, BAND)])
		slit.append(row)
	_grid(slit, false)
	for side: float in [-1.0, 1.0]:
		var sleeve: Array = []
		for q: Array in [[0.115, 0.066], [0.165, 0.083], [0.215, 0.084], [0.27, 0.078], [0.33, 0.074], [0.39, 0.070], [0.44, 0.066], [0.48, 0.069], [0.53, 0.071], [0.575, 0.067], [0.60, 0.056]]:
			sleeve.append([Vector3(side * q[0], 1.444 + 0.006 * smoothstep(0.25, 0.14, q[0]), -0.068), q[1], q[1] * 0.98, q[1] * 1.02])
		_tube(sleeve, wool, WOOL, "x", 0.07, 16)
		_tube([[Vector3(side * 0.580, 1.436, -0.066), 0.058, 0.058, 0.056], [Vector3(side * 0.64, 1.434, -0.058), 0.051, 0.050, 0.050], [Vector3(side * 0.705, 1.431, -0.054), 0.044, 0.044, 0.046], [Vector3(side * 0.712, 1.431, -0.054), 0.036, 0.036, 0.038]], o.boots * 1.25, LEATHER, "x", 0.0, 14)
		_tube([[Vector3(side * 0.560, 1.437, -0.067), 0.071, 0.070, 0.070], [Vector3(side * 0.592, 1.437, -0.066), 0.068, 0.067, 0.067]], o.trim, BAND, "x", 0.0, 16)
		var x := side * 0.090
		_tube([[Vector3(side * 0.082, 0.985, -0.005), 0.080, 0.108, 0.108], [Vector3(side * 0.086, 0.90, -0.002), 0.086, 0.100, 0.104], [Vector3(x, 0.80, 0.004), 0.084, 0.090, 0.094], [Vector3(x, 0.70, 0.006), 0.079, 0.084, 0.086], [Vector3(x, 0.61, 0.008), 0.073, 0.078, 0.076], [Vector3(x, 0.54, 0.004), 0.070, 0.076, 0.070], [Vector3(x, 0.48, -0.010), 0.069, 0.072, 0.072], [Vector3(x, 0.43, -0.024), 0.070, 0.070, 0.074], [Vector3(x, 0.40, -0.032), 0.058, 0.058, 0.062]], o.trousers, WOOL, "y", 0.07, 16)
		_tube([[Vector3(x, 0.425, -0.030), 0.060, 0.060, 0.064], [Vector3(x, 0.36, -0.044), 0.061, 0.058, 0.072], [Vector3(x, 0.29, -0.047), 0.058, 0.055, 0.070], [Vector3(x, 0.22, -0.046), 0.052, 0.052, 0.058], [Vector3(x, 0.15, -0.042), 0.047, 0.050, 0.050], [Vector3(x, 0.115, -0.040), 0.047, 0.056, 0.050]], (o.trousers as Color).lerp(Color(0.62, 0.55, 0.43), 0.55), WRAP, "y", 0.0, 14)
		_tube([[Vector3(x, 0.170, -0.042), 0.057, 0.060, 0.060], [Vector3(x, 0.135, -0.040), 0.055, 0.060, 0.058], [Vector3(x, 0.095, -0.036), 0.055, 0.072, 0.058]], o.boots, LEATHER, "y", 0.0, 14)
	# Skirt: follows the hips at the top and each thigh towards the hem.
	var long := 0.50 if bust > 0.0 else 0.60
	var skirt: Array = []
	var hem: Array = [[], []]
	for t: float in [0.0, 0.12, 0.25, 0.4, 0.55, 0.7, 0.85, 0.93, 1.0]:
		var row: Array = []
		for k in 37:
			var a := TAU * k / 36
			var fold := 1.0 + (0.055 * sin(a * 9.0) + 0.02 * sin(a * 4.0 + 1.0)) * t
			var p := Vector3(sin(a) * lerpf(0.157, 0.235, t) * fold, lerpf(1.022, long, t), cos(a) * lerpf(0.134, 0.215, t) * fold)
			var leg := minf(t * 1.4, 0.82)
			var share := smoothstep(-0.10, 0.10, p.x)
			var w := _named([["pelvis", 1.0 - leg], ["thigh_l", leg * share], ["thigh_r", leg * (1.0 - share)]])
			if t < 0.94:
				row.append([p, wool, w, Vector2(a * 0.72, t * 1.7), Vector2(t * 0.28, WOOL)])
			if t > 0.9:
				hem[0 if t < 0.95 else 1].append([p, o.trim, w, Vector2(a * 0.80, (t - 0.93) / 0.07), Vector2(t * 0.28, BAND)])
		if not row.is_empty():
			skirt.append(row)
	_grid(skirt, true)
	_grid(hem, true)
	# Belt with a brass buckle, a hanging end and a pouch.
	var hips := _named([["pelvis", 0.6], ["spine_01", 0.4]])
	_tube([[Vector3(0, 1.046, 0), 0.158, 0.136, 0.126], [Vector3(0, 1.043, 0), 0.167, 0.146, 0.134], [Vector3(0, 1.003, 0), 0.167, 0.146, 0.134], [Vector3(0, 1.000, 0), 0.158, 0.136, 0.126]], o.boots, LEATHER, "y", 0.0, 28, hips)
	_blob(Vector3(0, 1.023, 0.147), func(d: Vector3) -> Vector3: return d.sign() * Vector3(pow(absf(d.x), 0.5), pow(absf(d.y), 0.5), absf(d.z)) * Vector3(0.027, 0.027, 0.010), Color(0.78, 0.58, 0.26), hips, Vector2(0, BRASS))
	var strap: Array = []
	for r in 5:
		var row: Array = []
		for k in 3:
			row.append([Vector3(0.034 + (k - 1) * 0.013, 1.015 - r * 0.045, 0.150 + r * 0.013), o.boots, _named([["pelvis", 1.0 - r * 0.15], ["thigh_l", r * 0.15]]), Vector2(r * 0.18, k * 0.5), Vector2(r * 0.07, LEATHER)])
		strap.append(row)
	_grid(strap, false)
	_blob(Vector3(0.150, 0.965, 0.075), func(d: Vector3) -> Vector3:
		return Vector3(signf(d.x) * pow(absf(d.x), 0.7) * 0.030, signf(d.y) * pow(absf(d.y), 0.6) * 0.045, signf(d.z) * pow(absf(d.z), 0.7) * 0.042).rotated(Vector3.UP, 0.0), (o.boots as Color).lerp(Color(0.45, 0.30, 0.17), 0.5), _named([["pelvis", 0.85], ["thigh_l", 0.15]]), Vector2(0, LEATHER), 12, 8)


## A quilted jerkin with flaps over the hips; then mail on the shoulders and
## straps on the forearms.
func _armor(o: Dictionary) -> void:
	var hide: Color = o.leather
	var dark := hide * 0.62
	dark.a = 1.0
	var bust := 0.014 if o.woman else 0.0
	_tube([
		[Vector3(0, 1.030, 0), 0.160, 0.140, 0.128], [Vector3(0, 1.085, 0), 0.170, 0.157, 0.130],
		[Vector3(0, 1.140, 0), 0.167, 0.156, 0.124], [Vector3(0, 1.210, 0), 0.169, 0.153, 0.130],
		[Vector3(0, 1.290, 0), 0.184, 0.154 + bust, 0.155], [Vector3(0, 1.360, 0), 0.193, 0.151 + bust, 0.177],
		[Vector3(0, 1.420, 0), 0.194, 0.137, 0.185], [Vector3(0, 1.465, 0), 0.182, 0.114, 0.183],
		[Vector3(0, 1.498, -0.010), 0.156, 0.086, 0.157]], hide, QUILT, "y", 0.0, 28)
	_tube([[Vector3(0, 1.490, -0.008), 0.166, 0.094, 0.163], [Vector3(0, 1.512, -0.016), 0.140, 0.076, 0.140]], dark, LEATHER, "y", 0.0, 28)
	# Flaps: long tongues of leather hanging from the belt.
	for k in 9:
		var a := TAU * (k + 0.5) / 9.0
		var rows: Array = []
		for r in 5:
			var t := r / 4.0
			var row: Array = []
			for j in 5:
				var b := a + (j - 2) * 0.145 * (1.0 if r < 4 else 0.55)
				var p := Vector3(sin(b) * lerpf(0.172, 0.212, t), lerpf(1.030, 0.815, t), cos(b) * lerpf(0.150, 0.192, t))
				var leg := t * 0.55
				var share := smoothstep(-0.10, 0.10, p.x)
				row.append([p, hide, _named([["pelvis", 1.0 - leg], ["thigh_l", leg * share], ["thigh_r", leg * (1.0 - share)]]), Vector2(t * 0.9, j * 0.25), Vector2(t * 0.12, LEATHER)])
			rows.append(row)
		_grid(rows, false)
	for side: float in [-1.0, 1.0]:
		# Two straps with buckles over each bracer.
		for x: float in [0.615, 0.655, 0.692]:
			var r := lerpf(0.0585, 0.0485, (x - 0.615) / 0.077)
			var at := Vector3(side * x, 1.434, -0.060)
			_tube([[at - Vector3(side * 0.008, 0, 0), r, r, r], [at + Vector3(side * 0.008, 0, 0), r, r, r]], dark, LEATHER, "x", 0.0, 12)
			_blob(at + Vector3(0, r * 0.7, r * 0.72), func(d: Vector3) -> Vector3: return d * Vector3(0.008, 0.008, 0.005), GOLD, _near(at), Vector2(0, BRASS), 8, 6)
		if o.armor < 2:
			continue
		var bind := _named([["upperarm_l" if side > 0.0 else "upperarm_r", 0.55], ["clavicle_l" if side > 0.0 else "clavicle_r", 0.45]])
		# Shoulder piece: mail under a leather cap with a brass edge.
		for piece: Array in [[0.0, 0.100, 0.112, 1.15, Color(0.52, 0.53, 0.56), MAIL], [0.010, 0.094, 0.104, 0.62, hide, QUILT]]:
			var rows: Array = []
			for r in 7:
				var phi: float = lerpf(0.05, PI * 0.5 * piece[3], r / 6.0)
				var row: Array = []
				for j in 19:
					var th := TAU * j / 18.0
					var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
					var p := Vector3(side * 0.205, 1.462 + piece[0], -0.066) + d * Vector3(0.088, piece[1], piece[2])
					row.append([p, piece[4], bind, Vector2(th * 0.42, phi * 0.42), Vector2(0, piece[5])])
				rows.append(row)
			_grid(rows, true)
			if piece[5] == QUILT:
				var edge: Array = rows[6]
				var ring: Array = []
				for lift: float in [-0.006, 0.006]:
					ring.append(edge.map(func(q: Array) -> Array: return [q[0] * Vector3(1, 1, 1) + Vector3(0, lift, 0) + (q[0] - Vector3(side * 0.205, 1.462, -0.066)) * 0.03, GOLD, bind, q[3], Vector2(0, BRASS)]))
				_grid(ring, true)


func _extras(s: Sculpt, o: Dictionary) -> void:
	var head := _named([["Head", 1.0]])
	if o.armor > 0:
		_armor(o)
	if o.braid and o.beard > 0.0:
		for y: float in [-0.172, -0.222]:
			var at := Sculpt.CENTER + Vector3(0, y, 0.081)
			var r := 0.0165 if y > -0.2 else 0.0125
			_tube([[at + Vector3(0, 0.008, 0), r * 0.9, r * 0.9, r * 0.9], [at + Vector3(0, 0.006, 0), r, r, r], [at + Vector3(0, -0.006, 0), r, r, r], [at + Vector3(0, -0.008, 0), r * 0.9, r * 0.9, r * 0.9]], GOLD, BRASS, "y", 0.0, 10, head)
	if o.crest and not o.hood and not o.helmet:
		var at := Sculpt.CENTER + Vector3(0, 0.060, -0.126)
		_tube([[at + Vector3(0, 0.012, 0), 0.016, 0.016, 0.016], [at + Vector3(0, 0.008, 0), 0.020, 0.020, 0.020], [at + Vector3(0, -0.008, 0), 0.020, 0.020, 0.020], [at + Vector3(0, -0.012, 0), 0.016, 0.016, 0.016]], GOLD, BRASS, "y", 0.0, 12, head)
	if o.apron:
		var rows: Array = []
		for r in 9:
			var t := r / 8.0
			var row: Array = []
			for k in 9:
				var u := k / 8.0 - 0.5
				var w := [["spine_02", 1.0 - t * 1.8], ["pelvis", t * 1.8]] if t < 0.5 else [["pelvis", 1.0 - (t - 0.5) * 1.2], ["thigh_l", (t - 0.5) * 1.2 * (u + 0.5)], ["thigh_r", (t - 0.5) * 1.2 * (0.5 - u)]]
				var deep := lerpf(0.158, 0.166, t * 2.0) if t < 0.5 else lerpf(0.166, 0.236, t * 2.0 - 1.0)
				row.append([Vector3(u * lerpf(0.19, 0.34, t), lerpf(1.38, 0.54, t), deep - u * u * 0.26), Color(0.30, 0.19, 0.115) if o.beard > 0.0 else Color(0.62, 0.56, 0.45), _named(w), Vector2(u * 1.3 + 0.5, t) if o.beard > 0.0 else Vector2(u, t * 2.5), Vector2(t * 0.2, LEATHER if o.beard > 0.0 else WOOL)])
			rows.append(row)
		_grid(rows, false)
	if o.cape.a > 0.0:
		_cape(o)
	if o.hood:
		var cloth: Color = o.cape if o.cape.a > 0.0 else (o.tunic as Color) * 0.8
		cloth.a = 1.0
		var rows: Array = []
		for r in 9:
			var t := r / 8.0
			var close := sqrt(maxf(1.0 - pow(maxf(t * 1.12 - 0.12, 0.0), 2.6), 0.0))
			var row: Array = []
			for k in 21:
				var a := lerpf(-2.45, 2.45, k / 20.0)
				var low := smoothstep(1.5, 2.45, absf(a))
				var p := Vector3(sin(a) * (0.098 * close + 0.004) * (1.0 + 0.25 * low), 1.690 + cos(a) * lerpf(0.150, 0.138, t) * lerpf(1.0, close, 0.85), lerpf(0.082, -0.148, t) + low * 0.018 - 0.014 * maxf(cos(a), 0.0) * (1.0 - t) )
				if r == 0:
					p *= Vector3(0.93, 1.0, 1.0)
				row.append([p, cloth, _named([["Head", 1.0 - low * 0.4], ["neck_01", low * 0.4]]), Vector2(a * 0.5, t), Vector2(0, WOOL)])
			rows.append(row)
		_grid(rows, false)
		_tube([[Vector3(0, 1.600, -0.030), 0.094, 0.082, 0.098], [Vector3(0, 1.560, -0.034), 0.108, 0.098, 0.112], [Vector3(0, 1.525, -0.030), 0.168, 0.118, 0.160], [Vector3(0, 1.470, -0.020), 0.222, 0.146, 0.186], [Vector3(0, 1.415, -0.015), 0.236, 0.162, 0.196]], cloth, WOOL, "y", 0.045, 28)
	if o.helmet:
		var rows: Array = []
		for r in 11:
			var t := r / 10.0
			var y := lerpf(0.046, 0.128, sin(t * PI * 0.5))
			var row: Array = []
			for k in 29:
				var turn := TAU * k / 28
				var p := Vector3(sin(turn) * 0.090, 0, 0.002 + cos(turn) * 0.109) * pow(maxf(1.0 - t, 0.0), 0.42) * (1.0 - 0.0 * t)
				p.y = 0.042 + 0.118 * t
				row.append([Sculpt.CENTER + p, Color(0.60, 0.61, 0.63), head, Vector2(turn * 0.5, y * 9.0), Vector2(0, STEEL)])
			rows.append(row)
		_grid(rows, true)
		var c := Sculpt.CENTER
		_tube([[c + Vector3(0, 0.060, 0.002), 0.087, 0.106, 0.106], [c + Vector3(0, 0.058, 0.002), 0.096, 0.115, 0.115], [c + Vector3(0, 0.036, 0.002), 0.096, 0.115, 0.115], [c + Vector3(0, 0.034, 0.002), 0.087, 0.106, 0.106]], Color(0.66, 0.50, 0.25), BRASS, "y", 0.0, 28, head)
		_blob(c + Vector3(0, 0.010, 0.112), func(d: Vector3) -> Vector3: return d * Vector3(0.011, 0.040, 0.006), Color(0.66, 0.50, 0.25), head, Vector2(0, BRASS))
		for q: Vector3 in [Vector3(0, 0, 0.006), Vector3(0.006, 0, 0)]:
			_blob(c + Vector3(0, 0.050, 0.002), func(d: Vector3) -> Vector3: return Vector3(d.x * (0.008 if q.z > 0.0 else 0.094), absf(d.y) * 0.116, d.z * (0.113 if q.z > 0.0 else 0.008)), Color(0.66, 0.50, 0.25), head, Vector2(0, BRASS), 16, 10)
		# Mail to guard the neck.
		var mail: Array = []
		for r in 4:
			var row: Array = []
			for k in 17:
				var turn := lerpf(1.35, TAU - 1.35, k / 16.0)
				row.append([c + Vector3(sin(turn) * (0.090 + r * 0.006), 0.036 - r * 0.045, cos(turn) * (0.108 + r * 0.007)), Color(0.34, 0.35, 0.37), _named([["Head", 1.0 - r * 0.15], ["neck_01", r * 0.15]]), Vector2(turn * 2.0, r * 0.9), Vector2(r * 0.05, STEEL)])
			mail.append(row)
		_grid(mail, false)


func _cape(o: Dictionary) -> void:
	var rows: Array = []
	var edge: Array = []
	for r in 14:
		var t := r / 13.0
		var row: Array = []
		for k in 17:
			var u := k / 16.0 * 2.0 - 1.0
			var top := Vector3(u * 0.215, 1.520 - absf(u) * 0.045, -0.165 + pow(absf(u), 2.4) * 0.235)
			var low := Vector3(u * 0.36, 0.30 + 0.05 * absf(u), -0.305 + u * u * 0.13 + 0.030 * sin(u * 12.0))
			var p := top.lerp(low, t)
			p.z -= sin(minf(t * 4.0, 1.0) * PI) * 0.032 * (1.0 - u * u)
			var w: Array = _near(top) if t < 0.14 else (_named([["spine_03", 1.0 - t], ["pelvis", t]]))
			var q := [p, o.cape, w, Vector2(u * 1.1, t * 4.6), Vector2(smoothstep(0.08, 1.0, t), WOOL)]
			if r < 13:
				row.append(q)
			if r >= 12:
				edge.append([p, o.trim, w, Vector2(u * 1.3, float(r - 12)), Vector2(smoothstep(0.08, 1.0, t), BAND)])
		if not row.is_empty():
			rows.append(row)
	_grid(rows, false)
	_grid([edge.slice(0, 17), edge.slice(17, 34)], false)
	_blob(Vector3(0.105, 1.470, 0.098), func(d: Vector3) -> Vector3: return d * Vector3(0.022, 0.022, 0.010), Color(0.80, 0.60, 0.28), _near(Vector3(0.105, 1.47, 0.09)), Vector2(0, BRASS))


# --- hair, beard, fur --------------------------------------------------------

func _hair(s: Sculpt, o: Dictionary) -> void:
	var head := _named([["Head", 1.0]])
	var c := Sculpt.CENTER
	var hair: Color = o.hair
	var light := Mats.plain
	# Brows lie along the ridge.
	for side: float in [-1.0, 1.0]:
		var path: Array = []
		var face: Array = []
		for k in 4:
			var x := lerpf(0.0125, 0.049, k / 3.0)
			var y := 0.0285 + 0.0050 * sin(k / 3.0 * 2.5)
			path.append(c + s.at(side * asin(clampf(x / 0.072, 0.0, 1.0)), y) + Vector3(0, 0, 0.0022))
			face.append(Vector3(side * x * 6.0, 0.3, 1.0).normalized())
		_lock(path, face, 0.0080 if s.woman else 0.0115, hair * 0.85, [head])
	if o.crest and not o.hood and not o.helmet:
		_crest(s, hair, head)
	elif not o.hood and not o.helmet:
		# Combed from the brow over the crown.
		var crown := 9 if light else 13
		for layer in 2:
			for k in crown:
				var turn := lerpf(-1.30, 1.30, (k + layer * 0.5) / (crown - 0.5))
				var start := _rng.randf_range(-0.003, 0.007)
				var path: Array = []
				var face: Array = []
				for j in 6:
					var t := j / 5.0
					var around := turn
					var y := 0.0
					if t < 0.5:
						y = lerpf(Sculpt.hairline(turn) - 0.006 + start, 0.1265, sin(t * PI))
					else:
						around = signf(turn + 0.001) * PI - turn * 0.9
						y = lerpf(0.1265, 0.050, 1.0 - cos((t - 0.5) * PI))
					var p := s.at(around, y)
					var n := (p - Vector3(0, 0.02, -0.01)).normalized()
					path.append(c + p + n * (0.001 + layer * 0.003 + 0.019 * sin(pow(t, 0.8) * PI)))
					face.append(n)
				_lock(path, face, 0.042, hair, [head], 0.0, layer)
		# Sides and back fall from the crown.
		var level := 0
		for y0: float in [0.112, 0.088, 0.062, 0.034, 0.004, -0.026]:
			level += 1
			var count := 11 if light else 17
			for k in count:
				var turn := lerpf(1.18, TAU - 1.18, (k + 0.5 * (level % 2)) / (count - 0.5))
				var line := Sculpt.hairline(turn if turn < PI else TAU - turn)
				if y0 < line + 0.004:
					continue
				var path: Array = []
				var face: Array = []
				var drop := minf(0.085, y0 - line + 0.026)
				for j in 4:
					var t := j / 3.0
					var p := s.at(turn + (0.08 if turn < PI else -0.08) * t, maxf(y0 - drop * t, -0.1))
					var n := (p - Vector3(0, 0.01, -0.01)).normalized()
					path.append(c + p + n * (0.002 + (0.010 - level * 0.0009) * sin(t * 2.6)))
					face.append(n)
				_lock(path, face, 0.036, hair, [head], 0.0, k % 2)
	if o.long_hair and not o.hood:
		for layer in 2:
			var count := 11 if light else 15
			for k in count:
				var turn := lerpf(1.45, TAU - 1.45, (k + layer * 0.5) / (count - 0.5))
				var side := sin(turn)
				var root := s.at(turn, 0.055 - layer * 0.05)
				var mid := s.at(turn, -0.045)
				var out := Vector3(side, 0.0, cos(turn)).normalized()
				var length := 0.27 + 0.05 * absf(cos(turn)) + _rng.randf() * 0.04
				var low := Vector3(side * 0.135, -length, -0.165 - 0.030 * absf(cos(turn)))
				var path := [c + root + out * 0.010, c + mid + out * 0.016, c + Vector3(side * 0.105, -0.135, -0.108 * maxf(-cos(turn), 0.25) - 0.03), c + Vector3(side * 0.130, -0.205, -0.172), c + low]
				var face := [out, out, (out + Vector3(0, 0.3, -0.2)).normalized(), Vector3(side * 0.5, 0.2, -0.9).normalized(), Vector3(side * 0.4, 0.1, -0.9).normalized()]
				var bind := [head, head, _named([["Head", 0.6], ["neck_01", 0.4]]), _named([["neck_01", 0.4], ["spine_03", 0.6]]), _named([["spine_03", 1.0]])]
				_lock(path, face, 0.058, hair, bind, 0.45, layer)
	if o.beard > 0.0:
		_beard(s, o, head)


## Long on top, pulled back tight and tied; the sides are shaved.
func _crest(s: Sculpt, hair: Color, head: Array) -> void:
	var c := Sculpt.CENTER
	var knot := c + Vector3(0, 0.072, -0.118)
	for layer in 3:
		for k in 11:
			var u := lerpf(-1.0, 1.0, (k + 0.5 * (layer % 2)) / 10.5)
			var x := u * 0.050
			var turn := asin(clampf(x / 0.074, -1.0, 1.0))
			var root := s.at(turn, Sculpt.hairline(turn) - 0.006 + _rng.randf_range(-0.003, 0.006) + layer * 0.012)
			var high := 0.020 + layer * 0.006 - absf(u) * 0.010
			var path: Array = []
			var face: Array = []
			for j in 7:
				var t := j / 6.0
				var back := lerpf(root.z, -0.112, t)
				var top := sqrt(maxf(1.0 - pow((back + 0.008) / 0.108, 2.0), 0.0)) * 0.126
				var p := Vector3(x * lerpf(1.0, 0.25, t * t), maxf(lerpf(root.y, top, smoothstep(0.0, 0.3, t)), 0.070), back)
				var n := Vector3(p.x * 5.0, p.y * 1.2, p.z * 0.6).normalized()
				path.append(c + p + n * (0.002 + high * sin(pow(t, 0.75) * PI)))
				face.append(n)
			_lock(path, face, 0.030, hair, [head], 0.0, layer % 2)
	# The tail: three strands wound around each other.
	for k in 9:
		var a := TAU * k / 9.0
		var path: Array = []
		var face: Array = []
		var bind: Array = []
		for j in 6:
			var t := j / 5.0
			var out := Vector3(sin(a + t * 3.0), 0.15, cos(a + t * 3.0)).normalized()
			var thick := 0.017 * (1.0 - t * 0.55) + 0.004 * sin(t * 25.0)
			path.append(knot + Vector3(0, -0.215 * t, -0.022 * sin(t * PI) - 0.052 * t) + out * thick)
			face.append(out)
			bind.append(head if t < 0.5 else _named([["Head", 0.4], ["neck_01", 0.3], ["spine_03", 0.3]]))
		_lock(path, face, 0.026, hair, bind, 0.35, 0)


func _beard(s: Sculpt, o: Dictionary, head: Array) -> void:
	var c := Sculpt.CENTER
	var hair: Color = (o.hair as Color).lerp(Color(0.45, 0.25, 0.12), 0.12)
	var size: float = o.beard
	var row := 0
	for y0: float in [-0.022, -0.045, -0.066, -0.083, -0.098, -0.110]:
		row += 1
		var count := 11 if Mats.plain else 17
		for k in count:
			var turn := lerpf(-1.42, 1.42, (k + 0.5 * (row % 2)) / (count - 0.5))
			var cheek := lerpf(-0.074, -0.018, smoothstep(0.42, 1.25, absf(turn)))
			if y0 > cheek:
				continue
			var root := s.at(turn, y0)
			var out := Vector3(sin(turn) * 0.9, -0.15, cos(turn)).normalized()
			var middle := exp(-turn * turn * 1.6)
			var length := 0.022 + size * (0.014 + 0.050 * middle * (0.4 + row * 0.11)) + _rng.randf() * 0.008
			var path: Array = []
			var face: Array = []
			for j in 4:
				var t := j / 3.0
				var p := root + out * (0.003 + 0.012 * sin(t * 2.2)) + Vector3(-root.x * 0.35 * t * t * size, -length * t, 0.010 * t * middle)
				path.append(c + p)
				face.append((out + Vector3(0, -0.15 + 0.1 * t, 0)).normalized())
			_lock(path, face, 0.040, hair, [head], 0.16 * size * middle, k % 2)
	if o.braid:
		# Gathered at the chin into a braid.
		for k in 8:
			var a := TAU * k / 8.0
			var path: Array = []
			var face: Array = []
			for j in 6:
				var t := j / 5.0
				var out := Vector3(sin(a + t * 2.5), 0.0, cos(a + t * 2.5))
				path.append(c + Vector3(0, -0.118 - 0.125 * t, 0.084 - 0.006 * t) + out * (0.021 * (1.0 - t * 0.6) + 0.003 * sin(t * 26.0)))
				face.append(out)
			_lock(path, face, 0.024, hair, [head], 0.2, 0)
	# Moustache, parted under the nose.
	for side: float in [-1.0, 1.0]:
		for layer in 3:
			var path: Array = []
			var face: Array = []
			for j in 4:
				var t := j / 3.0
				var x := lerpf(0.002 + layer * 0.006, 0.034 + layer * 0.004, t)
				var y := lerpf(-0.043, -0.060 - 0.010 * size - layer * 0.003, t * t)
				var p := s.at(side * asin(clampf(x / 0.066, 0.0, 1.0)), y)
				path.append(c + p + Vector3(0, 0, 0.0045 + 0.001 * layer))
				face.append(Vector3(side * x * 9.0, 0.0, 1.0).normalized())
			_lock(path, face, 0.020, hair, [head], 0.0, 0)


## A bear's hide hung over the shoulders down to the calves, paws and all.
func _bearskin() -> void:
	var tone := Color(0.47, 0.375, 0.285)
	var shape := func(u: float, t: float) -> Vector3:
		# u: -1..1 around the back, t: shoulder to hem.
		var a := u * lerpf(2.15, 1.55, smoothstep(0.0, 0.6, t))
		var wide := lerpf(0.235, 0.40, smoothstep(0.0, 1.0, t)) + 0.03 * sin(minf(t * 5.0, 1.0) * PI)
		var deep := lerpf(0.165, 0.30, t)
		var hem := 0.16 * (1.0 - absf(u)) + 0.05 * sin(u * 11.0)
		return Vector3(sin(a) * wide, lerpf(1.545 - 0.035 * absf(u), 0.62 - hem, t), -0.035 - cos(a) * deep)
	# The backing keeps daylight out between the locks.
	var rows: Array = []
	for r in 15:
		var t := r / 14.0
		var row: Array = []
		for k in 21:
			var u := k / 10.0 - 1.0
			var p: Vector3 = shape.call(u, t * 0.97)
			var w: Array = _near(p * Vector3(0.9, 1, 0.9)) if t < 0.18 else _named([["spine_03", maxf(1.0 - t * 1.15, 0.0)], ["pelvis", minf(t * 1.15, 1.0)]])
			row.append([p * Vector3(0.97, 1, 0.97), tone * 0.45, w, Vector2(0.28, 0.35), Vector2(smoothstep(0.15, 1.0, t) * 0.8, 0)])
		rows.append(row)
	_grid(rows, false)
	var rowsn := 15 if Mats.plain else 20
	for r in rowsn:
		var t := float(r) / rowsn
		var count := 30 if Mats.plain else 42
		for k in count:
			var u := lerpf(-1.0, 1.0, (k + 0.5 * (r % 2) + _rng.randf_range(-0.3, 0.3)) / (count - 0.5))
			var root: Vector3 = shape.call(u, t)
			var below: Vector3 = shape.call(u, minf(t + 0.11, 1.08))
			var out := Vector3(root.x, 0.06, root.z + 0.03).normalized()
			var long := (below - root) * _rng.randf_range(1.2, 2.3) + Vector3(_rng.randf_range(-0.035, 0.035), 0, 0)
			var path: Array = []
			var face: Array = []
			for j in 3:
				var q := j / 2.0
				path.append(root + long * q + out * (0.012 + 0.028 * sin(q * 2.2)))
				face.append(out)
			var w: Array = _near(root * Vector3(0.9, 1, 0.9)) if t < 0.18 else _named([["spine_03", maxf(1.0 - t * 1.15, 0.0)], ["pelvis", minf(t * 1.15, 1.0)]])
			_lock(path, face, 0.060, tone.lerp(Color(0.64, 0.52, 0.39), 0.24 + 0.22 * sin(u * 7.0 + t * 9.0) * cos(t * 13.0 - u * 3.0)), [w], smoothstep(0.15, 1.0, t) * 0.8, 1 if _rng.randf() < 0.7 else 0, 0.9)
	# The ruff folds outward at the neck; two forepaws hang on the chest.
	for layer in 3:
		for k in 34:
			var a := TAU * (k + layer * 0.5) / 34.0
			if cos(a) > 0.90:
				continue
			var f := layer / 2.0
			var root := Vector3(sin(a) * lerpf(0.215, 0.135, f), lerpf(1.500, 1.575, f) - maxf(cos(a), 0.0) * 0.045, -0.035 + cos(a) * lerpf(0.150, 0.100, f))
			var out := Vector3(sin(a), 0.6, cos(a)).normalized()
			var path: Array = []
			var face: Array = []
			for j in 3:
				var q := j / 2.0
				path.append(root + out * 0.040 * sin(q * 2.0 + 0.5) + Vector3(sin(a) * 0.8, -0.60, cos(a) * 0.7) * 0.105 * q)
				face.append(out)
			_lock(path, face, 0.055, tone.lerp(Color(0.64, 0.52, 0.39), 0.35), [_near(root)], 0.05, 1 if k % 3 else 0, 0.9)
	for s: float in [-1.0, 1.0]:
		for k in 9:
			var a := TAU * k / 9.0
			var path: Array = []
			var face: Array = []
			for j in 5:
				var q := j / 4.0
				var out := Vector3(sin(a), 0, cos(a))
				path.append(Vector3(s * lerpf(0.150, 0.125, q), lerpf(1.455, 1.145, q), lerpf(0.105, 0.172, minf(q * 2.0, 1.0))) + out * lerpf(0.040, 0.030, q) * Vector3(1, 1, 0.6))
				face.append(out)
			_lock(path, face, 0.048, tone.lerp(Color(0.60, 0.48, 0.36), 0.3), [_named([["spine_03", 0.8], ["spine_02", 0.2]])], 0.0, k % 2, 0.7)


## The hide the tufts grow from, open at the throat.
func _mantle() -> void:
	var rows: Array = []
	var cols := 16 if Mats.plain else 24
	for r in 6:
		var t := lerpf(-0.45, 1.0, r / 5.0)
		var row: Array = []
		for k in cols + 1:
			var a := lerpf(0.36, TAU - 0.36, float(k) / cols)
			var front := maxf(cos(a), 0.0)
			var p := Vector3(sin(a) * lerpf(0.225, 0.120, t), lerpf(1.465, 1.535, t) - front * 0.030, -0.030 + cos(a) * lerpf(0.158, 0.088, t))
			p += Vector3(sin(a), 0.4, cos(a)) * 0.008
			row.append([p, FUR.lightened(0.05), _near(p), Vector2(a * 0.32, t * 0.22), Vector2(0, PELT)])
		rows.append(row)
	_grid(rows, false)


## Wolf fur around the shoulders: short tufts, each row over the last.
func _fur() -> void:
	for layer in 5:
		var count := 30 if Mats.plain else 46
		for k in count:
			var a := TAU * (k + layer * 0.5) / count
			# Open at the throat, where the collar shows.
			var front := maxf(cos(a), 0.0)
			if front > 0.93:
				continue
			var t := layer / 4.0
			var root := Vector3(sin(a) * lerpf(0.225, 0.120, t), lerpf(1.465, 1.535, t) - front * 0.030, -0.030 + cos(a) * lerpf(0.158, 0.088, t))
			var out := Vector3(sin(a), 0.35 + t * 0.5, cos(a) * 0.9).normalized()
			var w := _near(root)
			var path: Array = []
			var face: Array = []
			var long := _rng.randf_range(0.055, 0.085)
			for j in 3:
				var q := j / 2.0
				path.append(root + out * 0.020 * sin(q * 2.0 + 0.5) + Vector3(sin(a) * 0.6, -0.72, cos(a) * 0.55) * long * q)
				face.append(out)
			_lock(path, face, 0.040, FUR.lerp(Color(0.60, 0.52, 0.42), _rng.randf() * 0.30 + 0.25 * t), [w], 0.05, 1 if k % 3 else 0)
