class_name Coat

## Smooth skin over a row of rings [[centre, half width, half height], ...],
## darker along the back and paler below.


static func loft(rings: Array, back: Color, belly: Color, sides := 12) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	back = back.srgb_to_linear()
	belly = belly.srgb_to_linear()
	var turned: Array[bool] = []
	var last := Vector3.ZERO
	for i in rings.size():
		var c: Vector3 = rings[i][0]
		var along: Vector3 = ((rings[mini(i + 1, rings.size() - 1)][0] as Vector3) - (rings[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var up := along.cross(Vector3.RIGHT).normalized()
		# Keeps to one side all the way, or the skin would twist at a joint.
		if (up.dot(last) < 0.0) if last != Vector3.ZERO else (up.y < 0.0):
			up = -up
		last = up
		turned.append(Vector3.RIGHT.cross(up).dot(along) > 0.0)
		for k in sides + 1:
			var a := TAU * k / sides
			st.set_color(belly.lerp(back, smoothstep(-0.7, 0.3, sin(a))))
			st.set_normal((Vector3.RIGHT * cos(a) / maxf(rings[i][1], 0.004) + up * sin(a) / maxf(rings[i][2], 0.004)).normalized())
			st.add_vertex(c + Vector3.RIGHT * cos(a) * rings[i][1] + up * sin(a) * rings[i][2])
	for i in rings.size() - 1:
		for k in sides:
			var o := i * (sides + 1) + k
			var tri := [o, o + 1, o + sides + 2, o, o + sides + 2, o + sides + 1]
			if turned[i]:
				tri.reverse()
			for v: int in tri:
				st.add_index(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.88
	st.set_material(m)
	return Mats.instance(st.commit())
