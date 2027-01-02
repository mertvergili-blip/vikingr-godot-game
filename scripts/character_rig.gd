class_name CharacterRig
extends Node3D

## The shared humanoid: dresses it, cross-fades clips, then lives on top of
## them every frame. Feet find the ground and stay where they land, knees take
## jumps, the body tips into turns and folds under blows, the head looks at
## people, eyes blink, and cape and hair trail behind.

signal stepped(at: Vector3, left: bool)

const SCENE: PackedScene = preload("res://assets/characters/UAL1_Standard.glb")
## How fast the planted foot really travels in each clip, in m/s at speed 1.
const PACE := {"Walk": 0.92, "Jog_Fwd": 5.88, "Sprint": 9.0, "Crouch_Fwd": 0.75}
## Clips whose feet belong on the ground.
const STANDING := ["Idle", "Idle_Talking", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Sword_Idle", "Sword_Attack", "Jump_Land", "Hit_Chest", "Hit_Head", "Interact", "Punch_Cross"]
const NEAR := 15.0
const ANKLE := 0.103
const LEGS := [["thigh_l", "calf_l", "foot_l", "ball_l"], ["thigh_r", "calf_r", "foot_r", "ball_r"]]

var anim: AnimationPlayer
var _skeleton: Skeleton3D
var _model: Node3D
var _skin: MeshInstance3D
## A cloak worn over a body that came in one piece.
var _over: MeshInstance3D
var _current := ""
## 0..1: how far the shield arm is raised, on top of any clip.
var guard := 0.0
var _guard_pose: Dictionary = {}
## Off while jumping, swimming or lying down.
var grounded := true
## World point to look at; infinite means straight ahead.
var gaze := Vector3.INF
var talking := false
## Below zero the corners of the mouth go down.
var smile := 0.0
## Anger below zero, surprise above; and how far the lids are down.
var brow := 0.0
var squint := 0.0
## What the hands do when there is nothing to do: "hips", "belt", "back",
## "front", "folded"; and how far the years have bent the back, 0..1.
var bearing := ""
var bend := 0.0
var _ease_k := 0.0
var _shift := 0.0
var _shift_to := 0.0
var _shift_wait := 2.0
## A nod, running from 1 down to 0.
var _nodding := 0.0
var _smile := 0.0
var _brow := 0.0
var _squint := 0.0
var _mouth := 0.0
var _word := 0.0
var _vowel := 0.0

## Archery, on top of any clip: 0..1 how far the bow is raised, how far the
## string is drawn, and the world direction of the shot.
var aim := 0.0
var pull := 0.0
var aim_dir := Vector3.FORWARD
var _bow: Bow
var _slung: Node3D
## Spear fighting, on top of any clip: 0..1 how level it is held, and how far
## the thrust has gone; below zero is the arm drawn back.
var level := 0.0
var thrust := 0.0
var _spear: Node3D
## Worn on the back; laid aside for work and loads.
var _pole: Node3D
## Fishing: 0..1 how far the rod is held out, and its swing in radians.
var fishing := 0.0
var rod_swing := 0.0
var rod: Node3D
var _arms: Array = []
## On horseback: legs hang on either side and the hands hold the reins.
var riding := false
## Getting on a horse: 0 standing beside it, 1 in the saddle, below zero when
## neither. Feet and hands are places in the world, left one first.
var vault := -1.0
var vault_left := true
var vault_feet := [Vector3.ZERO, Vector3.ZERO]
var vault_hands := [Vector3.ZERO, Vector3.ZERO]
## In the saddle: how far the chest is turned, and whether the right hand has
## let go of the reins.
var twist := 0.0
var free_hand := 0.0
## A stroke the clips do not have ("side", "back", "low") and how far it has
## come, on the same clock as Sword_Attack: raised at 0.27, home at 0.42.
var cut := ""
var cut_t := 0.0
var _sink := 0.0
## Out of breath; a bad leg; the shield punched forward (below zero: drawn in).
var puff := 0.0
var limp := 0.0
var shove := 0.0
var _strapped: Node3D
## Left forearm held out for the falcon.
var perch := 0.0
## The right arm straight up, fist closed: a vote, a cheer.
var hail := 0.0
## A hand held out to someone: the left one at 1, the right one at -1.
var offer := 0

## Picking something up: how far the body stoops, how much of the right arm
## goes along, the place in the world, and 0..1 the way from there to the belt.
var stoop := 0.0
var grab := 0.0
var grab_at := Vector3.ZERO
var stow := 0.0
var _in_hand: Node3D

## At work: which trade (see Toil), how far round the stroke it is (0..1) and
## the spot in the world that is worked on.
var toil_t := 0.0
var toil_at := Vector3.ZERO
var _to_and_fro := 1.0
var toil := ""
var _trade := ""
## Carried on the right shoulder.
var _burden: Node3D
var _heft := 0.0
var _toil_k := 0.0
var _tool: Node3D
var _aid: Node3D
var _tool_at := Transform3D.IDENTITY
## Where the middle of a closed fist is, in the space of the right hand.
const FIST := Vector3(-0.042, 0.105, 0.004)
## How a weapon lies in that fist: slantwise across the palm, out past the
## thumb, its edge the way the knuckles look.
const GRIP := Transform3D(Vector3(0, 0.819, -0.574), Vector3(0, 0.574, 0.819), Vector3(1, 0, 0), FIST)

var _bones: Dictionary = {}
var _legs: Array = []
## The boat being rowed: back and arms follow its oars.
var boat: Rowboat
## 0..1 how far hands and feet have found their place at the oars.
var hold_oars := 1.0
var _fist: Dictionary = {}
## Children carry a bigger head for their size.
var _head := 1.0
var _warp := 1.0
var _warp_to := 1.0
var _last := Vector3.INF
var _last_yaw := 0.0
var _vel := Vector3.ZERO
var _spin := 0.0
var _push := 0.0
var _lean := Vector2.ZERO
var _trail := Vector3.ZERO
var _trail_v := Vector3.ZERO
var _dip := 0.0
var _dip_v := 0.0
var _jolt := Vector2.ZERO
var _jolt_v := Vector2.ZERO
var _look := Vector2.ZERO
var _blink := randf_range(1.0, 5.0)
## Eyes shut.
var asleep := false
var _time := randf() * 50.0
var _near := false
var _off := 0.0
var _dt := 0.016
var _drop := 0.0
var _clean: Dictionary = {}
var _mine: Dictionary = {}
## Phones move people who are far off or out of sight in coarser steps.
var _late := 0.0
var _beat := randi() % 6
var _hip_clean := Vector3.ZERO
var _hip_mine := Vector3.INF


func setup(outfit: Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_current = ""
	_guard_pose.clear()
	_fist.clear()
	_bow = null
	_in_hand = null
	_tool = null
	_aid = null
	_burden = null
	toil = ""
	_toil_k = 0.0
	_soiled.clear()
	if _fall:
		_fall.release()
	_fall = null
	_slung = null
	_spear = null
	_strapped = null
	_pole = null
	rod = null
	_model = SCENE.instantiate()
	# The model faces +Z; gameplay code moves characters along -Z.
	_model.rotation.y = PI
	add_child(_model)
	outfit = Cast.lend(outfit)
	var who := String(outfit.get("cast", ""))
	_skin = Cast.dress(_model, who, outfit) if Cast.has(who) else Outfit.apply(_model, outfit)
	var worn := _model.find_children("*", "MeshInstance3D", true, false)
	_over = worn[1] if worn.size() > 1 else null
	_head = 1.2 if outfit.get("child", false) else 1.0
	anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	anim.playback_default_blend_time = 0.2
	for b: String in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"]:
		_bones[b] = _skeleton.find_bone(b)
	_arms.clear()
	for side: String in ["l", "r"]:
		_arms.append([_skeleton.find_bone("upperarm_" + side), _skeleton.find_bone("lowerarm_" + side), _skeleton.find_bone("hand_" + side)])
	_legs.clear()
	for l: Array in LEGS:
		_legs.append({"thigh": _skeleton.find_bone(l[0]), "calf": _skeleton.find_bone(l[1]), "foot": _skeleton.find_bone(l[2]), "ball": _skeleton.find_bone(l[3]),
			"down": true, "held": false, "lock": Vector3.ZERO, "slip": Vector3.ZERO, "lift": 0.0, "tilt": Vector3.UP})
	if outfit.get("lent", false) and outfit.get("helmet", false):
		hold("Head", make_helmet(Cast.LENT[who][0]))
	_clean.clear()
	for b: String in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
		var i := _skeleton.find_bone(b)
		_clean[i] = _skeleton.get_bone_pose_rotation(i)
		_mine[i] = _clean[i]
	_hip_clean = _skeleton.get_bone_pose_position(_bones["pelvis"])
	_hip_mine = _hip_clean
	anim.mixer_applied.connect(_pose)
	add_to_group("rigs")
	# Never seen in the arms-out rest pose, not even for a frame.
	play("Idle")
	anim.advance(0.0)


func shade(on: bool) -> void:
	var how := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _skin == null or _skin.cast_shadow == how:
		return
	# Body, cloak, and whatever the hands hold.
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = how


## Clip names have no "_Loop" suffix: Godot's importer strips it.
func play(clip: String, speed := 1.0) -> void:
	if _fall:
		return
	anim.speed_scale = speed
	_warp_to = 1.0
	if _current == clip and anim.is_playing():
		if clip == "Fixing_Kneeling" and toil != "":
			# The clip gets up again at its end; whoever works stays down.
			if anim.current_animation_position > 3.7:
				_to_and_fro = -1.0
			elif anim.current_animation_position < 1.1:
				_to_and_fro = 1.0
			anim.speed_scale = (2.0 if anim.current_animation_position < 1.0 else 1.0) * _to_and_fro
		return
	_to_and_fro = 1.0
	anim.play(clip)
	_current = clip


## Plays a walking clip so its steps match `speed` over the ground: partly by
## quicker steps, partly by longer ones.
func travel(clip: String, speed: float) -> void:
	var ratio: float = speed / (PACE[clip] * maxf(scale.z, 0.1))
	var rate := clampf(sqrt(ratio), 0.6, 1.5)
	play(clip, rate)
	_warp_to = clampf(ratio / rate, 0.5, 1.45)


func replay(clip: String, speed := 1.0) -> void:
	get_up()
	_current = clip
	_warp_to = 1.0
	anim.speed_scale = speed
	anim.stop(true)
	anim.play(clip)


## Bends the knees by about `depth` metres for a moment: before a jump, or to
## take a landing.
func press(depth: float) -> void:
	_dip_v += depth * 38.0


## A blow from `from` (world direction it travels in) folds the body.
func jolt(along: Vector3, force: float) -> void:
	var d := (global_basis.orthonormalized().inverse() * along).normalized()
	_jolt_v += Vector2(-d.z, d.x) * force * 11.0


func _process(delta: float) -> void:
	if _skin == null or not is_visible_in_tree():
		return
	if _fall:
		if not _fall.done:
			_fall.step(delta)
			_blink = -0.08
			_face()
		return
	var cam := get_viewport().get_camera_3d()
	var off := cam.global_position.distance_to(global_position) if cam else 999.0
	_near = off < NEAR
	_off = off
	if Mats.plain:
		delta = _ration(delta, cam, off)
		if delta <= 0.0:
			return
	_dt = clampf(delta, 0.001, 0.05)
	_time += delta
	var here := global_position
	var yaw := global_rotation.y
	if not _last.is_finite() or here.distance_to(_last) > 2.0:
		# Just placed somewhere else: nothing trails across the map.
		_last = here
		_last_yaw = yaw
		_vel = Vector3.ZERO
		for l: Dictionary in _legs:
			l.held = false
			l.slip = Vector3.ZERO
	var now := (here - _last) / maxf(delta, 0.001)
	var spin := angle_difference(_last_yaw, yaw) / maxf(delta, 0.001)
	_last = here
	_last_yaw = yaw
	if not _near:
		return
	var before := _vel
	_vel = _vel.lerp(now, 1.0 - exp(-12.0 * _dt))
	_spin = lerpf(_spin, clampf(spin, -8.0, 8.0), 1.0 - exp(-9.0 * _dt))
	var ahead := -global_basis.z.normalized()
	_push = lerpf(_push, (_vel - before).dot(ahead) / _dt, 1.0 - exp(-7.0 * _dt))
	var on := grounded and _current in STANDING
	var want := Vector2(clampf(_push * 0.011, -0.13, 0.13), clampf(_vel.length() * _spin * 0.014, -0.24, 0.24)) if on else Vector2.ZERO
	_lean = _lean.lerp(want, 1.0 - exp(-9.0 * _dt))
	_model.basis = Basis(Vector3.BACK, _lean.y) * Basis(Vector3.RIGHT, -_lean.x) * Basis(Vector3.UP, PI)
	_warp = lerpf(_warp, _warp_to, 1.0 - exp(-8.0 * _dt))
	# Springs, in two steps so a slow phone stays stable.
	for k in 2:
		var h := _dt * 0.5
		_dip_v += (-196.0 * _dip - 26.0 * _dip_v) * h
		_dip += _dip_v * h
		_jolt_v += (-150.0 * _jolt - 16.0 * _jolt_v) * h
		_jolt += _jolt_v * h
		var drag := (-_vel * 0.058).limit_length(0.42)
		drag.y = clampf(-_vel.y * 0.05, -0.05, 0.30)
		_trail_v += ((drag - _trail) * 46.0 - _trail_v * 7.5) * h
		_trail += _trail_v * h
	_face()
	var local := _skin.global_basis.orthonormalized().inverse() * _trail
	# Cloth cannot blow through the back.
	local.z = minf(local.z, 0.03)
	for i in range(1, _skin.get_surface_override_material_count()):
		(_skin.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("pull", local)
	if _over:
		for i in _over.get_surface_override_material_count():
			(_over.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("pull", local)


## Time to move on by in this frame: 0 while it is not this one's turn.
func _ration(delta: float, cam: Camera3D, off: float) -> float:
	var every := Heed.every(global_position, cam)
	if every > 3 and (get_parent() is Fighter or is_in_group("busy")):
		every = 3
	if every == 1:
		if anim.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE:
			anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
			delta += _late
			_late = 0.0
		return delta
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_late += delta
	_beat += 1
	if _beat < every:
		return 0.0
	_beat = 0
	var all := _late
	_late = 0.0
	anim.advance(all)
	return all


func _face() -> void:
	_blink = -0.08 if asleep else _blink - _dt
	if _blink < -0.16:
		_blink = 0.12 if randf() < 0.15 else randf_range(2.2, 6.0)
	var ease := 1.0 - exp(-6.0 * _dt)
	_smile = lerpf(_smile, smile, ease)
	_brow = lerpf(_brow, brow, ease)
	_squint = lerpf(_squint, squint, ease)
	# Syllables of uneven length and width, and a breath between the phrases.
	_word -= _dt
	if _word <= 0.0:
		_word = randf_range(0.08, 0.19)
		_vowel = randf_range(0.25, 1.0) if randf() > 0.16 else 0.0
		if fmod(_time, 3.1) < 0.35:
			_vowel = 0.0
	_mouth = lerpf(_mouth, _vowel if talking else 0.0, 1.0 - exp(-20.0 * _dt))
	var m: ShaderMaterial = _skin.get_surface_override_material(0)
	var close := _off < (7.0 if Mats.plain else 11.0)
	m.set_shader_parameter("lively", 1.0 if close else 0.0)
	if not close:
		return
	m.set_shader_parameter("blink", maxf(sin(clampf(-_blink / 0.16, 0.0, 1.0) * PI), _squint * 0.45))
	m.set_shader_parameter("talk", _mouth)
	m.set_shader_parameter("smile", _smile)
	# Whoever speaks moves the brows with it.
	m.set_shader_parameter("brow", clampf(_brow + (sin(_time * 1.7) * 0.3 * _mouth if talking else 0.0), -1.0, 1.0))
	var head: int = _bones["Head"]
	m.set_shader_parameter("jaw", (_skeleton.get_bone_global_pose(head).basis * _skeleton.get_bone_global_rest(head).basis.inverse() * Vector3(0, -1, -0.25)).normalized())


# --- on top of the clip ------------------------------------------------------

## Set once the body falls by its own weight; see Fall.
var _fall: Fall


## Lets go of every muscle. False when too much is going on already: then the
## clip has to do.
func collapse(push: Vector3, blow: Vector3, high: float, ground: Callable) -> Fall:
	if not _near or Fall.busy >= (2 if Mats.plain else 4) or not is_visible_in_tree():
		return null
	guard = 0.0
	cut = ""
	_legs_loose()
	anim.stop(true)
	_fall = Fall.new(_skeleton, push, blow, high, ground)
	return _fall


func _legs_loose() -> void:
	for l: Dictionary in _legs:
		l.held = false
		l.down = false


func _exit_tree() -> void:
	if _fall:
		_fall.release()


func _pose() -> void:
	if _fall:
		return
	_undo()
	if _head != 1.0:
		_skeleton.set_bone_pose_scale(_bones["Head"], Vector3.ONE * _head)
	_adjust()
	for i: int in _clean:
		_mine[i] = _skeleton.get_bone_pose_rotation(i)
	_hip_mine = _skeleton.get_bone_pose_position(_bones["pelvis"])
	if not _soiled.is_empty():
		_show_stains()


## Clips leave out bones they never move, and what was added to those last
## frame would pile up. Put back every pose the clip did not rewrite itself.
func _undo() -> void:
	for i: int in _clean:
		var now := _skeleton.get_bone_pose_rotation(i)
		if now == _mine[i]:
			_skeleton.set_bone_pose_rotation(i, _clean[i])
		else:
			_clean[i] = now
	var hip := _skeleton.get_bone_pose_position(_bones["pelvis"])
	if hip == _hip_mine:
		_skeleton.set_bone_pose_position(_bones["pelvis"], _hip_clean)
	else:
		_hip_clean = hip


func _adjust() -> void:
	if guard > 0.01:
		for i: int in _guard_pose:
			_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i).slerp(_guard_pose[i], guard))
	if not _near:
		# From afar only the work itself is worth the trouble.
		if toil != "" and _off < 42.0:
			_toil_k = 1.0
			_bend_to_work()
			_ply()
		return
	var bend := _jolt.x + maxf(_dip, 0.0) * 1.5
	if absf(bend) > 0.004 or absf(_jolt.y) > 0.004 or absf(_lean.y) > 0.004:
		# The chest stays more upright than the hips in a turn.
		var q := Quaternion(Vector3.RIGHT, bend * 0.5) * Quaternion(Vector3.BACK, -_jolt.y * 0.5 - _lean.y * 0.25)
		_turn_bone(_bones["spine_01"], q)
		_turn_bone(_bones["spine_03"], q)
	if riding and _current == "Sword_Attack":
		# The clip strikes from the hips, and those are in the saddle.
		var back := (_skeleton.get_bone_global_pose(_bones["neck_01"]).origin - _skeleton.get_bone_global_pose(_bones["spine_01"]).origin).normalized()
		_turn_bone(_bones["spine_01"], Quaternion(back, back.slerp(Vector3(0, 1, 0.12).normalized(), 0.75)))
	if riding and absf(twist) > 0.01:
		for part: Array in [["spine_01", 0.3], ["spine_02", 0.35], ["spine_03", 0.35]]:
			_turn_bone(_bones[part[0]], Quaternion(Vector3.UP, twist * part[1]))
	_sink = 0.0
	_settle_down()
	_hurt_body()
	if cut != "":
		_wind()
	elif stoop > 0.01:
		_stoop_down()
	_toil_k = move_toward(_toil_k, 1.0 if toil != "" else 0.0, _dt * 4.5)
	if _toil_k > 0.0:
		_bend_to_work()
	if _bow:
		_stand_to_shoot()
	else:
		_look_around()
	if ladder.is_finite():
		_climb()
	elif boat:
		_pull_oars()
	elif vault >= 0.0:
		_leap_over()
	elif riding:
		_straddle()
	elif grounded and _current in STANDING:
		_plant()
	else:
		_drop = 0.0
		for l: Dictionary in _legs:
			l.held = false
			l.slip = Vector3.ZERO
			l.lift = 0.0
			l.down = false
	if _bow:
		_draw_bow()
	if _spear:
		_wield_spear()
	if rod:
		_hold_rod()
	if cut != "":
		_swing_round()
	if absf(shove) > 0.01:
		_bend_arm(_arms[0], _skeleton.get_bone_global_pose(_bones["spine_03"]).origin + Vector3(0.10, -0.02, 0.24 + 0.24 * shove), Vector3(1.0, -0.6, -0.2), minf(absf(shove) * 1.6, 1.0))
	if grab > 0.01 and not riding and boat == null:
		_take()
	if _toil_k > 0.0:
		_ply()
	if _burden or _heft > 0.0:
		_bear()
	if _ease_k > 0.01:
		_rest_hands()
	if perch > 0.01:
		_bend_arm(_arms[0], _skeleton.get_bone_global_pose(_bones["spine_03"]).origin + Vector3(0.20, -0.09, 0.33), Vector3(0.9, -1.0, -0.3), smoothstep(0.0, 1.0, perch))
	if hail > 0.01:
		_bend_arm(_arms[1], _skeleton.get_bone_global_pose(_arms[1][0]).origin + Vector3(-0.10, 0.52, 0.12), Vector3(-1.0, 0.0, -0.4), smoothstep(0.0, 1.0, hail))
	if offer != 0:
		_bend_arm(_arms[0 if offer > 0 else 1], _skeleton.get_bone_global_pose(_bones["spine_03"]).origin + Vector3(0.10 * offer, -0.20, 0.34), Vector3(1.0 * offer, -1.0, -0.2), 1.0)


## Heaving for breath, sparing a leg, leaning into the shield.
func _hurt_body() -> void:
	if puff > 0.01:
		var heave := sin(_time * 7.5)
		_turn_bone(_bones["spine_01"], Quaternion(Vector3.RIGHT, puff * (0.20 + 0.035 * heave)))
		_turn_bone(_bones["spine_03"], Quaternion(Vector3.RIGHT, puff * (0.10 - 0.06 * heave)))
		_sink += 0.05 * puff
	if limp > 0.01 and _current in ["Walk", "Jog_Fwd", "Sprint"] and anim.current_animation_length > 0.0:
		var w := maxf(sin(anim.current_animation_position / anim.current_animation_length * TAU), 0.0) * limp
		_turn_bone(_bones["pelvis"], Quaternion(Vector3.BACK, 0.10 * w))
		_turn_bone(_bones["spine_01"], Quaternion(Vector3.RIGHT, 0.07 * limp + 0.10 * w) * Quaternion(Vector3.BACK, -0.15 * w))
		_sink += 0.05 * w
	if absf(shove) > 0.01:
		_turn_bone(_bones["spine_01"], Quaternion(Vector3.UP, -shove * 0.35) * Quaternion(Vector3.RIGHT, shove * 0.20))
		_turn_bone(_bones["spine_03"], Quaternion(Vector3.UP, -shove * 0.25))
		_sink += 0.07 * absf(shove)


## The straps give way.
func drop_shield() -> void:
	if _strapped == null:
		return
	var item := _strapped
	_strapped = null
	var from := item.global_transform
	item.get_parent().remove_child(item)
	get_parent().add_child(item)
	item.global_transform = from
	var land := from.origin + global_basis.x.normalized() * -0.5
	land.y = global_position.y + 0.05
	var flat := Basis(Vector3.RIGHT, -PI * 0.5).get_rotation_quaternion()
	var size := from.basis.get_scale()
	var begin := from.basis.get_rotation_quaternion()
	item.create_tween().tween_method(func(t: float) -> void:
		item.global_transform = Transform3D(Basis(begin.slerp(flat, t)).scaled(size), Vector3(lerpf(from.origin.x, land.x, t), lerpf(from.origin.y, land.y, t * t), lerpf(from.origin.z, land.z, t))), 0.0, 1.0, 0.45)


# --- at ease ------------------------------------------------------------------

func nod() -> void:
	_nodding = 1.0


## The weight goes from one leg to the other, and an old back never quite
## straightens.
func _settle_down() -> void:
	var free := _current in ["Idle", "Idle_Talking"] and toil == "" and not riding and boat == null and vault < 0.0 and stoop < 0.05 and guard < 0.05 and aim < 0.05 and level < 0.05 and cut == "" and not asleep and not burdened()
	_ease_k = move_toward(_ease_k, (1.0 if _current == "Idle" else 0.0) if free and bearing != "" else 0.0, _dt * 1.6)
	_shift_wait -= _dt
	if _shift_wait <= 0.0:
		_shift_wait = randf_range(5.0, 12.0)
		_shift_to = randf_range(0.5, 1.0) * (-1.0 if _shift_to > 0.0 else 1.0)
	_shift = lerpf(_shift, _shift_to if free and bearing != "" else 0.0, 1.0 - exp(-1.8 * _dt))
	if absf(_shift) > 0.02:
		var i: int = _bones["pelvis"]
		var g := _skeleton.get_bone_global_pose(i).origin + Vector3(_shift * 0.038, -absf(_shift) * 0.010, 0)
		_skeleton.set_bone_pose_position(i, _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).affine_inverse() * g)
		_turn_bone(i, Quaternion(Vector3.BACK, _shift * 0.055))
		_turn_bone(_bones["spine_02"], Quaternion(Vector3.BACK, -_shift * 0.085))
	if bend > 0.01 and (free or _current in ["Walk", "Interact"]):
		_turn_bone(_bones["spine_01"], Quaternion(Vector3.RIGHT, bend * 0.16))
		_turn_bone(_bones["spine_03"], Quaternion(Vector3.RIGHT, bend * 0.24))
		_turn_bone(_bones["neck_01"], Quaternion(Vector3.RIGHT, -bend * 0.26))


## Where idle hands go, as offsets from hips or chest: [left, right, elbows].
const EASE := {
	"hips": ["pelvis", Vector3(0.195, 0.10, 0.045), Vector3(-0.195, 0.10, 0.045), Vector3(1.0, 0.0, -0.55)],
	"belt": ["pelvis", Vector3(0.115, 0.07, 0.185), Vector3(-0.115, 0.07, 0.185), Vector3(1.0, -0.3, -0.5)],
	"back": ["pelvis", Vector3(0.035, 0.03, -0.215), Vector3(-0.045, 0.07, -0.225), Vector3(1.0, -0.2, -0.5)],
	"front": ["pelvis", Vector3(0.035, 0.05, 0.235), Vector3(-0.04, 0.08, 0.245), Vector3(1.0, -0.5, -0.25)],
	"folded": ["spine_03", Vector3(-0.085, -0.115, 0.265), Vector3(0.095, -0.165, 0.255), Vector3(0.8, -1.0, 0.25)],
}


func _rest_hands() -> void:
	var e: Array = EASE.get(bearing, [])
	if e.is_empty():
		return
	var k := smoothstep(0.0, 1.0, _ease_k)
	var at := _skeleton.get_bone_global_pose(_bones[e[0]]).origin
	_bend_arm(_arms[0], at + e[1], e[3], k)
	if _spear == null:
		_bend_arm(_arms[1], at + e[2], (e[3] as Vector3) * Vector3(-1, 1, 1), k)


# --- work --------------------------------------------------------------------

## Puts something on the right shoulder, or takes it off again with null.
func shoulder(item: Node3D) -> void:
	if _burden:
		_burden.queue_free()
	_burden = item
	if item:
		item.visible = false
		_skeleton.add_child(item)
	_lay_aside()


func _lay_aside() -> void:
	if _pole:
		_pole.visible = toil == "" and _burden == null


func get_up() -> void:
	if _fall:
		_fall.release()
		_fall = null


func burdened() -> bool:
	return _burden != null


## Lies along the neck on the shoulder; the arm goes up around it.
func _bear() -> void:
	_heft = move_toward(_heft, 1.0 if _burden else 0.0, _dt * 4.0)
	var k := smoothstep(0.0, 1.0, _heft)
	_turn_bone(_bones["spine_02"], Quaternion(Vector3.BACK, 0.07 * k) * Quaternion(Vector3.RIGHT, 0.07 * k))
	var chest := _skeleton.get_bone_global_pose(_bones["spine_03"]).origin
	var upper := _skeleton.get_bone_global_pose(_arms[1][0]).origin
	var at := Vector3(lerpf(chest.x, upper.x, 0.92), upper.y + 0.17, upper.z + 0.17)
	_bend_arm(_arms[1], at + Vector3(-0.09, 0.02, 0.18), Vector3(-0.9, -0.5, 0.5), k)
	if _burden:
		_burden.visible = _heft > 0.5
		_burden.transform = Transform3D(Basis(Vector3.UP, 0.10) * Basis(Vector3.RIGHT, 0.10), at)


## Takes up a trade, with its tool in the right hand and maybe something in the
## left; "" puts everything away.
func labour(kind: String, item: Node3D = null, other: Node3D = null) -> void:
	for old: Node3D in [_tool, _aid]:
		if old:
			old.queue_free()
	_tool = item
	_aid = other
	for now: Node3D in [_tool, _aid]:
		if now:
			now.visible = false
			_skeleton.add_child(now)
	toil = kind
	_lay_aside()
	if kind != "":
		_trade = kind
		toil_t = 0.0


func tool() -> Node3D:
	return _tool


## The working end of the tool, in the world.
func tool_end() -> Vector3:
	return _skeleton.global_transform * (_tool_at * Vector3(0, Toil.KINDS[_trade]["long"], 0))


func _bend_to_work() -> void:
	var way: Dictionary = Toil.KINDS[_trade]
	var k := smoothstep(0.0, 1.0, _toil_k)
	var back: float = Toil.at(way["b"], toil_t, 1) * k
	var turn: float = Toil.at(way["b"], toil_t, 3) * k
	_sink += Toil.at(way["b"], toil_t, 2) * k
	for part: Array in [["pelvis", 0.25], ["spine_01", 0.25], ["spine_02", 0.25], ["spine_03", 0.25]]:
		_turn_bone(_bones[part[0]], Quaternion(Vector3.UP, turn * part[1]) * Quaternion(Vector3.RIGHT, back * part[1]))
	_turn_bone(_bones["neck_01"], Quaternion(Vector3.RIGHT, 0.10 * k))


## Hands on the tool, and the tool where the stroke has it.
func _ply() -> void:
	var way: Dictionary = Toil.KINDS[_trade]
	var k := smoothstep(0.0, 1.0, _toil_k)
	var spot := _skeleton.global_transform.affine_inverse() * toil_at
	var dir: Vector3 = (Toil.at(way["r"], toil_t, 2) as Vector3).normalized()
	var grip: Vector3 = spot + Toil.at(way["r"], toil_t, 1) - dir * way["long"]
	# Out of reach: the back goes along.
	var far := grip.distance_to(_skeleton.get_bone_global_pose(_arms[1][0]).origin) - 0.50
	if far > 0.0:
		for b: String in ["spine_01", "spine_02"]:
			_turn_bone(_bones[b], Quaternion(Vector3.RIGHT, minf(far, 0.5) * 0.85 * k))
	_clasp(1, grip, dir, k)
	var hand := _skeleton.get_bone_global_pose(_arms[1][2])
	var along := hand.basis.z.normalized()
	var edge: Vector3 = way["edge"]
	edge = (edge - along * edge.dot(along)).normalized()
	_tool_at = Transform3D(Basis(edge, along, edge.cross(along)), hand * FIST)
	if _tool:
		_tool.visible = _toil_k > 0.35
		_tool.transform = _tool_at
		if _trade == "shovel":
			(_tool.get_node("Load") as Node3D).visible = toil_t > 0.40 and toil_t < 0.79
		elif _trade == "shears":
			var open := 0.16 * absf(cos(toil_t * PI * 2.0))
			(_tool.get_child(0) as Node3D).rotation.z = open
			(_tool.get_child(1) as Node3D).rotation.z = -open
	if way.has("haft"):
		_clasp(0, _tool_at * Vector3(0, way["haft"], 0), along, k)
	elif way.has("l"):
		var thumb: Vector3 = (Toil.at(way["l"], toil_t, 2) as Vector3).normalized()
		_clasp(0, spot + Toil.at(way["l"], toil_t, 1), thumb, k)
	if _aid:
		var left := _skeleton.get_bone_global_pose(_arms[0][2])
		var up := left.basis.z.normalized()
		var side := up.cross(Vector3.UP).normalized()
		_aid.visible = _toil_k > 0.35
		_aid.transform = Transform3D(Basis(side, up, side.cross(up)), left * (FIST * Vector3(-1, 1, 1)))


## Closes a hand round something at `at` that runs along `along` past the thumb.
func _clasp(i: int, at: Vector3, along: Vector3, k: float) -> void:
	var s := 1.0 if i == 0 else -1.0
	var hand: int = _arms[i][2]
	var hollow := FIST * Vector3(-s, 1, 1)
	var fore := (at - _skeleton.get_bone_global_pose(_arms[i][0]).origin).normalized()
	for go in 2:
		var y := fore - along * fore.dot(along)
		# A tool in line with the arm still lies across the palm.
		if y.length() < 0.35:
			y += Vector3(0, -0.4, 0.3) - along * Vector3(0, -0.4, 0.3).dot(along)
		y = y.normalized()
		var want := Basis(y.cross(along), y, along)
		_bend_arm(_arms[i], at - want * hollow, Vector3(s * 0.75, -0.75, -0.55), k)
		fore = (_skeleton.get_bone_global_pose(hand).origin - _skeleton.get_bone_global_pose(_arms[i][1]).origin).normalized()
		if go == 1:
			var now := _skeleton.get_bone_global_pose(hand).basis.get_rotation_quaternion()
			_turn_bone(hand, now.slerp(want.get_rotation_quaternion(), k) * now.inverse())
	_learn_fist()
	var tail := "_l" if i == 0 else "_r"
	for b: int in _fist:
		if _skeleton.get_bone_name(b).ends_with(tail):
			_skeleton.set_bone_pose_rotation(b, _skeleton.get_bone_pose_rotation(b).slerp(_fist[b], k))


## Where the chest is, in the world.
func middle() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones["spine_02"]).origin


