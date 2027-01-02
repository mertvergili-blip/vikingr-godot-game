extends CharacterBody3D

## Third-person controller: free orbit camera, movement relative to it, sprint
## with stamina, swimming, and timed interactions.

const JOG := 4.6
const SPRINT := 7.6
const SWIM := 2.3
const ACCEL := 26.0
const JUMP := 5.2
const TROT := 6.2
const GALLOP := 12.5
const GRAVITY := 15.0
## Crouch before leaving the ground, in seconds.
const COIL := 0.075
const WORLD_RADIUS := 150.0
const SWIM_DEPTH := 1.25
## Feet height while swimming, so the back breaks the surface.
const FLOAT_Y := -0.92
const SNEAK := 1.9
const GUARD_WALK := 1.9
## The blade lands this far into the attack clip, in clip seconds.
const SWING_HIT := 0.42
const SWING_SPEED := 1.75
const SWING_END := 1.05
## Clip speed while chopping and building.
const AXE_PACE := 1.25
const REACH := 2.3
## Where a held stroke waits, and how long until it is at its heaviest.
const RAISED := 0.27
const CHARGE := 0.75
## Harm, breath, how far round it bites (least dot), and how long a foe reels.
const BLOWS := {
	"over": [1.0, 0.11, 0.3, 0.0], "back": [0.9, 0.10, 0.1, 0.0], "side": [1.3, 0.13, -0.1, 0.75],
	"stab": [1.35, 0.11, 0.72, 0.4], "hook": [1.0, 0.12, 0.2, 0.9], "wide": [1.35, 0.16, -0.5, 0.9],
	"leap": [1.45, 0.17, 0.2, 0.8], "low": [0.75, 0.09, -0.1, 1.3]}
const ROLL_TIME := 0.62
const ROLL_SPEED := 7.4
## A guard raised this recently turns the blow back on the attacker.
const PARRY := 0.28
## How far a rope flies from the saddle.
const ROPE := 7.0

var stamina := 1.0
var enabled := false
var sensitivity := 0.0028
var invert_y := false

var _yaw := 0.0
var _pitch := -0.22
var _zoom := 4.6
var _exhausted := false
var _work: Interactable
var _work_t := 0.0
var _axe_fell := false
## At work with a tool; how far round the present stroke.
var _toiling := false
var _toil_t := 0.0
## How bloody the hands are, until they are washed or it wears off.
var _gore := 0.0
## Seconds for which the camera stays where the player's own finger put it.
var _own_view := 0.0
## And how bloody the weapons are.
var _red := 0.0
var _landed := 0.0
var _swimming := false
var _touch_move := Vector2.ZERO
var _axe: Node3D
var _stride := 0.0
## Set while the key that closed a window is still down, so it cannot reopen it.
var _await_release := false
## On a raid: weapon drawn, clicks strike instead of using things.
var armed := false
var sneaking := false
## Practising on the straw men: weapon out, no enemy about.
var drill := false
var seated := false
var _sword: Node3D
var _shield: Node3D
var _knife: Node3D
## Beasts or enemies close by at home: seconds since the last one was seen.
var _calm := 0.0
var _sense := 0.0
## Set while sitting with a rod; called when the hero walks off.
var leave_pose := Callable()
var pose := ""
## The horse under the hero, if any. An unbroken one goes where it likes.
var mount: Horse
var boat: Rowboat
## Between shore and bench: "in", "down", "up", "out", or nothing.
var _passage := ""
var _passage_k := 0.0
var _passage_from := Vector3.ZERO
var _passage_to := Vector3.ZERO
var _passage_yaw := 0.0
var _passage_off := false
var _hull: Rowboat
var _own_horse := true
var _probe: PhysicsShapeQueryParameters3D
var _swing := -1.0
var _struck := false
var _queued := false
## The stroke under way, its place in the chain, and what went before it.
var strike := "over"
var crushing := false
var _chain := 0
var _since := 9.0
var _charge := 0.0
var _heavy := false
var _ran := 9.0
var _rolled := 9.0
## Carried towards the foe while the arm is up.
var _step := Vector3.ZERO
var _rolling := 0.0
var _roll_dir := Vector3.ZERO
var _guarding := 0.0
## Blows met with the shield so far, for those who teach it.
var blocked := 0
var _reel := 0.0
var _fallen := false:
	set(down):
		_fallen = down
		if not down and rig:
			rig.get_up()
var _shake := 0.0
var _coil := 0.0
var _dodged := false
## Spots to walk through by himself, as through a door.
var _led: Array[Vector3] = []
var _led_yaw := 0.0
var _led_time := 0.0
var _led_free := false
var _led_stuck := 0.0
## Whether the view turns along.
var _led_turn := true
var _reaching := 0.0
var _gave_up := false
## On the way up to a horse's back or down from it; see leap_on.
var _vault: Horse
var _vault_k := 0.0
var _vault_up := true
var _vault_spot := Vector3.ZERO
var _vault_done := Callable()
var _limit := WORLD_RADIUS
## The hand on its way to something; see take.
var _grab: Interactable
var _grab_step := -1
var _grab_t := 0.0
var _grab_n := 0
var _grab_from := Vector3.ZERO
var _grab_then := Callable()
## Bow: seconds the string has been held, below zero when it is not.
var _pull := -1.0
var _loosed := 0.0
var _aim := 0.0
## Duelling ring as (x, z, radius); nobody leaves it. Zero radius means none.
var arena := Vector3.ZERO
## Out of the fight for good.
var beaten := false
var _floor_y := 0.0
## One chance per raid to get back up.
var _last_stand := true
var _rise := 0
var _rise_time := 0.0

@onready var rig: CharacterRig = $Rig
@onready var pivot: Node3D = $CameraPivot
@onready var arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var zone: Area3D = $InteractionZone
@onready var terrain: Node = $"../Terrain"


func _ready() -> void:
	add_to_group("player")
	add_to_group("norse")
	collision_mask |= 2
	arm.collision_mask = 1
	armed = Journey.arriving == "england"
	_limit = 92.0 if armed else WORLD_RADIUS
	_bind_mouse()
	dress()
	Hero.fell.connect(_fall)
	Hero.ate.connect(func(res: String) -> void: _craving = res)
	rig.stepped.connect(_on_step)
	var worn := [Hero.armor()]
	Fame.player_fame_changed.connect(func(_f: int) -> void:
		if Hero.armor() != worn[0]:
			worn[0] = Hero.armor()
			dress()
			Interactable.hud(self).toast("Artık savaşçısın: zincir omuzluk senin"))
	pivot.top_level = true
	arm.add_excluded_object(get_rid())
	position.y = terrain.get_height(position.x, position.z) + 0.1
	pivot.global_position = global_position + Vector3.UP * 1.55
	_update_camera(1.0)


## Left mouse uses things at home but swings the weapon on a raid.
func _bind_mouse() -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.device = -1
	if InputMap.action_has_event("interact", click):
		InputMap.action_erase_event("interact", click)
	if not armed:
		InputMap.action_add_event("interact", click)


## Applies the hero's looks and gear to the model.
func dress() -> void:
	rig.setup(Hero.outfit())
	rig.scale = Hero.build()
	_axe = CharacterRig.make_axe(Forge.axe())
	if Craft.quality("axe") > 0:
		_axe.add_child(Yard.bands(Craft.quality("axe")))
	rig.hold("hand_r", _axe)
	_sword = CharacterRig.make_sword()
	rig.hold("hand_r", _sword)
	_knife = CharacterRig.make_seax()
	rig.hold("hand_r", _knife)
	_shield = null
	if Hero.shield:
		_shield = CharacterRig.make_shield(Forge.shield_color(), Forge.rimmed())
		rig.hold_shield(_shield)
	if Hero.bow:
		rig.give_bow()
	rig.wear_seax()
	if Hero.has("arm_ring"):
		rig.hold("lowerarm_r", CharacterRig.make_arm_ring())
	if Kingdom.crowned():
		rig.hold("Head", CharacterRig.make_crown(Hero.outfit().get("cast", "braids" if Hero.woman and Hero.cut == 1 else "")))
	_bands.clear()
	show_wounds()
	_show_weapon(armed)
	if _red > 0.0:
		_smear_weapons()
	if _gore > 0.0:
		_show_gore()


func _show_weapon(on: bool) -> void:
	_axe.visible = on and not (armed and Forge.wields_sword())
	_sword.visible = on and armed and Forge.wields_sword()
	_knife.visible = false
	if _shield:
		_shield.visible = on and armed


## Weapons come out by themselves when something means harm, and go away again.
func _sense_danger(delta: float) -> void:
	_sense -= delta
	if _sense > 0.0 or Journey.away() or arena.z > 0.0:
		return
	_sense = 0.3
	var near := false
	for f: Node3D in _foes():
		if f.is_alive() and not armed and f.global_position.distance_to(global_position) < 42.0 and f is Predator:
			Sound.unease = minf(Sound.unease + 1.0, 5.0)
		if f.is_alive() and f.global_position.distance_to(global_position) < 24.0 and (f.angry() if f is Predator else f.state != Fighter.State.POST):
			near = true
	_calm = 0.0 if near or drill else _calm + 0.3
	if drill and armed:
		Sound.battle = near
	if near and not armed:
		_arm(true)
	elif armed and not near and _calm > 3.5 and _work == null and _pull < 0.0 and _swing < 0.0 and not _fallen:
		_arm(false)


func _arm(on: bool) -> void:
	_cancel_work()
	stand()
	armed = on
	_last_stand = true
	_queued = false
	_guarding = 0.0
	rig.guard = 0.0
	Sound.battle = on and not drill
	_bind_mouse()
	_show_weapon(on)
	Sound.play("clang0", -16.0)
	Hero.changed.emit()


func set_drill(on: bool) -> void:
	drill = on
	if on != armed:
		_arm(on)
	_calm = 0.0


## Whatever a blow can land on.
func _marks() -> Array:
	var all := _foes()
	if drill:
		all.append_array(get_tree().get_nodes_in_group("dummy"))
	return all


func _foes() -> Array:
	var all := get_tree().get_nodes_in_group("saxon")
	all.append_array(get_tree().get_nodes_in_group("beast"))
	return all


## From the hero's chest to the hide of a beast, or to the middle of a man.
func _gap(f: Node3D) -> float:
	return ((f.global_position - global_position) * Vector3(1, 0, 1)).length() - (f.girth * 0.8 if f is Predator else 0.0)


func face(at: Vector3) -> void:
	var d := at - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		rig.global_rotation.y = atan2(-d.x, -d.z)


## Draws the weapon for a duel inside `ring`, or puts it away again.
func set_dueling(on: bool, ring := Vector3.ZERO) -> void:
	stand()
	_cancel_work()
	armed = on
	arena = ring
	sneaking = false
	beaten = false
	_fallen = false
	# A duel ends with the first fall.
	_last_stand = false
	_rise_time = 0.0
	_reel = 0.0
	_rolling = 0.0
	_guarding = 0.0
	_swing = -1.0
	rig.guard = 0.0
	stamina = 1.0
	_bind_mouse()
	dress()


## Back on their feet after being carried home.
func recover() -> void:
	beaten = false
	_fallen = false
	_reel = 0.0
	_rolling = 0.0
	_swing = -1.0
	_rise_time = 0.0
	if armed:
		_arm(false)
	rig.play("Idle")


