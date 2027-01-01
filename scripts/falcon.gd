class_name Falcon
extends Node3D

## A peregrine: rides on the left wrist, climbs to look over the woods, and
## stoops on hares.

enum Mode { HURT, PERCH, WRIST, CLIMB, CIRCLE, STOOP, EAT, RETURN }

const ALOFT := 35.0
const EYES := 95.0
const STRIKE := 60.0
const BATE := 30.0

var mode := Mode.HURT
var left := 0.0
## Rest before it may be sent up again.
var tired := 0.0
var spotted: Array = []
var kills := 0

var _t := randf() * 9.0
var _sent := false
var _angle := 0.0
var _vel := Vector3.ZERO
var _look := 0.0
var _quiet := 0.0
var _quarry: Hare
var _perch := Transform3D.IDENTITY
var _spread := 0.0
var _flap := 0.0
var _body := Node3D.new()
var _head := Node3D.new()
var _tail := Node3D.new()
var _legs := Node3D.new()
var _folded := Node3D.new()
var _wings: Array = []
var _hover := 0.0
var _sitting: Node3D
var _bones: Skeleton3D

const SLATE := Color(0.165, 0.18, 0.21)
const DARK := Color(0.10, 0.11, 0.14)
const PALE := Color(0.88, 0.82, 0.70)


func _ready() -> void:
	add_to_group("falcon")
	_build()


# --- Looks --------------------------------------------------------------