# --- stains ------------------------------------------------------------------

## bone -> [place beside it, how far it reaches]
var _soiled := {}


## Blood on the body around a bone; `reach` 0 washes it off.
func stain(bone: String, beside: Vector3, reach: float) -> void:
	if reach <= 0.0:
		_soiled.erase(bone)
	elif _soiled.size() < 4 or _soiled.has(bone):
		_soiled[bone] = [beside, maxf(reach, _soiled[bone][1] if _soiled.has(bone) else 0.0)]
	_show_stains()


func wash() -> void:
	_soiled.clear()
	_show_stains()


func stained() -> bool:
	return not _soiled.is_empty()


func _show_stains() -> void:
	if _skin == null:
		return
	var spots: Array[Vector4] = []
	for bone: String in _soiled:
		var at := _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)) * (_soiled[bone][0] as Vector3)
		spots.append(Vector4(at.x, at.y, at.z, _soiled[bone][1]))
	spots.resize(4)
	for mi: MeshInstance3D in [_skin, _over]:
		if mi:
			for i in mi.get_surface_override_material_count():
				var m := mi.get_surface_override_material(i) as ShaderMaterial
				for n in 4:
					m.set_shader_parameter("gore_%d" % n, spots[n])


## Knees and back share the way down to what lies there.
func _stoop_down() -> void:
	var low := 1.0 - clampf((_skeleton.global_transform.affine_inverse() * grab_at).y / 1.05, 0.0, 1.0)
	_sink = 0.46 * low * stoop
	for part: Array in [["pelvis", 0.22], ["spine_01", 0.26], ["spine_02", 0.28], ["spine_03", 0.24]]:
		_turn_bone(_bones[part[0]], Quaternion(Vector3.RIGHT, (0.12 + 0.95 * low) * part[1] * stoop) * Quaternion(Vector3.UP, 0.30 * low * part[1] * stoop))
	_turn_bone(_bones["neck_01"], Quaternion(Vector3.RIGHT, -0.20 * low * stoop))