func ride(horse: Horse, own := true) -> void:
	_cancel_work()
	stand()
	sneaking = false
	_pull = -1.0
	mount = horse
	_own_horse = own
	_await_release = true
	global_position = horse.global_position
	velocity = Vector3.ZERO
	rig.global_rotation = Vector3(0, horse.rotation.y, 0)
	rig.riding = true
	rig.twist = 0.0
	rig.play("Idle")
	horse.mounted(own)
	Hero.changed.emit()
	Sound.play("land", -10.0)


const VAULT_UP := 0.95
const VAULT_DOWN := 0.75


## Steps up beside the horse, takes the mane and leaps onto its back.
func leap_on(horse: Horse, done: Callable) -> void:
	if _vault or mount or is_led():
		return
	_cancel_work()
	stand()
	sneaking = false
	horse.steady = true
	var side := -1.0 if horse.to_local(global_position).x < 0.0 else 1.0
	var spot := _beside(horse, side, 0.98)
	if not _open_way(horse, spot):
		spot = _beside(horse, -side, 0.98)
	var to := horse.global_position - spot
	var came: bool = await lead([spot], atan2(-to.x, -to.z), true, false)
	if not is_inside_tree() or not is_instance_valid(horse):
		return
	var off := global_position.distance_to(horse.global_position)
	if not came or off > 2.6 or mount or _fallen or boat or not enabled:
		horse.steady = false
		return
	_vault_done = done
	_start_vault(horse, global_position, true)


func _beside(horse: Horse, side: float, off: float) -> Vector3:
	var p := horse.global_transform * Vector3(side * off, 0, 0.0)
	return Vector3(p.x, maxf(terrain.get_height(p.x, p.z), horse.global_position.y - 0.3), p.z)


func _open_way(horse: Horse, spot: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(horse.global_position + Vector3.UP, spot + Vector3.UP, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _start_vault(horse: Horse, spot: Vector3, up: bool) -> void:
	_vault = horse
	_vault_up = up
	_vault_k = 0.0 if up else 1.0
	_vault_spot = spot
	_await_release = true
	velocity = Vector3.ZERO
	horse.steady = true
	rig.vault_left = horse.to_local(spot).x < 0.0
	rig.riding = false
	rig.grounded = false
	rig.twist = 0.0
	rig.play("Idle")
	if up:
		Sound.play("jump", -12.0)
	_tick_vault(0.0)


## Hips go from standing height over the back; the body turns on the way.
func _tick_vault(delta: float) -> void:
	_vault_k += delta / VAULT_UP if _vault_up else -delta / VAULT_DOWN
	var k := clampf(_vault_k, 0.0, 1.0)
	var to := (_vault.global_position - _vault_spot) * Vector3(1, 0, 1)
	var facing := atan2(-to.x, -to.z)
	var seat := _vault.seat()
	var across := smoothstep(0.30, 0.86, k)
	var hips := _vault_spot.lerp(seat, across)
	var stand := _vault_spot.y + rig.hip_height() - 0.015 - 0.17 * sin(PI * clampf(k / 0.34, 0.0, 1.0))
	hips.y = lerpf(stand, seat.y, smoothstep(0.22, 0.66, k)) + 0.20 * sin(PI * clampf((k - 0.34) / 0.62, 0.0, 1.0))
	var yaw := lerp_angle(facing, _vault.rotation.y, smoothstep(0.34, 0.92, k))
	var lean := 0.42 * sin(PI * smoothstep(0.12, 0.96, k))
	global_position = Vector3(hips.x, lerpf(_vault_spot.y, _vault.global_position.y, across), hips.z) if k > 0.0 else _vault_spot
	rig.vault = k
	var side := Vector3(cos(facing), 0, -sin(facing)) * 0.13
	rig.vault_feet = [_vault_spot - side + Vector3.UP * 0.09, _vault_spot + side + Vector3.UP * 0.09]
	var holds := _vault.holds()
	rig.vault_hands = holds if rig.vault_left else [holds[1], holds[0]]
	rig.seat(hips, Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -lean))
	if (_vault_up and _vault_k >= 1.0) or (not _vault_up and _vault_k <= 0.0):
		_end_vault(facing)


func _end_vault(facing: float) -> void:
	var horse := _vault
	_vault = null
	rig.vault = -1.0
	horse.steady = false
	if _vault_up:
		# The weight, the sound and the sag of the back come together.
		horse.sink()
		rig.press(0.10)
		_vault_done.call()
		return
	rig.position = Vector3.ZERO
	rig.rotation = Vector3(0, facing, 0)
	rig.scale = Hero.build()
	global_position = _vault_spot + Vector3.UP * 0.02
	rig.press(0.16)
	Sound.play("land", -9.0)


## Swings a leg back over and slides down.
func climb_down() -> void:
	var horse := mount
	if horse == null or _vault:
		return
	var side := -1.0
	var spot := _beside(horse, side, 0.95)
	if not _open_way(horse, _beside(horse, side, 1.3)):
		spot = _beside(horse, 1.0, 0.95)
		if not _open_way(horse, _beside(horse, 1.0, 1.3)):
			dismount()
			return
	dismount()
	_start_vault(horse, spot, false)


func dismount(thrown := false) -> void:
	if _vault:
		# Called away in mid leap.
		_vault_up = false
		_vault_spot = _beside(_vault, -1.0 if rig.vault_left else 1.0, 1.0)
		_end_vault(rig.global_rotation.y)
	if mount == null:
		return
	var horse := mount
	mount = null
	_pull = -1.0
	_swing = -1.0
	_queued = false
	_guarding = 0.0
	rig.guard = 0.0
	rig.twist = 0.0
	rig.free_hand = 0.0
	rig.riding = false
	var yaw := horse.rotation.y
	rig.rotation = Vector3(0, yaw, 0)
	rig.position = Vector3.ZERO
	rig.scale = Hero.build()
	var at := horse.global_position
	# Down on the left, unless a wall is there.
	for side: float in [-1.0, 1.0]:
		var p := at + Vector3(cos(yaw), 0, -sin(yaw)) * side * (2.0 if thrown else 1.05)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP, p + Vector3.UP, 1)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty() or side > 0.0:
			global_position = Vector3(p.x, maxf(terrain.get_height(p.x, p.z), at.y - 0.3) + 0.15, p.z)
			break
	velocity = Vector3.ZERO
	_await_release = true
	horse.left()
	if not thrown:
		face(horse.global_position)
	if thrown:
		_reel = 0.9
		rig.replay("Roll", 1.5)
	Hero.changed.emit()


## From the shore at `spot` over the side and onto the bench. False when it
## came to nothing.
func leap_aboard(what: Rowboat, spot: Variant) -> bool:
	_cancel_work()
	stand()
	_await_release = true
	if spot != null and ((spot as Vector3) - global_position).length() > 0.3:
		await lead([spot], 0.0, true, false)
		if _gave_up:
			return false
	if not is_instance_valid(what) or what.rower != self or not enabled or mount or boat or _fallen or _reel > 0.0 or _swimming:
		return false
	if (what.global_position - global_position).slide(Vector3.UP).length() > 4.2:
		return false
	_hull = what
	sneaking = false
	_pull = -1.0
	if armed:
		_arm(false)
	$CollisionShape3D.set_deferred("disabled", true)
	_hop("in", what.standing())
	while _passage != "" and is_inside_tree():
		await get_tree().physics_frame
	return boat == what


## Up from the bench and over the side to `at`.
func leap_ashore(at: Vector3) -> void:
	_hull = boat
	_passage = "up"
	_passage_k = 0.0
	_passage_to = at
	rig.replay("Sitting_Exit", 1.7)
	while _passage != "" and is_inside_tree():
		await get_tree().physics_frame


func _hop(way: String, to: Vector3) -> void:
	_passage = way
	_passage_k = 0.0
	_passage_off = false
	_passage_from = global_position
	_passage_to = to
	var d := to - global_position
	_passage_yaw = atan2(-d.x, -d.z)
	velocity = Vector3.ZERO
	rig.play("Idle")
	rig.press(0.17)


## The watchtower's ladder: its foot, how high he stands on it, which way he
## goes, and the step between ladder and floor at the top.
const LADDER_TOP := 6.1
var _ladder_at := Vector3.ZERO
var _ladder_h := 0.0
var _ladder_up := true
var _ladder_step := 0.0
var _ladder_rung := 0


func climb(at: Vector3, up: bool) -> void:
	if is_led() or mount or boat or not enabled:
		return
	_cancel_work()
	if armed:
		_arm(false)
	sneaking = false
	_ladder_at = at
	_ladder_up = up
	if up:
		await lead([at + Vector3(0, 0, 2.72)], 0.0, false)
		if (global_position - at - Vector3(0, 0, 2.72)).slide(Vector3.UP).length() > 1.0 or _passage != "":
			return
	_ladder_h = clampf(global_position.y - at.y, 0.0, 0.6) if up else LADDER_TOP
	_ladder_step = 0.0 if up else 1.0
	_ladder_rung = int(_ladder_h / 0.42)
	velocity = Vector3.ZERO
	_passage = "ladder"


func _tick_ladder(delta: float) -> void:
	var on := _ladder_at + Vector3(0, _ladder_h, 2.29 - 0.12 * _ladder_h + 0.36)
	var floor_at := _ladder_at + Vector3(0, LADDER_TOP, 0.62)
	rig.play("Idle")
	rig.global_rotation.y = lerp_angle(rig.global_rotation.y, 0.0, 1.0 - exp(-10.0 * delta))
	rig.ladder = Vector4(_ladder_at.x, _ladder_at.y, _ladder_at.z, _ladder_h)
	if _ladder_up and _ladder_h < LADDER_TOP or not _ladder_up and _ladder_step <= 0.0:
		_ladder_h = clampf(_ladder_h + delta * (1.25 if _ladder_up else -1.5), 0.0, LADDER_TOP)
		global_position = global_position.lerp(on, 1.0 - exp(-14.0 * delta))
		if int(_ladder_h / 0.42) != _ladder_rung:
			_ladder_rung = int(_ladder_h / 0.42)
			Sound.play("step_wood%d" % (_ladder_rung % 2), -9.0)
		if not _ladder_up and _ladder_h <= 0.0:
			_off_ladder()
		return
	_ladder_step = move_toward(_ladder_step, 1.0 if _ladder_up else 0.0, delta / 0.65)
	var k := smoothstep(0.0, 1.0, _ladder_step)
	global_position = on.lerp(floor_at, k) + Vector3.UP * 0.18 * sin(k * PI)
	if k > 0.45:
		rig.ladder = Vector4.INF
	if _ladder_up and _ladder_step >= 1.0:
		_off_ladder()


func _off_ladder() -> void:
	_passage = ""
	rig.ladder = Vector4.INF
	velocity = Vector3.ZERO
	Sound.play("step_wood1", -6.0)
	if _ladder_up and not Hero.has("tower_seen"):
		Hero.flags["tower_seen"] = true
		hud_note("Gözcü kulesi", "Ufku gözle: av hayvanları haritana işlenir")


func hud_note(title: String, sub: String) -> void:
	Interactable.hud(self).banner(title, sub)


