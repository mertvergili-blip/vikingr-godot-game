class_name Norse

## Norse houses in four builds: the tarred "hall" under shingles, the plank
## house under "reed" thatch, the "log" house under turf and the timber-framed
## "daub" house under golden straw. Sheets are mapped in metres.

## How many metres one tile of each sheet covers, across and down.
const SHEETS := {
	"straw": Vector2(6.4, 1.0), "reed": Vector2(3.4, 2.0), "shingle": Vector2(8.0, 3.5), "turf": Vector2(5.0, 1.7),
	"tar": Vector2(2.6, 2.6), "daub": Vector2(2.4, 2.4), "stones": Vector2(2.1, 1.25), "masonry": Vector2(5.4, 2.0),
	"wicker": Vector2(1.9, 1.0), "log": Vector2(1.0, 4.2), "logend": Vector2(1.0, 1.0), "hide": Vector2(0.8, 0.8),
}
const LIFT := 0.55
const LOG := 0.165


## Painted brighter than they stand in daylight; these bring them down.
const TONES := {
	"straw": Color(0.74, 0.64, 0.50), "log": Color(0.66, 0.53, 0.42), "logend": Color(0.74, 0.60, 0.48), "daub": Color(0.66, 0.55, 0.42),
	"stones": Color(0.72, 0.70, 0.66), "turf": Color(0.62, 0.66, 0.52), "masonry": Color(0.86, 0.82, 0.76), "wicker": Color(0.85, 0.75, 0.64),
}


static func sheet(base: String, tint := Color.WHITE) -> StandardMaterial3D:
	var s: Vector2 = SHEETS[base]
	return Mats.sheet(base, tint * (TONES.get(base, Color.WHITE) as Color), s)


static func timber(warm := false) -> Material:
	return Mats.textured("planks", Color(0.92, 0.76, 0.62) if warm else Color(0.62, 0.54, 0.48))


## Point on the roof: side s, part t of the way from ridge to eaves, and how
## far off the surface.
static func _on(profile: Array, s: float, t: float, z: float, over: float, off := 0.0) -> Vector3:
	var total := 0.0
	for k in 3:
		total += (profile[k] as Vector2).distance_to(profile[k + 1])
	var left := t * total
	for k in 3:
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[k + 1]
		var d := a.distance_to(b)
		if left <= d or k == 2:
			var p := a.lerp(b, left / d)
			var n := Vector2(a.y - b.y, b.x - a.x).normalized()
			# Straight down underneath, so nothing parts where the slope bends.
			p += n * off if off > 0.0 else Vector2(0, off * 1.15)
			# The two slopes meet on the ridge line.
			if t <= 0.0:
				p.x = 0.0
			return Vector3(p.x * s, p.y + pow(absf(z) / over, 2.0) * LIFT * (1.0 - t), z)
		left -= d
	return Vector3.ZERO


## Underside of the roof above x at the given z.
static func _under(profile: Array, x: float, z: float, over: float) -> float:
	var ax := absf(x)
	var eaves: float = profile[3].x
	return Structures._roof_y(profile, ax) + pow(absf(z) / over, 2.0) * LIFT * (1.0 - ax / eaves) - 0.1


static func _tint(v: float) -> Color:
	return Color(v, v, v)


## One sloping sheet on side s; corners given from ridge to eaves.
static func _slab(kit: MeshKit, mat: Material, s: float, p: Array, uv: Array, tone: Array, facing := Vector3.ZERO) -> void:
	var q := p.duplicate()
	var w := uv.duplicate()
	var c := tone.duplicate()
	if s > 0.0:
		q.reverse()
		w.reverse()
		c.reverse()
	kit.sheet(mat, q, w, c, facing)


