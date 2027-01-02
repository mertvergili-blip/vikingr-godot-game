class_name Fighter
extends CharacterBody3D

## Anyone who fights on a raid: Saxon guards and the hero's own crew.

signal died(who: Fighter)
signal alerted(who: Fighter)

enum State { POST, CHASE, SWING, REEL, DEAD }

const CLIP_HIT := 0.42
const SIGHT := 17.0

var side := "saxon"
var fighter_name := ""
var health := 46.0
var power := 11.0
var speed := 4.1
var outfit: Dictionary = {}
## "sword", "axe", "spear" or "knife"; empty means what their side carries.
var weapon := ""
var reach := 2.4
var build := Vector3.ONE
var shield_color := Color(1.3, 1.15, 0.6)
## Guards walk between these; the crew follows the hero instead.
var patrol: Array[Vector2] = []
var state := State.POST
## Night raids are easier to sneak into.
var sight_scale := 1.0
var rig := CharacterRig.new()

## A named champion: tougher, with a second wind and a charging blow.
var champion := ""
## Chance to catch the hero's blow on the shield and answer at once.
var defence := 0.0
## Guard knocked aside; the next blow ends it.
var broken := false
var full_health := 46.0
## Goes to his knees instead of dying; whoever set this decides what follows.
var yields := false
var furious := false
signal enraged()

var _lunge := false
var _notice := 0.0
var _t := 0.0
var _clip := 0.0
var _struck := false
var _cool := 0.0
var _leg := 0
var _rest := 0.0
var _stuck := 0.0
var _dodge_dir := 0.0
var _target: Node3D
var _scan := 0.0
var _mark := Label3D.new()
var _silence: InteractPoint


func _ready() -> void:
	add_to_group(side)
	floor_snap_length = 0.5
	collision_layer = 2
	collision_mask = 3
	full_health = health
	floor_max_angle = 0.9
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	add_child(rig)
	rig.setup(outfit)
	rig.scale = build
	if weapon == "":
		weapon = "sword" if side == "saxon" else "axe"
	match weapon:
		"spear":
			rig.give_spear()
			reach = 3.1
		"knife": rig.hold("hand_r", CharacterRig.make_seax())
		"axe": rig.hold("hand_r", CharacterRig.make_axe())
		_: rig.hold("hand_r", CharacterRig.make_sword())
	if weapon != "knife":
		rig.hold_shield(CharacterRig.make_shield(shield_color))
		rig.wear_seax()
	_mark.position.y = 2.25
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.font_size = 96
	_mark.outline_size = 24
	_mark.pixel_size = 0.006
	_mark.font = UI.title_font()
	add_child(_mark)
	if side == "saxon":
		_silence = InteractPoint.create("Sessizce devir", 0.5, _silenced, 0.55, "Punch_Cross")
		_silence.available = _can_be_silenced
		add_child(_silence)
	_scan = randf() * 0.3


func is_alive() -> bool:
	return state != State.DEAD


func _foes() -> String:
	return "norse" if side == "saxon" else "saxon"


var _route := Paths.Route.new()


## Turns a straight wish into one that leads around walls.
func _around(wish: Vector3, to: Vector3) -> Vector3:
	var here := Vector2(global_position.x, global_position.z)
	var aim := _route.aim(here, here + Vector2(to.x, to.z)) - here
	return wish if aim.length() < 0.05 else Vector3(aim.x, 0, aim.y).normalized() * wish.length()