func _tick_passage(delta: float) -> void:
	if _passage.begins_with("sit"):
		_tick_sitting(delta)
		return
	if _passage == "ladder":
		_tick_ladder(delta)
		return
	if _passage == "down":
		_yaw = lerp_angle(_yaw, _hull.rotation.y, 1.0 - exp(-5.0 * delta))
	if _passage == "down" or _passage == "up":
		# Posed by the boat itself, which moves under him; see sit_in_boat.
		_passage_k += delta / (0.95 if _passage == "down" else 0.60)
		if _passage_k < 1.0:
			return
		if _passage == "down":
			_passage = ""
			go_aboard(_hull)
			_hull.settled(self)
		else:
			rig.boat = null
			boat = null
			rig.hold_oars = 1.0
			global_position = _hull.standing()
			rig.position = Vector3.ZERO
			rig.global_basis = Basis(Vector3.UP, rig.global_rotation.y)
			rig.scale = Hero.build()
			_hull.rock((_passage_to - global_position).normalized().dot(_hull.global_basis.x), -0.5)
			_hop("out", _passage_to)
		return
	if _passage == "in":
		_passage_to = _hull.standing()
	var gap := (_passage_to - _passage_from).slide(Vector3.UP).length()
	var crouch := 0.14
	_passage_k += delta
	var air := 0.34 + 0.09 * gap
	rig.rotation.y = lerp_angle(rig.rotation.y, _passage_yaw, 1.0 - exp(-16.0 * delta))
	if _passage_k < crouch:
		if _passage == "out":
			global_position = _hull.standing()
			_passage_from = global_position
		return
	if not _passage_off:
		_passage_off = true
		rig.grounded = false
		rig.play("Jump")
		Sound.play("jump", -10.0)
	var k := clampf((_passage_k - crouch) / air, 0.0, 1.0)
	global_position = _passage_from.lerp(_passage_to, k) + Vector3.UP * (0.30 + 0.12 * gap) * 4.0 * k * (1.0 - k)
	if k < 1.0:
		return
	rig.press(0.22)
	if _passage == "in":
		_hull.rock((_passage_from - _passage_to).normalized().dot(_hull.global_basis.x), 1.0)
		Sound.play("step_wood1", -3.0)
		Sound.play_any("swim", 3, -12.0)
		_passage = "down"
		_passage_k = 0.0
		_passage_yaw = rig.global_rotation.y
		rig.play("Idle")
	else:
		_passage = ""
		_hull = null
		$CollisionShape3D.set_deferred("disabled", false)
		rig.grounded = true
		rig.play("Idle")
		Sound.play("land", -7.0)
		_await_release = true
		Hero.changed.emit()


func go_aboard(what: Rowboat) -> void:
	_cancel_work()
	stand()
	sneaking = false
	_pull = -1.0
	if armed:
		_arm(false)
	boat = what
	_await_release = true
	velocity = Vector3.ZERO
	$CollisionShape3D.set_deferred("disabled", true)
	rig.grounded = false
	rig.boat = what
	rig.play("Sitting_Idle")
	if _passage_k <= 0.0 or absf(angle_difference(_yaw, boat.rotation.y)) > 0.8:
		_yaw = boat.rotation.y
	Hero.changed.emit()


## Steps out at `at`, or is simply no longer aboard when it is null.
func come_ashore(at: Variant) -> void:
	var yaw := boat.rotation.y if boat else 0.0
	boat = null
	rig.boat = null
	rig.rotation = Vector3(0, yaw, 0)
	rig.position = Vector3.ZERO
	$CollisionShape3D.set_deferred("disabled", false)
	velocity = Vector3.ZERO
	_await_release = true
	if at != null:
		var spot: Vector3 = at
		face(spot)
		global_position = spot + Vector3.UP * 0.1
	rig.play("Idle")
	Hero.changed.emit()


## Called by the boat once it lies where it lies this frame.
func sit_in_boat(what: Rowboat) -> void:
	if _passage == "down" or _passage == "up":
		_settle(what, _passage_k if _passage == "down" else 1.0 - _passage_k)
		return
	if boat != what:
		return
	rig.hold_oars = 1.0
	global_position = what.global_transform * Vector3(0, 0.1, Rowboat.SEAT.z)
	rig.seat(what.global_transform * Rowboat.SEAT + Vector3.UP * 0.10, what.global_basis * Basis(Vector3.UP, PI))


## On his feet between the benches at 0, rowing at 1.
func _settle(what: Rowboat, k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	var stern := what.global_rotation.y + PI
	global_position = what.standing()
	var turned := smoothstep(0.0, 0.34, k) if _passage == "down" else 1.0
	rig.position = Vector3.ZERO
	rig.global_basis = Basis(Vector3.UP, lerp_angle(_passage_yaw, stern, turned))
	rig.scale = Hero.build()
	if _passage == "down" and k > 0.22 and rig.boat == null:
		rig.replay("Sitting_Enter", 1.75)
		rig.boat = what
	rig.hold_oars = smoothstep(0.55, 1.0, k)
	var low := smoothstep(0.35, 0.95, k)
	var seat := what.global_transform * Rowboat.SEAT + Vector3.UP * 0.10
	var lean := rig.global_basis.orthonormalized().slerp((what.global_basis * Basis(Vector3.UP, PI)).orthonormalized(), low)
	rig.seat(rig.hips().lerp(seat, low), lean)


func _row(delta: float) -> void:
	var w := wish() if enabled else Vector2.ZERO
	var dir := Vector3(w.x, 0, w.y).rotated(Vector3.UP, _yaw)
	var hard := enabled and Input.is_action_pressed("sprint") and w.length() > 0.2 and not _exhausted
	stamina = clampf(stamina + delta * (-0.07 if hard else 0.16), 0.0, 1.0)
	if stamina <= 0.0:
		_exhausted = true
	elif stamina > 0.3:
		_exhausted = false
	boat.row(Vector2(dir.x, dir.z), hard, delta)
	velocity = Vector3.ZERO


## Where the stick is pushed, whatever the body is doing.
func wish() -> Vector2:
	return _touch_move if _touch_move != Vector2.ZERO else Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.2)


## On horseback: it turns in an arc, trots, gallops with the run key, jumps,
## and will not go into deep water.
func _ride(delta: float) -> void:
	if not _own_horse:
		return
	var input := wish() if enabled else Vector2.ZERO
	var yaw := mount.rotation.y
	var gallop := Input.is_action_pressed("sprint") and not _exhausted and input.length() > 0.4
	stamina = clampf(stamina + delta * (-0.07 if gallop else 0.16), 0.0, 1.0)
	_exhausted = stamina <= 0.0 or (_exhausted and stamina < 0.3)
	var pace := Vector2(velocity.x, velocity.z).length()
	var want := 0.0
	if input.length() > 0.2:
		var to := atan2(-input.x, -input.y) + _yaw
		# No turning in the middle of a leap.
		if is_on_floor():
			yaw = rotate_toward(yaw, to, delta * lerpf(3.4, 1.9, smoothstep(3.0, 11.0, pace)))
		var off := absf(angle_difference(yaw, to))
		want = (GALLOP if gallop else TROT * minf(input.length(), 1.0)) * lerpf(1.0, 0.35, smoothstep(0.6, 2.0, off))
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var nose := global_position + ahead * (1.2 + pace * 0.18)
	if terrain.get_height(nose.x, nose.z) < 0.05 and global_position.y < 1.6:
		want = 0.0
		pace = move_toward(pace, 0.0, delta * 30.0)
	pace = move_toward(pace, want, delta * (7.0 if want > pace else 9.0))
	if want > 0.0 and is_on_floor():
		var way := _look_ahead(yaw, pace, gallop)
		if way.x > 0.0:
			# Gathers itself and goes over.
			velocity.y = way.x
			pace = maxf(pace, 3.6)
			Sound.play("jump", -10.0)
		elif way.y != 0.0:
			# Holds a clear line past it rather than turning back into it.
			var line := mount.rotation.y
			yaw = line if _look_ahead(line, pace, gallop) == Vector2.ZERO else line + clampf(angle_difference(line, yaw + way.y), -delta * 3.6, delta * 3.6)
		ahead = Vector3(-sin(yaw), 0, -cos(yaw))
	velocity.x = ahead.x * pace
	velocity.z = ahead.z * pace
	velocity.y -= GRAVITY * delta
	if enabled and is_on_floor() and Input.is_action_just_pressed("jump") and pace > 2.0:
		velocity.y = 5.8
		Sound.play("jump", -6.0)
	move_and_slide()
	# Against a wall it slows down instead of running on the spot.
	var real := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if is_on_wall() and is_on_floor():
		velocity.x = ahead.x * minf(real, pace)
		velocity.z = ahead.z * minf(real, pace)
	var r := Vector2(global_position.x, global_position.z)
	if Terrain.edge(r, _limit) != r:
		r = Terrain.edge(r, _limit)
		global_position = Vector3(r.x, global_position.y, r.y)
	var ground: float = terrain.get_height(global_position.x, global_position.z)
	if global_position.y < ground - 0.5:
		global_position.y = ground + 0.3
		velocity.y = 0.0
	mount.follow(self, yaw, minf(real, pace), delta)
	rig.free_hand = move_toward(rig.free_hand, 1.0 if armed else 0.0, delta * 5.0)
	if _swing < 0.0:
		rig.twist = lerpf(rig.twist, 0.0, 1.0 - exp(-5.0 * delta))
		rig.play("Idle")


## Is there room for the horse at `p`, lifted by `up`? The ground itself does
## not count, only what stands on it.
func _room(p: Vector3, up: float) -> bool:
	var ground: float = terrain.get_height(p.x, p.z)
	# On planks the floor is where the hooves are.
	if global_position.y > terrain.get_height(global_position.x, global_position.z) + 0.3:
		ground = maxf(ground, global_position.y)
	if _probe == null:
		_probe = PhysicsShapeQueryParameters3D.new()
		var body := CapsuleShape3D.new()
		body.radius = 0.37
		body.height = 1.7
		_probe.shape = body
		_probe.collision_mask = 1
		_probe.exclude = [get_rid(), terrain.get_rid()]
	_probe.transform.origin = Vector3(p.x, ground + 0.95 + up, p.z)
	return get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()


## A horse minds its own feet. Returns (upward speed for a hop, turn): over
## what is low enough, around what is not.
func _look_ahead(yaw: float, pace: float, gallop: bool) -> Vector2:
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var reach := 1.0 + pace * 0.38
	var first := 0.45
	while first < reach and _room(global_position + ahead * first, 0.0):
		first += 0.3
	if first >= reach:
		return Vector2.ZERO
	var top := 0.0
	var limit := 1.2 if gallop else 0.8
	var d := first
	while d < first + 3.0 and not _room(global_position + ahead * d, 0.0):
		while top <= limit and not _room(global_position + ahead * d, top):
			top += 0.1
		d += 0.3
	if top <= limit:
		var up := sqrt(2.0 * GRAVITY * (top + 0.15))
		return Vector2(up, 0) if first < 0.55 + maxf(pace, 3.6) * up / GRAVITY * 0.6 else Vector2.ZERO
	for turn: float in [0.3, 0.6, 0.9, 1.2]:
		for side: float in [1.0, -1.0]:
			var way := Vector3(-sin(yaw + turn * side), 0, -cos(yaw + turn * side))
			if [0.5, 0.9, 1.5, 2.2, reach].all(func(at: float) -> bool: return _room(global_position + way * at, 0.0)):
				return Vector2(0, turn * side)
	return Vector2.ZERO


## Weapons, bow and rope from the saddle.
func _on_horseback(delta: float, hud: CanvasLayer) -> void:
	_sense_danger(delta)
	if _pull < 0.0 and armed:
		_fight_mounted(delta)
	if mount and _swing < 0.0:
		_archery(delta)
	var stray := _stray()
	var slow := velocity.length() < 3.0
	hud.set_prompt("" if _pull >= 0.0 else ("İpi at" if stray else ("Attan in" if slow else "")))
	if not Input.is_action_pressed("interact"):
		_await_release = false
	elif not _await_release and _pull < 0.0 and Input.is_action_just_pressed("interact"):
		if stray:
			_await_release = true
			stray.interact(self)
		# A click of the mouse is meant as a blow, not as getting down.
		elif slow and not Input.is_action_just_pressed("attack"):
			climb_down()