static func roof(kit: MeshKit, snow: MeshKit, profile: Array, over: float, cover: String, seed_value := 0.0) -> void:
	var total := 0.0
	for k in 3:
		total += (profile[k] as Vector2).distance_to(profile[k + 1])
	var mat := sheet(cover)
	var course: float = {"straw": 0.9, "reed": 1.05, "shingle": 1.05, "turf": 0.9}[cover]
	var rows := maxi(roundi(total / course), 3)
	var step: float = {"straw": 0.10, "reed": 0.09, "shingle": 0.05, "turf": 0.0}[cover]
	var thick: float = {"straw": 0.34, "reed": 0.28, "shingle": 0.14, "turf": 0.30}[cover]
	var segs := 10
	var lumpy := func(r: int, i: int, s: float) -> float:
		if cover != "turf":
			return step * (0.75 + 0.5 * absf(sin(i * 2.9 + r * 4.3 + s + seed_value)))
		return 0.05 + 0.07 * sin(i * 2.1 + r * 3.7 + s * 1.3 + seed_value)
	for s: float in [-1.0, 1.0]:
		for i in segs:
			var z0 := lerpf(-over, over, float(i) / segs)
			var z1 := lerpf(-over, over, float(i + 1) / segs)
			for r in rows:
				var t0 := float(r) / rows
				var t1 := float(r + 1) / rows
				var up: float = 0.0 if cover != "turf" else lumpy.call(r, i, s)
				var up1: float = 0.0 if cover != "turf" else lumpy.call(r, i + 1, s)
				var lo0: float = lumpy.call(r + 1, i, s)
				var lo1: float = lumpy.call(r + 1, i + 1, s)
				var a := _on(profile, s, t0, z0, over, up)
				var b := _on(profile, s, t0, z1, over, up1)
				var c := _on(profile, s, t1, z1, over, lo1)
				var d := _on(profile, s, t1, z0, over, lo0)
				# Straw lies in courses, each one a whole tile down; the rest runs on.
				var v0 := 0.0 if cover == "straw" else t0 * total
				var v1 := 0.97 if cover == "straw" else t1 * total
				if cover == "shingle":
					v0 = r * 1.05
					v1 = v0 + 1.05
				var high := 0.74 if step > 0.06 else (0.9 if r > 0 else 1.0)
				var tone := [_tint(high), _tint(high), Color.WHITE, Color.WHITE]
				_slab(kit, mat, s, [a, b, c, d], [Vector2(z0, v0), Vector2(z1, v0), Vector2(z1, v1), Vector2(z0, v1)], tone)
				if r < rows - 1 and step > 0.0:
					_slab(kit, mat, s, [d, c, _on(profile, s, t1, z1, over), _on(profile, s, t1, z0, over)], [Vector2(z0, v1 - 0.1), Vector2(z1, v1 - 0.1), Vector2(z1, v1), Vector2(z0, v1)], [_tint(0.66), _tint(0.66), _tint(0.36), _tint(0.36)], Vector3(s, 0.8, 0).normalized())
				if r == rows - 1:
					var e0 := d - Vector3(0, thick, 0)
					var e1 := c - Vector3(0, thick, 0)
					_slab(kit, mat if cover != "turf" else Mats.textured("dirt", Color(0.8, 0.75, 0.7)), s, [d, c, e1, e0], [Vector2(z0, v1 - 0.3), Vector2(z1, v1 - 0.3), Vector2(z1, v1), Vector2(z0, v1)], [_tint(0.8), _tint(0.8), _tint(0.4), _tint(0.4)], Vector3(s, 0.35, 0).normalized())
			# Boards seen from below, bending where the cover does.
			for r in rows:
				var b0 := float(r) / rows
				var b1 := float(r + 1) / rows
				var q := [_on(profile, s, b0, z0, over, -thick), _on(profile, s, b0, z1, over, -thick), _on(profile, s, b1, z1, over, -thick), _on(profile, s, b1, z0, over, -thick)]
				_slab(kit, timber(), -s, q, [Vector2(z0, r) * 0.4, Vector2(z1, r) * 0.4, Vector2(z1, r + 1) * 0.4, Vector2(z0, r + 1) * 0.4], [_tint(0.7), _tint(0.7), _tint(0.7), _tint(0.7)])
			for k in 3:
				# Snow lies on top, thicker towards the eaves, with a lip at the edge.
				var deep := [_on(profile, s, k / 3.0, z0, over, 0.17), _on(profile, s, k / 3.0, z1, over, 0.17), _on(profile, s, (k + 1) / 3.0, z1, over, 0.17), _on(profile, s, (k + 1) / 3.0, z0, over, 0.17)]
				var flat := [Vector2(z0, k) * 0.3, Vector2(z1, k) * 0.3, Vector2(z1, k + 1) * 0.3, Vector2(z0, k + 1) * 0.3]
				_slab(snow, Mats.snow(), s, deep, flat, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
				if k == 2:
					var lip := [deep[3], deep[2], deep[2] - Vector3(0, 0.25, 0), deep[3] - Vector3(0, 0.25, 0)]
					_slab(snow, Mats.snow(), s, lip, flat, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		# The cut edge of the roof over each gable.
		for e: float in [-1.0, 1.0]:
			for r in rows:
				var i := 0 if e < 0.0 else segs
				var hi: float = 0.0 if cover != "turf" else lumpy.call(r, i, s)
				var q := [_on(profile, s, float(r) / rows, e * over, over, hi), _on(profile, s, float(r + 1) / rows, e * over, over, lumpy.call(r + 1, i, s)),
					_on(profile, s, float(r + 1) / rows, e * over, over, -thick), _on(profile, s, float(r) / rows, e * over, over, -thick)]
				var uv := [Vector2(r * course, 0.55), Vector2((r + 1) * course, 0.55), Vector2((r + 1) * course, 0.95), Vector2(r * course, 0.95)]
				_slab(kit, mat if cover != "turf" else Mats.textured("dirt", Color(0.8, 0.75, 0.7)), -s * e, q, uv, [_tint(0.9), _tint(0.9), _tint(0.5), _tint(0.5)])


## Gable wall filled right up to the roof, darker where the roof shades it.
## A doorway is left open when `gap` (width, top edge) is given.
static func _gable(kit: MeshKit, mat: Material, profile: Array, half: float, z: float, out: float, over: float, gap := Vector2.ZERO) -> void:
	var xs: Array[float] = []
	for i in 13:
		xs.append(lerpf(-half, half, i / 12.0))
	if gap.x > 0.0:
		xs = xs.filter(func(x: float) -> bool: return absf(absf(x) - gap.x * 0.5) > 0.12)
		xs.append_array([-gap.x * 0.5, gap.x * 0.5])
		xs.sort()
	for i in xs.size() - 1:
		var x0 := xs[i]
		var x1 := xs[i + 1]
		var y0 := _under(profile, x0, z, over)
		var y1 := _under(profile, x1, z, over)
		var m0 := minf(1.9, y0 - 0.1)
		var m1 := minf(1.9, y1 - 0.1)
		var through := gap.x > 0.0 and absf(x0 + x1) * 0.5 < gap.x * 0.5
		if through:
			m0 = gap.y
			m1 = gap.y
		var low := [Vector3(x0, m0, z), Vector3(x1, m1, z), Vector3(x1, -0.1, z), Vector3(x0, -0.1, z)]
		var top := [Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x1, m1, z), Vector3(x0, m0, z)]
		for part: Array in [[low, [_tint(1.0), _tint(1.0), _tint(0.72), _tint(0.72)]], [top, [_tint(0.5), _tint(0.5), _tint(1.0), _tint(1.0)]]]:
			if through and part[0] == low:
				continue
			var uv: Array = part[0].map(func(p: Vector3) -> Vector2: return Vector2(p.x * out, -p.y))
			_slab(kit, mat, -out, part[0], uv, part[1])


static func _side(kit: MeshKit, mat: Material, s: float, x: float, wall: float, l: float) -> void:
	var n := maxi(int(l), 2)
	for i in n:
		var z0 := lerpf(-l, l, float(i) / n)
		var z1 := lerpf(-l, l, float(i + 1) / n)
		for part: Array in [[wall + 0.25, wall - 0.5, 0.5, 1.0], [wall - 0.5, -0.1, 1.0, 0.72]]:
			var p := [Vector3(s * x, part[0], z0), Vector3(s * x, part[0], z1), Vector3(s * x, part[1], z1), Vector3(s * x, part[1], z0)]
			var uv: Array = p.map(func(v: Vector3) -> Vector2: return Vector2(-v.z * s, -v.y))
			_slab(kit, mat, s, p, uv, [_tint(part[2]), _tint(part[2]), _tint(part[3]), _tint(part[3])])


## Rounded field stones in a row from a to b.
static func stones(kit: MeshKit, a: Vector3, b: Vector3, r := 0.24, seed_value := 0.0) -> void:
	var dir := (b - a).normalized()
	var run := 0.0
	var i := 0
	while run < a.distance_to(b) - 0.1:
		var w := 0.42 + 0.3 * absf(sin(i * 3.7 + seed_value))
		var f := r * (0.85 + 0.3 * absf(sin(i * 5.3 + seed_value * 2.0)))
		var m := a + dir * (run + w * 0.5) + Vector3(0, 0.03 * sin(i * 2.1), 0)
		var v := 0.75 + 0.35 * absf(sin(i * 1.9 + seed_value))
		kit.tube(Mats.textured("rock", Color(0.66, 0.64, 0.62)), [m - dir * w * 0.52, m - dir * w * 0.34, m + dir * w * 0.3, m + dir * w * 0.52], [f * 0.35, f * 0.95, f, f * 0.3], 7, 0.6, Color(v, v, v))
		run += w
		i += 1


static func timber_log(kit: MeshKit, a: Vector3, b: Vector3, r := LOG, tone := 1.0) -> void:
	kit.tube(sheet("log"), [a, b], [r, r], 8, 1.0, _tint(tone))
	var dir := (b - a).normalized()
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	for e: float in [-1.0, 1.0]:
		var at := b if e > 0.0 else a
		var y := x.cross(dir * e)
		var ring: Array = []
		var uv: Array = []
		for i in 8:
			var t := -TAU * i / 8.0
			ring.append(at + (x * cos(t) + y * sin(t)) * r)
			uv.append(Vector2(0.5 + cos(t) * 0.48, 0.5 + sin(t) * 0.48))
		for k: int in [1, 3, 5]:
			var q := [ring[0], ring[k], ring[k + 1], ring[k + 2]]
			var w := [uv[0], uv[k], uv[k + 1], uv[k + 2]]
			if (q[2] - q[0] as Vector3).cross(q[1] - q[0]).dot(dir * e) < 0.0:
				q.reverse()
				w.reverse()
			kit.quad(sheet("logend"), q, w)


static func _log_walls(kit: MeshKit, profile: Array, w: float, l: float, wall: float, over: float, door := Vector2.ZERO) -> void:
	var gap := LOG * 1.82
	var rows := int((wall + 0.1) / gap)
	for r in rows:
		for s: float in [-1.0, 1.0]:
			timber_log(kit, Vector3(s * w, 0.3 + r * gap, -l - 0.32), Vector3(s * w, 0.3 + r * gap, l + 0.32), LOG, 0.9 + 0.14 * sin(r * 2.7 + s))
	var y := 0.3 + gap * 0.5
	var i := 0
	while true:
		var half := w + 0.32
		if i >= rows:
			half = w
			while half > 0.0 and _under(profile, half, l, over) < y + LOG + 0.12:
				half -= 0.05
		if half < 0.25:
			break
		for s: float in [-1.0, 1.0]:
			var tone := 0.9 + 0.14 * sin(i * 3.1 + s)
			if s > 0.0 and y - LOG < door.y:
				# Sawn through for the doorway.
				for e: float in [-1.0, 1.0]:
					timber_log(kit, Vector3(e * half, y, l), Vector3(e * (door.x * 0.5 + 0.08), y, l), LOG, tone)
				continue
			timber_log(kit, Vector3(-half, y, s * l), Vector3(half, y, s * l), LOG, tone)
		y += gap
		i += 1


static func _barge(kit: MeshKit, profile: Array, over: float, heads: bool, ridge: float) -> void:
	for e: float in [-1.0, 1.0]:
		var zz := e * (over + 0.05)
		for side: float in [-1.0, 1.0]:
			for k in 4:
				kit.beam(timber(), _on(profile, side, (k + 1) / 4.0, e * over, over, -0.04) + Vector3(0, 0, e * 0.05), _on(profile, side, k / 4.0, e * over, over, -0.04) + Vector3(0, 0, e * 0.05), 0.12, 0.40)
			if heads:
				var base := Vector3(0, ridge + 0.42, zz)
				kit.tube(timber(), [base - Vector3(-side * 0.3, 0.38, 0), base, base + Vector3(-side * 0.45, 0.5, 0), base + Vector3(-side * 0.6, 1.0, 0), base + Vector3(-side * 0.95, 1.25, 0), base + Vector3(-side * 1.25, 1.1, 0)], [0.12, 0.13, 0.13, 0.11, 0.13, 0.03], 6)
		if not heads:
			kit.box(timber(), Transform3D(Basis(), Vector3(0, ridge + LIFT - 0.18, zz + e * 0.06)), Vector3(0.22, 0.72, 0.14))


static func _frame(kit: MeshKit, profile: Array, w: float, l: float, wall: float, over: float, dw: float, dh: float) -> void:
	var wood := timber(true)
	var bays := maxi(roundi(l * 2.0 / 2.4), 2)
	for s: float in [-1.0, 1.0]:
		for i in bays + 1:
			kit.beam(wood, Vector3(s * (w + 0.02), -0.2, -l + l * 2.0 * i / bays), Vector3(s * (w + 0.02), wall + 0.1, -l + l * 2.0 * i / bays), 0.24)
		kit.beam(wood, Vector3(s * (w + 0.03), 0.32, -l), Vector3(s * (w + 0.03), 0.32, l), 0.2)
		kit.beam(wood, Vector3(s * (w + 0.03), wall, -l), Vector3(s * (w + 0.03), wall, l), 0.2)
		# One panel has lost its clay and shows the wattle.
		kit.box(sheet("wicker"), Transform3D(Basis(), Vector3(s * (w + 0.01), 0.62, s * (l - 0.55))), Vector3(0.03, 0.4, 0.62), 1, 1.0)
	for e: float in [-1.0, 1.0]:
		var z := e * (l + 0.03)
		var beam_y := wall + 0.02
		kit.beam(wood, Vector3(-w - 0.1, beam_y, z), Vector3(w + 0.1, beam_y, z), 0.24)
		kit.beam(wood, Vector3(0, beam_y, z), Vector3(0, _under(profile, 0.0, l, over) - 0.1, z), 0.22)
		for side: float in [-1.0, 1.0]:
			kit.beam(wood, Vector3(side * w * 0.78, beam_y, z), Vector3(side * 0.1, _under(profile, 0.1, l, over) - 0.35, z), 0.17)
			var at := dw * 0.5 + 0.62 if e > 0.0 else w * 0.36
			if at < w - 0.35:
				kit.beam(wood, Vector3(side * at, 0.2, z), Vector3(side * at, beam_y, z), 0.19)
			kit.beam(wood, Vector3(side * w, 0.32, z), Vector3(side * (dw * 0.5 + 0.1 if e > 0.0 else 0.0), 0.32, z), 0.19)
			kit.box(wood, Transform3D(Basis(), Vector3(side * (w - 0.12), beam_y, z + e * 0.14)), Vector3(0.1, 0.1, 0.08))


static func _rope_ridge(kit: MeshKit, ridge: float, over: float) -> void:
	var pts: Array = []
	var radii: Array = []
	for i in 9:
		var z := lerpf(-over - 0.1, over + 0.1, i / 8.0)
		pts.append(Vector3(0, ridge + 0.1 + pow(z / over, 2.0) * LIFT, z))
		radii.append(0.2)
	kit.tube(sheet("straw", Color(0.9, 0.84, 0.76)), pts, radii, 8, 1.0)
	var rope := Mats.textured("bark", Color(1.5, 1.2, 0.85))
	for i in range(0, 9):
		var p: Vector3 = pts[i].lerp(pts[mini(i + 1, 8)], 0.0 if i == 8 else 0.25)
		var e := 1.45 if i == 0 or i == 8 else 1.0
		kit.tube(rope, [p - Vector3(0, 0, 0.09 * e), p - Vector3(0, 0, 0.04), p + Vector3(0, 0, 0.04), p + Vector3(0, 0, 0.09 * e)], [0.2, 0.245 * e, 0.245 * e, 0.2], 8)


## House along Z with its door at +Z. Roof ridge sags like a ship's keel.
## With a room from Interior it is hollow and open at the door.
static func house(length: float, width: float, grand := false, build := "", room := {}) -> Node3D:
	if build == "":
		build = "hall" if grand else "reed"
	var root := Node3D.new()
	root.add_to_group("roof", true)
	var kit := MeshKit.new()
	var snow := MeshKit.new()
	var wall := 2.5 if grand else 2.0
	if room:
		wall = 3.6 if grand else 2.75
	var ridge := wall + width * (0.5 if build == "log" or room else 0.62)
	var w := width * 0.5
	var l := length * 0.5
	var over := l + (0.9 if build != "log" else 0.7)
	var low := ridge - wall
	var profile := [Vector2(0.0, ridge), Vector2(w * 0.35, ridge - low * 0.44), Vector2(w * 0.72, ridge - low * 0.78), Vector2(w + 0.95, wall - 0.28)]
	if build == "log":
		profile = [Vector2(0.0, ridge), Vector2(w * 0.4, ridge - low * 0.37), Vector2(w * 0.8, ridge - low * 0.74), Vector2(w + 0.75, wall - 0.3)]
	var dh := 2.3 if grand else 1.85
	var dw := 1.7 if grand else 1.1
	var gap := Vector2.ZERO
	if room:
		dw = room.gap.x
		dh = room.gap.y
		gap = Vector2(dw, dh + Dwelling.SILL)
	var front := l + 0.02
	root.set_meta("eaves", Vector2(w + 1.15, over + 0.2))

	kit.box(sheet("stones"), Transform3D(Basis(), Vector3(0, -0.35, 0)), Vector3(width + 0.3, 1.1, length + 0.3), 1, 1.0)
	# Houses with a room are made in Blender, see tools/blend_house.py, all but
	# the roof and the plain walls behind. Each build comes in the sizes used.
	var fine := not room.is_empty()
	var kind := build
	if fine and grand:
		kind = "hall" if length > 15.0 else "lodge"
	elif fine and build == "daub" and length > 9.0:
		kind = "home"
	if fine:
		root.add_child(made(kind))
	for s: float in ([] if fine else [-1.0, 1.0]):
		stones(kit, Vector3(s * (w + 0.16), 0.14, -l - 0.1), Vector3(s * (w + 0.16), 0.14, l + 0.1), 0.24, length + s)
		stones(kit, Vector3(s * (w + 0.1), 0.14, l + 0.16), Vector3(s * (dw * 0.5 + 0.3), 0.14, l + 0.16), 0.24, width + s)
	if not fine:
		stones(kit, Vector3(-w, 0.14, -l - 0.16), Vector3(w, 0.14, -l - 0.16), 0.24, 3.0)

	roof(kit, snow, profile, over, {"hall": "shingle", "reed": "reed", "log": "turf", "daub": "straw"}[build], length)
	match build:
		"log":
			_gable(kit, timber(), profile, w, l - 0.02, 1.0, over, gap)
			_gable(kit, timber(), profile, w, -l + 0.02, -1.0, over)
			_side(kit, timber(), 1.0, w - 0.02, wall, l)
			_side(kit, timber(), -1.0, w - 0.02, wall, l)
			if fine:
				# The stacked firewood.
				Structures._solid(root, Vector3(0.7, 1.2, 2.9), Vector3(w + 0.4, 0.5, -1.97))
			else:
				_log_walls(kit, profile, w, l, wall, over, gap)
				_barge(kit, profile, over, false, ridge)
			front = l + 0.16
			for s: float in [-1.0, 1.0]:
				kit.beam(timber(true), _on(profile, s, 1.0, -over, over) - Vector3(0, 0.24, 0), _on(profile, s, 1.0, over, over) - Vector3(0, 0.24, 0), 0.1, 0.2)
			root.add_child(_grass_on(profile, over))
		"daub":
			var clay := sheet("daub")
			_gable(kit, clay, profile, w, l, 1.0, over, gap)
			_gable(kit, clay, profile, w, -l, -1.0, over)
			_side(kit, clay, 1.0, w, wall, l)
			_side(kit, clay, -1.0, w, wall, l)
			if not fine:
				_frame(kit, profile, w, l, wall, over, dw, dh)
			_rope_ridge(kit, ridge, over)
		_:
			var boards := sheet("tar", Color(1.25, 1.18, 1.12) if grand else Color(1.3, 1.2, 1.12))
			_gable(kit, boards, profile, w, l, 1.0, over, gap)
			_gable(kit, boards, profile, w, -l, -1.0, over)
			_side(kit, boards, 1.0, w, wall, l)
			_side(kit, boards, -1.0, w, wall, l)
			var posts := int(length / 2.2)
			for s: float in ([] if fine else [-1.0, 1.0]):
				for i in posts + 1:
					var z := -l + length * i / posts
					kit.beam(timber(), Vector3(s * (w + 0.75), -0.4, z), Vector3(s * (w + 0.08), wall + 0.15, z), 0.2)
					kit.beam(timber(true), Vector3(s * (w + 0.02), 0.2, z), Vector3(s * (w + 0.02), wall + 0.1, z), 0.2)
				# Corner posts, a beam across the gable and its king post.
				var e := s * (l + 0.03)
				kit.beam(timber(true), Vector3(-w - 0.1, wall + 0.25, e), Vector3(w + 0.1, wall + 0.25, e), 0.24)
				kit.beam(timber(true), Vector3(0, wall + 0.25, e), Vector3(0, _under(profile, 0, l, over), e), 0.2)
				for side: float in [-1.0, 1.0]:
					kit.beam(timber(true), Vector3(side * w, 0.1, e), Vector3(side * w, wall + 0.15, e), 0.24)
			if not fine:
				_barge(kit, profile, over, true, ridge)
				kit.beam(timber(), Vector3(0, ridge + 0.5, -over), Vector3(0, ridge + 0.1, -over * 0.45), 0.24)
				kit.beam(timber(), Vector3(0, ridge + 0.1, -over * 0.45), Vector3(0, ridge + 0.1, over * 0.45), 0.24)
				kit.beam(timber(), Vector3(0, ridge + 0.1, over * 0.45), Vector3(0, ridge + 0.5, over), 0.24)
	if fine:
		kit.box(sheet("stones"), _ramp(front + 0.18), Vector3(gap.x + 1.0, 0.2, RAMP.length()), 1, 1.0)
	else:
		_door(kit, dw, dh, front, build, grand, room)
	if grand:
		for s: float in [-1.0, 1.0]:
			Structures.shield(kit, Transform3D(Basis(), Vector3(s * (dw * 0.5 + 1.1), 2.0, l + (0.16 if fine else 0.1))), Color(1.5, 0.45, 0.35) if s < 0.0 else Color(0.4, 0.7, 1.1), 0.46)
			Structures.shield(kit, Transform3D(Basis(), Vector3(s * 0.85, wall + 1.2, l + (0.16 if fine else 0.13))), Color(0.45, 0.75, 1.0) if s < 0.0 else Color(1.5, 0.45, 0.35), 0.4)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Mats.snow_cap(snow))
	root.add_child(_years(profile, w, l, wall, over, dw, build))
	if room:
		_shell(root, room, ridge)
	else:
		Structures._solid(root, Vector3(width + 0.5, 5.0, length + 0.4), Vector3(0, 2.0, 0))
		Structures._solid(root, Vector3(width + 1.9, ridge - wall + 0.6, length + 1.8), Vector3(0, (ridge + wall) * 0.5, 0))
	root.add_child(Structures.smoke(Vector3(0, ridge + 0.3, 0), 0.8))
	return root