func _take() -> void:
	var hip := _skeleton.get_bone_global_pose(_bones["pelvis"])
	var belt := hip.origin + Vector3(-0.19, 0.06, 0.13)
	# The wrist stops short of the thing, the fingers go round it.
	var goal := _skeleton.global_transform.affine_inverse() * grab_at
	var from := _skeleton.get_bone_global_pose(_arms[1][0]).origin
	goal -= (goal - from).normalized() * 0.09
	_bend_arm(_arms[1], goal.lerp(belt, stow) + Vector3(0, 0.0, 0.16) * sin(PI * stow), Vector3(-0.8, -0.2, -0.7), smoothstep(0.0, 1.0, grab))


## Something small between the fingers of the right hand; null lets go of it.
func carry(item: Node3D) -> void:
	if _in_hand:
		_in_hand.get_parent().queue_free()
		_in_hand = null
	if item:
		hold("hand_r", item)
		# Stands in the fist the way it stood before.
		var size := item.scale
		var fist := (_skeleton.global_basis * _skeleton.get_bone_global_pose(_arms[1][2]).basis).orthonormalized()
		item.basis = fist.inverse() * Basis(Vector3.UP, global_rotation.y)
		item.scale = size
		item.position = Vector3(0, 0.09, 0.03)
		_in_hand = item


