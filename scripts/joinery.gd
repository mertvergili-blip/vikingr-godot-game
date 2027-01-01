class_name Joinery

## Joins things that never move into a few large pieces, one for each material
## and patch of ground. The picture stays the same; the graphics chip is asked
## for it far fewer times. Patches stay small so that fires still light them.

const PATCH := 22.0


## Takes every plain mesh under `things` and returns how many were joined.
static func join(host: Node3D, things: Array) -> int:
	var tools := {}
	var dark := {}
	var used := 0
	for thing: Node3D in things:
		for m: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			if m.get_script() or m.skin or m.material_override or not m.is_visible_in_tree() or not m.mesh is ArrayMesh or m.visibility_range_end > 0.0:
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
				var key := [patch, mat]
				if not tools.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[key] = st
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


## Doors swing and rooms come and go: a house keeps those for itself.
static func _in_house(m: Node, top: Node) -> bool:
	var n := m
	while n and n != top:
		if n is Dwelling:
			return true
		n = n.get_parent()
	return n is Dwelling