static var _made := {}


## A part shaped in Blender, hung with the materials of the game. It is left
## out of Joinery: whole, it grows simpler by itself with the distance.
static func made(part: String) -> MeshInstance3D:
	# On phones the plain walls and the roof behind it throw the shadow.
	var mi := thing(part, not Mats.plain)
	mi.set_meta("whole", true)
	return mi


## Small things from the same workshop, to be joined with their neighbours.
static func thing(part: String, shadow := true) -> MeshInstance3D:
	if _made.is_empty():
		for file: String in ["houses", "yard"]:
			var scene: Node = (load("res://assets/props/%s.glb" % file) as PackedScene).instantiate()
			for n: Node in scene.find_children("*", "MeshInstance3D", true, false):
				var mesh := (n as MeshInstance3D).mesh
				for i in mesh.get_surface_count():
					mesh.surface_set_material(i, _dress(mesh.surface_get_material(i).resource_name))
				_made[String(n.name)] = mesh
			scene.free()
	return Mats.instance(_made[part], shadow)


## Tints as in BASE of the tool; what is darker is so by its own tone.
static func _dress(what: String) -> Material:
	match what:
		"wood":
			return Mats.textured("tar", Color(1.75, 1.40, 1.22))
		"log":
			return Mats.textured("log", Color(0.92, 0.76, 0.62))
		"end":
			return Mats.textured("logend", Color(1.0, 0.82, 0.66))
	return Mats.textured("rock", Color(0.82, 0.80, 0.77))