## Binds a strip of wool round a limb.
func bandage(bone: String) -> void:
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = bone
	var d: Array = {"Head": [0.079, 0.178, 0.026, 1.22], "thigh_r": [0.092, 0.20, 0.07, 1.0], "upperarm_r": [0.066, 0.13, 0.06, 1.0], "spine_02": [0.165, 0.05, 0.08, 0.80]}[bone]
	var kit := MeshKit.new()
	var wool := Mats.flat(Color(0.60, 0.47, 0.33), 0.0, 0.95)
	for i in 3:
		var ring: Array = []
		var size: Array = []
		for k in 15:
			var a := k * TAU / 14.0
			ring.append(Vector3(cos(a) * d[0], d[1] + (i - 1) * d[2] * 0.55 + sin(a + i) * 0.008, sin(a) * d[0] * d[3]))
			size.append(d[2] * 0.46)
		kit.tube(wool, ring, size, 5)
	at.add_child(Mats.instance(kit.commit(), false))


## Where the weapon hand is on its way round, 0 straight ahead and positive to
## the left; and how much of the stroke shows.
func _sweep() -> Vector2:
	var t := cut_t
	var a := lerpf(-0.5, -1.75, smoothstep(0.0, 0.25, t))
	if t > 0.27:
		a = lerpf(-1.75, 1.45, smoothstep(0.27, 0.56, t))
	if cut == "back":
		a = -a * 0.82 - 0.12
	elif cut == "stab":
		# The hand goes back beside the hip, then straight out.
		a = lerpf(-0.35, -0.9, smoothstep(0.0, 0.25, t)) if t <= 0.27 else lerpf(-0.9, 0.12, smoothstep(0.27, 0.42, t))
	return Vector2(a, smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.72, 1.0, t)))


## Hips, back and knees go with the stroke.
func _wind() -> void:
	var w := _sweep()
	var turn := w.x * 0.50 * w.y
	for part: Array in [["pelvis", 0.25], ["spine_01", 0.25], ["spine_02", 0.25], ["spine_03", 0.25]]:
		_turn_bone(_bones[part[0]], Quaternion(Vector3.UP, turn * part[1]))
	_turn_bone(_bones["spine_01"], Quaternion(Vector3.RIGHT, (0.55 if cut == "low" else 0.16) * w.y))
	_sink = (0.27 if cut == "low" else 0.07) * w.y


func _swing_round() -> void:
	var w := _sweep()
	if cut == "stab":
		_run_through(w)
		return
	var chest := _skeleton.get_bone_global_pose(_bones["spine_03"]).origin
	var go := clampf(inverse_lerp(-1.75, 1.45, w.x), 0.0, 1.0)
	var way := 1.0
	var high := lerpf(0.16, -0.12, go)
	if cut == "back":
		# From below the left hip up past the right shoulder.
		way = -1.0
		high = lerpf(0.30, -0.34, go)
	elif cut == "low":
		high = lerpf(-0.10, -0.46, sin(go * PI))
	var out := Vector3(sin(w.x), 0, cos(w.x))
	# The arm is bent at either end and long when the blow lands.
	var far := lerpf(0.34, 0.60, sin(go * PI))
	_bend_arm(_arms[1], chest + Vector3(-0.06, high, 0.02) + out * far, Vector3(-0.8, -0.9, -0.5), w.y)
	# The head of the weapon trails the hand, then whips past it.
	var lag := lerpf(-1.25, 0.9, smoothstep(0.0, 1.0, go)) if way > 0.0 else lerpf(-0.9, 1.25, smoothstep(0.0, 1.0, go))
	var b := w.x + lag * 0.8
	var point := Vector3(sin(b), lerpf(0.55, -0.1, sin(go * PI)) if cut != "low" else -0.22, cos(b)).normalized()
	var edge := Vector3(cos(b), 0, -sin(b)) * way
	edge = (edge - point * edge.dot(point)).normalized()
	var hand: int = _arms[1][2]
	var now := _skeleton.get_bone_global_pose(hand).basis.get_rotation_quaternion()
	var want := (Basis(edge, point, edge.cross(point)) * GRIP.basis.inverse()).get_rotation_quaternion()
	_turn_bone(hand, now.slerp(want, w.y) * now.inverse())


## Point first: the whole arm behind it.
func _run_through(w: Vector2) -> void:
	var out := smoothstep(0.27, 0.42, cut_t) * (1.0 - 0.6 * smoothstep(0.52, 0.9, cut_t))
	var chest := _skeleton.get_bone_global_pose(_bones["spine_03"]).origin
	_bend_arm(_arms[1], chest + Vector3(lerpf(-0.24, -0.07, out), lerpf(-0.20, 0.06, out), lerpf(-0.04, 0.62, out)), Vector3(-0.9, -0.5, -0.8), w.y)
	var point := Vector3(0.05, lerpf(0.10, 0.02, out), 1.0).normalized()
	var edge := Vector3(0, -1, 0)
	edge = (edge - point * edge.dot(point)).normalized()
	var hand: int = _arms[1][2]
	var now := _skeleton.get_bone_global_pose(hand).basis.get_rotation_quaternion()
	var want := (Basis(edge, point, edge.cross(point)) * GRIP.basis.inverse()).get_rotation_quaternion()
	_turn_bone(hand, now.slerp(want, w.y) * now.inverse())


