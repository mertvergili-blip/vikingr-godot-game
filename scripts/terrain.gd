class_name Terrain
extends StaticBody3D

## Fjord valley: a level village clearing at the origin, sea to the south (+Z)
## at y = 0 and mountains around it.

const SEED := 1337
const SIZE := 420.0
const RES := 168
const PATH_EXTENT := 64.0
const PATH_RES := 256

## Trodden ground, as [from, to, half width] in world XZ.
const PATHS := [
	[Vector2(0, -8), Vector2(0, 7), 2.6], [Vector2(0, 0), Vector2(0, 0), 6.5],
	[Vector2(0, 6), Vector2(2, 24), 1.5], [Vector2(0, 2), Vector2(-13, -3), 1.3],
	[Vector2(0, 1), Vector2(12, 1), 1.5], [Vector2(12, 1), Vector2(19, 9), 1.2],
	[Vector2(-4, 4), Vector2(-14, 12), 1.2], [Vector2(-13, -3), Vector2(-26, -12), 1.1],
	[Vector2(12, 1), Vector2(28, -10), 1.0], [Vector2(28, -10), Vector2(28, -10), 4.5],
	[Vector2(12.6, 21.0), Vector2(15.4, 21.0), 3.4],
]

## Level ground for the neighbours: [middle, radius of the flat, width of its
## slope, height, hill beside it as [offset, height, radius]].
const SITES := [
	[Vector2(48, 166), 17.0, 19.0, 1.7, []],
	[Vector2(-72, 100), 15.0, 20.0, 1.6, [Vector2(-9, 5), 4.2, 9.0]],
]

## Level ground under every house across the water, in metres beyond its walls.
const YARD := 2.7
const BANK := 4.5

var _noise := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _massif := FastNoiseLite.new()
var _path_image: Image
var _path_tex: ImageTexture
var _chart: ImageTexture
var _heights := PackedFloat32Array()
var _height_tex: ImageTexture
## Off while the forest is dealt out, so that it stays where it always was.
var shaped := true


func _paths() -> Array:
	return PATHS


## Ground where nothing may grow.
func is_cleared(p: Vector2) -> bool:
	return p.distance_to(Vector2(28, -10)) < 9.0 or p.distance_to(Vector2(-26, -13)) < 9.0 or p.distance_to(Vector2(-18, -85)) < 12.5 or p.distance_to(Vector2(36, -53)) < 5.5 or p.distance_to(Vector2(-52, -4)) < 10.0


func is_bare(p: Vector2) -> bool:
	return Rect2(16, 9.6, 11, 8).has_point(p)


func _init() -> void:
	_noise.seed = SEED
	_noise.frequency = 0.016
	_noise.fractal_octaves = 4
	_ridge.seed = SEED + 5
	_ridge.frequency = 0.0085
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.fractal_octaves = 4
	_massif.seed = SEED + 9
	_massif.frequency = 0.0062
	_massif.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_massif.fractal_octaves = 3
	_massif.fractal_gain = 0.34


func shore_z(x: float) -> float:
	return 27.0 + _noise.get_noise_2d(x * 1.6, 900.0) * 9.0 + maxf(absf(x) - 45.0, 0.0) * 0.12