## What years of rain, smoke and mud leave on a house: splashes round the
## foot, moss on the roof, soot where the smoke gets out, streaks under the
## eaves. One see-through sheet, left out from afar.
static func _years(profile: Array, w: float, l: float, wall: float, over: float, dw: float, build: String) -> MeshInstance3D:
	var mat := Mats.grime()
	var kit := MeshKit.new()
	var off := LOG + 0.02 if build == "log" else 0.075
	# A strip of the picture: 0 mud, 1 soot, 2 moss, 3 streaks.
	var strip := func(row: int, a: Vector3, b: Vector3, low: float, high: float, n: Vector3, strong: float) -> void:
		var u0 := (a.x + a.z) * 0.31
		var u1 := u0 + a.distance_to(b) * 0.31
		var t := Color(1, 1, 1, strong)
		var p := [Vector3(a.x, high, a.z), Vector3(b.x, high, b.z), Vector3(b.x, low, b.z), Vector3(a.x, low, a.z)]
		if (p[2] - p[0] as Vector3).cross(p[1] - p[0]).dot(n) < 0.0:
			p = [p[1], p[0], p[3], p[2]]
		kit.sheet(mat, p, [Vector2(u0, row * 0.25 + 0.004), Vector2(u1, row * 0.25 + 0.004), Vector2(u1, row * 0.25 + 0.246), Vector2(u0, row * 0.25 + 0.246)], [t, t, t, t], n)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(s, 0, 0)
		strip.call(0, Vector3(s * (w + off), 0, -l), Vector3(s * (w + off), 0, l), 0.30, 1.45, n, 0.95)
		strip.call(3, Vector3(s * (w + off), 0, -l), Vector3(s * (w + off), 0, l), wall - 1.3, wall - 0.1, n, 0.8)
		var z := Vector3(0, 0, s)
		var e := s * (l + (0.18 + LOG if build == "log" else off))
		if s > 0.0:
			for q: float in [-1.0, 1.0]:
				strip.call(0, Vector3(q * (dw * 0.5 + 0.2), 0, e), Vector3(q * w, 0, e), 0.30, 1.5, z, 0.95)
		else:
			strip.call(0, Vector3(-w, 0, e), Vector3(w, 0, e), 0.30, 1.45, z, 0.95)
		# Smoke creeps out under the gable and blackens it.
		var top: float = _under(profile, 0.0, l, over)
		var half := 1.0
		var g := [Vector3(-0.12, top - 0.05, e), Vector3(0.12, top - 0.05, e), Vector3(half, top - 1.25, e), Vector3(-half, top - 1.25, e)]
		if s < 0.0:
			g = [g[1], g[0], g[3], g[2]]
		kit.sheet(mat, g, [Vector2(0.35, 0.255), Vector2(0.65, 0.255), Vector2(0.95, 0.496), Vector2(0.05, 0.496)], [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE], z)
	for s: float in [-1.0, 1.0]:
		var segs := 8
		for i in segs:
			var z0 := lerpf(-over, over, float(i) / segs)
			var z1 := lerpf(-over, over, float(i + 1) / segs)
			var sheets := [[1, 0.0, 0.34, 0.95]] if absf(z0 + z1) < over * 0.55 else []
			if build != "log":
				# The side away from the noon sun keeps the damp.
				sheets.append([2, 0.55, 0.98, 1.0 if s < 0.0 else 0.6])
				sheets.append([2, 0.12, 0.55, 0.75 if s < 0.0 else 0.3])
			for k: Array in sheets:
				var steps := 2
				for j in steps:
					var t0 := lerpf(k[1], k[2], float(j) / steps)
					var t1 := lerpf(k[1], k[2], float(j + 1) / steps)
					var v0: float = k[0] * 0.25 + 0.006 + 0.238 * j / steps
					var v1: float = k[0] * 0.25 + 0.006 + 0.238 * (j + 1) / steps
					var u0: float = (z0 * 0.17 + k[1]) if k[0] == 2 else 0.5 + z0 / (over * 0.9)
					var u1: float = (z1 * 0.17 + k[1]) if k[0] == 2 else 0.5 + z1 / (over * 0.9)
					var t := Color(1, 1, 1, k[3])
					_slab(kit, mat, s, [_on(profile, s, t0, z0, over, 0.155), _on(profile, s, t0, z1, over, 0.155), _on(profile, s, t1, z1, over, 0.155), _on(profile, s, t1, z0, over, 0.155)],
						[Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], [t, t, t, t])
	var mi := Mats.instance(kit.commit(), false)
	mi.visibility_range_end = 48.0
	return mi