## Where a bird's feet come down on the left wrist.
func wrist() -> Transform3D:
	var hand := _skeleton.global_transform * _skeleton.get_bone_global_pose(_arms[0][2]).origin
	var elbow := _skeleton.global_transform * _skeleton.get_bone_global_pose(_arms[0][1]).origin
	return Transform3D(Basis(Vector3.UP, global_rotation.y + 0.35), hand.lerp(elbow, 0.22) + Vector3.UP * 0.045)


## Turns one bone by a rotation given in the model's own space.
func _turn_bone(i: int, q: Quaternion) -> void:
	var up := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).basis.get_rotation_quaternion()
	var mine := _skeleton.get_bone_global_pose(i).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(i, (up.inverse() * q * mine).normalized())


func _look_around() -> void:
	var want := Vector2.ZERO
	if gaze.is_finite():
		var d: Vector3 = _skeleton.global_transform.affine_inverse() * gaze - _skeleton.get_bone_global_pose(_bones["Head"]).origin - Vector3(0, 0.12, 0)
		var yaw := atan2(d.x, d.z)
		if absf(yaw) < 1.75:
			want = Vector2(clampf(yaw, -1.05, 1.05), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.45, 0.5))
			# Only add what the clip is missing: some bow or turn the head.
			var i: int = _bones["Head"]
			var f := _skeleton.get_bone_global_pose(i).basis * _skeleton.get_bone_global_rest(i).basis.inverse() * Vector3(0, 0, 1)
			want -= Vector2(atan2(f.x, f.z), -atan2(f.y, Vector2(f.x, f.z).length())) * 0.85
	if _nodding > 0.0:
		_nodding = maxf(_nodding - _dt * 1.6, 0.0)
		want.y += 0.42 * sin(_nodding * PI) * (0.65 + 0.35 * cos(_nodding * TAU * 2.0))
	_look = _look.lerp(want, 1.0 - exp(-(11.0 if _nodding > 0.0 else 5.0) * _dt))
	if _look.length() < 0.01:
		return
	_turn_bone(_bones["neck_01"], Quaternion(Vector3.UP, _look.x * 0.45) * Quaternion(Vector3.RIGHT, _look.y * 0.4))
	_turn_bone(_bones["Head"], Quaternion(Vector3.UP, _look.x * 0.55) * Quaternion(Vector3.RIGHT, _look.y * 0.6))


## Feet reach for the real ground and stay where they landed.
func _plant() -> void:
	var world := _skeleton.global_transform
	var inside := world.affine_inverse()
	var size := world.basis.get_scale().y
	var base := global_position.y
	var space := get_world_3d().direct_space_state
	var body := get_parent() as CollisionObject3D
	var goals: Array = []
	var lowest := 0.0
	for l: Dictionary in _legs:
		var hip := _skeleton.get_bone_global_pose(l.thigh).origin
		var foot := _skeleton.get_bone_global_pose(l.foot).origin
		var ball := _skeleton.get_bone_global_pose(l.ball).origin
		# Longer or shorter steps for the speed.
		foot.z = hip.z + (foot.z - hip.z) * _warp
		var at := world * foot
		var tip := (ball.y - 0.015) * size
		var was: bool = l.down
		l.down = tip < (0.07 if was else 0.035)
		if l.down and not was:
			var left: bool = l == _legs[0]
			stepped.emit(at + l.slip, left)
			if Tracks.current:
				Tracks.current.step(at + l.slip, global_rotation.y, left, _vel.length(), scale.z)
		# Hold the spot while the sole is down.
		if l.down and tip < 0.045:
			if not l.held:
				l.held = true
				l.lock = at + l.slip
			var off: Vector3 = (l.lock - at) * Vector3(1, 0, 1)
			if off.length() > 0.20:
				l.held = false
			else:
				l.slip = off
		else:
			l.held = false
		if not l.held:
			l.slip *= exp(-11.0 * _dt)
		at += l.slip
		var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, base + 0.55, at.z), Vector3(at.x, base - 0.45, at.z), 1)
		if body:
			ray.exclude = [body.get_rid()]
		var hit := space.intersect_ray(ray)
		var rise := 0.0
		var up := Vector3.UP
		if hit and hit.normal.y > 0.6:
			rise = clampf(hit.position.y - base, -0.34, 0.34)
			up = hit.normal
		var ease := 1.0 - exp(-16.0 * _dt)
		l.lift = lerpf(l.lift, rise, ease)
		l.tilt = (l.tilt as Vector3).lerp(up, ease).normalized()
		at.y += l.lift
		lowest = minf(lowest, l.lift)
		goals.append([inside * at, clampf(1.0 - tip / 0.25, 0.0, 1.0)])
	# The hips sink so the lower foot can reach, and to take a landing.
	_drop = lerpf(_drop, lowest * 0.9, 1.0 - exp(-12.0 * _dt))
	var down := clampf(-_drop + _dip + _sink, -0.03, 0.50) / size + absf(_warp - 1.0) * 0.035
	if absf(down) > 0.002:
		var i: int = _bones["pelvis"]
		var g := _skeleton.get_bone_global_pose(i).origin - Vector3(0, down, 0)
		_skeleton.set_bone_pose_position(i, _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).affine_inverse() * g)
	for k in 2:
		_reach(_legs[k], goals[k][0], (inside.basis * _legs[k].tilt).normalized(), goals[k][1])


## Two-bone reach: hip and knee turn until the ankle is at `goal`.
func _reach(l: Dictionary, goal: Vector3, up: Vector3, flat: float) -> void:
	var sole := _skeleton.get_bone_global_pose(l.foot).basis.get_rotation_quaternion()
	var h := _skeleton.get_bone_global_pose(l.thigh).origin
	var k := _skeleton.get_bone_global_pose(l.calf).origin
	var a := _skeleton.get_bone_global_pose(l.foot).origin
	var upper := h.distance_to(k)
	var lower := k.distance_to(a)
	var to := goal - h
	var far := clampf(to.length(), absf(upper - lower) + 0.02, (upper + lower) * 0.998)
	to = to.normalized()
	# Knees bend the way they already do, or forward when straight.
	var knee := (k - h) - to * (k - h).dot(to)
	knee = (knee.normalized() * clampf(knee.length() / 0.05, 0.0, 1.0) + Vector3(0, 0, 0.25)).normalized()
	knee = (knee - to * knee.dot(to)).normalized()
	var c := clampf((upper * upper + far * far - lower * lower) / (2.0 * upper * far), -1.0, 1.0)
	var joint := h + to * upper * c + knee * upper * sqrt(1.0 - c * c)
	_turn_bone(l.thigh, Quaternion((k - h).normalized(), (joint - h).normalized()))
	var k2 := _skeleton.get_bone_global_pose(l.calf).origin
	var a2 := _skeleton.get_bone_global_pose(l.foot).origin
	_turn_bone(l.calf, Quaternion((a2 - k2).normalized(), (h + to * far - k2).normalized()))
	var parent := _skeleton.get_bone_global_pose(l.calf).basis.get_rotation_quaternion()
	var tilt := Quaternion(Vector3.UP, up) if up.y < 0.9999 else Quaternion.IDENTITY
	_skeleton.set_bone_pose_rotation(l.foot, (parent.inverse() * Quaternion.IDENTITY.slerp(tilt, flat) * sole).normalized())


# --- spear, knife and rod ----------------------------------------------------

func give_spear() -> void:
	_spear = make_spear()
	_skeleton.add_child(_spear)


func drop_spear() -> void:
	if _spear:
		_spear.queue_free()
		_spear = null


## The hand opens: what it held falls beside him and stays there as long as
## he does. `ground` gives the height of the floor under a point.
func let_go(ground: Callable) -> void:
	var item: Node3D = _spear
	_spear = null
	if item == null:
		for at in _skeleton.get_children():
			if at is BoneAttachment3D and at.bone_name == "hand_r" and at.get_child_count() > 0:
				item = at.get_child(0) as Node3D
	if item == null or not item.is_visible_in_tree():
		return
	var from := item.global_transform
	item.get_parent().remove_child(item)
	# Under the one it belongs to, so it is cleared away with the body.
	get_parent().add_child(item)
	item.global_transform = from
	var size := from.basis.get_scale()
	var long := (from.basis.y * Vector3(1, 0, 1)).normalized()
	if long.length() < 0.5:
		long = Vector3(sin(_time), 0, cos(_time))
	long = long.rotated(Vector3.UP, randf_range(-0.7, 0.7))
	var land := from.origin + long * 0.25 + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	var a: float = ground.call(land)
	var b: float = ground.call(land + long * 0.5)
	land.y = a + 0.035
	long = (long * 0.5 + Vector3.UP * (b - a)).normalized()
	# Flat on its side.
	var across := Vector3.UP.cross(long).normalized()
	var end := Basis(across, long, across.cross(long)).get_rotation_quaternion()
	var begin := from.basis.get_rotation_quaternion()
	var time := clampf(sqrt(maxf(from.origin.y - land.y, 0.05) * 2.0 / 9.8), 0.1, 0.8)
	var fly := item.create_tween()
	fly.tween_method(func(t: float) -> void:
		item.global_transform = Transform3D(Basis(begin.slerp(end, minf(t * 1.25, 1.0))).scaled(size), Vector3(lerpf(from.origin.x, land.x, t), lerpf(from.origin.y, land.y, t * t), lerpf(from.origin.z, land.z, t))), 0.0, 1.0, time)
	fly.tween_callback(func() -> void: Sound.play_at("clang%d" % (randi() % 2), land, -17.0))


## Upright at the side while walking, level at the hip to fight.
func _wield_spear() -> void:
	var k := smoothstep(0.0, 1.0, level)
	var go := clampf(thrust, -1.0, 1.0)
	var rest := Vector3(-0.30, 1.02, 0.16)
	var ready := Vector3(-0.27, 1.13, 0.10 + (go * 0.50 if go > 0.0 else go * 0.26)) + Vector3(0.10, 0.20, 0) * maxf(go, 0.0)
	var grip := rest.lerp(ready, k)
	var point := Vector3(0.05, 1.0, 0.12).normalized().lerp(Vector3(0.14, 0.08 + 0.05 * maxf(go, 0.0), 1.0).normalized(), k).normalized()
	_spear.transform = Transform3D(Basis(Quaternion(Vector3.UP, point)), grip)
	_bend_arm(_arms[1], grip - point * 0.02 - Vector3(0, 0.02, 0.05), Vector3(-0.7, -0.6, -0.8), 1.0)


