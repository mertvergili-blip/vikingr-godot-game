class_name Structures

## Procedural Norse buildings, longship, dock and props.


static func _wood() -> Material: return Mats.textured("planks")
static func _dark() -> Material: return Mats.textured("planks", Color(0.5, 0.45, 0.42))
static func _thatch() -> Material: return Mats.textured("thatch", Color(1.1, 1.05, 0.95))
static func _iron() -> Material: return Mats.flat(Color(0.32, 0.33, 0.35), 0.5, 0.7)


static func _solid(root: Node3D, size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	body.position = at
	body.rotation.y = yaw
	root.add_child(body)


static func shield(kit: MeshKit, xf: Transform3D, color: Color, r := 0.42) -> void:
	var rim := _iron()
	var n := 18
	var half := Vector2(0.5, 0.5)
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := Vector2(cos(a), sin(a))
		var q := Vector2(cos(b), sin(b))
		# Board, flange and boss, all from the one picture.
		for ring: Array in [[0.28, 0.065, 1.0, 0.030], [0.18, 0.125, 0.28, 0.065], [0.0, 0.16, 0.18, 0.125]]:
			var at: Array = []
			var uv: Array = []
			for c: Array in [[p, 0], [p, 2], [q, 2], [q, 0]]:
				var w: Vector2 = c[0] * ring[c[1]]
				at.append(xf * Vector3(w.x * r, w.y * r, ring[c[1] + 1] * r / 0.42))
				uv.append(half + w * Vector2(0.495, -0.495))
			at.reverse()
			uv.reverse()
			kit.quad(_painted(color, false), at, uv, Color.WHITE, (xf.basis * Vector3(p.x + q.x, p.y + q.y, 2.0 if ring[0] < 0.2 else 9.0)).normalized())
		kit.quad(_painted(color, true), [xf * Vector3.ZERO, xf * Vector3(p.x * r, p.y * r, 0), xf * Vector3(q.x * r, q.y * r, 0), xf * Vector3.ZERO], [half, half + p * Vector2(-0.495, -0.495), half + q * Vector2(-0.495, -0.495), half], Color.WHITE, -xf.basis.z.normalized())
		kit.beam(rim, xf * Vector3(p.x * r, p.y * r, 0.012), xf * Vector3(q.x * r, q.y * r, 0.012), 0.032)


static func _painted(color: Color, back: bool) -> Material:
	var key := "shield%s%s" % [color, back]
	if not Mats._cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/shield.gdshader")
		mat.set_shader_parameter("look", load("res://assets/props/shield_red%s.jpg" % ("_back" if back else "")))
		mat.set_shader_parameter("paint", Vector3(color.r, color.g, color.b))
		mat.set_shader_parameter("painted", 0.0 if back else 1.0)
		Mats._cache[key] = mat
	return Mats._cache[key]


## Houses are built in Norse; `build` picks hall, reed, log or daub.
static func longhouse(length: float, width: float, grand := false, build := "") -> Node3D:
	return Norse.house(length, width, grand, build)


static func _roof_y(profile: Array, x: float) -> float:
	for k in 3:
		if x <= profile[k + 1].x:
			return lerpf(profile[k].y, profile[k + 1].y, (x - profile[k].x) / (profile[k + 1].x - profile[k].x))
	return profile[3].y


static func barrel() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(_wood(), [Vector3(0, 0, 0), Vector3(0, 0.25, 0), Vector3(0, 0.5, 0), Vector3(0, 0.75, 0), Vector3(0, 1.0, 0)], [0.29, 0.35, 0.37, 0.35, 0.29], 14, 0.5)
	kit.tube(Mats.textured("planks", Color(1.3, 1.2, 1.1)), [Vector3(0, 0.96, 0), Vector3(0, 0.965, 0)], [0.28, 0.005], 14)
	for h: Array in [[0.1, 0.33], [0.32, 0.37], [0.68, 0.37], [0.9, 0.33]]:
		kit.tube(_iron(), [Vector3(0, h[0] - 0.03, 0), Vector3(0, h[0] + 0.03, 0)], [h[1], h[1]], 14)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(0.62, 1.0, 0.62), Vector3(0, 0.5, 0))
	return root


