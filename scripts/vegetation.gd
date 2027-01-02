extends Node3D

## Forest, boulders and grass. Trees near the village are choppable
## ResourceTree scenes; the forest further out is instanced scenery.

@export var terrain_path: NodePath
@export var random_seed := 7
## Scenery only: no choppable trees, fewer and broader ones.
@export var wild := false

const ResourceTree := preload("res://scenes/resource_tree.tscn")
const GRASS_RADIUS := 78.0
const SLICES := 8
## Distance to the middle of a slice from which plain trees will do.
const PLAIN_FROM := 62.0

var _rng := RandomNumberGenerator.new()
## Wider patches on a phone: fewer pieces to draw.
var CHUNK := 26.0 if Mats.plain else 18.0
var _terrain: Node
var _meadow: Meadow
var _body := StaticBody3D.new()


func _ready() -> void:
	add_to_group("vegetation")
	_rng.seed = random_seed
	_terrain = get_node(terrain_path)
	add_child(_body)
	_plant_trees()
	_place_rocks()
	_grow_grass()
	_meadow = Meadow.grow(_terrain as Terrain)
	add_child(_meadow)


func _point(r_min: float, r_max: float) -> Vector2:
	var a := _rng.randf() * TAU
	return Vector2(cos(a), sin(a)) * sqrt(lerpf(r_min * r_min, r_max * r_max, _rng.randf()))


func _plant_trees() -> void:
	var placed: Array[Vector2] = []
	var far := [[], [], [], []]
	var near := 46 if wild else 0
	var choppable := [[], [], [], []]
	var want := 150 if wild else 520
	for i in 4000:
		if placed.size() >= want:
			break
		var p := _point(31.0, 62.0) if near < 46 else _point(50.0, 165.0)
		var new_ground: bool = not wild and Terrain.settled(p)
		_terrain.shaped = not new_ground
		var y: float = _terrain.get_height(p.x, p.y)
		if y < 1.4 or y > 34.0 or _terrain.slope(p.x, p.y) > 0.75 or _terrain.path_amount(p.x, p.y) > 0.01:
			continue
		if _terrain.is_cleared(p):
			continue
		if placed.any(func(q: Vector2) -> bool: return q.distance_squared_to(p) < 12.0):
			continue
		placed.append(p)
		var kind := 3 if _rng.randf() < (0.8 if wild else 0.16) and y < 14.0 else _rng.randi() % 3
		var size := _rng.randf_range(0.75, 1.25)
		if near < 46:
			near += 1
			var tree := ResourceTree.instantiate()
			tree.kind = kind
			tree.size = size
			tree.position = Vector3(p.x, y, p.y)
			tree.rotation.y = _rng.randf() * TAU
			add_child(tree)
			choppable[kind].append(tree)
			continue
		var turn := _rng.randf() * TAU
		if new_ground:
			_terrain.shaped = true
			y = _terrain.get_height(p.x, p.y)
			if y < 1.4 or _terrain.slope(p.x, p.y) > 0.75 or Terrain.SITES.any(func(s: Array) -> bool: return p.distance_to(s[0]) < s[1] + 3.0):
				continue
		far[kind].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(p.x, y, p.y)))
		if p.length() < 100.0:
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.3
			cyl.height = 4.0
			cs.shape = cyl
			cs.position = Vector3(p.x, y + 2.0, p.y)
			_body.add_child(cs)
	_terrain.shaped = true
	_undergrowth(placed)
	for kind in 4:
		if choppable[kind].is_empty():
			continue
		var grove := Flora.multimesh(Flora.tree_mesh(kind), choppable[kind].map(func(t: Node3D) -> Transform3D: return t.transform * Transform3D(Basis.from_scale(Vector3.ONE * t.size), Vector3.ZERO)))
		for i in choppable[kind].size():
			choppable[kind][i].stand_in(grove.multimesh, i)
		add_child(grove)
	if Mats.plain:
		_plant_plain(far)
		return
	for kind in 4:
		for part: Array in _split(far[kind]):
			var forest := Flora.multimesh(Flora.tree_mesh(kind), part)
			# Mostly beyond shadow range; skipping them halves the triangle count.
			forest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(forest)