func _build() -> void:
	add_child(_body)
	# The breast looks forward and up when it sits; flat when it flies.
	_body.add_child(Coat.loft([
		[Vector3(0, 0.02, 0.170), 0.006, 0.006], [Vector3(0, 0.018, 0.140), 0.030, 0.026], [Vector3(0, 0.008, 0.08), 0.048, 0.046], [Vector3(0, 0.0, 0.0), 0.062, 0.062],
		[Vector3(0, 0.0, -0.07), 0.060, 0.060], [Vector3(0, 0.008, -0.125), 0.043, 0.044], [Vector3(0, 0.014, -0.155), 0.030, 0.030]], SLATE, PALE, 16))
	# Bars across the breast.
	var bars := MeshKit.new()
	for i in 5:
		for k in 4:
			var a := -PI * 0.5 + (k - 1.5) * 0.42 + (0.21 if i % 2 else 0.0)
			var z := 0.05 - i * 0.032
			var r := 0.0602 - absf(z + 0.03) * 0.10
			bars.box(Mats.flat(Color(0.36, 0.30, 0.24)), Transform3D(Basis(Vector3.BACK, a + PI * 0.5), Vector3(cos(a) * r, sin(a) * r, z)), Vector3(0.018, 0.004, 0.006), 0)
	_body.add_child(Mats.instance(bars.commit(), false))
	_head.position = Vector3(0, 0.030, -0.165)
	_body.add_child(_head)
	_head.add_child(Coat.loft([
		[Vector3(0, 0.0, 0.045), 0.010, 0.010], [Vector3(0, 0.004, 0.025), 0.034, 0.034], [Vector3(0, 0.010, -0.010), 0.040, 0.040], [Vector3(0, 0.006, -0.040), 0.030, 0.031], [Vector3(0, 0.000, -0.056), 0.014, 0.016]], DARK, PALE, 14))
	var kit := MeshKit.new()
	var horn := Mats.flat(Color(0.13, 0.14, 0.17), 0.45)
	var yellow := Mats.flat(Color(0.86, 0.66, 0.12), 0.6)
	kit.tube(yellow, [Vector3(0, 0.002, -0.048), Vector3(0, 0.000, -0.060)], [0.015, 0.012], 8)
	kit.tube(horn, [Vector3(0, 0.000, -0.058), Vector3(0, -0.004, -0.072), Vector3(0, -0.016, -0.079), Vector3(0, -0.026, -0.076)], [0.0115, 0.0095, 0.006, 0.001], 8)
	for s: float in [-1.0, 1.0]:
		kit.tube(yellow, [Vector3(s * 0.026, 0.014, -0.030), Vector3(s * 0.0365, 0.014, -0.031)], [0.011, 0.0105], 8)
		kit.tube(Mats.flat(Color(0.03, 0.02, 0.02), 0.25), [Vector3(s * 0.034, 0.014, -0.0308), Vector3(s * 0.0385, 0.014, -0.0315), Vector3(s * 0.040, 0.014, -0.0316)], [0.0088, 0.0075, 0.001], 8)
		# The dark streak below the eye.
		kit.box(Mats.flat(DARK), Transform3D(Basis(Vector3.BACK, s * 0.25), Vector3(s * 0.0335, -0.012, -0.022)), Vector3(0.006, 0.030, 0.015), 0)
	_head.add_child(Mats.instance(kit.commit(), false))
	# Tail: narrow when it sits, fanned a little in the air.
	_tail.position = Vector3(0, 0.022, 0.125)
	_body.add_child(_tail)
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := (i - 2) * 0.085
		_feather(fan, Vector3((i - 2) * 0.008, 0.001 * (2 - absi(i - 2)), 0), Vector3(sin(a), -0.03, cos(a)), Vector3(cos(a), 0, -sin(a)), 0.19, 0.030, SLATE.darkened(0.1), true)
	_tail.add_child(_skin(fan))
	# Feet.
	_legs.position = Vector3(0, -0.040, 0.035)
	_body.add_child(_legs)
	var feet := MeshKit.new()
	for s: float in [-1.0, 1.0]:
		feet.tube(Mats.flat(PALE.darkened(0.1)), [Vector3(s * 0.024, 0.02, 0.0), Vector3(s * 0.026, -0.03, 0.0)], [0.020, 0.010], 8)
		feet.tube(yellow, [Vector3(s * 0.026, -0.03, 0.0), Vector3(s * 0.026, -0.072, 0.0)], [0.0065, 0.0065], 6)
		for toe: Vector3 in [Vector3(0.012, 0, -0.034), Vector3(-0.012, 0, -0.034), Vector3(0, 0, 0.026)]:
			feet.tube(yellow, [Vector3(s * 0.026, -0.072, 0), Vector3(s * 0.026, -0.070, 0) + toe * 0.7, Vector3(s * 0.026, -0.080, 0) + toe], [0.006, 0.005, 0.003], 5)
			feet.tube(horn, [Vector3(s * 0.026, -0.080, 0) + toe, Vector3(s * 0.026, -0.094, 0) + toe * 1.15], [0.003, 0.0006], 5)
	_legs.add_child(Mats.instance(feet.commit(), false))
	# Folded wings lie along the back, tips crossing the tail.
	_body.add_child(_folded)
	for s: float in [-1.0, 1.0]:
		_folded.add_child(Coat.loft([
			[Vector3(s * 0.040, 0.012, -0.125), 0.006, 0.010], [Vector3(s * 0.054, 0.010, -0.095), 0.016, 0.040], [Vector3(s * 0.056, 0.010, -0.03), 0.018, 0.050], [Vector3(s * 0.048, 0.016, 0.06), 0.015, 0.042],
			[Vector3(s * 0.030, 0.026, 0.15), 0.010, 0.024], [Vector3(s * 0.012, 0.032, 0.235), 0.007, 0.010], [Vector3(s * 0.006, 0.033, 0.270), 0.002, 0.003]], SLATE.lightened(0.04), SLATE.darkened(0.25), 10))
	for s: float in [-1.0, 1.0]:
		_wings.append(_wing(s))
	# At rest it is the bird from the pictures; in the air the one with wings.
	_sitting = Beast.hide_of("falcon")
	add_child(_sitting)
	_bones = _sitting.find_children("*", "Skeleton3D", true, false)[0]