static func crate(size := 0.8) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var h := size * 0.5
	kit.box(_wood(), Transform3D(Basis(), Vector3(0, h, 0)), Vector3.ONE * size * 0.94, 1, 0.8)
	for x: float in [-h, h]:
		for z: float in [-h, h]:
			kit.beam(_dark(), Vector3(x, 0, z), Vector3(x, size, z), 0.09)
	for y: float in [0.03, size]:
		for s: float in [-h, h]:
			kit.beam(_dark(), Vector3(-h, y, s), Vector3(h, y, s), 0.085)
			kit.beam(_dark(), Vector3(s, y, -h), Vector3(s, y, h), 0.085)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3.ONE * size, Vector3(0, h, 0))
	return root


static func signpost() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark", Color(1.3, 1.2, 1.1)), [Vector3(0, -0.4, 0), Vector3(0, 2.0, 0)], [0.09, 0.07], 7)
	kit.box(_wood(), Transform3D(Basis.from_euler(Vector3(0, 0.25, 0.04)), Vector3(0.28, 1.72, 0.04)), Vector3(0.95, 0.24, 0.05), 0, 1.2)
	kit.box(_wood(), Transform3D(Basis.from_euler(Vector3(0, -0.4, -0.03)), Vector3(-0.26, 1.38, 0.04)), Vector3(0.9, 0.22, 0.05), 0, 1.2)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(0.2, 2.0, 0.2), Vector3(0, 1.0, 0))
	return root


static func log_pile() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for row in 3:
		for i in 4 - row:
			var p := Vector3((i - (3 - row) * 0.5) * 0.44, 0.2 + row * 0.38, sin(i * 5.0 + row) * 0.08)
			kit.tube(Mats.textured("bark"), [p - Vector3(0, 0, 1.0), p + Vector3(0, 0, 1.0)], [0.22, 0.21], 9)
			for s: float in [-1.0, 1.0]:
				kit.tube(Mats.textured("planks", Color(1.7, 1.45, 1.15)), [p + Vector3(0, 0, s * 1.0), p + Vector3(0, 0, s * 1.005)], [0.2, 0.01], 9)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(1.8, 1.2, 2.0), Vector3(0, 0.5, 0))
	return root


## Overturned rowing boat.
static func boat() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := 10
	for i in n:
		for s: float in [-1.0, 1.0]:
			for k in 4:
				var p: Array = []
				var uv: Array = []
				for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var t := lerpf(-1.0, 1.0, (i + o.x) / float(n))
					var u := (k + o.y) / 4.0
					var half := 0.72 * pow(maxf(1.0 - t * t, 0.0), 0.55)
					p.append(Vector3(s * half * pow(u, 0.6), 0.62 - 0.62 * pow(u, 1.8) + 0.1 * t * t, t * 2.1))
					uv.append(Vector2(u, t * 1.4))
				if s < 0.0:
					p.reverse()
					uv.reverse()
				p.reverse()
				uv.reverse()
				kit.quad(_wood(), p, uv)
	kit.beam(_dark(), Vector3(0, 0.72, -2.1), Vector3(0, 0.64, 0), 0.08)
	kit.beam(_dark(), Vector3(0, 0.64, 0), Vector3(0, 0.72, 2.1), 0.08)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(1.2, 1.2, 3.8), Vector3(0, 0.2, 0))
	return root


