class_name Kid

## A child is not a small grown-up. Takes one of the cast and reshapes it as
## it is loaded: straight trunk, round cheeks, short jaw, small nose, large
## eyes and a high forehead. The texture and the face marks stay as they are.

static func reshape(src: Mesh, skin: Skin, face: Array, tail: bool) -> ArrayMesh:
	var a := src.surface_get_arrays(0)
	if tail:
		_shear(a)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var spot: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var trunk := {}
	var head := {}
	for i in skin.get_bind_count():
		var n := String(skin.get_bind_name(i))
		if n.begins_with("spine") or n in ["pelvis", "root"] or n.begins_with("thigh"):
			trunk[i] = true
		elif n == "Head":
			head[i] = true
	var eyes: Vector4 = face[0]
	var mouth: Vector3 = face[2]
	var l := Vector2(eyes.x, eyes.y)
	var r := Vector2(eyes.z, eyes.w)
	var crown := 0.0
	for v in p:
		crown = maxf(crown, v.y)
	for i in p.size():
		var v := p[i]
		var core := 0.0
		var top := 0.0
		for k in 4:
			var b := bones[i * 4 + k]
			if trunk.has(b):
				core += weights[i * 4 + k]
			elif head.has(b):
				top += weights[i * 4 + k]
		if core > 0.01:
			var chest := _hump(v.y, 1.20, 0.17)
			var waist := _hump(v.y, 1.08, 0.12)
			var hips := _hump(v.y, 0.90, 0.16)
			if v.z > 0.0:
				v.z *= 1.0 - 0.34 * chest * core
				v.z *= 1.0 + 0.10 * waist * core
			v.x *= 1.0 + (0.09 * waist - 0.10 * hips) * core
		if top > 0.01:
			var at := (spot[i] - Vector2(0.5, 0.5)) * 300.0
			var front := smoothstep(-0.01, 0.045, v.z)
			if front > 0.0 and absf(at.y) < 145.0:
				var d := Vector2.ZERO
				var out := 0.0
				# Eyes: everything round them is drawn outwards.
				for e: Vector2 in [l, r]:
					var off := at - e
					d += off * 0.30 * exp(-off.length_squared() / 640.0)
				# A short jaw and a narrow little mouth.
				var below := maxf(mouth.y + 16.0 - at.y, 0.0)
				d.y += below * 0.24
				var lips := at - Vector2(mouth.x, mouth.y)
				d.x -= lips.x * 0.16 * exp(-lips.length_squared() / 900.0)
				# The nose sinks back into the face.
				var tip := Vector2(at.x / 15.0, (at.y - (mouth.y + 30.0)) / 20.0)
				out -= 9.0 * exp(-tip.length_squared())
				# Cheeks.
				for s: float in [-1.0, 1.0]:
					var c := Vector2((at.x - s * 44.0) / 24.0, (at.y - (mouth.y + 14.0)) / 26.0)
					var full := exp(-c.length_squared())
					out += 6.5 * full
					d.x += s * 5.0 * full
				# No brow ridge.
				var ridge := Vector2(at.x / 48.0, (at.y - eyes.y - 17.0) / 11.0)
				out -= 3.0 * exp(-ridge.length_squared())
				v += Vector3(d.x, d.y, out) * 0.001 * front * top
			# The skull is rounder and the forehead higher.
			var up := smoothstep(crown - 0.13, crown, v.y)
			v.y += 0.010 * up * top
		p[i] = v
	a[Mesh.ARRAY_VERTEX] = p
	var out_mesh := ArrayMesh.new()
	out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out_mesh


## Takes the plait off the shoulder: what hung on the chest becomes plain wool
## again, and the hair ends at the nape.
static func _shear(a: Array) -> void:
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var tint: PackedColorArray = a[Mesh.ARRAY_COLOR]
	# How far the chest comes forward on the other side, where nothing hangs.
	var chest := {}
	for v in p:
		if v.x > 0.03 and v.x < 0.16 and v.z > 0.0:
			var key := Vector2i(roundi(v.x / 0.03), roundi(v.y / 0.03))
			chest[key] = maxf(chest.get(key, 0.0), v.z)
	var plait := PackedByteArray()
	plait.resize(p.size())
	var facing: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in p.size():
		var v := p[i]
		if v.x < -0.035 and v.x > -0.16 and v.y > 0.97 and v.y < 1.42 and v.z > 0.0:
			var z: float = chest.get(Vector2i(roundi(-v.x / 0.03), roundi(v.y / 0.03)), 0.0)
			if z == 0.0 and v.y > 1.36:
				z = 0.045 - (v.y - 1.36) * 0.6
			if z > 0.0 and v.z > z - 0.02:
				plait[i] = 1
				v.z = minf(v.z, z)
				facing[i] = Vector3(v.x * 2.5, 0.10 + maxf(v.y - 1.25, 0.0) * 3.0, 1.0).normalized()
		elif v.y >= 1.42 and v.y < 1.50 and v.x < -0.045 and v.z > -0.05:
			v.x = -0.045 + (v.x + 0.045) * 0.12
			v.z = minf(v.z, 0.02)
		if (tint[i].r > 0.4 or v.z < -0.055) and v.y > 1.425 and v.y < 1.56:
			# Cut round at the ears.
			v.y = lerpf(1.56, v.y, 0.42)
			if v.y < 1.54:
				v.x *= 0.90
		p[i] = v
	a[Mesh.ARRAY_NORMAL] = facing
	# Those faces get corners of their own, on a plain piece of the cloth.
	var more := {}
	for what: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if a[what] != null:
			more[what] = a[what].size() / p.size()
	var made := {}
	for t in index.size() / 3:
		var any := 0
		for k in 3:
			any += plait[index[t * 3 + k]]
		if any == 0 or (p[index[t * 3]].y > 1.43):
			continue
		for k in 3:
			var old := index[t * 3 + k]
			if not made.has(old):
				made[old] = p.size()
				var v := p[old]
				p.append(v)
				uv.append(Vector2(0.075 + (v.x + 0.09) * 0.55, 0.46 - pingpong(v.y * 0.55, 0.075) + 0.037))
				tint.append(Color(0, 1, 1, tint[old].a))
				for what: int in more:
					var n: int = more[what]
					var list: Variant = a[what]
					for m in n:
						list.append(list[old * n + m])
					a[what] = list
			index[t * 3 + k] = made[old]
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = index
	a[Mesh.ARRAY_COLOR] = tint


static func _hump(y: float, at: float, wide: float) -> float:
	var t := clampf(1.0 - absf(y - at) / wide, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