## Ferns, shrubs and fallen trunks keep to the feet of the trees.
func _undergrowth(trees: Array[Vector2]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed + 5
	var sets := [[], [], []]
	for t in trees:
		if t.length() > 88.0:
			continue
		for i in rng.randi_range(1, 4):
			var kind: int = [0, 0, 0, 0, 1, 1, 2][rng.randi() % 7]
			if kind == 2 and i > 0:
				kind = 0
			var p := t + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.9, 3.2 if kind < 2 else 2.4)
			var y: float = _terrain.get_height(p.x, p.y)
			if y < 1.5 or _terrain.path_amount(p.x, p.y) > 0.01 or _terrain.is_cleared(p) or Terrain.settled(p) or _terrain.slope(p.x, p.y) > (0.6 if kind < 2 else 0.22):
				continue
			var s := rng.randf_range(0.8, 1.45) if kind < 2 else rng.randf_range(0.8, 1.15)
			sets[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, y - 0.03, p.y)))
	for kind in 3:
		for part: Array in _split(sets[kind], 5 if Mats.plain else SLICES, 200.0):
			var mi := Flora.multimesh([Flora.fern(), Flora.bush(), Flora.windfall()][kind], part)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)


## Phones: full trees only in the nearest ring and only when close; beyond it
## two kinds of plain ones, each drawn in a single go.
func _plant_plain(far: Array) -> void:
	var plain := [[], []]
	for kind in 4:
		for part: Array in _split(far[kind], 4, 62.0):
			var close: bool = Vector2(part[0].origin.x, part[0].origin.z).length() <= 62.0
			if close:
				var forest := Flora.multimesh(Flora.tree_mesh(kind), part)
				forest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				forest.visibility_range_end = PLAIN_FROM
				add_child(forest)
				var dim := Flora.multimesh(Flora.far_tree(kind == 3), part.map(_as_plain.bind(kind)))
				dim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				dim.visibility_range_begin = PLAIN_FROM
				add_child(dim)
			else:
				plain[1 if kind == 3 else 0].append_array(part.map(_as_plain.bind(kind)))
	for birch in 2:
		for part: Array in _split(plain[birch]):
			var woods := Flora.multimesh(Flora.far_tree(birch == 1), part)
			woods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(woods)


## The three conifers share one plain shape, each at its own height.
func _as_plain(t: Transform3D, kind: int) -> Transform3D:
	var k: float = [1.0, 7.0 / 8.5, 10.5 / 8.5, 1.0][kind]
	return t * Transform3D(Basis.from_scale(Vector3(lerpf(1.0, k, 0.5), k, lerpf(1.0, k, 0.5))), Vector3.ZERO)


func _place_rocks() -> void:
	var sets := [[], [], []]
	for i in 260:
		var p := _point(25.0, 150.0)
		var y: float = _terrain.get_height(p.x, p.y)
		if y < -1.5 or _terrain.path_amount(p.x, p.y) > 0.0:
			continue
		var s := _rng.randf_range(0.25, 0.9) if p.length() < 45.0 else _rng.randf_range(0.5, 2.4)
		sets[i % 3].append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, 0)).scaled(Vector3.ONE * s), Vector3(p.x, y - s * 0.1, p.y)))
		if s > 0.6 and p.length() < 100.0:
			var cs := CollisionShape3D.new()
			var sp := SphereShape3D.new()
			sp.radius = s * 0.85
			cs.shape = sp
			cs.position = Vector3(p.x, y, p.y)
			_body.add_child(cs)
	if Mats.plain:
		# One shape, turned and sized so variously that nobody sees it is one.
		sets = [sets[0] + sets[1] + sets[2]]
	for v in sets.size():
		for part: Array in _split(sets[v], 6 if Mats.plain else SLICES, 60.0 if Mats.plain else 90.0):
			var off: bool = Mats.plain and Vector2(part[0].origin.x, part[0].origin.z).length() > 60.0
			var mi := Flora.multimesh(Flora.rock(v, Vector3(1.0, 0.7, 1.0), off), part)
			if off:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)


## Sorts scenery into slices around the village, so that what lies behind the
## camera is not drawn at all.
func _split(all: Array, slices := SLICES, ring := 90.0) -> Array:
	var parts := {}
	for t: Transform3D in all:
		var p := Vector2(t.origin.x, t.origin.z)
		var key := Vector2i(int((p.angle() + PI) / TAU * slices) % slices, 1 if p.length() > ring else 0)
		if not parts.has(key):
			parts[key] = []
		parts[key].append(t)
	return parts.values()


