class_name Joinery

## Joins things that never move into a few large pieces, one for each material
## and patch of ground. The picture stays the same; the graphics chip is asked
## for it far fewer times. Patches stay small so that fires still light them.

const PATCH := 22.0

## Room above 1 for tints brighter than the picture itself.
const LIFT := 2.2

## Mean colour of every picture, linear: what is left of it from afar.
const TONE := {
	"bark": Color(0.049, 0.033, 0.021),
	"cloth": Color(0.431, 0.431, 0.431),
	"daub": Color(0.586, 0.397, 0.231),
	"dirt": Color(0.075, 0.045, 0.024),
	"floor": Color(0.053, 0.035, 0.015),
	"fur": Color(0.513, 0.491, 0.465),
	"grass": Color(0.052, 0.060, 0.015),
	"hide": Color(0.155, 0.081, 0.056),
	"log": Color(0.267, 0.208, 0.168),
	"logend": Color(0.182, 0.109, 0.067),
	"masonry": Color(0.261, 0.214, 0.172),
	"planks": Color(0.097, 0.048, 0.020),
	"reed": Color(0.130, 0.093, 0.065),
	"rock": Color(0.128, 0.126, 0.107),
	"sand": Color(0.234, 0.191, 0.126),
	"shingle": Color(0.132, 0.110, 0.097),
	"stones": Color(0.183, 0.160, 0.140),
	"straw": Color(0.364, 0.208, 0.081),
	"tar": Color(0.109, 0.077, 0.061),
	"thatch": Color(0.109, 0.078, 0.028),
	"turf": Color(0.191, 0.165, 0.057),
	"wicker": Color(0.269, 0.144, 0.079),
}

static var _shared := {}


## Takes every plain mesh under `things` and returns how many were joined.
static func join(host: Node3D, things: Array) -> int:
	var tools := {}
	var dark := {}
	var used := 0
	for thing: Node3D in things:
		for m: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			if m.has_meta("whole") or m.get_script() or m.skin or m.material_override or not m.is_visible_in_tree() or not m.mesh is ArrayMesh or m.visibility_range_end > 0.0:
				continue
			if _in_house(m, thing):
				continue
			var at := (m.global_transform * m.get_aabb()).get_center()
			var patch := Vector2i((Vector2(at.x, at.z) / PATCH).round())
			for s in m.mesh.get_surface_count():
				var mat := m.get_active_material(s)
				var shade := m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if shade:
					if not dark.has(patch):
						dark[patch] = SurfaceTool.new()
						dark[patch].begin(Mesh.PRIMITIVE_TRIANGLES)
					(dark[patch] as SurfaceTool).append_from(m.mesh, s, host.global_transform.affine_inverse() * m.global_transform)
				var twin := _twin(mat)
				var key := [patch, twin if twin else mat]
				if not tools.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[key] = st
				if twin:
					(tools[key] as SurfaceTool).append_from(_dyed(m.mesh, s, mat as StandardMaterial3D), 0, host.global_transform.affine_inverse() * m.global_transform)
				else:
					(tools[key] as SurfaceTool).append_from(m.mesh, s, host.global_transform.affine_inverse() * m.global_transform)
			m.queue_free()
			used += 1
	var made := {}
	for key: Array in tools:
		if not made.has(key[0]):
			made[key[0]] = ArrayMesh.new()
		(tools[key] as SurfaceTool).set_material(key[1])
		(tools[key] as SurfaceTool).commit(made[key[0]])
	for patch: Vector2i in made:
		var mi := Mats.instance(made[patch], false)
		host.add_child(mi)
		mi.add_to_group("joined")
	# A shadow has no colour, so the whole patch casts its own in one go.
	for patch: Vector2i in dark:
		(dark[patch] as SurfaceTool).set_material(Mats.flat(Color.BLACK))
		var mi := Mats.instance((dark[patch] as SurfaceTool).commit())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		host.add_child(mi)
	return used


## The one material for everything that only differs from `mat` by its tint,
## or null when this one has to stay as it is. The tint moves into the corners.
static func _twin(mat: Material) -> StandardMaterial3D:
	var m := mat as StandardMaterial3D
	if m == null or m.emission_enabled or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.next_pass:
		return null
	var key := [m.albedo_texture, m.uv1_scale if m.uv1_triplanar else Vector3.ONE, m.uv1_triplanar, snappedf(m.roughness, 0.3), snappedf(m.metallic, 0.5), m.cull_mode, m.texture_filter]
	if not _shared.has(key):
		var t: StandardMaterial3D = m.duplicate()
		t.albedo_color = Color(LIFT, LIFT, LIFT)
		t.vertex_color_use_as_albedo = true
		t.vertex_color_is_srgb = true
		if not m.uv1_triplanar:
			t.uv1_scale = Vector3.ONE
		_shared[key] = t
	return _shared[key]