func hold_rod(item: Node3D) -> void:
	rod = item
	_skeleton.add_child(rod)


## Both hands on the rod, the tip out over the water.
func _hold_rod() -> void:
	rod.visible = fishing > 0.05
	if fishing < 0.01:
		return
	var k := smoothstep(0.0, 1.0, fishing)
	var lift := 0.62 + rod_swing
	var point := Vector3(0.06, sin(lift), cos(lift))
	var grip := Vector3(-0.10, 1.05 + maxf(rod_swing, 0.0) * 0.22, 0.34 - maxf(rod_swing, 0.0) * 0.10)
	rod.transform = Transform3D(Basis(Quaternion(Vector3.UP, point)), grip - point * 0.10)
	_bend_arm(_arms[1], grip - Vector3(0.02, 0.03, 0.06), Vector3(-0.8, -1.0, -0.3), k)
	_bend_arm(_arms[0], grip + point * 0.24 + Vector3(0.05, -0.03, -0.05), Vector3(0.9, -1.0, -0.2), k)


## A long knife lying across the belt in its sheath, as free people wore it.
func wear_seax() -> void:
	var kit := MeshKit.new()
	var hide := Mats.textured("cloth", Color(0.30, 0.18, 0.11))
	var brass := Mats.flat(Color(0.68, 0.50, 0.22), 0.4, 0.8)
	kit.tube(hide, [Vector3(0, 0, 0), Vector3(0, 0.005, 0), Vector3(0, 0.17, 0), Vector3(0, 0.215, 0)], [0.008, 0.021, 0.019, 0.006], 8)
	kit.tube(brass, [Vector3(0, -0.006, 0), Vector3(0, 0.018, 0)], [0.023, 0.023], 8)
	var all := Node3D.new()
	all.add_child(Mats.instance(kit.commit()))
	var knife := make_seax()
	knife.scale = Vector3.ONE * 0.72
	knife.position.y = -0.050
	all.add_child(knife)
	_sling(all, Transform3D(Basis(Vector3.BACK, -1.35) * Basis(Vector3.RIGHT, 0.10), Vector3(-0.085, 1.005, 0.165)), "pelvis")


## Sword in its scabbard on the left hip.
func wear_sword() -> void:
	var kit := MeshKit.new()
	kit.tube(Mats.textured("cloth", Color(0.26, 0.15, 0.10)), [Vector3(0, 0.10, 0), Vector3(0, 0.11, 0), Vector3(0, 0.78, 0), Vector3(0, 0.84, 0)], [0.01, 0.036, 0.030, 0.010], 8)
	var all := Node3D.new()
	all.add_child(Mats.instance(kit.commit()))
	all.add_child(make_sword())
	_sling(all, Transform3D(Basis(Vector3.RIGHT, PI + 0.95) * Basis(Vector3.UP, PI * 0.5), Vector3(0.225, 1.02, 0.14)), "pelvis")


## Spear slung over the back for walking in the woods.
func wear_spear() -> void:
	_pole = make_spear()
	_sling(_pole, Transform3D(Basis(Vector3.BACK, 0.50), Vector3(-0.06, 1.18, -0.215)))


# --- archery -----------------------------------------------------------------

## A bow in hand when aiming, on the back otherwise, with the quiver.
func give_bow() -> void:
	_bow = Bow.new()
	_bow.visible = false
	_skeleton.add_child(_bow)
	_slung = Bow.new()
	_sling(_slung, Transform3D(Basis(Vector3.BACK, 0.62) * Basis(Vector3.UP, PI), Vector3(0.02, 1.27, -0.215)))
	var quiver := _prop("quiver")
	_sling(quiver, Transform3D(Basis(Vector3.BACK, 0.45), Vector3(-0.07, 1.33, -0.185)))


func _sling(item: Node3D, want: Transform3D, bone := "spine_03") -> void:
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = bone
	at.add_child(item)
	item.transform = _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).affine_inverse() * want


## Side on to the target, face towards it.
func _stand_to_shoot() -> void:
	_bow.visible = aim > 0.3
	_slung.visible = aim <= 0.3
	if aim < 0.01:
		_look_around()
		return
	var d := (_skeleton.global_basis.inverse() * aim_dir).normalized()
	var k := smoothstep(0.0, 1.0, aim)
	var turn := -0.95 * k
	var across := Vector3.RIGHT
	if riding:
		# The hips stay with the horse: all the turning is in the back.
		turn = clampf(atan2(d.x, d.z) - 0.95, -2.3, 1.75) * k
		across = Vector3.UP.cross(d).normalized()
	var tip := Quaternion(across, -asin(clampf(d.y, -0.9, 0.9)) * 0.55 * k)
	# Out of a stoop first: nobody draws a bow bent double.
	var back := (_skeleton.get_bone_global_pose(_bones["neck_01"]).origin - _skeleton.get_bone_global_pose(_bones["spine_01"]).origin).normalized()
	var upright := Quaternion(back, Vector3(0, 1, 0.14).normalized())
	_turn_bone(_bones["spine_01"], Quaternion.IDENTITY.slerp(upright, k))
	for part: Array in [["spine_01", 0.25], ["spine_02", 0.35], ["spine_03", 0.40]]:
		_turn_bone(_bones[part[0]], Quaternion.IDENTITY.slerp(tip, part[1]) * Quaternion(Vector3.UP, turn * part[1]))
	# The face lines up with the arrow.
	var i: int = _bones["Head"]
	var f := _skeleton.get_bone_global_pose(i).basis * _skeleton.get_bone_global_rest(i).basis.inverse() * Vector3(0, 0, 1)
	var yaw := angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)) * k
	var nod := (asin(clampf(f.y, -1.0, 1.0)) - asin(clampf(d.y, -1.0, 1.0))) * k
	_turn_bone(_bones["neck_01"], Quaternion(Vector3.UP, yaw * 0.45) * Quaternion(Vector3.RIGHT, nod * 0.4))
	_turn_bone(i, Quaternion(Vector3.UP, yaw * 0.55) * Quaternion(Vector3.RIGHT, nod * 0.6))
	_look = Vector2.ZERO


func _draw_bow() -> void:
	if aim < 0.01:
		return
	var d := (_skeleton.global_basis.inverse() * aim_dir).normalized()
	var k := smoothstep(0.0, 1.0, aim)
	var side := Vector3.UP.cross(d).normalized()
	# The string comes back to the corner of the mouth; the bow sits ahead of it.
	var face := _skeleton.get_bone_global_pose(_bones["Head"]).origin + Vector3(0, 0.035, 0) + d * 0.075 - side * 0.055
	var grip := face + d * Bow.FULL
	# Arrow at rest height while walking, up to the eye when drawn.
	grip.y -= (1.0 - k) * 0.5
	_bow.pull = pull
	_bow.nocked = pull > 0.04
	var up := (d.cross(side) + side * -0.16).normalized()
	var x := up.cross(d).normalized()
	_bow.transform = Transform3D(Basis(x, d.cross(x).normalized(), d), grip)
	_bend_arm(_arms[0], grip - d * 0.045, Vector3(0.5, -1.0, 0.0), k)
	_bend_arm(_arms[1], _bow.transform * _bow.nock() - d * 0.06 - side * 0.02, -d * 0.8 - side + Vector3(0, 0.25, 0), k)


## How high the hips are carried in the present pose.
func hip_height() -> float:
	return _skeleton.get_bone_global_pose(_bones["pelvis"]).origin.y * scale.y


func hips() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones["pelvis"]).origin


## Puts the hips at a place in the world, leaning with the back beneath them.
func seat(at: Vector3, lean: Basis) -> void:
	var size := scale
	global_basis = lean
	scale = size
	var hip := _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones["pelvis"]).origin
	global_position += at - hip


## Foot of the ladder being climbed, and how high he stands on it.
var ladder := Vector4.INF


## Hand over hand on the rungs of Yard.tower, the left hand with the right foot.
func _climb() -> void:
	for l: Dictionary in _legs:
		l.held = false
		l.slip = Vector3.ZERO
		l.down = false
	var to := _skeleton.global_transform.affine_inverse()
	_turn_bone(_bones["spine_01"], Quaternion(Vector3.RIGHT, 0.16))
	for i in 2:
		# The model looks along +Z, so its left is +X and the world's is -X.
		var s := 1.0 if i == 0 else -1.0
		for foot: bool in [true, false]:
			var ahead := 0.5 if (i == 0) == foot else 0.0
			var u := ladder.w / 0.84 + ahead
			var f := u - floorf(u)
			var y := (floorf(u) + smoothstep(0.0, 0.5, f) - ahead) * 0.84 + (0.30 if foot else 1.56)
			var out := 0.09 * sin(PI * clampf(f / 0.5, 0.0, 1.0))
			var rung := Vector3(ladder.x - s * (0.13 if foot else 0.20), ladder.y + y, ladder.z + 2.27 - 0.12 * y + out)
			if foot:
				var l: Dictionary = _legs[i]
				_bend_arm([l.thigh, l.calf, l.foot], to * (rung + Vector3(0, 0.10, 0.12)), Vector3(s * 0.35, 0.1, 1.0), 1.0)
			else:
				_bend_arm(_arms[i], to * (rung + Vector3(0, 0.0, 0.09)), Vector3(s * 0.6, -0.8, -0.2), 1.0)
				_grip(i, Vector3(-s * 0.1, 0.5, 0.85).normalized(), Vector3(-s, 0, 0))


## Leans out to the catch and back again, hands on the oars all the way.
func _pull_oars() -> void:
	for l: Dictionary in _legs:
		l.held = false
		l.slip = Vector3.ZERO
		l.down = false
	var to := _skeleton.global_transform.affine_inverse()
	var hands := [to * boat.handle(0), to * boat.handle(1)]
	var hip := _skeleton.get_bone_global_pose(_bones["pelvis"]).origin
	var reach: float = ((hands[0] + hands[1]) * 0.5 - hip).z
	var lean := clampf((reach - 0.40) * 1.5, -0.30, 0.55) * hold_oars
	for part: Array in [["spine_01", 0.45], ["spine_02", 0.3], ["spine_03", 0.25]]:
		_turn_bone(_bones[part[0]], Quaternion(Vector3.RIGHT, lean * part[1]))
	# The head stays level and looks over the stern.
	_turn_bone(_bones["neck_01"], Quaternion(Vector3.RIGHT, -lean * 0.7))
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var wrist: Vector3 = hands[i] + Vector3(0, 0.045, -0.045)
		# The second go puts the hollow of the fist, not the wrist, on the wood.
		for go in 2:
			_bend_arm(_arms[i], wrist, Vector3(s * 0.55, -0.8, -0.5), hold_oars)
			if hold_oars < 0.9:
				break
			_grip(i, Vector3(-s * 0.12, -0.30, 1.0).normalized(), Vector3(-s, 0, 0))
			wrist += hands[i] - _hollow(i)
		var l: Dictionary = _legs[i]
		_bend_arm([l.thigh, l.calf, l.foot], hip + Vector3(s * 0.13, -0.15, 0.66), Vector3(s * 0.2, 1.0, 0.3), hold_oars)