## Walls, floor, loft and doorstep of a hollow house.
static func _shell(root: Node3D, room: Dictionary, ridge: float) -> void:
	var a: Vector2 = room.half
	var b: Vector2 = room.out + Vector2(0.25, 0.2)
	var gap: Vector2 = room.gap
	var sill := Dwelling.SILL
	var top: float = room.top + sill
	var side := (b.x - gap.x * 0.5) * 0.5
	for s: float in [-1.0, 1.0]:
		Structures._solid(root, Vector3(b.x - a.x, 5.0, b.y * 2.0), Vector3(s * (a.x + b.x) * 0.5, 2.0, 0))
		Structures._solid(root, Vector3(side * 2.0, 5.0, b.y - a.y), Vector3(s * (gap.x * 0.5 + side), 2.0, (a.y + b.y) * 0.5))
	Structures._solid(root, Vector3(b.x * 2.0, 5.0, b.y - a.y), Vector3(0, 2.0, -(a.y + b.y) * 0.5))
	Structures._solid(root, Vector3(gap.x + 0.2, 4.5 - gap.y, b.y - a.y), Vector3(0, sill + gap.y + (4.5 - gap.y) * 0.5, (a.y + b.y) * 0.5))
	Structures._solid(root, Vector3(b.x * 2.0, 1.0, b.y * 2.0), Vector3(0, sill - 0.5, 0))
	Structures._solid(root, Vector3(b.x * 2.0 + 1.4, ridge - top, b.y * 2.0 + 1.4), Vector3(0, (ridge + top) * 0.5, 0))
	var step := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(gap.x + 1.0, 0.2, RAMP.length())
	cs.shape = slab
	step.add_child(cs)
	step.transform = _ramp(b.y - 0.02)
	root.add_child(step)