## A runaway close enough for the rope.
func _stray() -> Node3D:
	for a: Node3D in get_tree().get_nodes_in_group("stray"):
		if not a.led and a.global_position.distance_to(global_position) < ROPE:
			return a
	return null


func _fight_mounted(delta: float) -> void:
	var guard := Input.is_action_pressed("guard") and _swing < 0.0 and stamina > 0.02
	_guarding = _guarding + delta if guard else 0.0
	rig.guard = move_toward(rig.guard, 1.0 if guard and _shield else 0.0, delta * 9.0)
	if Input.is_action_just_pressed("attack"):
		_queued = true
	if _queued and _swing < 0.0:
		_queued = false
		if stamina > 0.08:
			_start_swing()
	if _swing >= 0.0:
		_swing += delta * SWING_SPEED
		var foe := _nearest_foe(5.0)
		if foe:
			var to := rig.global_basis.orthonormalized().inverse() * (foe.global_position - global_position)
			rig.twist = lerp_angle(rig.twist, clampf(atan2(-to.x, -to.z), -1.7, 1.7), 1.0 - exp(-14.0 * delta))
		if not _struck and _swing >= SWING_HIT:
			_struck = true
			_land_blow()
		if _swing >= SWING_END:
			_swing = -1.0
			_show_weapon(armed)


## Every blow that is carried through, for those who watch and learn.
signal struck_out(kind: String, heavy: bool)


func is_alive() -> bool:
	return Hero.health > 0.0


func sit(at: Vector3, yaw: float) -> void:
	_cancel_work()
	seated = true
	global_position = at
	velocity = Vector3.ZERO
	rig.global_rotation.y = yaw


## Walks there, turns his back to it and sits. False when it came to nothing.
func sit_down(at: Vector3, yaw: float, way: Array) -> bool:
	_await_release = true
	await lead(way, 0.0, true, false)
	if _gave_up or not enabled or mount or boat or _fallen or _reel > 0.0 or (at - global_position).slide(Vector3.UP).length() > 2.6:
		return false
	_cancel_work()
	if armed:
		_arm(false)
	_passage = "sit_go"
	_passage_k = 0.0
	_passage_from = global_position
	_passage_to = at
	_passage_yaw = yaw
	velocity = Vector3.ZERO
	while _passage != "" and is_inside_tree():
		await get_tree().physics_frame
	return seated


## Up from a seat; `to` is where he steps down to, if it is a raised one.
func get_up(to: Variant = null) -> void:
	if not seated or _passage != "":
		return
	stand()
	_passage = "sit_up"
	_passage_k = 0.0
	_passage_from = global_position
	_passage_to = global_position if to == null else to
	rig.replay("Sitting_Exit", 1.6)


func _tick_sitting(delta: float) -> void:
	_passage_k += delta
	var walk := (_passage_to - _passage_from).slide(Vector3.UP).length()
	match _passage:
		"sit_go", "sit_off":
			var k := clampf(_passage_k * 1.7 / maxf(walk, 0.01), 0.0, 1.0)
			global_position = _passage_from.lerp(_passage_to, k)
			global_position.y = lerpf(_passage_from.y, _passage_to.y, smoothstep(0.25, 0.75, k))
			if k < 1.0:
				var d := _passage_to - _passage_from
				rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-10.0 * delta))
				rig.grounded = true
				rig.travel("Walk", 1.7)
				return
			_passage_k = 0.0
			_passage = "sit_turn" if _passage == "sit_go" else ""
			rig.play("Idle")
		"sit_turn":
			rig.travel("Walk", 0.8)
			rig.rotation.y = rotate_toward(rig.rotation.y, _passage_yaw, delta * 6.5)
			if absf(angle_difference(rig.rotation.y, _passage_yaw)) < 0.01:
				_passage = "sit_in"
				_passage_k = 0.0
				rig.replay("Sitting_Enter", 1.35)
		"sit_in":
			if _passage_k >= 1.3 / 1.35:
				_passage = ""
				sit(_passage_to, _passage_yaw)
		"sit_up":
			if _passage_k >= 1.03 / 1.6:
				_passage_k = 0.0
				_passage = "sit_off" if walk > 0.3 else ""
				rig.play("Idle")


func stand() -> void:
	if seated:
		seated = false
		GameClock.rate = 1.0


func set_enabled(on: bool) -> void:
	enabled = on
	_await_release = on
	if not on:
		_cancel_work()
		_swing = -1.0
		_queued = false
		_pull = -1.0


## Swings the camera beside the hero so the water in front can be seen.
func look_aside(yaw: float, pitch: float) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "_yaw", _yaw + angle_difference(_yaw, yaw), 0.7)
	t.tween_property(self, "_pitch", pitch, 0.7)


# --- Led through a door -------------------------------------------------

const LED_WALK := 2.1


func is_led() -> bool:
	return not _led.is_empty() or _reaching > 0.0 or _vault != null or _passage != ""


## Walks through the spots with the view turning to `yaw`. Returns when he is
## there, when he gives up on an obstacle, or (false) when the player takes over.
func lead(spots: Array, yaw: float, free := false, turn := true) -> bool:
	_led_turn = turn
	_cancel_work()
	sneaking = false
	_pull = -1.0
	_led.assign(spots)
	_led_yaw = yaw
	_led_time = 0.0
	_led_free = free
	_gave_up = false
	while not _led.is_empty() and is_inside_tree():
		await get_tree().physics_frame
	if not is_inside_tree():
		return false
	if not free:
		rig.global_rotation.y = yaw
	return not _gave_up


func _follow_lead(delta: float) -> Vector3:
	_led_time += delta
	var to := (_led[0] - global_position) * Vector3(1, 0, 1)
	# Pushing against something: this is as far as it goes.
	_led_stuck = _led_stuck + delta if _led_time > 0.2 and get_real_velocity().length() < 0.35 else 0.0
	if to.length() < 0.16 or _led_time > 2.6 or _led_stuck > 0.2:
		_led_stuck = 0.0
		_led.pop_front()
		_led_time = 0.36 if _led_free else 0.0
		if _led.is_empty():
			return Vector3.ZERO
		to = (_led[0] - global_position) * Vector3(1, 0, 1)
	return to.normalized()


## A hand on the door.
func reach_out(at: Vector3) -> void:
	face(at)
	_reaching = 0.6
	rig.replay("Interact", 1.5)


# --- Picking up ---------------------------------------------------------

## Seconds on the way down, closed round it, up to the belt, and letting go.
const GRAB := [0.40, 0.09, 0.34, 0.26]


## Goes up to it, stoops, and takes it with the hand.
func take(what: Interactable) -> void:
	_await_release = true
	var at: Vector3 = what.grasp.call(self, 0)
	var off := (at - global_position) * Vector3(1, 0, 1)
	if off.length() > 0.72:
		await lead([at * Vector3(1, 0, 1) - off.normalized() * 0.56 + Vector3.UP * global_position.y], atan2(-off.x, -off.z), true, false)
		if _gave_up or not is_instance_valid(what) or what.toil == "" or not what.can_interact() or not enabled or _fallen or mount or boat or _reel > 0.0 or _work:
			return
	_work = what
	_work_t = 0.0
	_grab = what
	_grab_n = 0
	_grab_then = Callable()
	rig.play("Crouch_Idle" if sneaking else "Idle")
	if what.work_sound != "":
		Sound.play(what.work_sound, -4.0)
	_reach_for(what.grasp.call(self, 0))


## A quick hand down to something in passing; `then` runs as it is touched.
func scoop(at: Vector3, then: Callable) -> bool:
	if _grab_step >= 0 or _work or _swing >= 0.0 or _pull >= 0.0 or _rolling > 0.0 or _reel > 0.0 or _fallen or mount or boat or seated or _swimming or _vault:
		return false
	_grab = null
	_grab_then = then
	_reach_for(at)
	return true


func _reach_for(at: Vector3) -> void:
	_grab_step = 0
	_grab_t = 0.0
	_grab_from = Vector3(rig.stoop, rig.grab, rig.stow)
	rig.grab_at = at


func _tick_grab(delta: float) -> void:
	if _grab_step < 0:
		return
	if _grab_step < 3 and (_swing >= 0.0 or _rolling > 0.0 or _reel > 0.0 or _fallen or mount or boat or _vault or (_grab != null and _work != _grab)):
		_let_go()
	_grab_t += delta
	var k := smoothstep(0.0, 1.0, _grab_t / GRAB[_grab_step])
	var goal: Vector3 = [Vector3(1, 1, 0), Vector3(1, 1, 0), Vector3(0.25, 1, 1), Vector3(0, 0, 1)][_grab_step]
	var now := _grab_from.lerp(goal, k)
	rig.stoop = now.x
	rig.grab = now.y
	rig.stow = now.z
	if _grab_t < GRAB[_grab_step]:
		return
	_grab_t = 0.0
	_grab_from = goal
	match _grab_step:
		0:
			_grab_step = 1
			_touch()
		1: _grab_step = 2
		2:
			rig.carry(null)
			if _grab and _work == _grab and is_instance_valid(_grab) and _grab.can_interact():
				_grab_n += 1
				_reach_for(_grab.grasp.call(self, _grab_n))
			else:
				_grab_step = 3
		3:
			_grab_step = -1
			rig.stow = 0.0


## The moment the fingers close: what is taken leaves its place now.
func _touch() -> void:
	if _grab == null:
		_grab_then.call()
		return
	if not is_instance_valid(_grab):
		_cancel_work()
		return
	var what := _grab
	if what.held.is_valid() and not armed:
		rig.carry(what.held.call())
	if what.touched.is_valid():
		what.touched.call(_grab_n)
	if _grab_n >= what.reaches - 1:
		_cancel_work()
		_grab = null
		what.interact(self)


func _let_go() -> void:
	rig.carry(null)
	_grab = null
	_grab_step = 3
	_grab_t = 0.0
	_grab_from = Vector3(rig.stoop, rig.grab, rig.stow)


func get_yaw() -> float:
	return _yaw


func place(at: Vector3, yaw: float) -> void:
	dismount()
	if _grab:
		_cancel_work()
	_led.clear()
	_gave_up = true
	if _passage != "":
		var aboard := not _passage.begins_with("sit") and _passage != "ladder"
		rig.ladder = Vector4.INF
		_passage = ""
		if boat == null and aboard:
			come_ashore(null)
		_hull = null
	if boat:
		boat.leave()
	global_position = at
	velocity = Vector3.ZERO
	_yaw = yaw
	rig.global_rotation.y = yaw
	pivot.global_position = at + Vector3.UP * 1.6


func touch_move(v: Vector2) -> void:
	_touch_move = v


