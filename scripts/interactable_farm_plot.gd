extends Interactable

## Farm plot: sow -> grows -> harvest.

enum State { EMPTY, GROWING, READY }

@export var grow_time := 40.0
@export var yield_amount := 8

var _state := State.EMPTY
var _grown := 0.0
var _frozen := false
var _crop: MultiMeshInstance3D
const W := 3.4
const L := 7.0
## Reaped in two lanes, up one and down the other; sown in one walk.
const SWATHS := 6
var _stubble: MultiMeshInstance3D
var _stalks: Array = []
var _sheaves: Array[Node3D] = []
var _cut := 0


func _ready() -> void:
	add_to_group("source_wheat")
	work_time = 1.5
	stand = _lane
	spot = func(who: Node3D, n: int) -> Vector3:
		var on := _lane(who, n)
		return on + _ahead(n) * (0.62 if _state == State.READY else 0.6) + Vector3.UP * 0.24 * float(_state == State.READY)
	stroke = func(n: int) -> void:
		if _state == State.READY:
			_reap(n)
		else:
			_scatter()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(W, 2, L)
	cs.shape = shape
	add_child(cs)

	# Ridge and furrow, laid along the lie of the land.
	var kit := MeshKit.new()
	var earth := Mats.textured("dirt", Color(0.75, 0.68, 0.62))
	for i in 5:
		var x := -W * 0.5 + 0.34 + i * 0.68
		var pts: Array = []
		var thick: Array = []
		for k in 11:
			var z := (k / 10.0 - 0.5) * L
			var end := k == 0 or k == 10
			pts.append(Vector3(x, _lie(x, z) - (0.25 if end else 0.215), z))
			thick.append(0.08 if end else 0.30)
		kit.tube(earth, pts, thick, 14, 0.5)
	var bed := Mats.textured("dirt", Color(0.50, 0.44, 0.40))
	for k in 10:
		for i in 5:
			var q: Array = []
			var uv: Array = []
			for c: Array in [[i, k + 1], [i, k], [i + 1, k], [i + 1, k + 1]]:
				var x: float = (c[0] / 5.0 - 0.5) * (W - 0.1)
				var z: float = (c[1] / 10.0 - 0.5) * (L - 0.2)
				q.append(Vector3(x, _lie(x, z) + 0.020, z))
				uv.append(Vector2(x, z) * 0.5)
			kit.quad(bed, q, uv)
	add_child(Mats.instance(kit.commit()))
	# Snow settles into the furrows.
	var snow := MeshKit.new()
	snow.quad(Mats.snow(), [Vector3(-W * 0.5, 0.13, L * 0.5), Vector3(-W * 0.5, 0.13, -L * 0.5), Vector3(W * 0.5, 0.13, -L * 0.5), Vector3(W * 0.5, 0.13, L * 0.5)], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)])
	add_child(Mats.snow_cap(snow))

	var xf: Array = []
	for i in 5:
		for k in 13:
			var at := Vector3(-W * 0.5 + 0.34 + i * 0.68 + sin(k * 9.1 + i) * 0.08, 0.06, -L * 0.5 + 0.5 + k * 0.5)
			at.y += _lie(at.x, at.z)
			xf.append(Transform3D(Basis(Vector3.UP, k * 2.4 + i).scaled(Vector3.ONE * (0.9 + 0.2 * sin(k * 3.7 + i * 5.0))), at))
	_crop = Flora.multimesh(Flora.tuft("wheat.png", 1.15, Color.WHITE, 0.09), xf)
	_crop.material_override = Mats.foliage("wheat.png", Color.WHITE, 0.09).duplicate()
	add_child(_crop)
	_stalks = xf
	# What the sickle leaves standing.
	var short := MeshKit.new()
	for k in 9:
		var at := Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * 0.05 * sqrt(float(k))
		short.tube(Mats.flat(Color(0.66, 0.52, 0.27)), [at, at * 1.15 + Vector3(0, 0.10 + 0.03 * sin(k * 5.0), 0)], [0.006, 0.005], 4)
	_stubble = Flora.multimesh(short.commit(), xf)
	add_child(_stubble)
	_stub(SWATHS * 2 if _state == State.EMPTY and _cut > 0 else 0)
	_refresh()


## How much higher the ground is there than in the middle of the plot.
func _lie(x: float, z: float) -> float:
	var land := get_node_or_null("/root/Main/Terrain")
	if land == null:
		return 0.0
	var p := to_global(Vector3(x, 0, z))
	return land.get_height(p.x, p.z) - global_position.y


func _process(delta: float) -> void:
	# Frost takes whatever is still standing.
	if GameClock.is_winter() != _frozen:
		_frozen = not _frozen
		if _frozen and _state != State.EMPTY:
			_state = State.EMPTY
		_refresh()
	if _state == State.GROWING:
		_grown = minf(_grown + delta / grow_time, 1.0)
		if _grown >= 1.0:
			_state = State.READY
		_refresh()