## Arm and hand of a spread wing, each with its row of feathers.
func _wing(s: float) -> Array:
	var root := Node3D.new()
	root.position = Vector3(s * 0.042, 0.026, -0.075)
	_body.add_child(root)
	var hand := Node3D.new()
	hand.position = Vector3(s * 0.20, 0.0, -0.045)
	root.add_child(hand)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var f := i / 7.0
		_feather(st, Vector3(s * 0.20 * f, -0.002 * i, -0.045 * f), Vector3(s * (0.05 + f * 0.25), -0.02, 1.0), Vector3(1, 0, 0), lerpf(0.145, 0.165, f), 0.040, SLATE, true)
	for i in 6:
		# Short coverts hide the quills.
		var f := i / 5.0
		_feather(st, Vector3(s * 0.20 * f, 0.006, -0.012 - 0.045 * f), Vector3(s * 0.1, 0.02, 1.0), Vector3(1, 0, 0), 0.075, 0.048, SLATE.lightened(0.07), false)
	root.add_child(_skin(st))
	var bone := Coat.loft([[Vector3(s * -0.02, 0.002, 0.0), 0.004, 0.02], [Vector3(s * 0.06, 0.004, -0.018), 0.010, 0.014], [Vector3(s * 0.20, 0.002, -0.050), 0.008, 0.010]], SLATE, PALE.darkened(0.15), 8)
	root.add_child(bone)
	var far := SurfaceTool.new()
	far.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var f := i / 8.0
		var a := lerpf(0.30, 1.32, f)
		_feather(far, Vector3(s * 0.10 * f, 0.001 * i, -0.012 * f), Vector3(s * sin(a), 0.01, cos(a)), Vector3(cos(a), 0, -s * sin(a)), lerpf(0.165, 0.290, sin(f * PI * 0.62)), 0.034, SLATE.darkened(0.05 + 0.25 * f), true)
	for i in 5:
		var f := i / 4.0
		_feather(far, Vector3(s * 0.09 * f, 0.008, -0.010 - 0.010 * f), Vector3(s * (0.2 + f * 0.9), 0.01, 1.0), Vector3(1, 0, 0), 0.085, 0.042, SLATE.lightened(0.05), false)
	hand.add_child(_skin(far))
	return [root, hand, s]


## One feather seen from both sides: dark above, barred and pale beneath.
func _feather(st: SurfaceTool, root: Vector3, along: Vector3, across: Vector3, long: float, wide: float, tone: Color, barred: bool) -> void:
	along = along.normalized()
	across = across.normalized()
	var up := across.cross(along).normalized()
	if up.y < 0.0:
		up = -up
	var steps := 5
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		var wa := wide * 0.5 * (1.0 if i > 0 else 0.6)
		var wb := wide * 0.5 * (1.0 if i < steps - 1 else 0.25)
		var q := [root + along * long * a - across * wa, root + along * long * a + across * wa, root + along * long * b + across * wb, root + along * long * b - across * wb]
		for face: float in [1.0, -1.0]:
			var c := tone.darkened(0.12 * (i % 2)) if face > 0.0 else PALE.lerp(tone, 0.55 if barred and i % 2 else 0.18)
			var n := up * face
			var order: Array = [0, 1, 2, 0, 2, 3]
			# Front faces run clockwise.
			if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for k: int in order:
				st.set_color(c.srgb_to_linear())
				st.set_normal(n)
				st.add_vertex(q[k] + n * 0.0008)


static var _plumage: StandardMaterial3D


static func _skin(st: SurfaceTool) -> MeshInstance3D:
	if _plumage == null:
		_plumage = StandardMaterial3D.new()
		_plumage.vertex_color_use_as_albedo = true
		_plumage.roughness = 0.85
	st.set_material(_plumage)
	return Mats.instance(st.commit())


# --- Where it goes ------------------------------------------------------

static func called() -> String:
	return Hero.flags.get("falcon_name", "Şahin")


func rest_at(where: Transform3D, hurt := false) -> void:
	mode = Mode.HURT if hurt else Mode.PERCH
	_perch = where
	global_transform = where


func take() -> void:
	mode = Mode.WRIST
	_sent = false


func aloft() -> bool:
	return mode in [Mode.CLIMB, Mode.CIRCLE, Mode.STOOP, Mode.EAT, Mode.RETURN]


## Up to look around, or back to the wrist.
func send() -> void:
	var hud := Interactable.hud(self)
	if aloft():
		if mode != Mode.STOOP:
			_sent = false
			mode = Mode.RETURN
			Sound.play("whistle", -6.0)
		return
	if tired > 0.0:
		hud.toast("%s dinleniyor" % called())
		return
	if Indoors.holds(_hero().global_position):
		hud.toast("Burada uçamaz")
		return
	_sent = true
	left = ALOFT
	_lift()
	hud.toast("%s havalandı. Yukarıdan avı gösterir" % called())


func _lift() -> void:
	mode = Mode.CLIMB
	_quiet = 0.0
	_vel = Vector3(0, 2.5, 0) - _hero().rig.global_basis.z * 4.0
	var d := global_position - _hero().global_position
	_angle = atan2(d.z, d.x)
	Sound.play_at("flap", global_position, -2.0)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


## Both of the hero's hands are wanted for something else.
func _in_the_way(hero: Node3D) -> bool:
	return hero.armed or hero._pull >= 0.0 or hero._loosed > 0.0 or hero._work != null or hero._swimming or hero._rolling > 0.0 or hero._fallen or hero.pose != "" or hero.seated