## The doorstep leans down to the ground: rise and run.
const RAMP := Vector2(0.42, 1.5)


static func _ramp(z: float) -> Transform3D:
	var lean := Basis(Vector3.RIGHT, atan2(RAMP.x, RAMP.y))
	return Transform3D(lean, Vector3(0, Dwelling.SILL - RAMP.x * 0.5, z + RAMP.y * 0.5) - lean.y * 0.1)


static func _door(kit: MeshKit, dw: float, dh: float, z: float, build: String, grand: bool, room := {}) -> void:
	if room:
		_doorway(kit, room, z, timber(build == "daub"))
		if grand:
			_porch(kit, dw, dh + 1.0, z)
		return
	var iron := Structures._iron()
	var wood := timber(build == "daub" or build == "log")
	kit.box(sheet("tar", Color(1.25, 0.98, 0.76) if build in ["log", "daub"] else Color(0.8, 0.72, 0.68)), Transform3D(Basis(), Vector3(0, dh * 0.5 + 0.3, z + 0.03)), Vector3(dw, dh, 0.1), 1, 1.0)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * (dw * 0.5 + 0.12), dh * 0.5 + 0.3, z + 0.08)), Vector3(0.26, dh + 0.1, 0.24))
		# Strap hinges, pointed at the end.
		var y := dh * 0.5 + 0.3 + s * dh * 0.28
		kit.box(iron, Transform3D(Basis(), Vector3(-dw * 0.12, y, z + 0.09)), Vector3(dw * 0.74, 0.07, 0.03))
		kit.box(iron, Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(dw * 0.26, y, z + 0.09)), Vector3(0.1, 0.1, 0.03))
	kit.tube(iron, [Vector3(dw * 0.34, dh * 0.5 + 0.34, z + 0.1), Vector3(dw * 0.40, dh * 0.5 + 0.24, z + 0.12), Vector3(dw * 0.34, dh * 0.5 + 0.14, z + 0.12), Vector3(dw * 0.28, dh * 0.5 + 0.24, z + 0.12), Vector3(dw * 0.34, dh * 0.5 + 0.34, z + 0.1)], [0.016, 0.016, 0.016, 0.016, 0.016], 5)
	kit.box(wood, Transform3D(Basis(), Vector3(0, dh + 0.42, z + 0.1)), Vector3(dw + 0.8, 0.28, 0.3), 0)
	kit.box(sheet("stones"), Transform3D(Basis(), Vector3(0, 0.02, z + 0.65)), Vector3(dw + 0.9, 0.44, 1.1), 1, 1.0)
	if grand:
		_porch(kit, dw, dh + 0.95, z)