## Open-sided smithy.
static func smithy() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var snow := MeshKit.new()
	for x: float in [-2.0, 2.0]:
		for z: float in [-1.6, 1.6]:
			kit.beam(_dark(), Vector3(x, -0.4, z), Vector3(x, 2.5, z), 0.22)
			_solid(root, Vector3(0.3, 3, 0.3), Vector3(x, 1.2, z))
	for z: float in [-1.6, 1.6]:
		kit.beam(_dark(), Vector3(-2.5, 2.5, z), Vector3(2.5, 2.5, z), 0.2)
	var drop := Vector3(0, -1.65, 2.5)
	for s: float in [-1.0, 1.0]:
		var run := Vector3(0, drop.y, drop.z * s)
		var out := Vector3(0, 2.5, 1.65 * s).normalized()
		var top := Vector3(0, 3.9, 0)
		for r in 3:
			var a := top + run * (r / 3.0)
			var b := top + run * ((r + 1) / 3.0) + out * 0.1
			var under := top + run * ((r + 1) / 3.0) - out * (0.22 if r == 2 else 0.0)
			for part: Array in [[a, b, r * 1.0, r * 1.0 + 1.0, 0.75, 1.0], [b, under, r + 0.9, r + 1.0, 0.6, 0.3]]:
				var q := [part[0] + Vector3(-2.8, 0, 0), part[0] + Vector3(2.8, 0, 0), part[1] + Vector3(2.8, 0, 0), part[1] + Vector3(-2.8, 0, 0)]
				var uq := [Vector2(-2.8, part[2]), Vector2(2.8, part[2]), Vector2(2.8, part[3]), Vector2(-2.8, part[3])]
				var tone := [Norse._tint(part[4]), Norse._tint(part[4]), Norse._tint(part[5]), Norse._tint(part[5])]
				if s < 0.0:
					q.reverse()
					uq.reverse()
					tone.reverse()
				kit.sheet(Norse.sheet("reed"), q, uq, tone, Vector3(0, 0.8, s).normalized() if part[4] < 0.7 else Vector3.ZERO)
		var p := [top + Vector3(-2.8, 0, 0), top + Vector3(2.8, 0, 0), top + run + Vector3(2.8, 0, 0), top + run + Vector3(-2.8, 0, 0)]
		var uv := [Vector2(0, 0), Vector2(1.7, 0), Vector2(1.7, 1.1), Vector2(0, 1.1)]
		var down: Array = p.map(func(v: Vector3) -> Vector3: return v - out * 0.1)
		if s < 0.0:
			p.reverse()
		else:
			down.reverse()
		kit.quad(_dark(), down, uv)
		snow.quad(Mats.snow(), p.map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0.2, 0)), uv)
		for x: float in [-2.84, 2.84]:
			kit.beam(Norse.timber(), Vector3(x, 4.02, 0), Vector3(x, 4.02, 0) + run * 1.03, 0.1, 0.34)
	kit.beam(_dark(), Vector3(-3.0, 3.95, 0), Vector3(3.0, 3.95, 0), 0.22)
	kit.box(Norse.sheet("tar", Color(1.3, 1.2, 1.12)), Transform3D(Basis(), Vector3(0, 1.1, -1.65)), Vector3(4.0, 2.4, 0.12), 1, 1.0)
	_solid(root, Vector3(4.0, 3, 0.3), Vector3(0, 1.2, -1.65))
	_hearth(kit, Vector3(-0.9, 0, -0.9))
	_solid(root, Vector3(1.5, 1.6, 1.0), Vector3(-0.9, 0.4, -0.9))
	kit.tube(Mats.textured("bark"), [Vector3(0.8, -0.1, 0.3), Vector3(0.8, 0.55, 0.3)], [0.3, 0.27], 10)
	kit.box(_iron(), Transform3D(Basis(), Vector3(0.8, 0.63, 0.3)), Vector3(0.24, 0.16, 0.2))
	kit.box(_iron(), Transform3D(Basis(), Vector3(0.84, 0.77, 0.3)), Vector3(0.64, 0.14, 0.2))
	_solid(root, Vector3(0.6, 1.2, 0.6), Vector3(0.8, 0.5, 0.3))
	for i in 3:
		shield(kit, Transform3D(Basis(), Vector3(-0.1 + i * 0.85, 1.65, -1.55)), [Color(1.4, 0.5, 0.35), Color(0.5, 0.75, 0.5), Color(0.5, 0.65, 1.0)][i], 0.36)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Mats.snow_cap(snow))
	root.add_child(fire_light(Vector3(-0.9, 1.5, -0.6), 5.0, 1.6))
	root.add_child(smoke(Vector3(-0.9, 1.2, -0.9), 0.5))
	return root