func look(relative: Vector2) -> void:
	# Finer hands while aiming.
	var fine := sensitivity * lerpf(1.0, 0.42, _aim)
	_yaw -= relative.x * fine
	_own_view = 2.0
	_pitch = clampf(_pitch - relative.y * fine * (-1.0 if invert_y else 1.0), -1.2, 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	var motion := event as InputEventMouseMotion
	if motion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or motion.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		look(motion.relative)
	var button := event as InputEventMouseButton
	if button and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(_zoom - 0.5, 2.2)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(_zoom + 0.5, 9.0)


func _process(delta: float) -> void:
	RenderingServer.global_shader_parameter_set("hero_pos", global_position)
	_update_camera(delta)
	_shake = move_toward(_shake, 0.0, delta * 2.5)
	# A daze wears off with or without a weapon in hand.
	_reel = maxf(_reel - delta, 0.0)
	_reaching = maxf(_reaching - delta, 0.0)
	_rolling = maxf(_rolling - delta, 0.0)
	if _rolling > 0.0:
		_rolled = 0.0
	if _swing < 0.0:
		rig.cut = ""
		_charge = 0.0
	if _shake > 0.0:
		camera.h_offset = randf_range(-1, 1) * _shake * 0.09
		camera.v_offset = randf_range(-1, 1) * _shake * 0.09
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	var hud := Interactable.hud(self)
	_tick_grab(delta)
	_wash(delta)
	if not enabled:
		hud.set_prompt("")
		return
	if _passage != "":
		hud.set_prompt("")
		return
	if boat:
		hud.set_work(-1.0)
		hud.set_stamina(stamina)
		hud.set_prompt("Karaya çık" if boat.can_land() else "")
		if not Input.is_action_pressed("interact"):
			_await_release = false
		elif not _await_release and boat.can_land():
			boat.leave(true)
		return
	if mount:
		hud.set_work(-1.0)
		hud.set_stamina(stamina)
		if _own_horse:
			_on_horseback(delta, hud)
		else:
			hud.set_prompt("")
		return
	if seated:
		hud.set_prompt("Kalkmak için yürü", false)
		return
	if Input.is_action_just_pressed("crouch"):
		sneaking = not sneaking
	_sense_danger(delta)
	if _pull < 0.0 and armed:
		_fight(delta)
	if not _fallen and _rolling <= 0.0 and _reel <= 0.0 and _swing < 0.0:
		_archery(delta)
	elif _pull >= 0.0:
		_pull = -1.0
	var target: Interactable = _work if _work else (null if arena.z > 0.0 or _pull >= 0.0 or is_led() else zone.get_best(-rig.global_basis.z))
	hud.set_prompt(target.prompt_text if target else "", target == null or target.can_interact())
	hud.set_work(-1.0 if _grab else (_work.begun + _toil_t) / _work.strokes if _toiling else _work_t / _work.work_time if _work else (minf(_charge / CHARGE, 1.0) if _charge > 0.15 else -1.0))
	hud.set_stamina(stamina)
	if not Input.is_action_pressed("interact"):
		_await_release = false
	if _work:
		if _toiling:
			_tick_toil(delta)
		elif _grab == null:
			_tick_work(delta)
	elif not _await_release and target and target.can_interact() and not is_led() and not _swimming and is_on_floor() and _swing < 0.0 and _rolling <= 0.0 and not _fallen and (Input.is_action_just_pressed("interact") or (target.repeats and Input.is_action_pressed("interact"))):
		if target.toil != "":
			labour(target)
		elif target.grasp.is_valid():
			take(target)
		elif target.work_time > 0.0:
			_start_work(target)
		else:
			target.interact(self)


# --- Bow ----------------------------------------------------------------

const DRAW_TIME := 0.85
const ARROW_SPEED := 46.0


func _can_shoot() -> bool:
	return pose == "" and Hero.bow and not _work and not _swimming and not seated and not Indoors.holds(global_position)


## Hold to draw, look to aim, let go to loose. Jumping lets the string down.
func _archery(delta: float) -> void:
	_loosed = maxf(_loosed - delta, 0.0)
	# At home the guard key is free to draw the bow as well.
	var keys: Array = ["bow"] if armed else ["bow", "guard"]
	if _pull < 0.0:
		if _can_shoot() and _loosed <= 0.0 and keys.any(func(k: String) -> bool: return Input.is_action_just_pressed(k)):
			if Hero.arrows <= 0:
				Interactable.hud(self).toast("Okun kalmadı. Av sehpasında odundan yap")
			else:
				_pull = 0.0
				Sound.play("bow_draw", -6.0)
		return
	if not _can_shoot() or Input.is_action_just_pressed("jump"):
		_pull = -1.0
		return
	_pull += delta
	if not keys.any(func(k: String) -> bool: return Input.is_action_pressed(k)) or Input.is_action_just_pressed("attack"):
		if _strength() > 0.3:
			_loose()
		_pull = -1.0


func _strength() -> float:
	return clampf(_pull / DRAW_TIME, 0.0, 1.0)


## What lies under the middle of the screen.
func _sight() -> Vector3:
	var from := camera.global_position
	var ahead := -camera.global_basis.z
	from += ahead * (arm.spring_length * 0.9)
	var q := PhysicsRayQueryParameters3D.create(from, from + ahead * 90.0, 3 if armed else 1)
	q.exclude = [get_rid()]
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = wall.position if wall else from + ahead * 90.0
	for d: Deer in get_tree().get_nodes_in_group("game"):
		var chest := d.global_position + Vector3.UP * d.chest * d.size
		var along := (chest - from).dot(ahead)
		if along > 2.0 and along < from.distance_to(at) and (from + ahead * along).distance_to(chest) < 0.9:
			at = from + ahead * along
	return at


func _loose() -> void:
	var s := _strength()
	var from := global_position + Vector3.UP * (2.25 if mount else 1.0 if sneaking else 1.45) - camera.global_basis.z * 0.55
	var to := _sight() - from
	# A practised hand allows for the drop of a fully drawn shot.
	var time := to.length() / ARROW_SPEED
	var aim := (to + Vector3.UP * 0.5 * Arrow.PULL * time * time).normalized()
	var a := Arrow.new()
	get_parent().add_child(a)
	a.ease = 0.10 if UI.touch() else 0.03
	a.launch(from, aim * ARROW_SPEED * lerpf(0.45, 1.0, s), s, self)
	Hero.arrows -= 1
	_loosed = 0.45
	rig.pull = 0.0
	shake(0.12)
	Sound.play("bow_shot", -3.0)


func _start_work(target: Interactable) -> void:
	_work = target
	_work_t = 0.0
	_axe_fell = false
	if target.work_sound != "":
		Sound.play(target.work_sound, -4.0)
	if target.uses_axe:
		_show_weapon(true)
	rig.replay(target.work_clip, AXE_PACE if target.uses_axe else 1.0)


func _tick_work(delta: float) -> void:
	var to := (_work.global_position - global_position) * Vector3(1, 0, 1)
	if to.length() > 0.2:
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-14.0 * delta))
	_work_t += delta
	# An axe does its work when it lands; the rest of the swing is follow-through.
	if _work.uses_axe and not _axe_fell and _work_t >= SWING_HIT / AXE_PACE:
		_axe_fell = true
		_work.interact(self)
	if _work_t < _work.work_time:
		return
	var done := _work
	if not done.uses_axe:
		done.interact(self)
	if done.repeats and done.can_interact() and Input.is_action_pressed("interact"):
		_start_work(done)
	else:
		_cancel_work()


# --- Work with tools ------------------------------------------------------

## Goes to the right place, takes the tool and sets to.
func labour(what: Interactable) -> void:
	if what.toil == "":
		return
	_await_release = true
	var at: Vector3 = what.stand.call(self, what.begun)
	if ((at - global_position) * Vector3(1, 0, 1)).length() > 0.22:
		var gaze: Vector3 = what.spot.call(self, what.begun) - at
		await lead([at], atan2(-gaze.x, -gaze.z), true, false)
	if _gave_up or not is_instance_valid(what) or not what.can_interact() or not enabled or _fallen or mount or boat or _reel > 0.0 or _work or _swing >= 0.0:
		return
	if ((at - global_position) * Vector3(1, 0, 1)).length() > 1.3:
		return
	sneaking = false
	_work = what
	_work_t = 0.0
	_toiling = true
	_toil_t = 0.0
	_show_weapon(false)
	_axe.visible = false
	_sword.visible = false
	if _shield:
		_shield.visible = false
	var hands: Array = what.kit.call() if what.kit.is_valid() else [Toil.tool(what.toil), null]
	rig.toil_at = what.spot.call(self, what.begun)
	rig.labour(what.toil, hands[0], hands[1])
	rig.play(Toil.KINDS[what.toil]["clip"])


var _craving := ""
var _meal: Interactable


## Eats what is in the hand, bite by bite.
func munch(item: Node3D, res := "") -> void:
	_craving = ""
	if _work or seated or mount or boat or armed or _swimming or _passage != "" or is_led() or not is_on_floor() or not enabled:
		item.free()
		return
	if _meal == null:
		_meal = Interactable.new()
		add_child(_meal)
		_meal.toil = "eat"
		_meal.stand = func(who: Node3D, _n: int) -> Vector3: return who.global_position
		_meal.spot = func(_who: Node3D, _n: int) -> Vector3:
			return global_position + Vector3.UP * 1.55 * rig.scale.y - rig.global_basis.z.normalized() * 0.15
		_meal.stroke = func(_n: int) -> void: Sound.play("eat", -9.0)
	_meal.strokes = 4 if res == "roasted" else 2
	_meal.begun = 0
	_meal.kit = func() -> Array: return [item, null]
	labour(_meal)
	if _work != _meal and is_instance_valid(item):
		item.free()


# --- Carrying ---------------------------------------------------------------

var _laden := 0.0

## Wood on the shoulder, until the hands are wanted for something else or it
## has come as far as the stack behind the houses.
func shoulder(_what: String) -> void:
	if mount or boat or armed:
		return
	rig.shoulder(Toil.bundle())
	_laden = 45.0


func _carry(delta: float) -> void:
	_laden -= delta
	var home := Vector2(global_position.x + 7.5, global_position.z + 6.8).length() < 2.6
	if _laden > 0.0 and not home and not (_work or armed or mount or boat or seated or sneaking or _swimming or _fallen or _reel > 0.0 or _rolling > 0.0 or _passage != "" or _vault or _pull >= 0.0 or Indoors.holds(global_position)):
		return
	_laden = 0.0
	rig.shoulder(null)
	if _swimming or _fallen or Indoors.holds(global_position):
		return
	# It lies where it was put down, for a while.
	var b := Toil.bundle()
	get_parent().add_child(b)
	var side := rig.global_basis.x.normalized() * 0.55
	var at := global_position + side
	at.y = maxf(terrain.get_height(at.x, at.z), global_position.y - 0.3) + 0.07
	b.global_transform = Transform3D(Basis(Vector3.UP, rig.global_rotation.y), at + Vector3.UP * 0.9)
	var t := b.create_tween()
	t.tween_property(b, "global_position", at, 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void: Sound.play_at("land", at, -8.0))
	t.tween_interval(70.0)
	t.tween_callback(b.queue_free)


func _tick_toil(delta: float) -> void:
	var what := _work
	if not is_instance_valid(what) or _reel > 0.0 or _fallen or mount or boat or _swimming:
		_cancel_work()
		return
	var way: Dictionary = Toil.KINDS[what.toil]
	_work_t += delta
	var spot: Vector3 = what.spot.call(self, what.begun)
	rig.toil_at = rig.toil_at.lerp(spot, 1.0 - exp(-9.0 * delta))
	var to := (spot - global_position) * Vector3(1, 0, 1)
	if to.length() > 0.2:
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-8.0 * delta))
	_follow_work(what, delta, way["clip"])
	# First the tool is lifted into place.
	if _work_t < 0.25:
		return
	var before := _toil_t
	_toil_t += delta * Craft.pace(what.toil) / way["time"]
	rig.toil_t = minf(_toil_t, 1.0)
	if before < way["hit"] and _toil_t >= way["hit"] and what.stroke.is_valid():
		what.stroke.call(what.begun)
	if _toil_t < 1.0 or _work != what:
		return
	_toil_t = 0.0
	what.begun += 1
	if what.begun < what.strokes:
		return
	what.begun = 0
	_cancel_work()
	what.interact(self)