## The surface with its tint painted on.
static func _dyed(mesh: Mesh, s: int, mat: StandardMaterial3D) -> ArrayMesh:
	var a := mesh.surface_get_arrays(s)
	if mat.albedo_texture and not mat.uv1_triplanar and mat.uv1_scale != Vector3.ONE:
		a[Mesh.ARRAY_TEX_UV] = Transform2D(0.0, Vector2(mat.uv1_scale.x, mat.uv1_scale.y), 0.0, Vector2.ZERO) * (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
	return _painted(a, mat.albedo_color.srgb_to_linear() * (1.0 / Color(LIFT, LIFT, LIFT).srgb_to_linear().r), mat.vertex_color_use_as_albedo, mat.albedo_texture != null)


## `tint` is linear; what is already in the corners is multiplied with it.
static func _painted(a: Array, tint: Color, own: bool, pictured: bool, coded := false) -> ArrayMesh:
	var tones := PackedColorArray()
	if own and a[Mesh.ARRAY_COLOR] != null:
		tones = a[Mesh.ARRAY_COLOR]
		var seen := {}
		for i in tones.size():
			var c := tones[i]
			if not seen.has(c):
				var t := (tint * (c.srgb_to_linear() if coded else c)).linear_to_srgb()
				seen[c] = Color(t.r, t.g, t.b)
			tones[i] = seen[c]
	else:
		tones.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		var t := tint.linear_to_srgb()
		tones.fill(Color(t.r, t.g, t.b))
	a[Mesh.ARRAY_COLOR] = tones
	if not pictured:
		a[Mesh.ARRAY_TEX_UV] = null
		a[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


static func _haze() -> StandardMaterial3D:
	if not _shared.has("haze"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(LIFT, LIFT, LIFT)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.95
		_shared["haze"] = m
	return _shared["haze"]


## One movable thing of many colours (a straw man, a door) with as few pieces
## as its pictures allow.
static func fold(m: MeshInstance3D) -> void:
	if m.skin or m.material_override or m.get_script() or not m.mesh is ArrayMesh or m.mesh.get_surface_count() < 2:
		return
	var tools := {}
	for s in m.mesh.get_surface_count():
		var mat := m.get_active_material(s)
		var twin := _twin(mat)
		var key: Material = twin if twin else mat
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
			(tools[key] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		if twin:
			(tools[key] as SurfaceTool).append_from(_dyed(m.mesh, s, mat as StandardMaterial3D), 0, Transform3D())
		else:
			(tools[key] as SurfaceTool).append_from(m.mesh, s, Transform3D())
	if tools.size() == m.mesh.get_surface_count():
		return
	var all := ArrayMesh.new()
	for key: Material in tools:
		(tools[key] as SurfaceTool).set_material(key)
		(tools[key] as SurfaceTool).commit(all)
	for s in m.mesh.get_surface_count():
		m.set_surface_override_material(s, null)
	m.mesh = all


## The same pieces once more as a single mesh, for looking at from across the
## water, where neither fires nor shadows tell them apart.
static func afar(host: Node3D, parts: Array) -> MeshInstance3D:
	var tools := {}
	for m: MeshInstance3D in parts:
		for s in m.mesh.get_surface_count():
			var mat := m.get_active_material(s)
			var mesh: Mesh = m.mesh
			var at := s
			if mat in _shared.values():
				# The picture gives way to its mean colour, and all become one.
				var twin := mat as StandardMaterial3D
				var tone := Color.WHITE
				if twin.albedo_texture:
					tone = TONE.get(twin.albedo_texture.resource_path.get_file().get_basename(), Color(0.2, 0.18, 0.15))
				mesh = _painted(m.mesh.surface_get_arrays(s), tone, true, false, true)
				at = 0
				mat = _haze()
			if not tools.has(mat):
				tools[mat] = SurfaceTool.new()
				(tools[mat] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
			(tools[mat] as SurfaceTool).append_from(mesh, at, host.global_transform.affine_inverse() * m.global_transform)
	var all := ArrayMesh.new()
	for mat: Material in tools:
		(tools[mat] as SurfaceTool).set_material(mat)
		(tools[mat] as SurfaceTool).commit(all)
	var mi := Mats.instance(all, false)
	mi.visible = false
	host.add_child(mi)
	return mi


## Doors swing and rooms come and go: a house keeps those for itself.
static func _in_house(m: Node, top: Node) -> bool:
	var n := m
	while n and n != top:
		if n is Dwelling:
			return true
		n = n.get_parent()
	return n is Dwelling
