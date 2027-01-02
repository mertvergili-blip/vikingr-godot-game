extends Interactable

## Fishing: throw the line out, watch the float, strike when it goes under.
## Everything shown hangs together: the rod bends, the line follows its tip.

enum State { IDLE, CAST, WAITING, BITE, PULL, SHOW, AWAY }

@export var min_wait := 2.5
@export var max_wait := 6.0
@export var bite_window := 1.5
## Past the end of the long pier the shoals are thicker.
@export var deep := false

const ROD := 2.5
const JOINTS := 7
## When the line leaves the rod, and when the float meets the water.
const LEAVES := 0.62
const LANDS := 1.25

var _state := State.IDLE
var _left := 0.0
var _t := 0.0
var _player: Node3D
var _rig: CharacterRig
var _joints: Array[Node3D] = []
var _float: MeshInstance3D
var _fish: Node3D
var _tail: Node3D
var _line := MeshInstance3D.new()
var _thread := ImmediateMesh.new()
var _drops: CPUParticles3D
var _rings: Array = []
var _from := Vector3.ZERO
var _spot := Vector3.ZERO
var _bend := 0.0
var _bend_v := 0.0
var _nibble := 0.0
var _ring_wait := 0.0
var _count := 1
var _sounded := false


func _ready() -> void:
	add_to_group("source_fish")
	add_range(2.2)
	_build_float()
	_build_fish()
	_line.mesh = _thread
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.86, 0.84, 0.76, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_line.material_override = m
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.top_level = true
	add_child(_line)
	_drops = Structures._particles(Vector3.ZERO, 26, 0.75, 0.05, false, [Color(0.85, 0.92, 0.95, 0.9), Color(0.8, 0.9, 0.95, 0.0)], [1.0, 0.5])
	_drops.one_shot = true
	_drops.preprocess = 0.0
	_drops.explosiveness = 0.95
	_drops.emitting = false
	_drops.direction = Vector3.UP
	_drops.spread = 38.0
	_drops.initial_velocity_min = 1.3
	_drops.initial_velocity_max = 3.0
	_drops.gravity = Vector3(0, -9.0, 0)
	_drops.top_level = true
	add_child(_drops)
	for i in 5:
		var r := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.orientation = PlaneMesh.FACE_Y
		r.mesh = q
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.albedo_texture = _ring_picture()
		r.material_override = rm
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.top_level = true
		r.visible = false
		add_child(r)
		_rings.append([r, 9.0, 1.0])
	_set_state(State.IDLE)


static func _ring_picture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.58, 0.74, 0.84, 0.97, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 128
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## Cork with a painted band and a goose quill through it.
func _build_float() -> void:
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark", Color(2.2, 1.7, 1.2)), [Vector3(0, -0.05, 0), Vector3(0, -0.02, 0), Vector3(0, 0.02, 0), Vector3(0, 0.05, 0)], [0.012, 0.034, 0.032, 0.010], 10)
	kit.tube(Mats.flat(Color(0.55, 0.13, 0.08), 0.8), [Vector3(0, 0.004, 0), Vector3(0, 0.046, 0)], [0.0350, 0.016], 10)
	kit.tube(Mats.flat(Color(0.9, 0.88, 0.8), 0.7), [Vector3(0, -0.11, 0), Vector3(0, 0.15, 0)], [0.004, 0.003], 5)
	_float = Mats.instance(kit.commit(), false)
	_float.top_level = true
	_float.scale = Vector3.ONE * 1.8
	add_child(_float)