## Middle of a closed fist.
func _hollow(i: int) -> Vector3:
	var sum := Vector3.ZERO
	for bone: String in ["middle_02", "middle_03", "middle_04_leaf", "ring_02", "ring_03", "ring_04_leaf"]:
		sum += _skeleton.get_bone_global_pose(_skeleton.find_bone(bone + ("_l" if i == 0 else "_r"))).origin
	return sum / 6.0


## Closes a hand, fingers leading along `way` and the thumb on the `inward`
## side, palm down.
func _grip(i: int, way: Vector3, inward: Vector3) -> void:
	var tail := "_l" if i == 0 else "_r"
	var hand: int = _arms[i][2]
	var root := _skeleton.get_bone_global_pose(hand).origin
	var now := (_skeleton.get_bone_global_pose(_skeleton.find_bone("index_01" + tail)).origin - root).normalized()
	_turn_bone(hand, Quaternion(now, way))
	var thumb := _skeleton.get_bone_global_pose(_skeleton.find_bone("thumb_02" + tail)).origin - root
	thumb = (thumb - way * thumb.dot(way)).normalized()
	_turn_bone(hand, Quaternion(way, thumb.signed_angle_to((inward - way * inward.dot(way)).normalized(), way)))
	_learn_fist()
	for b: int in _fist:
		_skeleton.set_bone_pose_rotation(b, _fist[b])


func _learn_fist() -> void:
	if _fist.is_empty():
		# The fingers of the clip that holds a wheel.
		var clip := anim.get_animation("Driving")
		for t in clip.get_track_count():
			var bone := String(clip.track_get_path(t).get_concatenated_subnames())
			if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D and ["index", "middle", "ring", "pinky", "thumb"].has(bone.get_slice("_", 0)):
				_fist[_skeleton.find_bone(bone)] = clip.rotation_track_interpolate(t, 0.0)


## Hands on mane and back, off with both feet, and the far leg comes round
## behind and over the croup.
func _leap_over() -> void:
	for l: Dictionary in _legs:
		l.held = false
		l.slip = Vector3.ZERO
		l.down = false
	var to := _skeleton.global_transform.affine_inverse()
	var hip := _skeleton.get_bone_global_pose(_bones["pelvis"]).origin
	var up := smoothstep(0.22, 0.55, vault)
	var down := smoothstep(0.60, 0.96, vault)
	var bow := sin(PI * smoothstep(0.05, 0.98, vault))
	for part: Array in [["spine_01", 0.16], ["spine_02", 0.14], ["spine_03", 0.10]]:
		_turn_bone(_bones[part[0]], Quaternion(Vector3.RIGHT, bow * part[1]))
	_turn_bone(_bones["neck_01"], Quaternion(Vector3.RIGHT, -bow * 0.25))
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var l: Dictionary = _legs[i]
		var far := (i == 1) == vault_left
		var stand: Vector3 = to * (vault_feet[i] as Vector3) - hip
		var over := Vector3(s * 0.44, -0.04, -0.58) if far else Vector3(s * 0.06, -0.82, -0.20)
		var goal := stand.lerp(over, up).lerp(Vector3(s * 0.37, -0.66, 0.10), down)
		var knee := Vector3(s * 0.15, 0.1, 1.0).lerp(Vector3(s * 1.0, 0.5, 0.25) if far else Vector3(s * 0.1, 0.0, 1.0), up).lerp(Vector3(s * 0.55, 0.25, 1.0), down)
		# The sole lies flat as in the clip until it leaves the ground.
		var flat := (_skeleton.get_bone_global_pose(l.ball).origin - _skeleton.get_bone_global_pose(l.foot).origin).normalized()
		_bend_arm([l.thigh, l.calf, l.foot], hip + goal, knee, 1.0)
		var heel := _skeleton.get_bone_global_pose(l.foot).origin
		var toe := (_skeleton.get_bone_global_pose(l.ball).origin - heel).normalized()
		var point := flat.lerp(Vector3(s * 0.2, -1.0, 0.15), up).lerp(Vector3(s * 0.25, -0.30, 1.0), down)
		_turn_bone(l.foot, Quaternion(toe, point.normalized()))
		var hold := smoothstep(0.0, 0.16, vault)
		var reins := smoothstep(0.72, 1.0, vault)
		var hand := (to * (vault_hands[i] as Vector3)).lerp(hip + Vector3(s * 0.085, 0.20, 0.42), reins)
		_bend_arm(_arms[i], hand, Vector3(s * 0.8, -0.5, -0.6), hold)


func _straddle() -> void:
	for l: Dictionary in _legs:
		l.held = false
		l.slip = Vector3.ZERO
		l.down = false
	var hip := _skeleton.get_bone_global_pose(_bones["pelvis"]).origin
	_turn_bone(_bones["spine_01"], Quaternion(Vector3.RIGHT, 0.10))
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var l: Dictionary = _legs[i]
		_bend_arm([l.thigh, l.calf, l.foot], hip + Vector3(s * 0.37, -0.66, 0.10), Vector3(s * 0.55, 0.25, 1.0), 1.0)
		# Toes forward and a little up.
		var heel := _skeleton.get_bone_global_pose(l.foot).origin
		var toe := (_skeleton.get_bone_global_pose(l.ball).origin - heel).normalized()
		_turn_bone(l.foot, Quaternion(toe, Vector3(s * 0.25, -0.30, 1.0).normalized()))
		_bend_arm(_arms[i], hip + Vector3(s * 0.085, 0.20, 0.42), Vector3(s * 0.7, -1.0, -0.4), (1.0 - smoothstep(0.0, 1.0, aim)) * (1.0 - (guard if i == 0 else free_hand)))


## Shoulder and elbow turn until the wrist is at `goal`, elbow towards `pole`.
func _bend_arm(arm: Array, goal: Vector3, pole: Vector3, k: float) -> void:
	var s := _skeleton.get_bone_global_pose(arm[0]).origin
	var e := _skeleton.get_bone_global_pose(arm[1]).origin
	var w := _skeleton.get_bone_global_pose(arm[2]).origin
	goal = w.lerp(goal, k)
	var upper := s.distance_to(e)
	var lower := e.distance_to(w)
	var to := goal - s
	var far := clampf(to.length(), absf(upper - lower) + 0.02, (upper + lower) * 0.997)
	to = to.normalized()
	var bend := (e - s).normalized().lerp(pole.normalized(), k)
	bend = (bend - to * bend.dot(to)).normalized()
	var c := clampf((upper * upper + far * far - lower * lower) / (2.0 * upper * far), -1.0, 1.0)
	var joint := s + to * upper * c + bend * upper * sqrt(1.0 - c * c)
	_turn_bone(arm[0], Quaternion((e - s).normalized(), (joint - s).normalized()))
	var e2 := _skeleton.get_bone_global_pose(arm[1]).origin
	var w2 := _skeleton.get_bone_global_pose(arm[2]).origin
	_turn_bone(arm[1], Quaternion((w2 - e2).normalized(), (s + to * far - e2).normalized()))


## Where a hand is in the world.
func hand_at(bone: String) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).origin


func hold(bone: String, item: Node3D) -> void:
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = bone
	at.add_child(item)
	if bone == "hand_r":
		item.transform = GRIP * item.transform


## Straps a shield to the left arm so it faces forward when the arm is up.
func hold_shield(item: Node3D) -> void:
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = "lowerarm_l"
	at.add_child(item)
	_strapped = item
	anim.play("Idle_Torch", 0)
	anim.seek(0.2, true)
	for bone: String in ["clavicle_l", "upperarm_l", "lowerarm_l", "hand_l"]:
		var i := _skeleton.find_bone(bone)
		_guard_pose[i] = _skeleton.get_bone_pose_rotation(i)
	var arm := _skeleton.get_bone_global_pose(_skeleton.find_bone("lowerarm_l"))
	var hand := _skeleton.get_bone_global_pose(_skeleton.find_bone("hand_l"))
	var want := Transform3D(Basis(Vector3.UP, 0.25), arm.origin.lerp(hand.origin, 0.7) + Vector3(-0.02, 0.0, 0.235))
	item.transform = arm.affine_inverse() * want
	anim.stop()


static func make_shield(color: Color, rimmed := false) -> Node3D:
	var look := "shield_iron" if rimmed else "shield_red"
	if not _shields.has(rimmed):
		_shields[rimmed] = _round_shield()
	var mi := MeshInstance3D.new()
	mi.mesh = _shields[rimmed]
	for side in 2:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/shield.gdshader")
		mat.set_shader_parameter("look", load("res://assets/props/%s%s.jpg" % [look, "_back" if side == 1 else ""]))
		mat.set_shader_parameter("paint", Vector3(color.r, color.g, color.b))
		mat.set_shader_parameter("painted", 0.0 if side == 1 or rimmed else 1.0)
		mi.set_surface_override_material(side, mat)
	var root := Node3D.new()
	root.add_child(mi)
	return root


static var _shields := {}


## A round board with an iron boss: the pictures of its two sides are laid flat
## over it. Surface 0 is the front with the rim, surface 1 the back.
static func _round_shield() -> ArrayMesh:
	const R := 0.36
	# radius, how far it stands out
	var front := [[0.0, 0.112], [0.022, 0.109], [0.045, 0.098], [0.064, 0.078], [0.074, 0.056], [0.100, 0.050], [0.103, 0.041], [0.23, 0.034], [0.335, 0.020], [0.338, 0.027], [0.357, 0.022], [0.36, 0.010], [0.357, -0.004]]
	var back := [[0.357, -0.004], [0.335, -0.004], [0.10, 0.012], [0.075, 0.014], [0.060, 0.055], [0.0, 0.085]]
	var mesh := ArrayMesh.new()
	for side in 2:
		var line: Array = front if side == 0 else back
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in line.size() - 1:
			var a: Array = line[i]
			var b: Array = line[i + 1]
			var d := Vector2(b[0] - a[0], b[1] - a[1])
			var n := Vector2(-d.y, d.x).normalized()
			for k in 32:
				var ring: Array = []
				for c: Array in [[a, k], [b, k], [b, k + 1], [a, k + 1]]:
					var t: float = TAU * c[1] / 32.0
					ring.append([Vector3(cos(t) * c[0][0], sin(t) * c[0][0], c[0][1]), Vector3(cos(t) * n.x, sin(t) * n.x, n.y), Vector2(0.5 + cos(t) * c[0][0] / R * 0.495 * (1.0 if side == 0 else -1.0), 0.5 - sin(t) * c[0][0] / R * 0.495)])
				for o: int in [0, 2, 1, 0, 3, 2]:
					st.set_normal(ring[o][1])
					st.set_uv(ring[o][2])
					st.add_vertex(ring[o][0])
		st.index()
		st.commit(mesh)
	return mesh