func _physics_process(delta: float) -> void:
	rig.visible = Engine.get_process_frames() - int(get_meta("aside", -99)) > 8
	if state == State.DEAD:
		return
	_cool = maxf(_cool - delta, 0.0)
	rig.grounded = is_on_floor()
	rig.gaze = _target.global_position + Vector3.UP * 1.5 if state == State.CHASE and is_instance_valid(_target) else Vector3.INF
	# Never lose anyone under the ground.
	var floor_y: float = get_node("../../Terrain").get_height(global_position.x, global_position.z)
	if global_position.y < floor_y - 0.6:
		global_position.y = floor_y + 0.3
		velocity = Vector3.ZERO
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.3
		_target = _pick_target()
	var wish := Vector3.ZERO
	match state:
		State.POST:
			wish = _post(delta)
		State.CHASE:
			wish = _chase()
		State.SWING:
			_swing(delta)
			if _lunge and _clip < CLIP_HIT and _target and _flat(_target).length() > 1.6:
				wish = -global_basis.z * 7.5
		State.REEL:
			_t -= delta
			if _t <= 0.0:
				_recover()
	rig.level = move_toward(rig.level, 0.0 if state == State.POST else 1.0, delta * 4.0)
	if state != State.SWING:
		rig.thrust = move_toward(rig.thrust, 0.0, delta * 4.0)
	rig.guard = move_toward(rig.guard, 1.0 if weapon != "knife" and state == State.CHASE and _target and _flat(_target).length() < 4.0 else 0.0, delta * 5.0)
	# Sidestep around whatever blocks the way.
	if wish.length() > 0.5 and Vector2(get_real_velocity().x, get_real_velocity().z).length() < wish.length() * 0.3:
		_stuck += delta
		if _stuck > 0.35:
			_dodge_dir = 1.2 if randf() < 0.5 else -1.2
			_stuck = -0.9
	elif _stuck < 0.0:
		_stuck = minf(_stuck + delta, 0.0)
	else:
		_stuck = 0.0
	if _stuck < 0.0:
		wish = wish.rotated(Vector3.UP, _dodge_dir)
	velocity.x = move_toward(velocity.x, wish.x, 20.0 * delta)
	velocity.z = move_toward(velocity.z, wish.z, 20.0 * delta)
	velocity.y -= 15.0 * delta
	move_and_slide()
	if state in [State.POST, State.CHASE]:
		var v := Vector2(velocity.x, velocity.z).length()
		if v > 2.6:
			rig.travel("Jog_Fwd", v)
		elif v > 0.3:
			rig.travel("Walk", v)
		else:
			rig.play("Sword_Idle" if state == State.CHASE else "Idle")


func _flat(n: Node3D) -> Vector3:
	return (n.global_position - global_position) * Vector3(1, 0, 1)


func _pick_target() -> Node3D:
	var best: Node3D = null
	var near := 24.0
	for f: Node3D in get_tree().get_nodes_in_group(_foes()):
		if not f.is_alive() or (side == "norse" and f.state == State.POST):
			continue
		var d := _flat(f).length()
		if d < near:
			near = d
			best = f
	return best


func _post(delta: float) -> Vector3:
	if side == "norse":
		if _target:
			state = State.CHASE
			return Vector3.ZERO
		return _follow()
	_watch(delta)
	if patrol.is_empty():
		return Vector3.ZERO
	if _rest > 0.0:
		_rest -= delta
		return Vector3.ZERO
	var to := Vector3(patrol[_leg].x - global_position.x, 0, patrol[_leg].y - global_position.z)
	if to.length() < 0.5:
		_leg = (_leg + 1) % patrol.size()
		_rest = randf_range(2.0, 5.0)
		return Vector3.ZERO
	_face(to, delta)
	return _around(to.normalized() * 1.3, to)


func _follow() -> Vector3:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var slot := get_index() % 3
	var at: Vector3 = hero.global_position + hero.rig.global_basis.z.normalized() * 2.6 + hero.rig.global_basis.x.normalized() * (slot - 1) * 1.7
	var to := (at - global_position) * Vector3(1, 0, 1)
	if to.length() > 26.0:
		global_position = at + Vector3.UP * 0.6
		return Vector3.ZERO
	if to.length() < 1.2:
		return Vector3.ZERO
	_face(to, get_physics_process_delta_time())
	return _around(to.normalized() * clampf(to.length() * 1.6, 1.3, 7.2), to)