## Stone forge: a sooty trough of coals on a mortared base, bellows behind.
static func _hearth(kit: MeshKit, at: Vector3) -> void:
	var soot := Mats.textured("rock", Color(0.26, 0.24, 0.23), 0.6, true)
	kit.box(Norse.sheet("stones"), Transform3D(Basis(), at + Vector3(0, 0.25, 0)), Vector3(1.5, 0.9, 1.0), 1, 1.0)
	for s: float in [-1.0, 1.0]:
		kit.tube(soot, [at + Vector3(-0.78, 0.76, s * 0.42), at + Vector3(0, 0.78, s * 0.46), at + Vector3(0.78, 0.76, s * 0.42)], [0.13, 0.15, 0.13], 7)
		kit.tube(soot, [at + Vector3(s * 0.7, 0.76, -0.45), at + Vector3(s * 0.7, 0.76, 0.45)], [0.14, 0.14], 7)
	kit.box(Mats.flat(Color(0.95, 0.24, 0.03), 1.0, 0.0, 1.4), Transform3D(Basis(), at + Vector3(0, 0.74, 0)), Vector3(1.1, 0.05, 0.64))
	for i in 15:
		var a := i * 2.4
		var r := 0.09 + 0.026 * i
		var p := at + Vector3(cos(a) * r * 1.25, 0.79, sin(a) * r * 0.68)
		kit.box(Mats.flat(Color(0.05, 0.045, 0.045)), Transform3D(Basis.from_euler(Vector3(i * 1.3, a, i * 0.7)), p), Vector3(0.13, 0.07, 0.08))
	# Bellows on their stand.
	var b := at + Vector3(-1.02, 0.95, 0)
	var hide := Norse.sheet("hide")
	kit.tube(hide, [b + Vector3(0.36, -0.1, 0), b + Vector3(0.22, -0.06, 0), b + Vector3(0.05, 0, 0), b + Vector3(-0.14, 0.03, 0), b + Vector3(-0.34, 0.05, 0), b + Vector3(-0.36, 0.05, 0)], [0.05, 0.12, 0.25, 0.22, 0.30, 0.02], 10, 1.0)
	for x: Array in [[0.05, 0.262, 0.0], [-0.33, 0.312, 0.05]]:
		kit.tube(_iron(), [b + Vector3(x[0] - 0.02, x[2], 0), b + Vector3(x[0] + 0.02, x[2], 0)], [x[1], x[1]], 10)
	kit.beam(Norse.timber(true), b + Vector3(-0.4, -1.0, 0), b + Vector3(-0.4, 0.42, 0), 0.11)
	for y: float in [0.25, -0.1]:
		kit.tube(Norse.timber(true), [b + Vector3(-0.4, y, 0), b + Vector3(-0.68, y, 0)], [0.035, 0.04], 6)
	for s: float in [-1.0, 1.0]:
		kit.beam(Norse.timber(true), b + Vector3(-0.4, -0.62, 0), b + Vector3(-0.1, -0.26, s * 0.2), 0.07)


static func campfire() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	for i in 6:
		var a := TAU * i / 6
		kit.tube(Mats.textured("bark", Color(0.6, 0.55, 0.5)), [Vector3(cos(a) * 0.75, 0.05, sin(a) * 0.75), Vector3(cos(a) * -0.05, 0.55, sin(a) * -0.05)], [0.1, 0.07], 6)
	root.add_child(Mats.instance(kit.commit()))
	for i in 11:
		var a := TAU * i / 11
		var r := Mats.instance(Flora.rock(i % 3))
		r.position = Vector3(cos(a) * 1.15, 0.05, sin(a) * 1.15)
		r.scale = Vector3.ONE * 0.24
		r.rotation.y = a * 3.0
		root.add_child(r)
	root.add_child(flames(Vector3(0, 0.15, 0), 1.0))
	root.add_child(smoke(Vector3(0, 1.4, 0), 0.7))
	root.add_child(fire_light(Vector3(0, 1.3, 0), 13.0, 2.2))
	_solid(root, Vector3(1.9, 1.0, 1.9), Vector3(0, 0.3, 0))
	return root


static func bench() -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark"), [Vector3(-1.1, 0.25, 0), Vector3(1.1, 0.25, 0)], [0.27, 0.25], 9)
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.textured("planks", Color(1.7, 1.5, 1.2)), [Vector3(s * 1.1, 0.25, 0), Vector3(s * 1.105, 0.25, 0)], [0.25, 0.01], 9)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(2.2, 0.55, 0.5), Vector3(0, 0.25, 0))
	return root


static func dock(length: float) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := int(length / 0.34)
	for i in n:
		kit.box(_wood(), Transform3D(Basis(Vector3.UP, sin(i * 7.3) * 0.03), Vector3(sin(i * 3.1) * 0.05, sin(i * 5.7) * 0.012, i * 0.34)), Vector3(2.5, 0.09, 0.3), 0)
	for i in int(length / 2.6) + 1:
		for s: float in [-1.0, 1.0]:
			kit.tube(Mats.textured("bark", Color(0.8, 0.75, 0.7)), [Vector3(s * 1.2, -7.0, i * 2.6), Vector3(s * 1.2, 0.55, i * 2.6)], [0.16, 0.14], 7)
	for s: float in [-1.0, 1.0]:
		kit.beam(_dark(), Vector3(s * 0.95, -0.14, 0), Vector3(s * 0.95, -0.14, length - 0.3), 0.18)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(2.5, 0.3, length), Vector3(0, -0.105, length * 0.5 - 0.17))
	return root