func _grow_grass() -> void:
	var chunks: Dictionary = {}
	for i in (9000 if wild else 11000):
		var p := _point(0.0, GRASS_RADIUS)
		if _rng.randf() < smoothstep(25.0, GRASS_RADIUS, p.length()) * 0.3:
			continue
		if _terrain.path_amount(p.x, p.y) > 0.25 or _terrain.slope(p.x, p.y) > 0.6:
			continue
		if _terrain.is_bare(p):
			continue
		var y: float = _terrain.get_height(p.x, p.y)
		if y < 1.05:
			continue
		var key := Vector2i((p / CHUNK).floor())
		if not chunks.has(key):
			chunks[key] = []
		var s := _rng.randf_range(0.6, 1.35)
		chunks[key].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.7, 1.2), s)), Vector3(p.x, y - 0.04, p.y)))
	_sow_flowers(chunks)
	var mesh := Flora.tuft("tuft.png", 0.54, Color(0.44, 0.52, 0.36))
	for key: Vector2i in chunks:
		var origin := Vector3((key.x + 0.5) * CHUNK, 0, (key.y + 0.5) * CHUNK)
		var list: Array = chunks[key].map(func(t: Transform3D) -> Transform3D: return Transform3D(t.basis, t.origin - origin))
		var mi := Flora.multimesh(mesh, list)
		mi.position = origin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 58.0
		add_child(mi)


## The same for a house that stands askew; half is its half width and length.
func clear_house(at: Transform3D, half: Vector2) -> void:
	var back := at.affine_inverse()
	var r := Rect2(at.origin.x, at.origin.z, 0, 0).grow(half.length())
	_clear_where(r, func(p: Vector2, more: float) -> bool:
		var q := back * Vector3(p.x, at.origin.y, p.y)
		return absf(q.x) < half.x + more and absf(q.z) < half.y + more)


## Makes room for building: trees, stones and grass inside r are gone.
func clear(r: Rect2) -> void:
	_clear_where(r, func(p: Vector2, more: float) -> bool: return r.grow(more).has_point(p))


func _clear_where(r: Rect2, inside: Callable) -> void:
	_meadow.bare(r, inside)
	for n: Node in get_children():
		if n is MultiMeshInstance3D and n != _meadow:
			var mm: MultiMesh = n.multimesh
			if n.position != Vector3.ZERO and not Rect2(n.position.x - CHUNK * 0.5, n.position.z - CHUNK * 0.5, CHUNK, CHUNK).intersects(r):
				continue
			for i in mm.instance_count:
				var t := mm.get_instance_transform(i)
				if inside.call(Vector2(t.origin.x + n.position.x, t.origin.z + n.position.z), 0.0):
					mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin - Vector3(0, 5, 0)))
		elif n.is_in_group("source_wood") and inside.call(Vector2(n.position.x, n.position.z), 0.5):
			n.queue_free()
	for cs: Node3D in _body.get_children():
		if inside.call(Vector2(cs.position.x, cs.position.z), 0.5):
			cs.queue_free()


## A clump of flowers beside some of the tufts, in patches of one colour.
func _sow_flowers(chunks: Dictionary) -> void:
	var kinds := [Color(0.85, 0.84, 0.78), Color(0.80, 0.62, 0.14), Color(0.36, 0.30, 0.62)]
	for key: Vector2i in chunks:
		var origin := Vector3((key.x + 0.5) * CHUNK, 0, (key.y + 0.5) * CHUNK)
		var list: Array = []
		for i in range(0, chunks[key].size(), 5 if not wild else 14):
			var t: Transform3D = chunks[key][i]
			list.append(Transform3D(Basis(Vector3.UP, i * 1.7), t.origin - origin + Vector3(0.3, 0.02, 0.2)))
		if list.is_empty():
			continue
		var mi := Flora.multimesh(Flora.flowers(kinds[absi(key.x * 7 + key.y * 13) % 3]), list)
		mi.position = origin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 36.0
		mi.add_to_group("flowers")
		add_child(mi)
