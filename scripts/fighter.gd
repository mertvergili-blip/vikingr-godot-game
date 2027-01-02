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
## What sort of fighter: "" the plain kind, "wall" hides behind the shield,
## "brute" swings a great axe no shield can stop, "archer" keeps away.
var kind := ""
var build := Vector3.ONE
var shield_color := Color(1.3, 1.15, 0.6)
## Guards walk between these; the crew follows the hero instead.
var patrol: Array[Vector2] = []
var state := State.POST
## Night raids are easier to sneak into.
var sight_scale := 1.0
static var _count := 0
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

## Which blow is on its way: "over", "side", "back", "low", "stab" or "bash".
var move := "over"
## Raised high, and then it comes from the side.
var _feint := false
## 1 is fresh. Swinging and being struck use them up; out of breath means a
## moment of hanging arms, out of balance a shield knocked wide.
var breath := 1.0
var poise := 1.0
var winded := false
## What the hero's blows did to them.
var lame := false
var bare := false
## Standing shoulder to shoulder with the hero, and since when.
var ranked := false

var _lunge := false
var _notice := 0.0
var _t := 0.0
var _clip := 0.0
var _struck := false
var _cool := 0.0
var _leg := 0
var _cuts := 0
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
	if not outfit.has("cast"):
		outfit = outfit.duplicate()
		outfit["nth"] = _count
		_count += 1
	rig.setup(outfit)
	rig.scale = build
	# The weapon says what they are; battles hand those out.
	if weapon == "wall":
		weapon = "sword"
		kind = "wall"
	elif weapon == "great":
		kind = "brute"
	elif weapon == "bow":
		kind = "archer"
	if kind == "wall":
		speed = minf(speed, 3.6)
	elif kind == "brute":
		speed = minf(speed, 3.7)
		build *= Vector3(1.16, 1.09, 1.16)
		rig.scale = build
	if weapon == "":
		weapon = "sword" if side == "saxon" else "axe"
	match weapon:
		"spear":
			rig.give_spear()
			reach = 3.1
		"knife": rig.hold("hand_r", CharacterRig.make_seax())
		"axe": rig.hold("hand_r", CharacterRig.make_axe())
		"great":
			rig.hold("hand_r", CharacterRig.make_axe("broad"))
			reach = 2.75
		"bow": rig.give_bow()
		_: rig.hold("hand_r", CharacterRig.make_sword())
	if not weapon in ["knife", "great", "bow"]:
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


## Friends never pen the hero in: they let them through and step aside.
func _give_way(delta: float) -> void:
	if side != "norse" or state == State.DEAD:
		return
	var hero := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if hero == null:
		return
	if not hero in get_collision_exceptions():
		add_collision_exception_with(hero)
		hero.add_collision_exception_with(self)
	var off := global_position - hero.global_position
	if absf(off.y) < 1.5 and Vector2(off.x, off.z).length() < 0.75:
		off.y = 0.0
		move_and_collide((off.normalized() if off.length() > 0.05 else hero.global_basis.x) * delta * 2.4)