## Steps along with work that moves over the ground.
func _follow_work(what: Interactable, delta: float, clip: String) -> void:
	var at: Vector3 = what.stand.call(self, what.begun)
	var off := (at - global_position) * Vector3(1, 0, 1)
	if off.length() > 0.05 and off.length() < 2.4 and _work_t > 0.3:
		var pace := clampf(off.length() * 2.2, 0.8, 1.7)
		var go := off.limit_length(delta * pace)
		global_position += go
		global_position.y = maxf(global_position.y, terrain.get_height(global_position.x, global_position.z))
		if clip == "Idle":
			rig.travel("Walk", pace)
			return
	rig.play(clip)


## Blood on the hands and up the sleeves.
func soil(amount: float) -> void:
	if not Blood.shown:
		return
	_gore = clampf(_gore + amount, 0.0, 1.0)
	_show_gore()


func _show_gore() -> void:
	for side: String in ["hand_r", "hand_l"]:
		rig.stain(side, Vector3(0, 0.06, 0), 0.10 + 0.13 * _gore if _gore > 0.03 else 0.0)


## Water takes it off at once, time more slowly.
func _wash(delta: float) -> void:
	if _gore <= 0.0 and not rig.stained():
		return
	var at_water: bool = _swimming or (global_position.y < 0.12 and not boat)
	_gore = maxf(_gore - delta * (0.5 if at_water else 0.0035), 0.0)
	if at_water and _gore <= 0.0:
		wipe()
	elif _gore <= 0.0:
		_show_gore()


func bloody() -> bool:
	return _gore > 0.05 or rig.stained()


## Clean hands, clean steel.
func wipe() -> void:
	_gore = 0.0
	_red = 0.0
	rig.wash()
	for w: Node3D in [_axe, _sword, _knife]:
		Blood.smear(w, 0.0)


func _cancel_work() -> void:
	if _toiling:
		_toiling = false
		rig.labour("")
	_work = null
	_show_weapon(armed)
	Interactable.hud(self).set_work(-1.0)


func _fight(delta: float) -> void:
	_tend_wall(delta)
	if _rise_time > 0.0:
		_struggle(delta)
	if _fallen:
		return
	var guard := Input.is_action_pressed("guard") and _swing < 0.0 and _rolling <= 0.0 and _reel <= 0.0 and stamina > 0.02
	_guarding = _guarding + delta if guard else 0.0
	rig.guard = move_toward(rig.guard, 1.0 if guard and _shield else 0.0, delta * 9.0)
	if Input.is_action_just_pressed("attack"):
		_queued = true
	_since += delta
	_ran += delta
	_rolled += delta
	# A blow that follows on starts before the last one is quite over.
	if _queued and _swing > 0.80 and not _heavy:
		_end_swing()
	if _queued and _swing < 0.0 and _rolling <= 0.0 and _reel <= 0.0 and _work == null:
		_queued = false
		if stamina > 0.08:
			_start_swing()
	if Input.is_action_just_pressed("jump") and _rolling <= 0.0 and stamina > 0.2 and is_on_floor():
		_start_roll()
	if _swing >= 0.0:
		var pace := SWING_SPEED
		if strike == "leap":
			pace = 1.3
		# A spent arm is a slow arm.
		pace *= lerpf(0.72, 1.0, smoothstep(0.0, 0.32, stamina))
		if _swing < RAISED and _swing + delta * pace >= RAISED and strike != "leap" and Input.is_action_pressed("attack") and _charge < CHARGE + 1.2:
			# Held back, and heavier for every moment of it.
			_charge += delta
			pace = 0.0
			if _charge >= CHARGE and not _heavy:
				_heavy = true
				stamina = maxf(stamina - 0.12, 0.0)
				Sound.play("clang0", -14.0)
				shake(0.25)
		elif _charge > 0.0:
			if _heavy:
				Sound.play("grunt", -9.0)
			_charge = 0.0
		_swing += delta * pace
		rig.anim.speed_scale = pace if rig.cut == "" else 1.0
		rig.cut_t = _swing
		if not _struck and _swing >= SWING_HIT:
			_struck = true
			_land_blow()
		if _swing >= SWING_END:
			_end_swing()


func _end_swing() -> void:
	_swing = -1.0
	_since = 0.0
	_show_weapon(armed)


## Which stroke follows from what the hero was doing.
func _choose_strike() -> String:
	if mount:
		return "over"
	if _rolled < 0.4:
		_chain = 0
		return "low"
	if _ran < 0.35 and is_on_floor():
		_chain = 0
		return "leap"
	_chain = (_chain + 1) % 3 if _since < 0.5 else 0
	if _chain == 2:
		# What ends a chain is up to the weapon: a point, a beard, a broad edge.
		return "stab" if Forge.wields_sword() else "wide" if Forge.axe() == "broad" else "hook"
	return ["over", "back"][_chain]


func _start_swing() -> void:
	strike = _choose_strike()
	_swing = 0.0
	_heavy = false
	_charge = 0.0
	_struck = false
	sneaking = false
	stamina = maxf(stamina - BLOWS[strike][1] * Forge.toil(), 0.0)
	rig.cut_t = 0.0
	rig.cut = {"hook": "side", "wide": "side"}.get(strike, strike if strike in ["side", "back", "low", "stab"] else "")
	if rig.cut != "":
		rig.play("Sword_Idle")
	else:
		rig.replay("Sword_Attack", SWING_SPEED)
	Sound.play_any("swing", 2, -7.0)
	# Turn to the nearest foe in front, so blows go where the player means.
	var foe := _nearest_foe(5.5 if strike == "leap" else 3.4)
	if strike == "leap":
		if foe:
			face(foe.global_position)
		var go := -rig.global_basis.z.normalized()
		# Far enough to land in front of them, not behind.
		var pace := clampf((_gap(foe) - 1.3) / 0.32, 2.0, 9.0) if foe else 8.0
		velocity = Vector3(go.x * pace, 2.9, go.z * pace)
		Sound.play("jump", -6.0)
	if foe and not mount:
		face(foe.global_position)
		var short := _gap(foe) - 1.45
		if strike != "leap" and short > 0.1 and is_on_floor():
			# One step into the blow, so it does not fall just short.
			_step = -rig.global_basis.z.normalized() * minf(short / 0.24, 5.5)
		# Close in on a beast that is down: that is work for the knife.
		if foe is Predator and foe.broken and rig.cut == "":
			_axe.visible = false
			_sword.visible = false
			_knife.visible = true


func _start_roll() -> void:
	_cancel_work()
	_swing = -1.0
	_queued = false
	sneaking = false
	_rolling = ROLL_TIME
	_dodged = false
	stamina = maxf(stamina - 0.2, 0.0)
	var v := Vector3(velocity.x, 0, velocity.z)
	_roll_dir = v.normalized() if v.length() > 0.5 else -rig.global_basis.z.normalized()
	rig.replay("Roll", 2.3)
	Sound.play("jump", -9.0)


func _nearest_foe(reach: float) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for f: Node3D in _marks():
		var to := f.global_position - global_position
		if not f.is_alive() or _gap(f) > reach or (f is Predator and not f.angry()):
			continue
		var score := _gap(f) - to.normalized().dot(-rig.global_basis.z) * 1.2
		if score < best_score:
			best_score = score
			best = f
	return best


func _land_blow() -> void:
	var blow: Array = BLOWS[strike]
	var power: float = (Forge.strength() + Craft.edge() + Hero.might * 1.5) * Craft.arm() * Perks.damage() * blow[0] * (2.2 if _heavy else 1.0) * Wounds.force()
	if _surge > 0.0:
		power *= 1.5
		_surge = 0.0
	crushing = _heavy
	_step = Vector3.ZERO
	struck_out.emit(strike, _heavy)
	var mark: Node3D = null
	if mount:
		# One foe, on either side, and the speed of the horse behind the blow.
		mark = _nearest_foe(REACH + 0.7)
		power *= 1.0 + Vector2(velocity.x, velocity.z).length() * 0.05
	if not Sound.battle and not drill:
		for v: Node3D in get_tree().get_nodes_in_group("villager"):
			var to := (v.global_position - global_position) * Vector3(1, 0, 1)
			if v.has_method("struck_by") and v.tall_as() > 0.9 and v.awake() and to.length() < 1.5 and to.normalized().dot(-rig.global_basis.z.normalized()) > 0.6:
				v.struck_by(self)
				break
	for f: Node3D in _marks():
		var to := (f.global_position - global_position) * Vector3(1, 0, 1)
		if f == mark or (not mount and f.is_alive() and _gap(f) < REACH + Forge.reach() + (0.45 if strike == "stab" else 0.0) and to.normalized().dot(-rig.global_basis.z.normalized()) > blow[2]):
			var final: bool = f.broken
			var was: float = f.health if f is Fighter or f is Predator else 0.0
			f.hit(power, self)
			if (f is Fighter or f is Predator) and f.health < was:
				_bloody(f, final or not f.is_alive())
			if blow[3] > 0.0 and f is Fighter and f.is_alive() and not f.broken and not f.just_blocked and (f.champion == "" or f.state != Fighter.State.SWING):
				if f.state != Fighter.State.REEL or not f.winded:
					f.reel(blow[3] * (0.6 if f.champion != "" else 1.0))
				if strike == "hook":
					f.velocity += to.normalized() * -3.2
			shake(1.0 if final or _heavy else 0.5)
			if final:
				_slow(0.55, 0.25)
			else:
				# Third blow of a chain and the held one bite longest.
				_slow(0.15 if _heavy else 0.12 if strike in ["stab", "hook", "wide"] else 0.085, 0.05)


## The steel remembers, and so do hands and face when it was close.
func _bloody(f: Node3D, deep: bool) -> void:
	if not Blood.shown:
		return
	_red = minf(_red + (0.45 if deep else 0.22), 1.0)
	_smear_weapons()
	if deep:
		soil(0.25)
		if _gap(f) < 1.5 and randf() < 0.5:
			rig.stain("Head", Vector3(randf_range(-0.05, 0.05), 0.07, 0.09), 0.13)


func _smear_weapons() -> void:
	Blood.smear(_axe, _red, 0.30, 0.55)
	Blood.smear(_sword, _red, 0.12, 0.84)
	Blood.smear(_knife, _red, 0.09, 0.34)


## Holds the world for a moment so a blow has weight.
func _slow(time: float, scale: float) -> void:
	Engine.time_scale = scale
	get_tree().create_timer(time, true, false, true).timeout.connect(Engine.set_time_scale.bind(1.0))


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * Hero.shaking)