## A cod: thick at the gills, flat towards the tail, pale below.
func _build_fish() -> void:
	_fish = Node3D.new()
	_fish.top_level = true
	_tail = Node3D.new()
	_tail.position = Vector3(0, -0.25, 0)
	_fish.add_child(_tail)
	var back := Color(0.17, 0.20, 0.13)
	var belly := Color(0.80, 0.78, 0.68)
	_fish.add_child(_scales([[0.0, 0.004, 0.006], [-0.02, 0.022, 0.026], [-0.07, 0.036, 0.046], [-0.13, 0.040, 0.056], [-0.19, 0.035, 0.050], [-0.25, 0.027, 0.038]], back, belly))
	_tail.add_child(_scales([[0.0, 0.027, 0.038], [-0.07, 0.016, 0.024], [-0.13, 0.008, 0.013], [-0.16, 0.003, 0.013]], back, belly))
	var kit := MeshKit.new()
	var fin := Mats.flat(Color(0.24, 0.24, 0.15), 0.5)
	for q: Array in [[Vector3(0, -0.10, -0.050), Vector3(0, -0.13, -0.095), Vector3(0, -0.19, -0.075), Vector3(0, -0.20, -0.045)], [Vector3(0, -0.16, 0.050), Vector3(0, -0.20, 0.085), Vector3(0, -0.23, 0.070), Vector3(0, -0.23, 0.038)]]:
		for f: float in [-1.0, 1.0]:
			var p := q.duplicate()
			if f > 0.0:
				p.reverse()
			kit.quad(fin, p, [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Color.WHITE, Vector3(f, 0, 0))
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.flat(Color(0.85, 0.75, 0.4), 0.3), [Vector3(s * 0.020, -0.038, -0.012), Vector3(s * 0.029, -0.038, -0.012)], [0.0085, 0.006], 8)
		kit.tube(Mats.flat(Color(0.01, 0.01, 0.01), 0.2), [Vector3(s * 0.026, -0.038, -0.012), Vector3(s * 0.0305, -0.038, -0.012)], [0.005, 0.003], 7)
	_fish.add_child(Mats.instance(kit.commit(), false))
	var end := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.0, 1.0]:
			var p := [Vector3(0, -0.14, 0), Vector3(0, -0.235, s * 0.062), Vector3(0, -0.215, s * 0.02), Vector3(0, -0.20, 0)]
			if f * s > 0.0:
				p.reverse()
			end.quad(fin, p, [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Color.WHITE, Vector3(f, 0, 0))
	_tail.add_child(Mats.instance(end.commit(), false))
	_fish.visible = false
	add_child(_fish)


func _scales(rings: Array, back: Color, belly: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for i in rings.size():
		for k in n + 1:
			var a := TAU * k / n
			var d := Vector3(cos(a) * rings[i][1], 0, sin(a) * rings[i][2])
			var tone := back.lerp(belly, smoothstep(-0.2, 0.65, sin(a)))
			# Speckles along the back.
			if sin(a) < 0.1 and (i * 7 + k * 5) % 3 == 0:
				tone = tone.lerp(Color(0.42, 0.40, 0.24), 0.6)
			st.set_color(tone.srgb_to_linear())
			st.set_normal(Vector3(cos(a) / rings[i][1], 0, sin(a) / rings[i][2]).normalized())
			st.add_vertex(Vector3(0, rings[i][0], 0) + d)
	for i in rings.size() - 1:
		for k in n:
			var o := i * (n + 1) + k
			for v: int in [o, o + 1, o + n + 2, o, o + n + 2, o + n + 1]:
				st.add_index(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.28
	m.metallic = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return Mats.instance(st.commit(), false)


## Ash pole in short lengths so it can bend, thick at the grip.
func _build_rod() -> Node3D:
	_joints.clear()
	var root := Node3D.new()
	var at := root
	for i in JOINTS:
		var a := float(i) / JOINTS
		var b := float(i + 1) / JOINTS
		var step := ROD / JOINTS
		var kit := MeshKit.new()
		kit.tube(Mats.textured("bark", Color(1.9, 1.5, 1.05)), [Vector3.ZERO, Vector3(0, step * 1.02, 0)], [lerpf(0.019, 0.005, a), lerpf(0.019, 0.005, b)], 7)
		if i == 0:
			for k in 4:
				kit.tube(Mats.textured("cloth", Color(0.35, 0.2, 0.12)), [Vector3(0, 0.02 + k * 0.08, 0), Vector3(0, 0.08 + k * 0.08, 0)], [0.022, 0.022], 7)
		at.add_child(Mats.instance(kit.commit()))
		var next := Node3D.new()
		next.position.y = step
		at.add_child(next)
		_joints.append(next)
		at = next
	return root


func _tip() -> Vector3:
	return _joints[-1].global_position if not _joints.is_empty() and is_instance_valid(_joints[-1]) else global_position


func _set_state(s: State) -> void:
	_state = s
	_t = 0.0
	_sounded = false
	prompt_text = {State.IDLE: "Derin suya olta at" if deep else "Olta at", State.WAITING: "Erken çekme, bekle…", State.BITE: "ÇEK!"}.get(s, "")
	if s == State.IDLE:
		_float.visible = false
		_fish.visible = false
		_line.visible = false


func can_interact() -> bool:
	return _state in [State.IDLE, State.WAITING, State.BITE] and not GameClock.get_tree().get_first_node_in_group("player").armed


func interact(player: Node) -> void:
	_player = player
	match _state:
		State.IDLE: _throw()
		State.WAITING:
			hud(self).toast("Çok erken çektin!")
			Sound.play("fail", -7.0)
			_reel_in()
		State.BITE:
			Sound.play("catch", -4.0)
			_count = (2 if randf() < 0.25 + 0.15 * Craft.rank("fish") else 1) + Perks.tools["hook"] + (1 if deep else 0) + (1 if Hero.favour("njord") else 0)
			_from = _float.global_position
			_splash(1.0)
			_ripple(1.9)
			_ripple(1.2)
			_set_state(State.PULL)


func _throw() -> void:
	_rig = _player.rig
	_player.look_aside(PI + 0.62, -0.20)
	if not is_instance_valid(_rig.rod):
		_rig.hold_rod(_build_rod())
	_player.face(global_position + Vector3(0, 0, 6))
	_player.pose = "Idle"
	_player.leave_pose = _stop
	_bend = 0.0
	_bend_v = 0.0
	var side := randf_range(-1.3, 1.3)
	_spot = Vector3(_player.global_position.x + side, 0.0, _player.global_position.z + randf_range(5.0, 6.4))
	# Under the ice they bite slowly.
	_left = randf_range(min_wait, max_wait) * (1.8 if GameClock.is_winter() else 1.0) * (0.6 if Hero.favour("njord") else 1.0)
	_set_state(State.CAST)


func _reel_in() -> void:
	_from = _float.global_position
	_ripple(0.8)
	_set_state(State.AWAY)


## The hero walked off, or something else needs both hands.
func _stop() -> void:
	if is_instance_valid(_player):
		_player.pose = ""
		_player.leave_pose = Callable()
	_set_state(State.IDLE)


func _ripple(size: float) -> void:
	var old: Array = _rings[0]
	for r: Array in _rings:
		if r[1] > old[1]:
			old = r
	old[1] = 0.0
	old[2] = size
	old[0].global_position = Vector3(_float.global_position.x, 0.06, _float.global_position.z)


func _splash(k: float) -> void:
	_drops.global_position = Vector3(_float.global_position.x, 0.05, _float.global_position.z)
	_drops.scale_amount_max = k
	_drops.restart()
	Sound.play_at("thrash", _drops.global_position, -3.0)


func _process(delta: float) -> void:
	for r: Array in _rings:
		if r[1] < 1.6:
			r[1] += delta
			var k: float = r[1] / 1.6
			r[0].visible = k < 1.0
			r[0].scale = Vector3.ONE * r[2] * lerpf(0.15, 1.5, sqrt(k))
			r[0].material_override.albedo_color = Color(0.9, 0.95, 0.97, (1.0 - k) * 0.55)
	if _rig == null or not is_instance_valid(_rig):
		return
	_rig.fishing = move_toward(_rig.fishing, 0.0 if _state == State.IDLE else 1.0, delta * 4.5)
	if _state == State.IDLE:
		if _rig.fishing <= 0.0:
			_rig = null
		return
	if _player.armed or not is_instance_valid(_rig.rod) or _player.global_position.distance_to(global_position) > 4.0:
		_stop()
		return
	_t += delta
	var swing := 0.0
	var load := 0.0
	match _state:
		State.CAST:
			# Back over the shoulder, then whip forward.
			swing = 0.95 * smoothstep(0.0, 0.42, _t) - 1.35 * smoothstep(0.46, 0.66, _t) + 0.40 * smoothstep(0.75, 1.3, _t)
			load = -0.5 * smoothstep(0.44, 0.52, _t) * (1.0 - smoothstep(0.58, 0.66, _t))
			_float.visible = true
			if _t < LEAVES:
				_float.global_position = _tip() + Vector3(0, -0.5, 0.0) + (_tip() - _rig.global_position) * Vector3(0.0, 0, -0.1)
				_from = _float.global_position
				if _t > 0.48 and not _sounded:
					_sounded = true
					Sound.play("whip", -3.0)
			else:
				var k := clampf((_t - LEAVES) / (LANDS - LEAVES), 0.0, 1.0)
				_float.global_position = _from.lerp(_spot, k) + Vector3.UP * sin(k * PI) * 1.5
				_float.rotation = Vector3(k * 9.0, 0, k * 4.0)
				if k >= 1.0:
					_float.rotation = Vector3.ZERO
					Sound.play_at("plop", _spot, 2.0)
					_ripple(1.0)
					_ring_wait = 0.9
					_set_state(State.WAITING)
		State.WAITING:
			_left -= delta
			_ring_wait -= delta
			var dip := 0.0
			# A shy tug or two before the real one.
			if _left < 1.5 and _left > 0.35:
				_nibble += delta * 9.0
				dip = maxf(sin(_nibble), 0.0) * 0.035
				load = dip * 2.0
				if _ring_wait <= 0.0:
					_ring_wait = 0.45
					_ripple(0.5)
			elif _ring_wait <= 0.0:
				_ring_wait = 2.2
				_ripple(0.35)
			_float.global_position = _spot + Vector3(0, sin(_t * 1.9) * 0.022 + 0.015 - dip, 0)
			_float.rotation = Vector3(sin(_t * 1.3) * 0.16, 0, cos(_t * 1.7) * 0.13)
			if _left <= 0.0:
				_left = bite_window * (1.5 if Perks.allied else 1.0)
				_set_state(State.BITE)
				_splash(0.7)
				_ripple(1.5)
				hud(self).toast("Balık vurdu, çek!")
				Sound.play("bite", 0.0)
		State.BITE:
			_left -= delta
			_ring_wait -= delta
			if _ring_wait <= 0.0:
				_ring_wait = 0.28
				_ripple(randf_range(0.8, 1.4))
			load = 0.55 + sin(_t * 21.0) * 0.16
			_float.global_position = _spot + Vector3(sin(_t * 5.0) * 0.35, -0.10 + sin(_t * 17.0) * 0.05, cos(_t * 4.0) * 0.25)
			if _left <= 0.0:
				hud(self).toast("Balık kaçtı!")
				Sound.play("fail", -7.0)
				_reel_in()
		State.PULL:
			swing = 0.85 * smoothstep(0.0, 0.3, _t)
			load = 1.0 - 0.6 * smoothstep(0.25, 0.8, _t)
			# The fish breaks the surface and swings in on the line.
			var k := smoothstep(0.08, 0.85, _t)
			var hang := _hang()
			_fish.visible = true
			_fish.global_position = _from.lerp(hang, k) + Vector3.UP * sin(k * PI) * 0.9
			_fish.rotation = Vector3(0.9 * (1.0 - k), sin(_t * 9.0) * 0.6, sin(_t * 23.0) * 0.35)
			_tail.rotation.x = sin(_t * 30.0) * 0.55
			_float.global_position = _fish.global_position + (_tip() - _fish.global_position).normalized() * 0.35
			if _t >= 0.9:
				_set_state(State.SHOW)
				gain("fish", _count)
				hud(self).toast(["Morina! Sofralık", "İri bir morina", "Tombul bir morina"].pick_random() if _count == 1 else "Bereketli çekiş: %d balık" % _count)
		State.SHOW:
			swing = 0.85
			load = 0.34 + sin(_t * 16.0) * 0.06 * exp(-_t)
			var sway := Vector3(sin(_t * 3.4) * 0.13, 0, cos(_t * 2.9) * 0.09) * exp(-_t * 0.8)
			_fish.global_position = _hang() + sway
			_fish.rotation = Vector3(sway.z * 2.0, 0.5 + sin(_t * 1.8) * 0.7, -sway.x * 2.0)
			var kick := maxf(sin(_t * 4.0), 0.0) * exp(-_t * 0.5)
			_tail.rotation.x = sin(_t * 27.0) * 0.5 * kick
			_float.global_position = _fish.global_position + Vector3.UP * 0.35
			if _t > 2.0:
				_stop()
		State.AWAY:
			swing = 0.5 * smoothstep(0.0, 0.3, _t)
			var k := smoothstep(0.0, 0.7, _t)
			_float.global_position = _from.lerp(_tip() + Vector3(0, -0.5, 0), k)
			if _t > 0.9:
				_stop()
	if _state == State.IDLE:
		return
	_rig.rod_swing = swing
	# The pole springs back and quivers.
	for i in 2:
		_bend_v += ((load - _bend) * 190.0 - _bend_v * 11.0) * minf(delta, 0.04) * 0.5
		_bend += _bend_v * minf(delta, 0.04) * 0.5
	for i in _joints.size():
		if is_instance_valid(_joints[i]):
			_joints[i].rotation.x = _bend * 0.05 * (1.0 + i * 0.9)
	_draw_line()


## Where a caught fish hangs: under the tip, at the height of the hero's chest.
func _hang() -> Vector3:
	var tip := _tip()
	return Vector3(tip.x, _player.global_position.y + 1.45, tip.z)


func _draw_line() -> void:
	_line.visible = true
	_line.global_transform = Transform3D.IDENTITY
	_thread.clear_surfaces()
	var a := _tip()
	var b := _float.global_position + Vector3.UP * 0.05
	if _state in [State.PULL, State.SHOW]:
		b = _fish.global_position
	var cam := get_viewport().get_camera_3d()
	if cam == null or a.distance_to(b) < 0.02:
		return
	var sag := a.distance_to(b) * (0.13 if _state == State.WAITING else (0.10 if _state == State.CAST else 0.01))
	_thread.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 17:
		var k := i / 16.0
		var p := a.lerp(b, k) - Vector3.UP * sag * 4.0 * k * (1.0 - k)
		p.y = maxf(p.y, minf(b.y, 0.03))
		var to := cam.global_position - p
		# Never thinner than a hair on screen.
		var side := (b - a).cross(to).normalized() * maxf(0.0022, to.length() * 0.00065)
		_thread.surface_add_vertex(p - side)
		_thread.surface_add_vertex(p + side)
	_thread.surface_end()