func _process(delta: float) -> void:
	_t += delta
	tired = maxf(tired - delta, 0.0)
	var hero := _hero()
	hero.rig.perch = move_toward(hero.rig.perch, 1.0 if mode == Mode.WRIST or (mode == Mode.RETURN and global_position.distance_to(hero.global_position) < 7.0 and not _in_the_way(hero)) else 0.0, delta * 3.0)
	match mode:
		Mode.HURT, Mode.PERCH:
			global_transform = _perch
			_pose(delta, false)
			return
		Mode.WRIST:
			if _in_the_way(hero) and not Indoors.holds(hero.global_position):
				_lift()
				return
			visible = not _in_the_way(hero)
			global_transform = hero.rig.wrist()
			_pose(delta, false)
			return
	visible = true
	if Indoors.holds(hero.global_position) or global_position.distance_to(hero.global_position) > 120.0:
		take()
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_spot(hero)
	var goal := hero.global_position
	var pace := 11.0
	match mode:
		Mode.CLIMB, Mode.CIRCLE:
			var high := 15.0 if _sent else 7.0
			_angle += delta * (0.75 if _sent else 1.3)
			goal += Vector3(cos(_angle) * (11.0 if _sent else 6.0), high, sin(_angle) * (11.0 if _sent else 6.0))
			if mode == Mode.CLIMB and absf(global_position.y - goal.y) < 2.0:
				mode = Mode.CIRCLE
				Sound.play_at("kee", global_position, 5.0)
			if _sent:
				left -= delta
				if mode == Mode.CIRCLE and _quarry and _quarry.state != Deer.State.DOWN and left < ALOFT - 5.0:
					mode = Mode.STOOP
					Sound.play_at("kee", global_position, 6.0)
				elif left <= 0.0:
					_sent = false
			else:
				_quiet = 0.0 if _in_the_way(hero) else _quiet + delta
				if _quiet > 1.2:
					mode = Mode.RETURN
		Mode.STOOP:
			if not is_instance_valid(_quarry) or _quarry.state == Deer.State.DOWN:
				mode = Mode.RETURN
				return
			goal = _quarry.global_position + Vector3.UP * 0.15
			pace = 27.0
			if global_position.distance_to(goal) < 0.9:
				_strike()
		Mode.EAT:
			_hover -= delta
			if _hover <= 0.0 or not is_instance_valid(_quarry) or _quarry.get_meta("brought", false) or hero.global_position.distance_to(global_position) < 4.0:
				_quarry = null
				mode = Mode.RETURN
				Sound.play_at("flap", global_position, -4.0)
			_pose(delta, false)
			return
		Mode.RETURN:
			if _in_the_way(hero):
				mode = Mode.CIRCLE
				_sent = false
			goal = hero.rig.wrist().origin
			pace = 13.0
			var gap := global_position.distance_to(goal)
			if gap < 4.0:
				# Brakes with the whole spread of the wings.
				pace = maxf(gap * 3.0, 2.0) + Vector2(hero.velocity.x, hero.velocity.z).length()
			if gap < 0.45:
				if tired <= 0.0:
					tired = BATE if left <= 0.0 else 8.0
				take()
				return
	_fly(goal, pace, delta)
	_pose(delta, true)


func _fly(goal: Vector3, pace: float, delta: float) -> void:
	var to := goal - global_position
	var wish := to.normalized() * minf(pace, to.length() * 4.0)
	_vel = _vel.lerp(wish, 1.0 - exp(-(6.0 if mode in [Mode.STOOP, Mode.RETURN] else 2.2) * delta))
	global_position += _vel * delta
	var floor_y: float = get_node("../../Terrain").get_height(global_position.x, global_position.z) + 0.25
	global_position.y = maxf(global_position.y, floor_y)
	var ahead := _vel.normalized()
	if _vel.length() > 0.5 and absf(ahead.y) < 0.98:
		var yaw := atan2(-ahead.x, -ahead.z)
		var turn := angle_difference(rotation.y, yaw)
		var near := 1.0 - exp(-7.0 * delta)
		rotation = Vector3(lerp_angle(rotation.x, asin(clampf(ahead.y, -1.0, 1.0)), near), rotation.y + turn * near, lerpf(rotation.z, clampf(turn * 2.2, -0.8, 0.8), near))