func _physics_process(delta: float) -> void:
	_give_way(delta)
	rig.visible = Engine.get_process_frames() - int(get_meta("aside", -99)) > 8
	if state == State.DEAD:
		_slide(delta)
		return
	_cool = maxf(_cool - delta, 0.0)
	breath = minf(breath + delta * (0.35 if winded else 0.035), 1.0)
	poise = minf(poise + delta * 0.16, 1.0)
	rig.puff = move_toward(rig.puff, 1.0 if winded else clampf((0.45 - breath) * 1.6, 0.0, 0.5), delta * 3.0)
	rig.limp = 1.0 if lame else 0.0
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
	ranked = side == "norse" and state in [State.POST, State.CHASE] and _joins()
	match state:
		State.POST:
			wish = _stand_in_line(delta) if ranked else _post(delta)
		State.CHASE:
			wish = _stand_in_line(delta) if ranked else _chase()
		State.SWING:
			if weapon == "bow":
				_draw(delta)
			else:
				_swing(delta)
			if _lunge and _clip < CLIP_HIT and _target and _flat(_target).length() > 1.6:
				wish = -global_basis.z * 7.5
			elif move == "bash" and _clip > 0.2 and _clip < CLIP_HIT + 0.06 and _target and _flat(_target).length() > 0.9:
				wish = -global_basis.z * 4.6
		State.REEL:
			_t -= delta
			if _t <= 0.0:
				_recover()
	rig.level = move_toward(rig.level, 0.0 if state == State.POST else 1.0, delta * 4.0)
	if weapon == "bow":
		rig.aim = move_toward(rig.aim, 1.0 if state in [State.CHASE, State.SWING] else 0.0, delta * 4.0)
		if is_instance_valid(_target):
			rig.aim_dir = (_target.global_position + Vector3.UP * 1.1 - global_position - Vector3.UP * 1.45).normalized()
		if state != State.SWING:
			rig.pull = 0.0
	if state != State.SWING:
		rig.thrust = move_toward(rig.thrust, 0.0, delta * 4.0)
	rig.guard = move_toward(rig.guard, 1.0 if has_shield() and (ranked or (state == State.CHASE and _target and _flat(_target).length() < 4.0) or (state == State.SWING and move == "bash")) else 0.0, delta * 5.0)
	rig.shove = move_toward(rig.shove, (smoothstep(0.24, CLIP_HIT, _clip) * (1.0 - smoothstep(0.55, 1.0, _clip)) - 0.45 * smoothstep(0.0, 0.2, _clip) * (1.0 - smoothstep(0.24, CLIP_HIT, _clip))) if state == State.SWING and move == "bash" else 0.0, delta * 9.0)
	if lame:
		wish *= 0.58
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


func has_shield() -> bool:
	return not bare and not weapon in ["knife", "great", "bow"]


# --- The wall ------------------------------------------------------------

## Behind raised shields next to the hero, as long as the hero holds one up.
func _joins() -> bool:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	return hero != null and has_shield() and hero.holds_wall() and _flat(hero).length() < 9.0


func _stand_in_line(delta: float) -> Vector3:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var line := get_tree().get_nodes_in_group("norse").filter(func(n: Node) -> bool: return n is Fighter and n.has_shield())
	var n := maxi(line.find(self), 0)
	var right: Vector3 = hero.rig.global_basis.x.normalized()
	var ahead: Vector3 = -hero.rig.global_basis.z.normalized()
	var at: Vector3 = hero.global_position + right * (0.82 * (n / 2 + 1) * (1.0 if n % 2 == 0 else -1.0)) - ahead * 0.10
	var to := (at - global_position) * Vector3(1, 0, 1)
	_face(ahead if to.length() < 1.2 else to, delta)
	set_meta("in_line", to.length() < 0.7)
	if _target and is_instance_valid(_target) and _target.is_alive() and _flat(_target).length() < reach - 0.3 and _flat(_target).normalized().dot(ahead) > 0.5 and _cool <= 0.0 and to.length() < 0.7:
		_start_swing(0.7)
		_cool = 1.2
		return Vector3.ZERO
	return Vector3.ZERO if to.length() < 0.12 else to.normalized() * clampf(to.length() * 4.0, 0.4, 6.4)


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
	if kind != "" and side == "saxon" and not _target is Fighter and to.length() < 14.0:
		_introduce()
	# At most two strike the hero at once; the rest circle.
	if not _target is Fighter and to.length() < 3.4 and _crowded():
		_face(to, get_physics_process_delta_time())
		return to.normalized().rotated(Vector3.UP, 1.5 if get_index() % 2 == 0 else -1.5) * 1.2
	_face(to, get_physics_process_delta_time())
	if weapon == "bow":
		return _keep_off(to)
	if furious and _cool <= 0.0 and to.length() > 3.2 and to.length() < 7.5:
		_lunge = true
		_start_swing(0.62)
		return Vector3.ZERO
	if to.length() > reach - 0.65:
		return _around(to.normalized() * (speed if to.length() > 3.0 else speed * 0.6), to)
	if _cool <= 0.0:
		_lunge = false
		_start_swing(0.72 if furious else 0.36 if kind == "brute" else 0.5)
	return Vector3.ZERO