func _raw(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var n := _noise.get_noise_2d(x, z)
	var hill := smoothstep(26.0, 80.0, d)
	var mount := smoothstep(62.0, 190.0, d)
	var ridge := _ridge.get_noise_2d(x, z) * 0.5 + 0.5
	var y := 1.5 + n * 0.5 + hill * (3.0 + n * 7.0) + mount * (8.0 + ridge * ridge * 46.0)
	# Out of reach the single spikes give way to whole mountains.
	var out := smoothstep(128.0, 168.0, d)
	if shaped and out > 0.0:
		var big := _massif.get_noise_2d(x, z) * 0.5 + 0.5
		var mass := 10.0 + big * big * 62.0 + ridge * 7.0 + n * 6.0
		y = lerpf(y, mass * smoothstep(118.0, 200.0, d) + 9.0, out)
	var s := shore_z(x)
	y = lerpf(y, lerpf(y, 1.2, 0.8), smoothstep(s - 26.0, s - 8.0, z) * (1.0 - mount * 0.5))
	y = lerpf(y, -7.5, smoothstep(s - 5.0, s + 26.0, z))
	# The far side of the fjord rises again.
	y += smoothstep(135.0, 205.0, z) * (12.0 + ridge * ridge * 44.0)
	if shaped and z > 60.0:
		for site: Array in SITES:
			var off: Vector2 = Vector2(x, z) - site[0]
			var far := off.length() + n * 9.0
			if far < site[1] + site[2]:
				var level: float = site[3] + n * 0.35
				if not site[4].is_empty():
					level += site[4][1] * exp(-(off - site[4][0]).length_squared() / (site[4][2] * site[4][2]))
				y = lerpf(level, y, smoothstep(site[1], site[1] + site[2], far))
		for who: String in Homes.ACROSS:
			var h: Dictionary = Homes.ACROSS[who]
			var to := Vector2(x - h.at.x, z - h.at.y)
			if absf(to.x) + absf(to.y) < 24.0:
				var q := to.rotated(h.at.z).abs() - (Homes.room(who).out as Vector2)
				y = lerpf(h.level, y, smoothstep(YARD, YARD + BANK, maxf(q.x, q.y)))
	return y


static func settled(p: Vector2) -> bool:
	return SITES.any(func(site: Array) -> bool: return p.distance_to(site[0]) < site[1] + site[2] + 4.0)


## Nearest place still inside the world: a circle on the land side, and the
## whole fjord with its far shore to the south.
static func edge(p: Vector2, radius: float) -> Vector2:
	if radius < 120.0 or p.y < 0.0:
		return p.limit_length(radius)
	return Vector2(clampf(p.x, -radius, radius), minf(p.y, 182.0))


## Height of the rendered ground (same triangle interpolation as the mesh).
func get_height(x: float, z: float) -> float:
	var step := SIZE / RES
	var gx := (x + SIZE * 0.5) / step
	var gz := (z + SIZE * 0.5) / step
	var ix := floorf(gx)
	var iz := floorf(gz)
	var fx := gx - ix
	var fz := gz - iz
	var o := Vector2(ix * step - SIZE * 0.5, iz * step - SIZE * 0.5)
	var b := _raw(o.x + step, o.y)
	var c := _raw(o.x, o.y + step)
	if fx + fz <= 1.0:
		var a := _raw(o.x, o.y)
		return a + (b - a) * fx + (c - a) * fz
	var d := _raw(o.x + step, o.y + step)
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


func slope(x: float, z: float) -> float:
	return Vector2(_raw(x + 1.0, z) - _raw(x - 1.0, z), _raw(x, z + 1.0) - _raw(x, z - 1.0)).length() * 0.5


## 0..1: how trodden the ground is at this point.
func path_amount(x: float, z: float) -> float:
	var v := 0.0
	var p := Vector2(x, z)
	for s: Array in _paths():
		var q := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		v = maxf(v, 1.0 - smoothstep(s[2] * 0.5, s[2] * 1.5, p.distance_to(q)))
	return v


func _ready() -> void:
	add_to_group("terrain")
	_build_ground()
	_build_water()
	add_child(Paths.new())


func _build_ground() -> void:
	var n := RES + 1
	var step := SIZE / RES
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(n * n)
	norms.resize(n * n)
	for z in n:
		for x in n:
			var wx := x * step - SIZE * 0.5
			var wz := z * step - SIZE * 0.5
			verts[z * n + x] = Vector3(wx, _raw(wx, wz), wz)
	for z in n:
		for x in n:
			var l := verts[z * n + maxi(x - 1, 0)]
			var r := verts[z * n + mini(x + 1, RES)]
			var u := verts[maxi(z - 1, 0) * n + x]
			var d := verts[mini(z + 1, RES) * n + x]
			norms[z * n + x] = (d - u).cross(r - l).normalized()
	_draw_chart(verts, norms)
	_keep_heights(verts)
	var idx := PackedInt32Array()
	for z in RES:
		for x in RES:
			var i := z * n + x
			idx.append_array([i, i + 1, i + n, i + 1, i + n + 1, i + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

	_path_image = Image.create(PATH_RES, PATH_RES, false, Image.FORMAT_L8)
	for y in PATH_RES:
		for x in PATH_RES:
			var v := path_amount((x + 0.5) / PATH_RES * 2.0 * PATH_EXTENT - PATH_EXTENT, (y + 0.5) / PATH_RES * 2.0 * PATH_EXTENT - PATH_EXTENT)
			_path_image.set_pixel(x, y, Color(v, v, v))

	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/terrain.gdshader")
	for t: String in ["grass", "dirt", "rock", "sand", "floor"]:
		mat.set_shader_parameter(t + "_tex", Mats.tex(t + ".jpg"))
	for t: String in ["grass", "dirt", "rock"]:
		mat.set_shader_parameter(t + "_n", Mats.tex(t + "_n.jpg"))
	mat.set_shader_parameter("noise_tex", Mats.tex("noise.jpg"))
	_path_tex = ImageTexture.create_from_image(_path_image)
	mat.set_shader_parameter("path_tex", _path_tex)
	mat.set_shader_parameter("path_extent", PATH_EXTENT)
	$MeshInstance3D.mesh = mesh
	$MeshInstance3D.layers = 2
	$MeshInstance3D.material_override = mat
	$CollisionShape3D.shape = mesh.create_trimesh_shape()


## The rendered heights, for what has to stand on them without asking twice.
func _keep_heights(verts: PackedVector3Array) -> void:
	_heights.resize(verts.size())
	for i in verts.size():
		_heights[i] = verts[i].y
	var img := Image.create_from_data(RES + 1, RES + 1, false, Image.FORMAT_RF, _heights.to_byte_array())
	_height_tex = ImageTexture.create_from_image(img)


func heights() -> Texture2D:
	return _height_tex


## As get_height and slope, read from what is already worked out.
func height_at(x: float, z: float) -> float:
	var g := Vector2(x, z) / SIZE * RES + Vector2.ONE * RES * 0.5
	var i := Vector2i(clampi(int(g.x), 0, RES - 1), clampi(int(g.y), 0, RES - 1))
	var f := g - Vector2(i)
	var o := i.y * (RES + 1) + i.x
	return lerpf(lerpf(_heights[o], _heights[o + 1], f.x), lerpf(_heights[o + RES + 1], _heights[o + RES + 2], f.x), f.y)


func slope_at(x: float, z: float) -> float:
	return Vector2(height_at(x + 1.2, z) - height_at(x - 1.2, z), height_at(x, z + 1.2) - height_at(x, z - 1.2)).length() / 2.4


## The valley seen from above, one point for every corner of the ground.
func _draw_chart(verts: PackedVector3Array, norms: PackedVector3Array) -> void:
	var n := RES + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var light := Vector3(-0.5, 0.75, -0.45).normalized()
	for z in n:
		for x in n:
			var v := verts[z * n + x]
			var c: Color
			if v.y < 0.0:
				c = Color(0.30, 0.46, 0.50).lerp(Color(0.13, 0.25, 0.32), clampf(-v.y / 6.0, 0.0, 1.0))
				c.a = 0.0
			else:
				var wood := _noise.get_noise_2d(v.x * 5.0, v.z * 5.0) * 0.5 + 0.5
				c = Color(0.66, 0.57, 0.38) if v.y < 0.9 else Color(0.42, 0.47, 0.24).lerp(Color(0.20, 0.29, 0.16), smoothstep(2.5, 7.0, v.y + wood * 2.0))
				c = c.lerp(Color(0.52, 0.49, 0.45), smoothstep(18.0, 30.0, v.y))
				c = c.lerp(Color(0.84, 0.84, 0.82), smoothstep(34.0, 42.0, v.y))
				var lit := clampf(0.55 + 0.62 * norms[z * n + x].dot(light), 0.3, 1.25)
				c = Color(c.r * lit, c.g * lit, c.b * lit, 1.0)
			img.set_pixel(x, z, c)
	_chart = ImageTexture.create_from_image(img)


func chart() -> Texture2D:
	return _chart


## Wears the grass off a stretch of ground, soft towards its edges.
func tread(r: Rect2, much: float) -> void:
	var k := PATH_RES / (2.0 * PATH_EXTENT)
	for y in range(int((r.position.y - 1.0 + PATH_EXTENT) * k), int((r.end.y + 1.0 + PATH_EXTENT) * k) + 1):
		for x in range(int((r.position.x - 1.0 + PATH_EXTENT) * k), int((r.end.x + 1.0 + PATH_EXTENT) * k) + 1):
			var p := Vector2((x + 0.5) / k - PATH_EXTENT, (y + 0.5) / k - PATH_EXTENT)
			var off := maxf(maxf(r.position.x - p.x, p.x - r.end.x), maxf(r.position.y - p.y, p.y - r.end.y))
			var v := maxf(_path_image.get_pixel(x, y).r, much * (1.0 - smoothstep(-0.5, 0.9, off)))
			_path_image.set_pixel(x, y, Color(v, v, v))
	_path_tex.update(_path_image)
	if much > 0.5:
		get_tree().call_group("meadow", "bare", r, func(p: Vector2, more: float) -> bool: return r.grow(-more).has_point(p))


## Ground trodden bare round a doorstep or a trough.
func wear(at: Vector2, radius: float, much: float) -> void:
	var k := PATH_RES / (2.0 * PATH_EXTENT)
	for y in range(maxi(0, int((at.y - radius + PATH_EXTENT) * k)), mini(PATH_RES, int((at.y + radius + PATH_EXTENT) * k) + 2)):
		for x in range(maxi(0, int((at.x - radius + PATH_EXTENT) * k)), mini(PATH_RES, int((at.x + radius + PATH_EXTENT) * k) + 2)):
			var p := Vector2((x + 0.5) / k - PATH_EXTENT, (y + 0.5) / k - PATH_EXTENT)
			var v := maxf(_path_image.get_pixel(x, y).r, much * (1.0 - smoothstep(radius * 0.35, radius, p.distance_to(at))))
			_path_image.set_pixel(x, y, Color(v, v, v))
	_path_tex.update(_path_image)
	get_tree().call_group("meadow", "bare", Rect2(at, Vector2.ZERO).grow(radius), func(p: Vector2, _more: float) -> bool: return p.distance_to(at) < radius * 0.62)


## Water carries its depth in vertex color so shores fade out and foam.
func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 3.0
	var nx := int(SIZE / step)
	var nz := int((SIZE * 0.5 - 6.0) / step)
	for z in nz + 1:
		for x in nx + 1:
			var wx := x * step - SIZE * 0.5
			var wz := 6.0 + z * step
			st.set_color(Color(clampf(-_raw(wx, wz) / 8.0, 0.0, 1.0), 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(wx, 0.0, wz))
	for z in nz:
		for x in nx:
			var i := z * (nx + 1) + x
			for k: int in [i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]:
				st.add_index(k)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/water.gdshader")
	mat.set_shader_parameter("normal_tex", Mats.tex("water_n.jpg"))
	mat.set_shader_parameter("noise_tex", Mats.tex("noise.jpg"))
	var mi := Mats.instance(st.commit(), false)
	mi.name = "Water"
	mi.material_override = mat
	add_child(mi)