## What the bird's eye picks out of the woods below.
func _spot(hero: Node3D) -> void:
	spotted.clear()
	if not _sent:
		return
	_quarry = null
	var seen: Array = []
	for d: Deer in get_tree().get_nodes_in_group("game"):
		var gap := d.global_position.distance_to(hero.global_position)
		if gap < EYES:
			seen.append([gap, d])
			if d is Hare and gap < STRIKE and (_quarry == null or gap < _quarry.global_position.distance_to(hero.global_position)):
				_quarry = d
	seen.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for s: Array in seen.slice(0, 3):
		spotted.append(s[1])


func _strike() -> void:
	kills += 1
	_quarry.shot("heart", 1.0, global_position)
	_quarry.arrows_in = 0
	Sound.play_at("flap", global_position, 2.0)
	Interactable.hud(self).toast("%s bir tavşan yakaladı" % called())
	mode = Mode.EAT
	_sent = false
	left = 0.0
	_hover = 25.0
	rotation = Vector3(0, rotation.y, 0)
	global_position = _quarry.global_position + Vector3(0, 0.24, 0)


# --- How it moves -------------------------------------------------------

func _pose(delta: float, flying: bool) -> void:
	var ease := 1.0 - exp(-8.0 * delta)
	_spread = lerpf(_spread, 1.0 if flying else 0.0, ease)
	if mode == Mode.STOOP:
		_spread = lerpf(_spread, 0.25, ease)
	var open := _spread > 0.12
	_folded.visible = not open
	_legs.rotation.x = -1.35 * _spread if mode != Mode.STOOP and not (mode == Mode.RETURN and _vel.length() < 6.0) else 0.0
	_tail.scale.x = lerpf(0.55, 1.3, _spread)
	# Beats to climb and to brake; sails on stiff wings when circling.
	var beat := 1.0 if mode in [Mode.CLIMB, Mode.RETURN] else (0.0 if mode == Mode.STOOP else smoothstep(0.55, 0.8, sin(_t * 0.9)))
	_flap += delta * (22.0 if mode == Mode.RETURN else 17.0)
	for w: Array in _wings:
		(w[0] as Node3D).visible = open
		var s: float = w[2]
		var up := sin(_flap) * 0.62 * beat + 0.12
		w[0].rotation = Vector3(0, -s * (1.0 - _spread) * 1.1, s * up)
		w[1].rotation = Vector3(0, -s * (1.0 - _spread) * 1.3, s * (sin(_flap - 0.9) * 0.45 * beat + 0.05))
	# Sits upright, flies level.
	_body.rotation.x = lerpf(_body.rotation.x, 0.0 if flying else 0.92, ease)
	_legs.rotation.x -= _body.rotation.x
	_body.position.y = 0.115 * (1.0 - _spread)
	_head.rotation = Vector3(-_body.rotation.x * 0.92, 0.0 if flying else snappedf(sin(_t * 0.7) + sin(_t * 1.9) * 0.6, 0.45) * 0.6, 0) if mode != Mode.HURT else Vector3(-1.2, 0.5, 0)
	if mode == Mode.EAT:
		_head.rotation.x = -1.2 - maxf(sin(_t * 6.0), 0.0) * 0.6
	if mode == Mode.HURT:
		_body.rotation.z = 0.25
		_body.position.y = 0.07
	else:
		_body.rotation.z = 0.0
	_sitting.visible = not open
	_body.visible = open
	if not open:
		var hurt := mode == Mode.HURT
		_sitting.rotation = Vector3(-0.25, 0, 0.35) if hurt else Vector3.ZERO
		var down := 0.5 if hurt else (0.9 + maxf(sin(_t * 6.0), 0.0) * 0.5 if mode == Mode.EAT else 0.0)
		_bones.set_bone_pose_rotation(_bones.find_bone("body"), Quaternion(Vector3.RIGHT, -down * 0.5))
		_bones.set_bone_pose_rotation(_bones.find_bone("neck_a"), Quaternion(Vector3.RIGHT, -down * 0.6))
		_bones.set_bone_pose_rotation(_bones.find_bone("neck_b"), Quaternion(Vector3.UP, _head.rotation.y * 0.5) * Quaternion(Vector3.RIGHT, -down * 0.4))
		_bones.set_bone_pose_rotation(_bones.find_bone("head"), Quaternion(Vector3.UP, _head.rotation.y * 0.8))