func _refresh() -> void:
	_crop.visible = _state != State.EMPTY
	toil = "" if _frozen or _state == State.GROWING else ("sickle" if _state == State.READY else "sow")
	strokes = SWATHS * 2 if _state == State.READY else 5
	kit = func() -> Array: return [Toil.tool("sickle"), null] if _state == State.READY else [null, Toil.pouch()]
	_crop.scale.y = lerpf(0.12, 1.0, _grown)
	(_crop.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.36, 0.62, 0.32).lerp(Color(0.92, 0.86, 0.76), smoothstep(0.55, 1.0, _grown)))
	match _state:
		State.EMPTY:
			prompt_text = "Toprak donmuş, baharı bekle" if _frozen else "Buğday ek"
		State.READY:
			prompt_text = "Hasat et"
		_: prompt_text = "Büyüyor  %%%d" % int(_grown * 100)


# --- The work itself ------------------------------------------------------

func _ahead(n: int) -> Vector3:
	return global_basis.z.normalized() * (1.0 if n >= SWATHS else -1.0)


## Where the worker stands for the n-th stroke: behind what is still uncut.
func _lane(_who: Node3D, n: int) -> Vector3:
	var at := Vector3(0, 0.1, L * 0.5 - 0.3 - n * 1.3)
	if _state == State.READY:
		var far := n % SWATHS
		at.z = L * 0.5 + 0.25 - far * L / SWATHS
		if n >= SWATHS:
			at.z = -at.z
		at.x = -W * 0.22 if n < SWATHS else W * 0.22
	var p := to_global(at)
	var land := get_node_or_null("/root/Main/Terrain")
	return Vector3(p.x, maxf(land.get_height(p.x, p.z), global_position.y) if land else p.y, p.z)


func _swath_of(p: Vector3) -> int:
	var n := clampi(int((L * 0.5 - p.z) / L * SWATHS), 0, SWATHS - 1)
	return n if p.x < 0.1 else SWATHS * 2 - 1 - n


## Shows stubble instead of corn for the first `n` swaths.
func _stub(n: int) -> void:
	_cut = n
	var none := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -2, 0))
	for i in _stalks.size():
		var gone := _swath_of(_stalks[i].origin) < n
		_crop.multimesh.set_instance_transform(i, none if gone else _stalks[i])
		_stubble.multimesh.set_instance_transform(i, _stalks[i] if gone else none)


func _reap(n: int) -> void:
	Sound.play_at("harvest", global_position, -6.0)
	_stub(n + 1)
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_fly(hero.rig.tool_end(), Color(0.86, 0.70, 0.36), 9, Vector3.UP)
	if n % 2 == 1:
		# Every second swath is bound and laid aside.
		var s := Toil.sheaf()
		add_child(s)
		var at := to_local(_lane(hero, n)) + Vector3(-0.55 if n < SWATHS else 0.55, 0.05, 0)
		s.position = at + Vector3(0, 0.5, 0)
		s.rotation = Vector3(0, PI * 0.5 + randf_range(-0.3, 0.3), 0)
		s.scale = Vector3.ONE * 0.5
		var t := create_tween()
		t.tween_property(s, "position", at, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(s, "scale", Vector3.ONE, 0.25)
		_sheaves.append(s)


func _scatter() -> void:
	Sound.play_at("step_grass0" if Sound.EFFECTS.has("step_grass0") else "harvest", global_position, -14.0)
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_fly(hero.rig.tool_end(), Color(0.80, 0.63, 0.30), 26, -hero.rig.global_basis.z.normalized() * 1.6 - hero.rig.global_basis.x.normalized() * 0.2)


func _fly(at: Vector3, tone: Color, n: int, way: Vector3) -> void:
	var p := Structures._particles(at, n, 0.75, 0.035, false, [tone, tone, Color(tone, 0.0)], [1.0, 0.8])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.85
	p.direction = way.normalized()
	p.spread = 38.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.8
	p.gravity = Vector3(0, -7.0, 0)
	p.emitting = true
	get_parent().add_child(p)
	p.global_position = at
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _take_sheaves() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	for i in _sheaves.size():
		var s := _sheaves[i]
		var from := s.global_position
		var t := create_tween()
		t.tween_interval(i * 0.07)
		t.tween_method(func(k: float) -> void:
			s.global_position = from.lerp(hero.global_position + Vector3.UP * 1.1, k) + Vector3.UP * sin(k * PI) * 0.6
			s.scale = Vector3.ONE * (1.0 - 0.7 * k), 0.0, 1.0, 0.4)
		t.tween_callback(s.queue_free)
	_sheaves.clear()


func get_state() -> Array:
	return [_state, _grown]


func set_state(saved: Array) -> void:
	_state = int(saved[0]) as State
	_grown = float(saved[1])
	_refresh()


func can_interact() -> bool:
	return _state != State.GROWING and not _frozen


func interact(_player: Node) -> void:
	if _state == State.EMPTY:
		_state = State.GROWING
		_grown = 0.0
		_stub(0)
		SaveGame.request()
	elif _state == State.READY:
		_state = State.EMPTY
		_grown = 0.0
		_take_sheaves()
		gain("wheat", yield_amount + 4 * Perks.tools["sickle"])
	_refresh()