## Jambs as deep as the wall, a lintel, a threshold and a worn stone outside.
static func _doorway(kit: MeshKit, room: Dictionary, z: float, wood: Material) -> void:
	var gap: Vector2 = room.gap
	var sill := Dwelling.SILL
	var back: float = room.half.y + 0.11
	var deep := z + 0.2 - back
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * (gap.x * 0.5 + 0.12), sill + gap.y * 0.5, back + deep * 0.5)), Vector3(0.25, gap.y + 0.1, deep))
	kit.box(wood, Transform3D(Basis(), Vector3(0, sill + gap.y + 0.14, back + deep * 0.5)), Vector3(gap.x + 0.8, 0.28, deep + 0.06), 0)
	kit.box(timber(), Transform3D(Basis(), Vector3(0, sill - 0.02, back + deep * 0.5 - 0.05)), Vector3(gap.x, 0.07, deep + 0.1), 0)
	kit.box(sheet("stones"), _ramp(z + 0.18), Vector3(gap.x + 1.0, 0.2, RAMP.length()), 1, 1.0)


## A little shingled roof on carved brackets shelters the hall door.
static func _porch(kit: MeshKit, dw: float, top: float, z: float) -> void:
	for part: Array in [[sheet("shingle"), 0.0, 1.0], [timber(), -0.07, -1.0]]:
		var p := [Vector3(-dw * 0.5 - 0.6, top + part[1], z), Vector3(dw * 0.5 + 0.6, top + part[1], z), Vector3(dw * 0.5 + 0.6, top - 0.38 + part[1], z + 1.05), Vector3(-dw * 0.5 - 0.6, top - 0.38 + part[1], z + 1.05)]
		_slab(kit, part[0], -part[2], p, [Vector2(0, 0), Vector2(dw + 1.2, 0), Vector2(dw + 1.2, 1.05), Vector2(0, 1.05)], [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	kit.beam(timber(true), Vector3(-dw * 0.5 - 0.62, top - 0.42, z + 1.02), Vector3(dw * 0.5 + 0.62, top - 0.42, z + 1.02), 0.12)
	for s: float in [-1.0, 1.0]:
		var x := s * (dw * 0.5 + 0.34)
		kit.tube(timber(true), [Vector3(x, top - 1.15, z + 0.08), Vector3(x, top - 1.0, z + 0.34), Vector3(x, top - 0.72, z + 0.52), Vector3(x, top - 0.45, z + 0.95)], [0.06, 0.09, 0.08, 0.07], 6)


## Blades of grass standing along the ridge and eaves of a turf roof.
static func _grass_on(profile: Array, over: float) -> MeshInstance3D:
	var kit := MeshKit.new()
	var mat := Mats.foliage("tuft.png", Color(0.62, 0.70, 0.42), 0.03)
	var n := int(over * 9.0)
	for i in n:
		var z := lerpf(-over, over, (i + 0.5) / n)
		var s := -1.0 if i % 2 == 0 else 1.0
		var t: float = [0.02, 0.35, 0.0, 0.7, 0.97][i % 5]
		var at := _on(profile, s, t + 0.02, z, over, 0.0)
		var yaw := i * 2.4
		var size := 0.2 + 0.1 * absf(sin(i * 1.7))
		var side := Vector3(cos(yaw), 0, sin(yaw)) * size
		var tall := Vector3(0, size * 1.5, 0)
		kit.quad(mat, [at - side + tall, at + side + tall, at + side, at - side], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Color.WHITE, Vector3.UP)
	return Mats.instance(kit.commit(), false)
