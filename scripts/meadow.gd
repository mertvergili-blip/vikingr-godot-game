class_name Meadow
extends MultiMeshInstance3D

## Thick grass round the eye, drawn in one go. The clumps are always the same
## few thousand; the shader puts each one where the ground is open.

const EXTENT := 80.0
const MAP := 320
const FIELD := 23.0

var _open: Image
var _tex: ImageTexture


static func grow(terrain: Terrain) -> Meadow:
	var m := Meadow.new()
	m._raise(terrain)
	return m


func _raise(terrain: Terrain) -> void:
	name = "Meadow"
	add_to_group("meadow")
	_open = Image.create(MAP, MAP, false, Image.FORMAT_L8)
	for y in MAP:
		for x in MAP:
			var p := Vector2(x + 0.5, y + 0.5) / MAP * 2.0 * EXTENT - Vector2.ONE * EXTENT
			var v := 0.0
			if not terrain.is_bare(p):
				v = 1.0 - smoothstep(0.02, 0.45, terrain.path_amount(p.x, p.y))
				if v > 0.0:
					v *= smoothstep(1.0, 1.5, terrain.height_at(p.x, p.y)) * (1.0 - smoothstep(0.45, 0.75, terrain.slope_at(p.x, p.y)))
			_open.set_pixel(x, y, Color(v, v, v))
	_tex = ImageTexture.create_from_image(_open)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/meadow.gdshader")
	mat.set_shader_parameter("height_tex", terrain.heights())
	mat.set_shader_parameter("open_tex", _tex)
	mat.set_shader_parameter("open_extent", EXTENT)
	mat.set_shader_parameter("grass_tex", Mats.tex("grass.jpg"))
	mat.set_shader_parameter("noise_tex", Mats.tex("noise.jpg"))
	mat.set_shader_parameter("world", Terrain.SIZE)
	mat.set_shader_parameter("cells", float(Terrain.RES))
	mat.set_shader_parameter("field", FIELD)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _clump(mat)
	var side := 56 if Mats.plain else 72
	mm.instance_count = side * side
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in mm.instance_count:
		@warning_ignore("integer_division")
		var at := (Vector2(i % side, i / side) + Vector2(rng.randf(), rng.randf())) * FIELD / side
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.2)), Vector3(at.x, 0, at.y)))
	multimesh = mm
	custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Blades of three triangles each, bent over at the tip; on a phone every
## other one is a plain spike.
func _clump(mat: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for k in 9 if Mats.plain else 11:
		var foot := Vector3(rng.randf_range(-0.24, 0.24), 0, rng.randf_range(-0.24, 0.24))
		var way := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
		var side := way.cross(Vector3.UP) * rng.randf_range(0.013, 0.022)
		var h := rng.randf_range(0.17, 0.36)
		var bend := way * h * rng.randf_range(0.1, 0.5)
		var kind := rng.randf()
		var mid := foot + Vector3.UP * h * 0.55 + bend * 0.3
		var tip := foot + Vector3.UP * h + bend
		if Mats.plain and k % 2 == 1:
			for p: Array in [[foot - side, 0.0], [tip, 1.0], [foot + side, 0.0]]:
				st.set_color(Color(kind, 0, 0, p[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(p[0])
			continue
		for p: Array in [[foot - side, 0.0], [mid - side * 0.8, 0.55], [foot + side, 0.0], [foot + side, 0.0], [mid - side * 0.8, 0.55], [mid + side * 0.8, 0.55], [mid - side * 0.8, 0.55], [tip, 1.0], [mid + side * 0.8, 0.55]]:
			st.set_color(Color(kind, 0, 0, p[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(p[0])
	st.index()
	return st.commit()


## Nothing grows where inside(point, margin) holds, within r.
func bare(r: Rect2, inside: Callable) -> void:
	var k := MAP / (2.0 * EXTENT)
	var box := r.grow(0.5)
	for y in range(maxi(0, int((box.position.y + EXTENT) * k)), mini(MAP, int((box.end.y + EXTENT) * k) + 1)):
		for x in range(maxi(0, int((box.position.x + EXTENT) * k)), mini(MAP, int((box.end.x + EXTENT) * k) + 1)):
			if inside.call(Vector2(x + 0.5, y + 0.5) / k - Vector2.ONE * EXTENT, 0.15):
				_open.set_pixel(x, y, Color.BLACK)
	_tex.update(_open)