## Slowly notices the hero by distance, facing and posture.
func _watch(delta: float) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var to := _flat(hero)
	var reach := SIGHT * sight_scale * (0.5 if hero.sneaking else 1.0)
	var front := to.normalized().dot(-global_basis.z)
	var sees: bool = hero.is_alive() and to.length() < reach and front > 0.35 and _clear_line(hero)
	# Running right behind someone is heard, creeping is not.
	var loud: bool = not hero.sneaking and hero.velocity.length() > 2.0 and to.length() < 3.5
	if sees or loud:
		_notice += delta * lerpf(3.2, 0.5, clampf(to.length() / reach, 0.0, 1.0))
		if _notice > 0.3:
			_face(to, delta)
			_rest = 1.0
	else:
		_notice = maxf(_notice - delta * 0.4, 0.0)
	_mark.text = "?" if _notice > 0.15 else ""
	_mark.modulate = Color(1.0, 0.85, 0.4)
	if _notice >= 1.0:
		alert()


func _clear_line(to: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.6, to.global_position + Vector3.UP * (0.8 if to.get("sneaking") else 1.4))
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.collider == to


func alert(spread := true) -> void:
	if state != State.POST or side != "saxon":
		return
	state = State.CHASE
	_target = _pick_target()
	_mark.text = "!"
	_mark.modulate = Color(1.0, 0.35, 0.25)
	create_tween().tween_callback(func() -> void: _mark.text = "").set_delay(1.4)
	if spread:
		alerted.emit(self)


func _chase() -> Vector3:
	if _target == null or not is_instance_valid(_target) or not _target.is_alive():
		_target = _pick_target()
		if _target == null:
			if side == "norse":
				state = State.POST
			return Vector3.ZERO
	var to := _flat(_target)
	# At most two strike the hero at once; the rest circle.
	if not _target is Fighter and to.length() < 3.4 and _crowded():
		_face(to, get_physics_process_delta_time())
		return to.normalized().rotated(Vector3.UP, 1.5 if get_index() % 2 == 0 else -1.5) * 1.2
	_face(to, get_physics_process_delta_time())
	if furious and _cool <= 0.0 and to.length() > 3.2 and to.length() < 7.5:
		_lunge = true
		_start_swing(0.62)
		return Vector3.ZERO
	if to.length() > reach - 0.65:
		return _around(to.normalized() * (speed if to.length() > 3.0 else speed * 0.6), to)
	if _cool <= 0.0:
		_lunge = false
		_start_swing(0.72 if furious else 0.5)
	return Vector3.ZERO


var _windup := 0.5
## Caught the last blow on the shield.
var just_blocked := false


func _start_swing(windup: float) -> void:
	_windup = windup
	state = State.SWING
	_clip = 0.0
	_struck = false
	rig.cut_t = 0.0
	rig.cut = ["side", "back"].pick_random() if weapon != "spear" and randf() < 0.45 else ""
	if weapon == "spear" or rig.cut != "":
		rig.play("Sword_Idle")
	else:
		rig.replay("Sword_Attack", windup)


func _recover() -> void:
	broken = false
	_mark.text = ""
	state = State.CHASE


## Shield knocked aside: open to a finishing blow for a moment.
func break_guard() -> void:
	reel(2.0)
	broken = true
	_mark.text = "Bitir!"
	_mark.modulate = Color(1.0, 0.3, 0.2)


## Slow raise, fast strike: the raise is the player's cue.
func _swing(delta: float) -> void:
	var fast := _clip > 0.27
	var pace := 1.5 if fast else _windup
	_clip += delta * pace
	if weapon == "spear":
		# Back while the eye has time to read it, then out to full length.
		rig.thrust = -smoothstep(0.0, 0.25, _clip) if not fast else (lerpf(-1.0, 1.0, smoothstep(0.27, CLIP_HIT, _clip)) if _clip < CLIP_HIT else lerpf(1.0, 0.0, smoothstep(CLIP_HIT + 0.1, 1.0, _clip)))
	elif rig.cut != "":
		rig.cut_t = _clip
	else:
		rig.anim.speed_scale = pace
	if not fast and is_instance_valid(_target):
		_face(_flat(_target), delta)
	if not _struck and _clip >= CLIP_HIT:
		_struck = true
		Sound.play_at("swing0", global_position, -6.0)
		if is_instance_valid(_target) and _target.is_alive() and _flat(_target).length() < reach and _flat(_target).normalized().dot(-global_basis.z) > 0.4:
			_target.hit(power, self)
	if _clip >= 1.1:
		rig.cut = ""
		state = State.CHASE
		_lunge = false
		_cool = randf_range(0.3, 0.9) if furious else randf_range(0.7, 1.7)