## Keeps the sea out of the ship's hull, wherever it floats now.
static func keep_dry(ship: Node3D, sea: ShaderMaterial) -> void:
	sea.set_shader_parameter("to_hull", ship.global_transform.affine_inverse())
	sea.set_shader_parameter("hull_width", load("res://assets/props/longship_hull.png"))
	sea.set_shader_parameter("has_hull", 1.0)


## The same for the hero's own rowing boat.
static func keep_boat_dry(boat: Node3D, sea: ShaderMaterial) -> void:
	sea.set_shader_parameter("to_boat", boat.global_transform.affine_inverse())
	sea.set_shader_parameter("has_boat", 1.0)


## Half the room between the planks of the longship, z metres from amidships.
static func ship_room(z: float) -> float:
	return 1.46 * pow(maxf(1.0 - pow(z / 7.1, 2.0), 0.0), 0.9) - 0.10


## The hull comes from the pictures; floor, mast, sail and rigging are added.
static func longship() -> Node3D:
	var root := Node3D.new()
	var hull: Node3D = (load("res://assets/props/longship.glb") as PackedScene).instantiate()
	var key := "longship_hull"
	if not Mats._cache.has(key):
		var wood := StandardMaterial3D.new()
		wood.albedo_texture = load("res://assets/props/longship%s.jpg" % ("_s" if Mats.plain else ""))
		wood.albedo_color = Color(1.05, 0.94, 0.80)
		wood.roughness = 0.85
		wood.metallic_specular = 0.25
		Mats._cache[key] = wood
	for m: MeshInstance3D in hull.find_children("*", "MeshInstance3D", true, false):
		m.material_override = Mats._cache[key]
	root.add_child(hull)
	var kit := MeshKit.new()
	var rope := Mats.flat(Color(0.30, 0.24, 0.17), 0.95)
	# Loose floor boards at a height to row from.
	for i in 27:
		var z := -4.55 + i * 0.35
		kit.box(_wood(), Transform3D(Basis(), Vector3(0, 0.17 + sin(i * 5.7) * 0.006, z)), Vector3(ship_room(z) * 2.0, 0.06, 0.33), 0)
	var pole := Mats.textured("bark", Color(1.3, 1.2, 1.1))
	kit.tube(pole, [Vector3(0, -0.4, 0), Vector3(0, 7.4, 0)], [0.15, 0.09], 8)
	kit.box(_dark(), Transform3D(Basis(), Vector3(0, 0.30, 0)), Vector3(0.55, 0.24, 1.1), 2)
	kit.tube(_dark(), [Vector3(-3.05, 6.68, -0.16), Vector3(0, 6.74, -0.16), Vector3(3.05, 6.68, -0.16)], [0.05, 0.085, 0.05], 6)
	# A striped sail with the wind behind it, reef lines hanging on its face.
	var red := Mats.textured("cloth", Color(0.50, 0.12, 0.09), 1.0)
	var cream := Mats.textured("cloth", Color(0.88, 0.79, 0.62), 1.0)
	# Seen from the deck the light comes through the cloth.
	var red_in := Mats.textured("cloth", Color(0.95, 0.20, 0.13), 1.0)
	var cream_in := Mats.textured("cloth", Color(1.55, 1.25, 0.88), 1.0)
	var cols := 18
	var rows := 9
	for c in cols:
		for r in rows:
			var p: Array = []
			var uv: Array = []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				p.append(_sail_at(float(c + o.x) / cols, float(r + o.y) / rows))
				uv.append(Vector2(float(c + o.x) / cols * 6.0, float(r + o.y) / rows * 5.0))
			var q: Array = p.duplicate()
			q.reverse()
			var uq := uv.duplicate()
			uq.reverse()
			var mat: Material = red if c % 4 < 2 else cream
			var soil := Color.WHITE.darkened(0.16 * float(r) / rows + 0.05 * absf(sin(c * 2.3 + r)))
			kit.quad(red_in if c % 4 < 2 else cream_in, p, uv, soil)
			kit.quad(mat, q, uq, soil)
	for v: float in [0.55, 0.72]:
		for k in 10:
			var at := _sail_at((k + 0.5) / 10.0, v) + Vector3(0, 0, 0.02)
			kit.beam(rope, at, at + Vector3(0.02, -0.42, 0.03), 0.022)
	for s: float in [-1.0, 1.0]:
		kit.beam(rope, Vector3(0, 7.2, 0), Vector3(0, 2.3, s * 6.55), 0.03)
		for z: float in [-0.9, 0.5, 1.5]:
			kit.beam(rope, Vector3(0, 7.0, 0), Vector3(s * 1.42, 0.95, z), 0.028)
		kit.beam(rope, Vector3(s * 3.0, 6.68, -0.16), Vector3(s * 0.95, 1.1, 4.4), 0.022)
		kit.beam(rope, _sail_at(0.5 + s * 0.5, 1.0), Vector3(s * 1.35, 0.95, 2.2), 0.028)
	root.add_child(Mats.instance(kit.commit()))
	_solid(root, Vector3(3.0, 2.6, 13.4), Vector3(0, 0.3, 0))
	return root