## An archer wants room: back when pressed, closer when too far, and a shot
## whenever the way is clear. Cornered, the bow is only a stick.
func _keep_off(to: Vector3) -> Vector3:
	var far := to.length()
	if far < 2.0 and _stuck < 0.0:
		return Vector3.ZERO
	if far < 5.5:
		return -to.normalized() * speed * 0.62
	if far > 15.0 or not _clear_line(_target):
		return _around(to.normalized() * speed * 0.8, to)
	if _cool <= 0.0:
		state = State.SWING
		_clip = 0.0
		_struck = false
		rig.play("Sword_Idle")
		Sound.play_at("bow_draw", global_position, -3.0)
	return Vector3.ZERO


const DRAW := 1.15

## The string comes back slowly enough to be seen, and heard.
func _draw(delta: float) -> void:
	_clip += delta
	rig.pull = clampf(_clip / DRAW, 0.0, 1.0) if not _struck else 0.0
	if is_instance_valid(_target):
		_face(_flat(_target), delta)
	if not _struck and _clip >= DRAW:
		_struck = true
		if is_instance_valid(_target) and _target.is_alive():
			var from := global_position + Vector3.UP * 1.45 - global_basis.z * 0.6
			var at := _target.global_position + Vector3.UP * 1.05
			var time := from.distance_to(at) / 24.0
			# Aims where they stand, not where they will be: keep moving.
			var v := (at - from) / time + Vector3.UP * 0.5 * Arrow.PULL * time
			var a := Arrow.new()
			get_parent().add_child(a)
			a.harm = power
			a.launch(from, v, 1.0, self)
			Sound.play_at("bow_shot", global_position, -1.0)
	if _clip > DRAW + 0.35:
		state = State.CHASE
		_cool = randf_range(1.3, 2.4)


const FIRST_SIGHT := {
	"wall": "Kalkanlı: Vur'u basılı tut, kalkanı kır",
	"brute": "Büyük balta: korunma, yuvarlan",
	"archer": "Okçu: durma, yana kaç, üstüne koş",
}

## The first of each sort comes with one line on how to face it.
func _introduce() -> void:
	if Hero.has("saw_" + kind):
		return
	Hero.flags["saw_" + kind] = true
	Interactable.hud(self).toast(FIRST_SIGHT[kind])


var _windup := 0.5
## The blow on its way goes through a shield; roll, or meet it just in time.
var crushing := false
## Caught the last blow on the shield.
var just_blocked := false


func _start_swing(windup: float) -> void:
	breath -= 0.30 if kind == "brute" else 0.23
	_choose(windup)
	_windup = windup * {"low": 0.84, "bash": 0.9}.get(move, 1.0) * [1.25, 1.0, 0.88][Hero.level()]
	crushing = kind == "brute" or move in ["low", "bash"]
	if crushing:
		_mark.text = "!"
		_mark.modulate = Color(1.0, 0.45, 0.12)
		Sound.play_at("grunt", global_position, -7.0)
	state = State.SWING
	_clip = 0.0
	_struck = false
	rig.cut_t = 0.0
	rig.cut = move if move in ["side", "back", "low"] else ""
	if move == "bash":
		rig.play("Sword_Idle")
	elif weapon == "spear" or rig.cut != "":
		rig.play("Sword_Idle")
	else:
		rig.replay("Sword_Attack", _windup)