func _crowded() -> bool:
	var busy := 0
	for f: Fighter in get_tree().get_nodes_in_group(side):
		if f != self and f.state == State.SWING and f._target == _target:
			busy += 1
	return busy >= 2


func reel(time: float) -> void:
	if state == State.DEAD:
		return
	state = State.REEL
	rig.cut = ""
	_t = time
	rig.replay("Hit_Head", 0.43 / time)


func hit(amount: float, from: Node3D) -> void:
	if state == State.DEAD:
		return
	# Crew and guards alike often catch a blow on the shield.
	if state == State.CHASE and from is Fighter and randf() < 0.3:
		Sound.play_at("block", global_position, -6.0)
		return
	var by_hero := not from is Fighter
	just_blocked = by_hero and state == State.CHASE and not broken and randf() < defence
	if just_blocked and from.get("crushing"):
		# No shield holds against that.
		Sound.play_at("block", global_position, 1.0)
		_hurt(amount * 0.45, from, by_hero)
		if is_alive():
			reel(1.1)
		return
	if just_blocked:
		Sound.play_at("block", global_position, -3.0)
		_lunge = false
		_start_swing(0.85)
		return
	_hurt(amount, from, by_hero)


func _hurt(amount: float, from: Node3D, by_hero: bool) -> void:
	if broken and by_hero:
		amount = 60.0 if champion != "" else 999.0
	elif champion != "" and not by_hero:
		amount *= 0.3
	health -= amount * (1.6 if state == State.POST else 1.0)
	Sound.play_at("hit%d" % (randi() % 2), global_position, -1.0)
	_burst()
	if yields:
		health = maxf(health, 1.0)
	broken = false
	_mark.text = ""
	var push := _flat(from).normalized() * -2.8
	velocity += push
	rig.jolt(push, 1.0 if amount > 14.0 else 0.6)
	if health <= 0.0:
		_die()
		return
	if state == State.POST:
		alert()
	if champion != "":
		if not furious and health < full_health * 0.5:
			furious = true
			speed = 5.0
			power *= 1.15
			_mark.text = ""
			enraged.emit()
			reel(1.6)
		# A champion only staggers now and then.
		elif state != State.SWING and randf() < 0.45:
			reel(0.35)
		return
	if by_hero and health < full_health * 0.3:
		break_guard()
	else:
		reel(0.42)


## An arrow: silent death for the unaware, often caught on a raised shield.
func shot(strength: float, height: float, from: Node3D) -> bool:
	if state == State.DEAD:
		return false
	var head := height > 1.45
	if state != State.POST and weapon != "knife" and not head and randf() < 0.45 and _flat(from).normalized().dot(-global_basis.z) > 0.3:
		Sound.play_at("block", global_position, -3.0)
		return false
	_hurt((62.0 if head else 32.0) * strength, from, true)
	return true


func _burst() -> void:
	var p := Structures._particles(Vector3(0, 1.25, 0), 9, 0.4, 0.09, false, [Color(0.75, 0.66, 0.5, 0.9), Color(0.6, 0.45, 0.32, 0.7), Color(0.5, 0.4, 0.3, 0.0)], [1.0, 0.4])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.4
	p.gravity = Vector3(0, -9, 0)
	add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _die() -> void:
	state = State.DEAD
	rig.cut = ""
	rig.guard = 0.0
	rig.drop_spear()
	rig.replay("Death01", 1.3)
	_mark.text = ""
	remove_from_group(side)
	collision_layer = 0
	collision_mask = 0
	if _silence:
		_silence.queue_free()
		_silence = null
	died.emit(self)


func _can_be_silenced() -> bool:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	return state == State.POST and hero.sneaking and _flat(hero).normalized().dot(global_basis.z) > 0.2


func _silenced() -> void:
	if state == State.POST:
		Sound.play_at("hit1", global_position, -8.0)
		_die()


func _face(d: Vector3, delta: float) -> void:
	if d.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-7.0 * delta))