## A blow aimed at the hero.
func hit(amount: float, from: Node3D) -> void:
	if not _own_horse:
		dismount(true)
	if _fallen or not enabled:
		return
	if _rolling > 0.12:
		# Slipped away at the last moment: time stretches, breath returns.
		if _rolling > ROLL_TIME - 0.26 and not _dodged:
			_dodged = true
			stamina = minf(stamina + 0.3, 1.0)
			_slow(0.45, 0.35)
			Sound.play("jump", -4.0)
			Interactable.hud(self).toast("Kıl payı!")
		return
	var to := (from.global_position - global_position) * Vector3(1, 0, 1)
	var move: String = from.move if from is Fighter else ""
	var wall := in_wall()
	if move == "bash" and not mount and wall == 0:
		_shoved(amount, from, to)
		return
	if _guarding > 0.0 and not (move == "low" and wall == 0) and (mount or to.normalized().dot(-rig.global_basis.z.normalized()) > 0.1):
		var arrow: bool = from is Fighter and from.weapon == "bow"
		blocked += 1
		if _guarding < PARRY * Wounds.wits():
			Sound.play_any("clang", 2, -5.0)
			_glint(to)
			if not arrow:
				from.break_guard()
			_slow(0.12, 0.08)
			shake(0.6)
			return
		Sound.play("block" if _shield else "clang0", -5.0)
		_glint(to)
		velocity -= to.normalized() * clampf(amount * 0.16, 1.0, 4.5)
		if from.get("crushing") and not mount and move != "low" and wall < 2:
			# A great axe goes through wood: half the blow, and off balance.
			_reel = 0.45
			_guarding = 0.0
			rig.replay("Hit_Chest")
			rig.jolt(-to, 1.2)
			shake(1.0)
			stamina = maxf(stamina - 0.4, 0.0)
			Interactable.hud(self).toast(Fighter.FIRST_SIGHT["brute"])
			Hero.take_damage(amount * 0.5 * (0.7 if Hero.favour("thor") else 1.0))
			return
		stamina = maxf(stamina - ((0.09 if Forge.rimmed() else 0.16) * (1.0 - 0.15 * Craft.quality("shield")) if _shield else 0.28) * Wounds.burden() * (0.35 if wall > 0 else 1.0), 0.0)
		if stamina <= 0.02:
			_guard_down()
		amount *= (0.04 if Forge.rimmed() else 0.12) if _shield else 0.5
		shake(0.4)
	elif mount:
		# Each blow loosens the seat; a great one, or one too many, unhorses.
		stamina -= 0.032 * amount
		rig.jolt(-to, 1.1)
		Sound.play_any("hit", 2, -3.0)
		Sound.play("grunt", -6.0)
		shake(1.0)
		if stamina <= 0.0 or amount >= 18.0:
			stamina = 0.3
			dismount(true)
			Interactable.hud(self).toast("Attan düştün!")
	else:
		_reel = 0.35
		_swing = -1.0
		_cancel_work()
		velocity -= to.normalized() * clampf(1.5 + amount * 0.12, 2.0, 5.0)
		rig.replay("Hit_Chest")
		rig.jolt(-to, 1.1)
		Sound.play_any("hit", 2, -3.0)
		Sound.play("grunt", -6.0)
		shake(1.0)
	_maim(amount, from, move)
	if amount >= 6.0 and Blood.shown:
		Blood.of(self).burst(global_position + Vector3.UP * 1.2, -to, clampf(amount / 24.0, 0.3, 1.0))
		if Hero.health < 70.0:
			rig.stain("spine_03", Vector3(0.09, -0.02, 0.11), 0.20)
	Hero.take_damage(amount * (0.7 if Hero.favour("thor") else 1.0))


## A shield in the face: a guard does not help, room or a blow of one's own does.
func _shoved(amount: float, from: Node3D, to: Vector3) -> void:
	Sound.play("block", -2.0)
	_glint(to)
	velocity -= to.normalized() * 5.5
	stamina = maxf(stamina - (0.35 if _guarding > 0.0 else 0.2), 0.0)
	_reel = 0.55
	_swing = -1.0
	_guarding = 0.0
	_cancel_work()
	rig.replay("Hit_Chest")
	rig.jolt(-to, 1.4)
	shake(1.0)
	_teach("bash", "Kalkanla itiyor: geri çekil ya da önce vur")
	Hero.take_damage(amount)


func _guard_down() -> void:
	_reel = 0.7
	_guarding = 0.0
	rig.replay("Hit_Chest")
	shake(0.8)
	_teach("spent", "Kolun tükendi, kalkan düştü. Arada indir, soluklan")


func _teach(what: String, text: String) -> void:
	if not Hero.has("met_" + what):
		Hero.flags["met_" + what] = true
		Interactable.hud(self).toast(text)


## A blow that got through may leave more than a bruise, and where it came
## from decides where.
func _maim(amount: float, from: Node3D, move: String) -> void:
	if move == "low":
		_teach("low", "Alçaktan geldi: kalkan oraya yetişmez, yuvarlan")
	if amount < 7.0 or _unhurt > 0.0 or mount:
		return
	if randf() > 0.25 + amount * 0.018:
		return
	_unhurt = 9.0
	var place: String = {"low": "leg", "over": "head", "side": "arm", "back": "side", "stab": "side"}.get(move, ["leg", "arm"].pick_random() if from is Predator else ["arm", "side", "leg"].pick_random())
	var deep := Hero.raids > 0 and (amount >= 15.0 or Wounds.sev(place) > 0.0)
	Wounds.take(place, deep)
	Interactable.hud(self).toast("%s %s. %s" % [(Wounds.PLACES[place] as String).capitalize(), "derin yarıldı" if deep else "çizildi", Wounds.COST[place]])
	show_wounds()


var _unhurt := 0.0
## First blow out of the wall, for a moment.
var _surge := 0.0
var _walled := 0.0
var _bands: Array[String] = []


## Strips of wool where a wound has been bound.
func show_wounds() -> void:
	rig.limp = Wounds.sev("leg")
	for p: String in Hero.flags.get("wounds", {}):
		if Hero.flags["wounds"][p]["bound"] and not p in _bands:
			_bands.append(p)
			rig.bandage({"head": "Head", "leg": "thigh_r", "arm": "upperarm_r", "side": "spine_02"}[p])


# --- The wall ------------------------------------------------------------

## Long enough behind the shield for others to step up beside it.
func holds_wall() -> bool:
	return _guarding > 0.3 and _shield != null and mount == null and not _fallen


## How many stand shoulder to shoulder with the hero.
func in_wall() -> int:
	if not holds_wall():
		return 0
	return get_tree().get_nodes_in_group("norse").filter(func(n: Node) -> bool: return n is Fighter and n.ranked and n.get_meta("in_line", false)).size()


func _tend_wall(delta: float) -> void:
	_surge = maxf(_surge - delta, 0.0)
	_unhurt = maxf(_unhurt - delta, 0.0)
	var n := in_wall()
	if n > 0:
		if _walled == 0.0:
			Sound.play("block", -7.0)
			var who := get_tree().get_nodes_in_group("norse").filter(func(f: Node) -> bool: return f is Fighter and f.ranked)
			Interactable.hud(self).bark(who.pick_random(), "Skjaldborg!", 2.0)
			_teach("wall", "Kalkan duvarı: omuz omuzasınız. Bırakınca ilk vuruşun sert")
		_walled += delta
	elif _walled > 0.0:
		if _walled > 1.2 and _guarding <= 0.0 and not _fallen:
			_surge = 2.5
			Sound.play("grunt", -6.0)
		if _guarding <= 0.0:
			_walled = 0.0


func _fall() -> void:
	dismount(true)
	_fallen = true
	_cancel_work()
	_swing = -1.0
	rig.guard = 0.0
	_floor_y = global_position.y
	# The same loose fall as anyone else, away from the blow.
	var knock := velocity * Vector3(0.45, 0, 0.45)
	# While there is still a chance to rise, the body keeps some order.
	var fall: Fall = null if armed and _last_stand else rig.collapse(knock, knock.normalized() * 3.0 + Vector3.DOWN, 1.2, _ground_at)
	if fall:
		velocity = Vector3.ZERO
		fall.thud = func(at: Vector3) -> void: Sound.play_at("land", at, -5.0)
	else:
		rig.replay("Death01")
	if armed and _last_stand:
		_last_stand = false
		_rise = 0
		_rise_time = 5.0
		_slow(0.9, 0.35)
	else:
		beaten = true


## The earth, or the boards of a deck or a floor above it.
func _ground_at(at: Vector3) -> float:
	var land: float = get_node("../Terrain").get_height(at.x, at.z)
	return maxf(land, _floor_y) if _floor_y > land + 0.35 else land


## Sparks off the shield, towards whoever struck it.
func _glint(to: Vector3) -> void:
	var way := to.normalized()
	var p := Structures._particles(Vector3.UP * 1.25 + way * 0.45, 12, 0.34, 0.05, true, [Color(1, 0.9, 0.6, 1.0), Color(1, 0.6, 0.2, 0.9), Color(0.8, 0.2, 0.0, 0.0)], [1.0, 0.4])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.97
	p.direction = way + Vector3.UP * 0.5
	p.spread = 55.0
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 4.2
	p.gravity = Vector3(0, -9, 0)
	p.emitting = true
	add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## On the ground: hammer the key to get up once more.
func _struggle(delta: float) -> void:
	_rise_time -= delta
	var hud := Interactable.hud(self)
	if Input.is_action_just_pressed("jump"):
		_rise += 1
		shake(0.4)
	hud.set_struggle(_rise / 8.0, "Kalk, %s!" % Hero.hero_name)
	if _rise >= 8:
		_rise_time = 0.0
		_fallen = false
		Hero.health = 40.0
		stamina = 1.0
		_rolling = 0.12
		rig.replay("Roll", 1.6)
		Sound.play("cheer", -10.0)
		hud.set_struggle(-1.0, "")
		for f: Node3D in _foes():
			if f.is_alive() and f.global_position.distance_to(global_position) < 3.5:
				f.reel(1.1)
	elif _rise_time <= 0.0:
		hud.set_struggle(-1.0, "")
		beaten = true


func _update_camera(delta: float) -> void:
	_aim = move_toward(_aim, 1.0 if _pull >= 0.0 or (_loosed > 0.1 and not armed) else 0.0, delta * 4.5)
	if armed and _swing < 0.0 and (_axe.visible or _sword.visible) == (_aim > 0.15):
		_show_weapon(_aim <= 0.15)
	rig.aim = _aim
	rig.pull = _strength() if _pull >= 0.0 else 0.0
	rig.aim_dir = -camera.global_basis.z
	Interactable.hud(self).set_aim(_aim if _pull >= 0.0 else 0.0, _strength(), Hero.arrows)
	# Over the right shoulder while aiming.
	arm.position.x = lerpf(arm.position.x, 0.52 * _aim, 1.0 - exp(-12.0 * delta))
	pivot.global_position = pivot.global_position.lerp(global_position + Vector3.UP * (1.25 if boat or _passage == "down" else lerpf(1.6, 2.45, clampf(_vault_k, 0.0, 1.0)) if _vault else 2.45 if mount else 0.95 if _swimming or _toiling else (1.1 if sneaking or seated or _passage == "sit_in" else 1.6)), 1.0 - exp(-16.0 * delta))
	pivot.rotation = Vector3(_pitch, _yaw, 0)
	var back := minf(_zoom, 2.3) if Indoors.holds(global_position) else lerpf((minf(_zoom, 3.0) if _toiling else _zoom) + (2.2 if boat or _hull != null else 0.5 if mount else 0.0), 1.75, _aim)
	# Close behind in a doorway, so that the wall never cuts the view short.
	back = minf(back, lerpf(back, 1.5, Indoors.tightness(global_position)))
	var open := _clear_of_eaves(back)
	# In at once, out again gently.
	arm.spring_length = minf(lerpf(arm.spring_length, back, 1.0 - exp(-9.0 * delta)), open)
	if is_led() and _vault == null and _led_turn:
		_yaw = lerp_angle(_yaw, _led_yaw, 1.0 - exp(-5.0 * delta))
		_pitch = lerpf(_pitch, -0.14, 1.0 - exp(-5.0 * delta))
	_own_view = maxf(_own_view - delta, 0.0)
	if _toiling and _own_view <= 0.0:
		# Round to the side, where hands and work can be seen.
		var side := rig.global_rotation.y + 1.25 * (1.0 if angle_difference(rig.global_rotation.y, _yaw) >= 0.0 else -1.0)
		_yaw = lerp_angle(_yaw, side, 1.0 - exp(-1.8 * delta))
		_pitch = lerpf(_pitch, -0.42, 1.0 - exp(-1.8 * delta))
	var wide := 74.0 if Vector2(velocity.x, velocity.z).length() > JOG + 1.0 else 66.0
	wide = lerpf(wide, 46.0, _aim)
	camera.fov = lerpf(camera.fov, wide, 1.0 - exp(-5.0 * delta))
	# Keep the lens above the waves and the ground.
	var p := camera.global_position
	camera.global_position.y = maxf(p.y, maxf(terrain.get_height(p.x, p.z) + 0.25, 0.25))
	_clear_view()