## What they know: the plain blows to begin with, tricks for those who have
## met the hero's kind before, and all of it for a champion.
func _choose(windup: float) -> void:
	_feint = false
	move = "stab" if weapon == "spear" else "over"
	if weapon in ["spear", "bow"]:
		return
	var craft := 1.0 if champion != "" else clampf(Hero.raids * 0.3, 0.0, 0.8)
	var at_hero: bool = _target != null and not _target is Fighter
	if kind == "brute":
		move = "side" if at_hero and randf() < 0.4 * craft else "over"
		return
	var r := randf()
	if at_hero and not _lunge and windup < 0.7:
		if has_shield() and r < (0.38 if kind == "wall" else 0.14) * craft:
			move = "bash"
			return
		if r > 1.0 - 0.20 * craft:
			move = "low"
			return
		if r > 1.0 - 0.38 * craft:
			_feint = true
			return
	move = ["side", "back"].pick_random() if randf() < 0.45 else "over"


func _recover() -> void:
	broken = false
	winded = false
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
	if _feint and _clip > 0.235:
		# Never was meant to fall: round it goes to the other side.
		_feint = false
		_clip = 0.06
		_windup = 0.78
		move = ["side", "back"].pick_random()
		rig.cut = move
		rig.play("Sword_Idle")
		rig.cut_t = _clip
	if weapon == "spear":
		# Back while the eye has time to read it, then out to full length.
		rig.thrust = -smoothstep(0.0, 0.25, _clip) if not fast else (lerpf(-1.0, 1.0, smoothstep(0.27, CLIP_HIT, _clip)) if _clip < CLIP_HIT else lerpf(1.0, 0.0, smoothstep(CLIP_HIT + 0.1, 1.0, _clip)))
	elif rig.cut != "":
		rig.cut_t = _clip
	elif move != "bash":
		rig.anim.speed_scale = pace
	if not fast and is_instance_valid(_target):
		_face(_flat(_target), delta)
	if not _struck and _clip >= CLIP_HIT:
		_struck = true
		if crushing:
			_mark.text = ""
		Sound.play_at("swing0", global_position, -6.0)
		if is_instance_valid(_target) and _target.is_alive() and _flat(_target).length() < reach and _flat(_target).normalized().dot(-global_basis.z) > ({"stab": 0.9, "over": 0.55, "bash": 0.6}.get(move, 0.25) as float):
			_target.hit(power * (1.75 if kind == "brute" else {"bash": 0.45, "low": 0.85}.get(move, 1.0)), self)
	if _clip >= 1.1:
		rig.cut = ""
		state = State.CHASE
		_lunge = false
		_cool = randf_range(0.3, 0.9) if furious else randf_range(1.5, 2.3) if kind == "brute" else randf_range(0.7, 1.7)
		if breath < 0.12 and champion == "" or breath < 0.0:
			_gasp()


## Arms hang, chest heaves: now is the time.
func _gasp() -> void:
	state = State.REEL
	winded = true
	_t = 1.9
	rig.play("Sword_Idle")
	_mark.text = "Yorgun"
	_mark.modulate = Color(0.75, 0.88, 1.0)
	Sound.play_at("grunt", global_position, -12.0)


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
	winded = false
	_t = time
	rig.replay("Hit_Head", 0.43 / time)