static func make_sword() -> Node3D:
	return _prop("sword")


## Held near the middle; the point looks up.
static func make_spear() -> Node3D:
	return _prop("spear")


static func make_seax() -> Node3D:
	return _prop("seax")


## Height on the Head bone, half width, half depth, how far back: measured
## off each head with its hair.
const CROWNS := {"": [0.192, 0.095, 0.108, -0.018], "braids": [0.189, 0.090, 0.116, -0.031], "hero": [0.187, 0.081, 0.107, -0.003], "heroine": [0.142, 0.075, 0.090, -0.016]}


## A plain gold band with a raised front, worn on the brow.
static func make_crown(head := "") -> Node3D:
	var fit: Array = CROWNS.get(head, CROWNS[""])
	var kit := MeshKit.new()
	var gold := Mats.flat(Color(0.83, 0.58, 0.20), 0.30, 0.8)
	var rows: Array = [[], []]
	var thick: Array = []
	for k in 33:
		var a := k * TAU / 32.0
		var peak := pow(maxf(cos(a), 0.0), 8.0) * 0.016
		for r in 2:
			rows[r].append(Vector3(sin(a) * fit[1], (0.013 + peak) if r == 1 else -0.013, cos(a) * fit[2]))
		thick.append(0.0042)
	for k in 32:
		kit.quad(gold, [rows[0][k], rows[0][k + 1], rows[1][k + 1], rows[1][k]], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Color.WHITE)
		kit.quad(gold, [rows[1][k], rows[1][k + 1], rows[0][k + 1], rows[0][k]], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Color.WHITE)
	for r in 2:
		kit.tube(gold, rows[r], thick, 6)
	kit.box(Mats.flat(Color(0.42, 0.02, 0.03), 0.15, 0.1), Transform3D(Basis(Vector3.FORWARD, PI * 0.25), Vector3(0, 0.003, fit[2] + 0.002)), Vector3(0.015, 0.015, 0.008), 0)
	var band := Mats.instance(kit.commit())
	# The neck carries the head a little forward; the band sits level.
	band.transform = Transform3D(Basis(Vector3.RIGHT, -0.26), Vector3(0, fit[0], fit[3]))
	var root := Node3D.new()
	root.add_child(band)
	return root


## Spangenhelm: four plates under riveted bands, a brow ring and a nose guard.
static func make_helmet(tall: float) -> Node3D:
	var kit := MeshKit.new()
	var iron := Mats.flat(Color(0.27, 0.255, 0.235), 0.55, 0.35)
	var band := Mats.flat(Color(0.20, 0.17, 0.13), 0.5, 0.5)
	var w := 0.110
	var d := 0.134
	for k in 24:
		for r in 6:
			var ring := func(i: int, j: int) -> Vector3:
				var a := i * TAU / 24.0
				var q := j / 6.0
				var out := cos(q * PI * 0.5) if j < 6 else 0.0
				return Vector3(sin(a) * w * pow(out, 0.8), q * 0.158, cos(a) * d * pow(out, 0.8))
			var p := [ring.call(k, r), ring.call(k, r + 1), ring.call(k + 1, r + 1), ring.call(k + 1, r)]
			kit.quad(band if k % 6 in [0, 5] and r < 6 else iron, [p[0], p[1], p[2], p[3]], [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)])
	var brow: Array = []
	var thick: Array = []
	for k in 25:
		var a := k * TAU / 24.0
		brow.append(Vector3(sin(a) * (w + 0.002), 0.004, cos(a) * (d + 0.002)))
		thick.append(0.009)
	kit.tube(band, brow, thick, 6)
	kit.tube(iron, [Vector3(0, 0.02, d + 0.004), Vector3(0, -0.03, d + 0.012), Vector3(0, -0.068, d + 0.014)], [0.011, 0.011, 0.014], 6)
	var bowl := Mats.instance(kit.commit())
	bowl.transform = Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, 0.152 if tall > 1.73 else 0.116, 0.004))
	var root := Node3D.new()
	root.add_child(bowl)
	return root


## Twisted silver, worn on the forearm.
static func make_arm_ring() -> Node3D:
	var kit := MeshKit.new()
	var silver := Mats.flat(Color(0.80, 0.80, 0.78), 0.25, 0.85)
	for strand in 2:
		var ring: Array = []
		var thick: Array = []
		for k in 25:
			var a := k * TAU / 24.0
			var t := a * 7.0 + strand * PI
			var r := 0.056 + cos(t) * 0.005
			ring.append(Vector3(cos(a) * r, 0.15 + sin(t) * 0.006, sin(a) * r))
			thick.append(0.0065)
		kit.tube(silver, ring, thick, 6)
	var root := Node3D.new()
	root.add_child(Mats.instance(kit.commit()))
	return root


## What children are given instead of a sword.
static func make_toy_sword() -> Node3D:
	return _prop("toy")


## Father's old axe, or one of the two Björn forges.
static func make_axe(kind := "") -> Node3D:
	if kind == "bearded":
		return _prop("axe_bearded")
	if kind != "":
		return _war_axe(true)
	return _war_axe(false)


## A thing modelled from a picture, already the right size with the grip at 0.
static func _prop(file: String) -> Node3D:
	var node: Node3D = (load("res://assets/props/%s.glb" % file) as PackedScene).instantiate()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/props/%s.jpg" % file)
	# Steel throws the sky back, wood and leather hardly; both were lit white in
	# the pictures and need a little warmth out here.
	var steel := not file in ["bow", "quiver", "toy"]
	mat.albedo_color = Color(1.10, 1.0, 0.84) if steel else Color(1.20, 1.05, 0.84)
	mat.roughness = 0.5 if steel else 0.88
	mat.metallic = 0.15 if steel else 0.0
	mat.metallic_specular = 0.55 if steel else 0.25
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
	return node


## Blade outline as [x, top, bottom] from the eye to the edge. The bearded one
## hooks downwards; the broad one is a thin crescent with silver let into it.
static func _war_axe(broad: bool) -> Node3D:
	var kit := MeshKit.new()
	var steel := Mats.flat(Color(0.40, 0.39, 0.37), 0.5, 0.35)
	var bright := Mats.flat(Color(0.74, 0.74, 0.74), 0.3, 0.55)
	var inlay := Mats.flat(Color(0.80, 0.66, 0.36) if broad else Color(0.70, 0.71, 0.74), 0.3, 0.9)
	var ash := Mats.textured("planks", Color(1.15, 0.86, 0.60))
	var hide := Mats.textured("cloth", Color(0.34, 0.20, 0.12))
	var top := 0.62 if broad else 0.50
	var at := 0.53 if broad else 0.43
	# A haft with a little swell at the foot, and a cord to hold by.
	kit.tube(ash, [Vector3(0, -0.34 if broad else -0.25, 0), Vector3(0, -0.31 if broad else -0.22, 0), Vector3(0, -0.1, 0), Vector3(0, top, 0)], [0.012, 0.021, 0.0155, 0.0165], 8)
	for k in 6:
		kit.tube(hide, [Vector3(0, -0.07 + k * 0.026, 0), Vector3(0, -0.049 + k * 0.026, 0)], [0.0195, 0.0195], 8)
	kit.box(steel, Transform3D(Basis(), Vector3(-0.004, at, 0)), Vector3(0.062, 0.085, 0.046))
	kit.box(steel, Transform3D(Basis(), Vector3(-0.042, at, 0)), Vector3(0.022, 0.060, 0.034))
	var line: Array = [[0.026, 0.040, -0.040, 0.019], [0.070, 0.030, -0.036, 0.013], [0.110, 0.042, -0.085, 0.009], [0.150, 0.066, -0.155, 0.006], [0.172, 0.076, -0.165, 0.004], [0.190, 0.080, -0.168, 0.0]]
	if broad:
		line = [[0.026, 0.044, -0.044, 0.019], [0.075, 0.036, -0.040, 0.011], [0.125, 0.070, -0.078, 0.007], [0.170, 0.128, -0.136, 0.005], [0.200, 0.152, -0.160, 0.004], [0.222, 0.160, -0.168, 0.0]]
	var bulge := 0.022 if broad else 0.014
	for i in line.size() - 1:
		var a: Array = line[i]
		var b: Array = line[i + 1]
		var mat: Material = bright if i == line.size() - 2 else steel
		for side: float in [-1.0, 1.0]:
			# Four strips down the blade, so the edge can curve outwards.
			for k in 4:
				var q: Array = []
				for c: Array in [[a, k], [b, k], [b, k + 1], [a, k + 1]]:
					var f: float = c[1] / 4.0
					var l: Array = c[0]
					var out := bulge * sin(f * PI) * smoothstep(0.07, 0.19, l[0])
					q.append(Vector3(l[0] + out, at + lerpf(l[1], l[2], f), l[3] * side))
				if side < 0.0:
					q.reverse()
				kit.quad(mat, q, [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Color.WHITE, Vector3(0.12, 0, side).normalized())
		for e: int in [1, 2]:
			var p := [Vector3(a[0], at + a[e], a[3]), Vector3(b[0], at + b[e], b[3]), Vector3(b[0], at + b[e], -b[3]), Vector3(a[0], at + a[e], -a[3])]
			if e == 1:
				p.reverse()
			kit.quad(steel, p, [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Color.WHITE, Vector3.UP if e == 1 else Vector3.DOWN)
	# A knot of wire let into the cheek.
	for side: float in [-1.0, 1.0]:
		for strand in 2:
			var pts: Array = []
			var radii: Array = []
			for k in 11:
				var f := k / 10.0
				pts.append(Vector3(lerpf(0.045, 0.165, f), at + sin(f * TAU * 1.5 + strand * PI) * lerpf(0.010, 0.045 if broad else 0.026, f) - (0.0 if broad else 0.028 * f), side * lerpf(0.0175, 0.0065, f)))
				radii.append(0.0026)
			kit.tube(inlay, pts, radii, 4)
	return Mats.instance(kit.commit())