## How far back the lens may go without ending up under somebody's roof,
## where the boards would fill the picture.
func _clear_of_eaves(back: float) -> float:
	if Indoors.holds(global_position) or Indoors.tightness(global_position) > 0.0:
		return back
	var from := pivot.global_position
	var to := from + pivot.global_basis.z * back
	for n: Node3D in get_tree().get_nodes_in_group("roof") + get_tree().get_nodes_in_group("shelter"):
		if not n.has_meta("eaves") or n.global_position.distance_to(from) > 18.0:
			continue
		var e: Vector2 = n.get_meta("eaves")
		var a := n.global_transform.affine_inverse() * from
		var b := n.global_transform.affine_inverse() * to
		if absf(a.x) < e.x and absf(a.z) < e.y:
			if n.is_in_group("shelter"):
				back = _below(a, (b - a) / maxf(back, 0.01), e, back)
			continue
		# Where the line crosses the edge of the roof, seen from above.
		var t0 := 0.0
		var t1 := 1.0
		for k: int in [0, 2]:
			var half := e.x if k == 0 else e.y
			var d := b[k] - a[k]
			if absf(d) < 0.001:
				if absf(a[k]) > half:
					t1 = -1.0
				continue
			t0 = maxf(t0, minf((-half - a[k]) / d, (half - a[k]) / d))
			t1 = minf(t1, maxf((-half - a[k]) / d, (half - a[k]) / d))
		if t0 < t1:
			back = minf(back, maxf(t0 * back, 1.5))
	return back


## Under the open roof of the smithy: as far back as the thatch lets one see.
func _below(from: Vector3, dir: Vector3, half: Vector2, back: float) -> float:
	var t := 1.4
	while t < back:
		var q := from + dir * t
		if absf(q.x) > half.x or absf(q.z) > half.y:
			break
		if q.y > 3.55 - 0.66 * absf(q.z):
			return t
		t += 0.15
	return back


## Somebody between the lens and the hero steps out of the picture.
func _clear_view() -> void:
	var eye := camera.global_position
	var to := global_position + Vector3.UP * 1.2 - eye
	var far := to.length()
	for r: CharacterRig in get_tree().get_nodes_in_group("rigs"):
		var who := r.get_parent() as Node3D
		if who == null or not (who.is_in_group("villager") or (who is Fighter and (who as Fighter).side == "norse")):
			continue
		var off := who.global_position + Vector3.UP * 1.2 - eye
		var along := off.dot(to) / far
		var aside := Vector2(off.x, off.z).length() if along < 0.0 else (off - to / far * along).length()
		var hide: bool = camera.current and ((along > -0.2 and along < far - 0.7 and aside < 0.5) or Vector2(off.x, off.z).length() < 1.6)
		if hide:
			who.set_meta("aside", Engine.get_process_frames())


func _physics_process(delta: float) -> void:
	if _passage != "":
		_tick_passage(delta)
		return
	if boat:
		_row(delta)
		return
	if mount:
		_ride(delta)
		return
	if _vault:
		_tick_vault(delta)
		return
	if _laden > 0.0:
		_carry(delta)
	if _craving != "" and enabled and is_on_floor():
		munch(Toil.morsel(_craving), _craving)
	var input := Vector2.ZERO
	if enabled and not _fallen:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.2)
		if _touch_move != Vector2.ZERO:
			input = _touch_move
	if leave_pose.is_valid() and input.length() > 0.3:
		leave_pose.call()
	if not _led.is_empty() and _led_free and input.length() > 0.4 and _led_time > 0.35:
		_led.clear()
		_gave_up = true
	if _work and input.length() > 0.3 and (_work_t > 0.1 or _grab):
		_cancel_work()
	if _work:
		input = Vector2.ZERO
	if seated:
		if input.length() > 0.4:
			get_up()
		else:
			rig.play("Sitting_Idle")
			rig.position.y = 0.0
			return
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, _yaw)
	if _reaching > 0.0:
		dir = Vector3.ZERO
	if not _led.is_empty():
		dir = _follow_lead(delta)

	var on_dock := is_on_floor() and global_position.y > 0.3
	var was_swimming := _swimming
	_swimming = terrain.get_height(global_position.x, global_position.z) < -SWIM_DEPTH and global_position.y < FLOAT_Y + 0.35 and not on_dock

	if _swimming and not was_swimming:
		Sound.play("splash", -5.0)

	var sprinting := enabled and Input.is_action_pressed("sprint") and dir != Vector3.ZERO and not _exhausted and not _swimming and _guarding <= 0.0 and _swing < 0.0 and _pull < 0.0
	if sprinting or _swimming:
		sneaking = false
	if sprinting:
		_ran = 0.0
	stamina = clampf(stamina + delta * (-0.16 / (1 + Perks.tools["boots"]) if sprinting else (0.05 if _guarding > 0.0 else 0.24 * Wounds.breath() * (1.35 if Kitchen.fed("porridge") else 1.0))), 0.0, 1.0)
	if stamina <= 0.0:
		_exhausted = true
	elif stamina > 0.3:
		_exhausted = false

	var speed := (SWIM if _swimming else (SPRINT if sprinting else (SNEAK if sneaking else JOG))) * Perks.speed() * Wounds.speed()
	rig.puff = move_toward(rig.puff, clampf((0.28 - stamina) * 3.0, 0.0, 0.8) if armed or _exhausted else 0.0, delta * 2.0)
	if not _led.is_empty():
		speed = LED_WALK
	if _guarding > 0.0:
		speed = GUARD_WALK
	if _pull >= 0.0:
		speed = minf(speed, 1.3)
	if _swing >= 0.0:
		speed *= 0.3
		if strike == "leap" and not is_on_floor():
			dir = Vector3(velocity.x, 0, velocity.z).normalized()
			speed = Vector2(velocity.x, velocity.z).length()
		elif _step != Vector3.ZERO and _swing < SWING_HIT:
			dir = _step.normalized()
			speed = _step.length()
	else:
		_step = Vector3.ZERO
	if _reel > 0.0:
		speed = 0.0
	if _rolling > 0.12:
		dir = _roll_dir
		speed = ROLL_SPEED
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(dir * speed, ACCEL * delta * (1.0 if is_on_floor() or _swimming else 0.35))
	velocity.x = flat.x
	velocity.z = flat.z
	if _swimming:
		velocity.y = (FLOAT_Y - global_position.y) * 5.0
	else:
		velocity.y -= GRAVITY * delta
		if enabled and not armed and not _work and _pull < 0.0 and is_on_floor() and _coil <= 0.0 and Input.is_action_just_pressed("jump"):
			# Knees first, then up.
			_coil = COIL
			rig.press(0.16)
		if _coil > 0.0:
			_coil -= delta
			if _coil <= 0.0 and is_on_floor():
				velocity.y = JUMP
				Sound.play("jump", -8.0)
	var was_air := not is_on_floor()
	var fall := velocity.y
	move_and_slide()
	if was_air and is_on_floor() and fall < -4.0:
		_landed = 0.18
		rig.press(clampf(-fall * 0.026, 0.08, 0.26))
		Sound.play("land", -5.0)
	_footsteps(delta)

	# Invisible edge of the world, and a safety net under it.
	var r := Vector2(global_position.x, global_position.z)
	if Terrain.edge(r, _limit) != r:
		r = Terrain.edge(r, _limit)
		global_position.x = r.x
		global_position.z = r.y
	if arena.z > 0.0:
		var c := Vector2(arena.x, arena.y)
		r = c + (Vector2(global_position.x, global_position.z) - c).limit_length(arena.z)
		global_position.x = r.x
		global_position.z = r.y
	var ground: float = terrain.get_height(global_position.x, global_position.z)
	if global_position.y < ground - 0.5:
		global_position.y = ground + 0.3
		velocity.y = 0.0

	var foe := _nearest_foe(13.0) if _guarding > 0.0 else null
	if foe:
		face(foe.global_position)
	elif _aim > 0.3:
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, _yaw, 1.0 - exp(-14.0 * delta))
	elif flat.length() > 0.4 and _swing < 0.0:
		rig.global_rotation.y = lerp_angle(rig.global_rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-12.0 * delta))
	_animate(Vector2(get_real_velocity().x, get_real_velocity().z).length(), delta)


## Strokes while swimming; on land the feet themselves make the sound.
func _footsteps(delta: float) -> void:
	var speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if speed < 0.6 or not _swimming:
		_stride = 0.7
		return
	_stride += speed * delta
	if _stride > 2.0:
		_stride = 0.0
		Sound.play_any("swim", 3, -7.0)


func _on_step(at: Vector3, _left: bool) -> void:
	var speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if speed < 0.6 or sneaking or not is_on_floor() or _rolling > 0.0:
		return
	Sound.step(Vector3(at.x, global_position.y, at.z), terrain, -6.0 if speed > 2.4 else -11.0)


## Looks at whoever is close, or at the foe.
func _watch_people() -> void:
	var best := 3.6
	rig.gaze = Vector3.INF
	var foe := _nearest_foe(7.0) if armed else null
	if foe:
		rig.gaze = foe.global_position + Vector3.UP * (foe.chest if foe is Predator else 1.5)
		return
	for v: Node3D in get_tree().get_nodes_in_group("villager"):
		var d := v.global_position.distance_to(global_position)
		if d < best:
			best = d
			rig.gaze = v.global_position + Vector3.UP * v.get_meta("tall", 1.6)


func _animate(speed: float, delta: float) -> void:
	_landed = maxf(_landed - delta, 0.0)
	rig.grounded = is_on_floor() and not _swimming and not _fallen
	_watch_people()
	# The swim clips pivot at the hips instead of the feet.
	rig.position.y = lerpf(rig.position.y, 0.84 if _swimming else 0.0, 1.0 - exp(-10.0 * delta))
	if _work or _fallen or _swing >= 0.0 or _rolling > 0.0 or _reel > 0.0 or _reaching > 0.0:
		return
	if _swimming:
		rig.play("Swim_Fwd" if speed > 0.4 else "Swim_Idle")
	elif not is_on_floor():
		rig.play("Jump")
	elif _landed > 0.0 and speed < 1.0:
		rig.play("Jump_Land", 1.5)
	elif sneaking:
		if speed > 0.3:
			rig.travel("Crouch_Fwd", speed)
		else:
			rig.play("Crouch_Idle")
	elif speed > JOG + 0.8:
		rig.travel("Sprint", speed)
	elif speed > 2.4:
		rig.travel("Jog_Fwd", speed)
	elif speed > 0.3:
		rig.travel("Walk", speed)
	elif pose != "":
		rig.play(pose)
	elif armed and (_guarding > 0.0 or _nearest_foe(9.0)):
		rig.play("Sword_Idle")
	else:
		rig.play("Idle")