func hit(amount: float, from: Node3D) -> void:
	if state == State.DEAD:
		return
	# Crew and guards alike often catch a blow on the shield.
	if state == State.CHASE and from is Fighter and randf() < (0.8 if ranked else 0.3):
		Sound.play_at("block", global_position, -6.0)
		return
	var by_hero := not from is Fighter
	just_blocked = by_hero and state == State.CHASE and not broken and randf() < maxf(defence, 0.9 if kind == "wall" else 0.0) and has_shield() and not (kind == "wall" and (from.get("strike") == "low" or _flat(from).normalized().dot(-global_basis.z) < 0.25))
	if just_blocked and from.get("crushing"):
		# No shield holds against that.
		Sound.play_at("block", global_position, 1.0)
		_sparks(from)
		_hurt(amount * 0.45, from, by_hero)
		if is_alive():
			reel(1.1)
		return
	if just_blocked and from.get("strike") == "stab" and randf() < 0.55:
		# Past the rim of the shield.
		just_blocked = false
	if just_blocked:
		Sound.play_at("block", global_position, -3.0)
		_sparks(from)
		poise -= 0.3
		if from.get("strike") == "hook" or poise <= 0.0:
			# Torn aside or beaten down: nothing in front of them any more.
			poise = 0.7
			reel(1.3)
			_mark.text = "Açık!"
			_mark.modulate = Color(1.0, 0.85, 0.4)
			velocity += _flat(from).normalized() * 1.6
			return
		_lunge = false
		_start_swing(0.85)
		return
	_hurt(amount, from, by_hero)


## Whose blow came last.
var _by_hero := false


func _hurt(amount: float, from: Node3D, by_hero: bool) -> void:
	_by_hero = by_hero
	amount *= {"brute": 0.66, "archer": 1.3}.get(kind, 1.0)
	if broken and by_hero:
		amount = 60.0 if champion != "" else 999.0
	elif champion != "" and not by_hero:
		amount *= 0.3
	if by_hero:
		if winded:
			amount *= 1.35
		poise -= amount * 0.02
		_cripple(from.get("strike") if from.get("strike") else "", amount)
	health -= amount * (1.6 if state == State.POST else 1.0)
	Sound.play_at("hit%d" % (randi() % 2), global_position, -1.0)
	_burst(from, amount)
	if yields:
		health = maxf(health, 1.0)
	broken = false
	_mark.text = ""
	# Nobody stays where a blow found them; the harder it was, the further back.
	var push := _flat(from).normalized() * -clampf(1.8 + amount * 0.13, 2.4, 7.0) * (0.35 if kind == "brute" else 1.0)
	velocity += push
	_last_blow = push * clampf(0.55 + amount * 0.018, 0.7, 1.5)
	_blow_high = {"low": 0.55, "leap": 1.5, "over": 1.45, "back": 1.3, "side": 1.15}.get(from.get("strike") if by_hero else "", 1.25)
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
	elif kind == "brute" and state == State.SWING and amount < 30.0:
		# A light blow does not stop that axe.
		pass
	else:
		reel(0.42)


## A blow low down leaves them lame; one on the shield arm takes the shield.
func _cripple(strike: String, amount: float) -> void:
	if champion != "" or amount < 11.0:
		return
	if strike == "low" and not lame and randf() < 0.65:
		lame = true
	elif strike in ["side", "hook"] and has_shield() and randf() < 0.35:
		bare = true
		rig.drop_shield()
		Sound.play_at("land", global_position, -6.0)


## An arrow: silent death for the unaware, often caught on a raised shield.
func shot(strength: float, height: float, from: Node3D) -> bool:
	if state == State.DEAD:
		return false
	var head := height > 1.45
	if state != State.POST and has_shield() and not head and randf() < 0.45 and _flat(from).normalized().dot(-global_basis.z) > 0.3:
		Sound.play_at("block", global_position, -3.0)
		return false
	_hurt((62.0 if head else 32.0) * strength, from, true)
	return true


var _last_blow := Vector3.ZERO
var _blow_high := 1.25


## Flies away from the blow: dust out of the wool, and a little red.
func _burst(from: Node3D, amount: float) -> void:
	var out := -_flat(from).normalized()
	Blood.of(self).burst(global_position + Vector3.UP * 1.25 + out * 0.2, out, clampf(amount / 22.0, 0.5, 2.0))
	_wound(amount)
	_spray(Vector3(0, 1.25, 0), 7, 0.24, false, out + Vector3.UP * 0.3, [Color(0.75, 0.66, 0.5, 0.55), Color(0.65, 0.56, 0.44, 0.35), Color(0.6, 0.5, 0.4, 0.0)], 1.4)