static func _sail_at(u: float, v: float) -> Vector3:
	var belly := sin(u * PI) * sin(v * PI * 0.85)
	return Vector3(lerpf(-2.85, 2.85, u) * (1.0 - 0.05 * sin(v * PI)), 6.62 - v * 4.2 + 0.28 * sin(u * PI) * v * v, -0.20 - belly * 1.05)


static func wattle_fence(a: Vector3, b: Vector3) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	var n := maxi(int(a.distance_to(b) / 1.5), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		kit.tube(Mats.textured("bark"), [p + Vector3(0, -0.5, 0), p + Vector3(0, 1.15, 0)], [0.085, 0.07], 6)
	for h: float in [0.35, 0.65, 0.95]:
		for i in n:
			var p := a.lerp(b, float(i) / n) + Vector3(0, h + sin(i * 4.0 + h * 9.0) * 0.04, 0)
			var q := a.lerp(b, float(i + 1) / n) + Vector3(0, h + sin(i * 5.0 + 4.0 + h * 9.0) * 0.04, 0)
			kit.tube(Mats.textured("bark", Color(1.3, 1.2, 1.1)), [p, q], [0.045, 0.04], 5)
	root.add_child(Mats.instance(kit.commit()))
	var d := b - a
	_solid(root, Vector3(0.25, 2.4, d.length()), (a + b) * 0.5 + Vector3(0, 0.6, 0), atan2(d.x, d.z))
	return root


static func rune_stone(height: float, seed_value: int) -> Node3D:
	var root := Node3D.new()
	var mi := Mats.instance(Flora.rock(seed_value % 3, Vector3(0.42, 1.0, 0.24)))
	mi.scale = Vector3.ONE * height * 0.62
	mi.position.y = height * 0.42
	root.add_child(mi)
	_solid(root, Vector3(height * 0.5, height, height * 0.35), Vector3(0, height * 0.5, 0))
	return root


static func fire_light(at: Vector3, radius: float, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.set_script(load("res://scripts/fire_light.gd"))
	l.position = at
	l.omni_range = radius
	l.light_energy = energy
	l.light_color = Color(1.0, 0.58, 0.25)
	return l


static func _soft_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.95, 0.5)
	return t


static func _particles(at: Vector3, amount: int, life: float, size: float, additive: bool, colors: Array, scales: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_dot()
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray(colors)
	p.color_ramp = g
	var c := Curve.new()
	c.max_value = 4.0
	c.add_point(Vector2(0, scales[0]))
	c.add_point(Vector2(1, scales[1]))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func flames(at: Vector3, size: float) -> CPUParticles3D:
	var p := _particles(at, 26, 0.8, 0.75 * size, true, [Color(1, 0.75, 0.3, 0.0), Color(1, 0.42, 0.1, 0.75), Color(0.7, 0.08, 0.0, 0.0)], [1.0, 0.25])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28 * size
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = 0.9 * size
	p.initial_velocity_max = 1.9 * size
	return p


static func smoke(at: Vector3, size: float) -> CPUParticles3D:
	var p := _particles(at, 16, 6.0, 1.0 * size, false, [Color(0.45, 0.45, 0.47, 0.0), Color(0.5, 0.5, 0.52, 0.2), Color(0.62, 0.64, 0.67, 0.0)], [0.8, 3.6])
	p.direction = Vector3.UP
	p.spread = 9.0
	p.gravity = Vector3(0.18, 0.06, 0.05)
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.1
	return p