## Cloth darkens where the blow went in; a second one finds another place.
func _wound(amount: float) -> void:
	if not Blood.shown:
		return
	var place: Array = [["spine_03", Vector3(-0.08, 0.04, 0.12)], ["spine_02", Vector3(0.09, 0.0, 0.11)], ["upperarm_r", Vector3(0, 0.12, 0.0)], ["Head", Vector3(0.05, 0.08, 0.08)]][mini(_cuts, 3)]
	_cuts += 1
	rig.stain(place[0], place[1], clampf(0.14 + amount * 0.003, 0.16, 0.27))


## Iron on iron.
func _sparks(from: Node3D) -> void:
	var to := _flat(from).normalized()
	_spray(Vector3(0, 1.25, 0) + global_basis.inverse() * to * 0.5, 14, 0.05, true, to + Vector3.UP * 0.4, [Color(1, 0.9, 0.6, 1.0), Color(1, 0.6, 0.2, 0.9), Color(0.8, 0.2, 0.0, 0.0)], 3.6)


func _spray(at: Vector3, amount: int, size: float, bright: bool, along: Vector3, colors: Array, force: float) -> void:
	var p := Structures._particles(at, amount, 0.38, size, bright, colors, [1.0, 0.4])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.97
	p.direction = (global_basis.inverse() * along).normalized()
	p.spread = 38.0
	p.initial_velocity_min = force * 0.5
	p.initial_velocity_max = force * 1.3
	p.gravity = Vector3(0, -9, 0)
	p.emitting = true
	add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## The last blow carries the body a step along.
func _slide(delta: float) -> void:
	if velocity.length() < 0.15:
		return
	velocity = (velocity * Vector3(1, 0, 1)).move_toward(Vector3.ZERO, delta * 11.0)
	var from := _footing()
	global_position += velocity * delta
	global_position.y += _footing() - from


func _footing() -> float:
	return get_node("../../Terrain").get_height(global_position.x, global_position.z)


func _die() -> void:
	state = State.DEAD
	rig.cut = ""
	rig.guard = 0.0
	rig.let_go(_floor_at)
	_floor = global_position.y if global_position.y > _footing() + 0.35 else -INF
	var fall := rig.collapse(velocity * 0.45, _last_blow, _blow_high, _floor_at)
	if fall:
		velocity = Vector3.ZERO
		fall.thud = func(at: Vector3) -> void: Sound.play_at("land", at, -7.0)
		_wall_behind(fall)
	else:
		rig.replay("Death01", 1.3)
	_mark.text = ""
	_bleed_out()
	remove_from_group(side)
	collision_layer = 0
	collision_mask = 0
	if _silence:
		_silence.queue_free()
		_silence = null
	if _by_hero:
		Craft.learn("fight", 4)
		Calling.did("fight", 1)
	died.emit(self)


## On a deck or a doorstep the boards, otherwise the earth.
var _floor := -INF

func _floor_at(at: Vector3) -> float:
	return maxf(get_node("../../Terrain").get_height(at.x, at.z), _floor)


func _wall_behind(fall: Fall) -> void:
	var way := _last_blow * Vector3(1, 0, 1)
	if way.length() < 0.1:
		return
	var from := global_position + Vector3.UP
	var q := PhysicsRayQueryParameters3D.create(from, from + way.normalized() * 2.0, 1)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.normal.y < 0.5:
		fall.against(hit.position, (hit.normal * Vector3(1, 0, 1)).normalized())


## Once down, the ground under the chest slowly turns dark.
func _bleed_out() -> void:
	await get_tree().create_timer(1.5, false).timeout
	if is_inside_tree() and state == State.DEAD:
		Blood.of(self).pool(rig.middle(), randf_range(0.9, 1.35), 9.0)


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
