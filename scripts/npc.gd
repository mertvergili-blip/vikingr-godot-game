extends Interactable

## Villager: wanders inside a day or night zone and talks through the HUD.

@export var npc_name := "NPC"
@export var npc_title := ""
@export var dialogue_lines: Array[String] = ["Selam, gezgin."]
@export var terrain_path: NodePath
@export var day_zone := Vector3(0, 0, 3)
@export var night_zone := Vector3(0, 0, 2)
@export var walk_speed := 1.25
@export var outfit: Dictionary = {}
@export var build := Vector3.ONE

## How each of them stands when there is nothing to do.
const BEARING := {"Halvard": "back", "Bjorn": "folded", "Audur": "front", "Freydis": "hips", "Steinar": "belt", "Torstein": "back", "Ragnhild": "front",
	"Gunnar": "belt", "Sigrid": "hips", "Kenneth": "front", "Toke": "folded", "Dalla": "front", "Ulf": "hips"}

var _terrain: Node
var _target := Vector2.ZERO
var _rest := 0.0
var _talking := false
var _line := 0
var _listener: Node3D
var _rig := CharacterRig.new()
## Evening place at the fire as (x, z, yaw); unset for loners.
@export var seat := Vector3.ZERO
## How long they have been sitting.
var _sat := 0.0
var _bark_wait := 2.0
## While set, stands still and watches this spot (x, z).
var watching := Vector2.INF
## Arm up while watching.
var cheering := false
var _route := Paths.Route.new()
## Place in the children's row as (x, z, yaw), and whether they stand there.
var _station := Vector3.ZERO
var at_station := false
var _toy: Node3D
## Strokes still to be copied as [kind, seconds to wait].
var _blows: Array = []
var _blow := -1.0


func _ready() -> void:
	add_to_group("villager")
	_terrain = get_node(terrain_path)
	add_range(0.5)
	add_child(_rig)
	_dress()
	Folk.aged.connect(_dress)
	var body := AnimatableBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	body.add_child(cs)
	body.sync_to_physics = false
	# Solid to people, invisible to the camera arm.
	body.collision_layer = 2
	add_child(body)
	prompt_text = "%s ile konuş" % npc_name
	_pick_target()
	position = Vector3(_target.x, 0, _target.y)
	_rest = randf_range(0.0, 4.0)


## Years show: hair greys, children grow.
func _dress() -> void:
	var who := String(name)
	var look := outfit.duplicate()
	var tall := 1.0
	if Folk.PEOPLE.has(who):
		look["hair"] = Folk.greyed(outfit["hair"], Folk.age(who))
		tall = Folk.growth(Folk.age(who))
		look["years"] = Folk.age(who) / 5 * 5
		look["child"] = Folk.age(who) < 16
		if Folk.PEOPLE[who]["age"] < 18 and Folk.age(who) >= 19 and not outfit.get("long_hair", false):
			look["beard"] = 0.5
	_rig.setup(look)
	# Free people do not go unarmed.
	match str(name):
		"Gunnar": _rig.wear_spear()
		"Bjorn", "Steinar", "Halvard": _rig.wear_sword()
	if not look.get("child", false):
		_rig.wear_seax()
	_rig.bearing = BEARING.get(String(name), "")
	_rig.bend = clampf((float(look.get("years", 30)) - 50.0) / 16.0, 0.0, 1.0) * (0.55 if str(name) == "Halvard" else 1.0)
	set_meta("tall", 1.62 * tall)
	# A child is slight as well as short.
	var slim := lerpf(0.84, 1.0, clampf((tall - 0.72) / 0.28, 0.0, 1.0))
	_rig.scale = build * tall * Vector3(slim, 1.0, slim)


func _pick_target() -> void:
	# Zones are (x, z, radius).
	var zone := night_zone if GameClock.get_period() == "night" else day_zone
	var job: Array = Trades.of(String(name))
	if not job.is_empty() and working_hours():
		# A breath of air, not far from the work.
		zone = Vector3(job[0]["stand"].x, job[0]["stand"].y, 3.2)
	_target = Vector2(zone.x, zone.y) + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * zone.z
	if Paths.current and Paths.current.ready_to_use and not Paths.current.is_free(_target):
		_rest = 0.2
		_target = Vector2(position.x, position.z)


## Time saved up since the last turn, and frames gone by.
var _owed := 0.0
var _skips := randi() % 6


func _process(delta: float) -> void:
	_owed += delta
	_skips += 1
	if _skips < Heed.every(global_position, get_viewport().get_camera_3d()) and not _talking:
		return
	delta = minf(_owed, 0.4)
	_owed = 0.0
	var gap := _skips
	_skips = 0
	if _busy and Engine.get_process_frames() - _plied > gap + 1:
		_down_tools()
	_rig.hail = move_toward(_rig.hail, 1.0 if cheering else 0.0, delta * 2.6)
	if _night == Night.OUT or _night == Night.KNOCK:
		position.y = _terrain.get_height(position.x, position.z)
	_show()
	if _night != Night.OUT and (watching.is_finite() or not _indoors()):
		_up_and_out()
	_notice_hero(delta)
	if watching.is_finite():
		_turn(watching - Vector2(position.x, position.z), delta)
		_rig.play("Idle")
		return
	if _keep_house(delta):
		return
	_maybe_bark(delta)
	if _talking:
		var to := _listener.global_position - global_position
		if _seated:
			_rig.play("Sitting_Talking")
		else:
			_turn(Vector2(to.x, to.z), delta)
			_rig.play("Idle_Talking")
		if to.length() > 5.0:
			_end_talk()
		return
	if Folk.is_ill(String(name)):
		_rig.play("Crouch_Idle")
		return
	if _station != Vector3.ZERO:
		_practise(delta)
		return
	if _shy(delta) or _company(delta):
		return
	if seat != Vector3.ZERO and evening():
		_go_sit(delta)
		return
	if _sat > 0.0:
		# Up from the log before walking off.
		_sat = minf(_sat, 0.7) - delta
		_rig.play("Sitting_Exit", 1.5)
		return
	if _work(delta) or _romp(delta):
		return
	var to_target := _target - Vector2(position.x, position.z)
	if _rest > 0.0:
		_rest -= delta
		_rig.play("Idle")
		if _rest <= 0.0:
			_pick_target()
	elif to_target.length() > 0.2:
		var d := _stride(_target, walk_speed * delta)
		_turn(d, delta)
		_rig.travel("Walk", walk_speed)
	else:
		_rest = randf_range(3.0, 9.0)


# --- the day's work -------------------------------------------------------

## Which step of their trade they are at, and the strokes done in it.
var _duty := 0
var _strokes := 0
var _stroke_t := 0.0
var _busy := false
var _seated := false
var _plied := 0
## Seconds off before the next round, and a breath between strokes.
var _break := randf_range(0.0, 4.0)
var _breath := 0.0


static func working_hours() -> bool:
	return GameClock.time_of_day > 0.265 and GameClock.time_of_day < 0.755


func _down_tools() -> void:
	_busy = false
	_seated = false
	_rig.labour("")
	_rig.shoulder(null)


## Goes to work, step by step; true while it has the say.
func _work(delta: float) -> bool:
	var job: Array = Trades.of(String(name))
	if job.is_empty() or not working_hours():
		_seated = false
		return false
	if _break > 0.0:
		_break -= delta
		_seated = false
		return false
	_plied = Engine.get_process_frames()
	var step: Dictionary = job[_duty % job.size()]
	var way: Dictionary = Toil.KINDS[step["do"]]
	var stand: Vector3 = step["stand"]
	var to := Vector2(stand.x, stand.y) - Vector2(position.x, position.z)
	if to.length() > (0.3 if _rig.toil == step["do"] else 0.06):
		_seated = false
		if _rig.toil != "":
			_rig.labour("")
		if step.has("load") and not _rig.burdened() and _strokes == 0:
			_busy = true
			_rig.shoulder(Toil.bundle())
		var pace := walk_speed * 1.05
		if to.length() > 0.6:
			_turn(_stride(Vector2(stand.x, stand.y), pace * delta), delta)
		else:
			# The last steps are sideways and back, facing the work already.
			position.x += to.normalized().x * minf(pace * 0.8 * delta, to.length())
			position.z += to.normalized().y * minf(pace * 0.8 * delta, to.length())
			rotation.y = lerp_angle(rotation.y, stand.z, 1.0 - exp(-7.0 * delta))
		_rig.travel("Walk", pace)
		return true
	rotation.y = lerp_angle(rotation.y, stand.z, 1.0 - exp(-7.0 * delta))
	if absf(angle_difference(rotation.y, stand.z)) > 0.12:
		_rig.play("Idle")
		return true
	_rig.toil_at = step["spot"]
	if _rig.toil != step["do"]:
		_busy = true
		_stroke_t = 0.0
		_rig.shoulder(null)
		_rig.labour(step["do"], step["tool"].call() if step.has("tool") else null, step["aid"].call() if step.has("aid") else null)
	_seated = way["clip"] == "Sitting_Idle"
	_rig.play(way["clip"])
	if _breath > 0.0:
		_breath -= delta
		_rig.toil_t = 0.0
		return true
	var before := _stroke_t
	_stroke_t += delta / way["time"]
	_rig.toil_t = minf(_stroke_t, 1.0)
	if step.has("tick"):
		step["tick"].call(_rig.toil_t)
	if before < way["hit"] and _stroke_t >= way["hit"]:
		if step.has("hit"):
			step["hit"].call()
		if step.has("sound"):
			_sound_of(step)
	if _stroke_t < 1.0:
		return true
	_stroke_t = 0.0
	_strokes += 1
	if _strokes < step["n"]:
		if step.has("round"):
			step["round"].call()
		# Nobody works like a clock.
		_breath = randf_range(0.0, 0.25) if randf() < 0.8 else randf_range(0.8, 1.8)
		return true
	_strokes = 0
	_duty += 1
	if step.has("round"):
		step["round"].call()
	if _duty % job.size() == 0 and _duty >= job.size() * 2:
		_duty = 0
		_break = randf_range(14.0, 30.0)
		_pick_target()
	return true


# --- children ------------------------------------------------------------

const YOUNG := ["Ulf", "Tove", "Leif"]
const ROUND := 5.0
static var _way_round := 1.0


func _playing() -> bool:
	return visible and not _talking and _station == Vector3.ZERO and not watching.is_finite() and tall_as() < 0.95 and not Folk.is_ill(String(name))


## Tag around the fire: whoever is first runs, the others are after them; then
## all stop for breath and it goes the other way.
func _romp(delta: float) -> bool:
	if not String(name) in YOUNG or not working_hours():
		return false
	var band: Array = YOUNG.map(func(n: String) -> Node: return get_node_or_null("../" + n)).filter(func(n: Node) -> bool: return n != null and n._playing())
	if band.size() < 2 or not self in band:
		return false
	# Half a minute of running, then a rest, the same for all of them.
	var beat := fmod(Time.get_ticks_msec() * 0.001, 44.0)
	var place := band.find(self)
	var here := Vector2(position.x, position.z)
	if beat > 26.0 and here.length() < 8.0:
		if place == 0 and beat > 43.0:
			_way_round = -1.0 if int(Time.get_ticks_msec() * 0.001 / 44.0) % 2 else 1.0
		var mate: Node3D = band[(place + 1) % band.size()]
		_turn(Vector2(mate.position.x, mate.position.z) - here, delta)
		_rig.play("Idle_Talking" if place % 2 == int(beat / 3.0) % 2 else "Idle")
		return true
	var turn := here.angle()
	var ahead := 0.45
	var pace := 3.1
	if place > 0:
		var gap: float = wrapf((Vector2(band[place - 1].position.x, band[place - 1].position.z).angle() - turn) * _way_round, 0.0, TAU) * ROUND
		pace = clampf(1.2 + gap * 0.9, 0.0, 3.5) if gap < ROUND * PI else 3.1
		if gap < 1.0 or gap > ROUND * TAU - 1.0:
			pace = 1.6
	var goal := Vector2.from_angle(turn + _way_round * ahead) * (ROUND + 0.5 * sin(beat * 0.7 + place * 2.0))
	_turn(_stride(goal, pace * delta), delta)
	_rig.travel("Jog_Fwd" if pace > 2.2 else "Walk", pace)
	return true


func _sound_of(step: Dictionary) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 40.0:
		return
	var what: String = step["sound"][0]
	var many: int = {"chop": 3, "step_wood": 4}.get(what, 0)
	Sound.play_at(what + (str(randi() % many) if many else ""), step["spot"], step["sound"][1])


## Called over and over while lessons last; ZERO sends them off to play.
func attend(at: Vector3) -> void:
	if at == _station:
		return
	_station = at
	at_station = false
	_blows.clear()
	_blow = -1.0
	_rig.cut = ""
	if at != Vector3.ZERO and not is_instance_valid(_toy):
		_toy = CharacterRig.make_toy_sword()
		_rig.hold("hand_r", _toy)
	if is_instance_valid(_toy):
		_toy.visible = at != Vector3.ZERO
	if at == Vector3.ZERO:
		_pick_target()


func copy_blow(kind: String, wait: float) -> void:
	if at_station and _blows.size() < 2:
		_blows.append([kind, wait])


func _practise(delta: float) -> void:
	var to := Vector2(_station.x, _station.y) - Vector2(position.x, position.z)
	if to.length() > (0.9 if at_station else 0.12):
		at_station = false
		var pace := maxf(walk_speed, 1.7)
		_turn(_stride(Vector2(_station.x, _station.y), minf(pace * delta, to.length())), delta)
		_rig.travel("Walk", pace)
		return
	if not at_station:
		at_station = true
		_rest = randf_range(1.0, 4.0)
	rotation.y = lerp_angle(rotation.y, _station.z, 1.0 - exp(-6.0 * delta))
	if _blow >= 0.0:
		_blow += delta * 0.9
		_rig.cut_t = _blow
		if _blow > 1.05:
			_blow = -1.0
			_rig.cut = ""
		return
	_rig.play("Sword_Idle")
	# Left alone they wave their swords about now and then.
	_rest -= delta
	if _rest <= 0.0:
		_rest = randf_range(3.5, 8.0)
		copy_blow(["over", "side", "back"].pick_random(), 0.0)
	if _blows.is_empty():
		return
	_blows[0][1] -= delta
	if _blows[0][1] > 0.0:
		return
	var kind: String = _blows.pop_front()[0]
	_blow = 0.0
	_rig.cut_t = 0.0
	_rig.cut = kind if kind in ["side", "back", "low"] else ""
	if _rig.cut == "":
		_rig.replay("Sword_Attack", 0.9)


## One step towards a place, around walls and past other people.
func _stride(to: Vector2, step: float) -> Vector2:
	var here := Vector2(position.x, position.z)
	var d := (_route.aim(here, to) - here).normalized()
	var plain := d
	var people := get_tree().get_nodes_in_group("villager")
	people.append_array(get_tree().get_nodes_in_group("player"))
	for o: Node3D in people:
		var away := here - Vector2(o.global_position.x, o.global_position.z)
		# Step to the right of whoever is in front.
		if o != self and away.length() < 1.1 and away.dot(d) < 0.0 and here.distance_to(to) > 1.2:
			d = (d + Vector2(-d.y, d.x) * 1.3 * (1.1 - away.length()) / 0.5).normalized()
	# Never sidestep into a wall or a crate.
	if d != plain and Paths.current and Paths.current.ready_to_use and not Paths.current.is_free(here + d * 0.3):
		d = plain
	position.x += d.x * step
	position.z += d.y * step
	return d


## Eyes follow the hero nearby; friends smile.
func _notice_hero(delta: float) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var near: bool = hero != null and hero.global_position.distance_to(global_position) < 4.5
	if _rig.asleep:
		near = false
	_air_left = maxf(_air_left - delta, 0.0)
	_fright = maxf(_fright - delta, 0.0)
	_wave = maxf(_wave - delta, 0.0)
	if _wave > 0.0 and not cheering:
		_rig.hail = minf(_wave * 3.0, 0.62)
	_rig.gaze = hero.global_position + Vector3.UP * 1.62 if near else Vector3.INF
	_rig.talking = _talking or (_speaking and _air_left > 0.0)
	_rig.smile = clampf(Folk.bond(String(name)) / 40.0, -0.4, 0.8) if near and Folk.PEOPLE.has(String(name)) else 0.0
	_rig.brow = 0.0
	if _air_left > 0.0:
		_rig.smile = _air.x
		_rig.brow = _air.y
	if arrived and is_instance_valid(mate):
		_rig.gaze = mate.global_position + Vector3.UP * float(mate.get_meta("tall", 1.62))
	if _fright > 0.0 and hero:
		_rig.gaze = hero.global_position + Vector3.UP * 1.3
		_rig.brow = -0.9 if stout() else 1.0
		_rig.smile = -0.7


# --- company and manners --------------------------------------------------

## The one they are with, and whether they stand together.
var mate: Node3D
var arrived := false
## The day they last greeted the hero, and what they have seen on them.
var greeted := -1
var saw: Dictionary = {}
var _gap := 1.2
var _hosting := false
var _speaking := false
var _air := Vector2.ZERO
var _air_left := 0.0
var _fright := 0.0
var _wave := 0.0


func awake() -> bool:
	return not _rig.asleep and _rig.visible and not Folk.is_ill(String(name))


## Those who do not step back from drawn steel.
func stout() -> bool:
	return String(name) in ["Bjorn", "Steinar", "Halvard", "Gunnar", "Freydis"]


func at_leisure() -> bool:
	return awake() and _night == Night.OUT and not _talking and mate == null and _station == Vector3.ZERO and not watching.is_finite() and _fright <= 0.0 and _sat <= 0.0 and not (seat != Vector3.ZERO and evening()) and not _abed_by_now() and is_processing()


func visit(who: Node3D, gap: float) -> void:
	_down_tools()
	mate = who
	_gap = gap
	arrived = false
	_hosting = false


func still_with(who: Node3D) -> bool:
	return mate == who and awake() and not _talking and _fright <= 0.0


func can_host(who: Node3D) -> bool:
	return (mate == null or mate == who) and awake() and not _talking and _night == Night.OUT and _station == Vector3.ZERO and not watching.is_finite() and _fright <= 0.0


## Lays the work aside for whoever has come.
func host(who: Node3D) -> void:
	if mate == who:
		return
	_down_tools()
	mate = who
	arrived = true
	_hosting = true


func leave() -> void:
	mate = null
	arrived = false
	_hosting = false
	_speaking = false
	_rest = minf(_rest, 1.0)


func nod() -> void:
	_rig.nod()


## A hand up for friends, a nod for the rest.
func salute(dear: bool) -> void:
	if dear and not _busy and not _seated and _rig.toil == "":
		_wave = 1.3
	else:
		_rig.nod()


## The face that goes with what is being said.
func air(speaks: bool, smile: float, brow: float, time := 3.5) -> void:
	_speaking = speaks
	_air = Vector2(smile, brow)
	_air_left = time


func _company(delta: float) -> bool:
	if not is_instance_valid(mate):
		return false
	var to := Vector2(mate.position.x - position.x, mate.position.z - position.z)
	if not _hosting and not arrived:
		if to.length() > _gap:
			# Keeps up with whoever they walk with.
			var pace := walk_speed * 1.1 if to.length() < 3.2 or not mate.is_in_group("player") else 3.8
			_turn(_stride(Vector2(mate.position.x, mate.position.z), pace * delta), delta)
			_rig.travel("Walk" if pace < 2.4 else "Jog_Fwd", pace)
			return true
		arrived = true
	_turn(to, delta)
	_rig.play("Idle_Talking" if _speaking and _air_left > 0.0 else "Idle")
	return true


## Saw something that should not have happened.
func shocked(_hero: Node3D) -> void:
	_fright = 4.5


## The hero's blade came down on a neighbour. Nobody dies of it here, but
## nobody forgets it either.
func struck_by(hero: Node3D) -> void:
	var along := (global_position - hero.global_position) * Vector3(1, 0, 1)
	_rig.jolt(along.normalized(), 1.3)
	Sound.say(String(name), "alarm", global_position + Vector3.UP * 1.6, 0.0)
	var again := _fright > 2.0
	_fright = 7.0
	if not again:
		Crime.commit(hero, "struck", String(name), 12, self)


## Children run from blood and bare steel; grown people who are not fighters
## take a few steps back. True while it has the say.
func _shy(delta: float) -> bool:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero == null or _night != Night.OUT:
		return false
	var away := Vector2(position.x - hero.global_position.x, position.z - hero.global_position.z)
	var child := tall_as() < 0.9
	var steel: bool = hero.armed and not Sound.battle and not hero.drill
	if child and away.length() < 6.0 and (steel or hero.bloody()):
		_fright = maxf(_fright, 2.2)
	elif steel and away.length() < 2.6 and not stout():
		_fright = maxf(_fright, 0.8)
	if _fright <= 0.0:
		return false
	if _busy:
		_down_tools()
	var keep := 11.0 if child else 4.2
	if away.length() > keep or (stout() and away.length() > 1.5):
		_turn(-away, delta)
		_rig.play("Idle")
		return true
	var d := away.normalized() if away.length() > 0.1 else Vector2(0, 1)
	var pace := 3.2 if child else 1.1
	var here := Vector2(position.x, position.z)
	for off: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var way := d.rotated(off)
		if Paths.current == null or not Paths.current.ready_to_use or Paths.current.is_free(here + way * 0.7):
			position.x += way.x * pace * delta
			position.z += way.y * pace * delta
			_turn(way if child else -away, delta)
			_rig.travel("Jog_Fwd" if child else "Walk", pace)
			return true
	_turn(-away, delta)
	_rig.play("Idle")
	return true


# --- home for the night ---------------------------------------------------

enum Night {OUT, KNOCK, ENTER, ABED, LEAVE}

var _night := Night.OUT
var _house: Dwelling
var _holding := false
var _hail := 0.0
var _cover: MeshInstance3D


func can_interact() -> bool:
	return _rig.visible


## Hidden behind a shut door, or stepped out of the hero's picture.
func _show() -> void:
	var on: bool = _talking or Engine.get_process_frames() - int(get_meta("aside", -99)) > 8
	if on and _night != Night.OUT and _house.is_shut() and _in_room():
		var cam := get_viewport().get_camera_3d()
		on = cam != null and _house.holds(cam.global_position)
	_rig.visible = on
	if _cover:
		_cover.visible = on and _rig.asleep


func _in_room() -> bool:
	return _house.holds(global_position)


## Still in the house or at its door, and not carried off by something else.
func _indoors() -> bool:
	if not is_instance_valid(_house):
		return false
	var p := _house.to_local(global_position)
	return absf(p.x) < _house.room.half.x + 0.3 and absf(p.z) < _house.room.out.y + 2.4


func _up_and_out() -> void:
	_night = Night.OUT
	_hold_door(false)
	_lie(false)
	_pick_target()


func _hold_door(on: bool) -> void:
	if on == _holding:
		return
	_holding = on
	if is_instance_valid(_house):
		_house.guests += 1 if on else -1
		if on:
			_house.swing(true)


## The sick stay in; children go first. A mother whose son is missing waits up.
func _abed_by_now() -> bool:
	var who := String(name)
	if Folk.is_ill(who):
		return true
	var t := GameClock.time_of_day
	if t > 0.245 and t < (0.83 if tall_as() < 0.9 else 0.96):
		return false
	return not (who == "Ragnhild" and Story.pending(who) == "ragnhild_ulf") and not (who == "Ragnhild" and Hero.has("ulf_lost") and not Hero.has("ulf_home"))


func tall_as() -> float:
	return float(get_meta("tall", 1.62)) / 1.62


## Goes in, lies down, gets up and comes out. True while it has the say.
func _keep_house(delta: float) -> bool:
	if _night == Night.OUT:
		# Brought back to the bed they were fetched from, and it is day.
		if is_instance_valid(_house) and _house.holds(global_position) and not _abed_by_now() and not watching.is_finite():
			global_position = _house.to_global(Vector3(0, 0, _house.room.half.y - 1.2))
			_night = Night.LEAVE
			return true
		if _talking or not visible or _station != Vector3.ZERO or not Homes.BEDS.has(String(name)) or not _abed_by_now():
			return false
		if not is_instance_valid(_house):
			_house = get_tree().get_first_node_in_group("home_" + String(Homes.BEDS[String(name)][0]))
			if _house == null:
				return false
		_sat = 0.0
		var step := _house.to_global(Vector3(0, 0, _house.room.out.y + 1.75))
		var hero: Node3D = get_tree().get_first_node_in_group("player")
		var here := Vector2(position.x, position.z)
		var unseen: bool = hero == null or Indoors.sealed(hero.global_position) or (hero.global_position.distance_to(global_position) > 40.0 and hero.global_position.distance_to(step) > 40.0)
		if _house.holds(global_position) or (unseen and not _house.holds(hero.global_position)):
			_night = Night.ABED
			_lie(true)
			return true
		var to := Vector2(step.x, step.z)
		if here.distance_to(to) > 0.35:
			var d := _stride(to, minf(walk_speed * 1.2 * delta, here.distance_to(to)))
			_turn(d, delta)
			_rig.travel("Walk", walk_speed * 1.2)
			return true
		_night = Night.KNOCK
	match _night:
		Night.KNOCK:
			_hold_door(true)
			_rig.play("Idle")
			rotation.y = lerp_angle(rotation.y, _house.global_rotation.y, 1.0 - exp(-7.0 * delta))
			if _house.open >= 0.95:
				_night = Night.ENTER
				_hail = 0.0
		Night.ENTER:
			if _cross(Vector3(0, 0, _house.room.half.y - 1.5), delta):
				_hold_door(false)
				_rig.play("Idle")
				_hail += delta
				# To bed once the door has shut behind them, or after a while
				# at the fire when there is company.
				var cam := get_viewport().get_camera_3d()
				if (_house.is_shut() and not _house.holds(cam.global_position)) or _hail > 4.0:
					_night = Night.ABED
					_lie(true)
		Night.ABED:
			if _talking and not Folk.is_ill(String(name)):
				_lie(false)
				var bed: Vector2 = Homes.BEDS[String(name)][1]
				global_position = _house.to_global(Vector3(0.95 if bed.x > 0.5 else -0.95, 0, -1.35))
				var at := _listener.global_position - global_position
				_turn(Vector2(at.x, at.z), delta)
				_rig.play("Idle_Talking")
				if at.length() > 5.0:
					_end_talk()
				return true
			if not _rig.asleep:
				_lie(true)
			if not _talking and not _abed_by_now():
				_lie(false)
				global_position = _house.to_global(Vector3(0, 0, _house.room.half.y - 1.2))
				_night = Night.LEAVE
		Night.LEAVE:
			_hold_door(true)
			if _house.open < 0.95:
				_rig.play("Idle")
				rotation.y = _house.global_rotation.y + PI
			elif _cross(Vector3(0, 0, _house.room.out.y + 1.75), delta):
				_up_and_out()
	return true


## Straight across the floor or over the doorstep; true once there.
func _cross(spot: Vector3, delta: float) -> bool:
	var goal := _house.to_global(spot)
	var to := Vector2(goal.x - global_position.x, goal.z - global_position.z)
	var step := walk_speed * 1.1 * delta
	if to.length() > 0.08:
		var d := to.normalized()
		global_position.x += d.x * minf(step, to.length())
		global_position.z += d.y * minf(step, to.length())
		_turn(d, delta)
		_rig.travel("Walk", walk_speed * 1.1)
	# The floor of the house, its doorstep, then the ground.
	var p := _house.to_local(global_position)
	var ground: float = _terrain.get_height(global_position.x, global_position.z)
	global_position.y = lerpf(_house.global_position.y, ground, clampf((p.z - _house.room.out.y) / 1.5, 0.0, 1.0))
	return to.length() <= 0.08


## On the back, head by the headboard, or on the feet again.
func _lie(down: bool) -> void:
	_rig.asleep = down
	_rig.grounded = not down
	_rig.position = Vector3.ZERO
	_rig.rotation = Vector3.ZERO
	remove_meta("head")
	if _cover:
		_cover.visible = false
	if not down:
		return
	var bed: Vector2 = Homes.BEDS[String(name)][1]
	# The head on the pillow, whatever the height: both lie at the same line.
	var tall := _rig.scale.y
	global_position = _house.to_global(Vector3(bed.x, 0, -3.42 + 1.53 * tall + (float(Homes.BEDS[String(name)][2]) if Homes.BEDS[String(name)].size() > 2 else 0.0)))
	global_rotation.y = _house.global_rotation.y + PI
	_rig.rotation.x = PI * 0.5
	# The hero's bed is a taller one.
	var lift := 0.15 if Homes.BEDS[String(name)][0] == "Hero" else 0.0
	_rig.position.y = 0.67 + lift
	if _cover == null:
		_cover = _make_cover(tall)
		add_child(_cover)
	_cover.position.y = 0.66 + lift * 0.6
	_cover.visible = true
	set_meta("head", 0.75)
	_rig.play("Idle", 0.5)


## A fur drawn up to the chest.
func _make_cover(tall: float) -> MeshInstance3D:
	var body := CapsuleMesh.new()
	body.radius = 0.5
	body.height = 2.6
	body.radial_segments = 20
	body.rings = 6
	var mi := Mats.instance(body, false)
	mi.material_override = Mats.textured("fur", Homes.LOOK[String(Homes.BEDS[String(name)][0])][1])
	mi.rotation.x = PI * 0.5
	mi.scale = Vector3(0.80, 0.66 * tall, 0.66)
	# Our own front looks to the foot of the bed.
	mi.position = Vector3(0, 0.66, 0.49 * tall)
	return mi


static func evening() -> bool:
	return GameClock.time_of_day > 0.77 and GameClock.time_of_day < 0.96


func _go_sit(delta: float) -> void:
	var to := Vector2(seat.x, seat.y) - Vector2(position.x, position.z)
	if to.length() > 0.12:
		_sat = 0.0
		var d := _stride(Vector2(seat.x, seat.y), minf(walk_speed * 1.3 * delta, to.length()))
		_turn(d, delta)
		_rig.travel("Walk", walk_speed * 1.3)
		return
	rotation.y = rotate_toward(rotation.y, seat.z, 4.0 * delta)
	if absf(angle_difference(rotation.y, seat.z)) > 0.05 and _sat <= 0.0:
		_rig.travel("Walk", 0.7)
		return
	_sat += delta
	if _sat < 1.2:
		_rig.play("Sitting_Enter", 1.1)
		return
	_rig.play("Sitting_Talking" if fmod(Time.get_ticks_msec() * 0.001 + seat.x * 3.0, 11.0) < 5.0 else "Sitting_Idle")
	_target = Vector2(position.x, position.z)
	_rest = 0.5


## Neighbours speak up when the hero passes.
func _maybe_bark(delta: float) -> void:
	_bark_wait -= delta
	if _bark_wait > 0.0 or _talking or not SaveGame.active or not Tales.BARKS.has(String(name)):
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero.enabled and hero.global_position.distance_to(global_position) < (7.0 if hero.seated else 4.5) and Story.may_speak():
		_bark_wait = randf_range(9.0, 16.0) if hero.seated else randf_range(28.0, 50.0)
		var said: Array = Street.word(self, hero)
		air(true, said[1], said[2], 1.2 + String(said[0]).length() * 0.05)
		hud(self).bark(self, said[0])


func _turn(d: Vector2, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-6.0 * delta))


## Rows for the service window; villagers without any just talk.
func services() -> Array:
	return Folk.rows(self) + ([] if Crime.shunned(String(name)) else Steading.offers(self))


func panel_text() -> String:
	return _spoken()


## What they say first: thanks, a wish, a memory or small talk.
var say_next := ""


func _spoken() -> String:
	var who := String(name)
	if say_next != "":
		return say_next
	if Crime.shunned(who):
		return "Yasanın dışındasın. Halvard'la işini bitir, sonra konuşuruz."
	if Folk.is_ill(who):
		return "Başım ateş gibi, ellerim buz. Yaklaşma... ya da yaklaş. Yalnız kalmak daha kötü."
	if _opening == "":
		var w := Folk.wish(who)
		var mind := Folk.remark(who)
		if mind != "" and randf() < 0.6:
			_opening = mind
		else:
			_opening = Story.fill(Street.fresh(Kin.words(who) if not Kin.words(who).is_empty() else dialogue_lines + Tales.BARKS.get(who, {}).get("day", []) + Street.HELLO[Street.hour()]))
		if not w.is_empty():
			_opening += "\n" + w[2]
	return _opening


var _opening := ""


func panel_closed() -> void:
	say_next = ""
	_opening = ""
	_line += 1
	_end_talk()


func interact(player: Node) -> void:
	if _talking:
		_end_talk()
		return
	_talking = true
	_listener = player
	var tale := Story.pending(String(name))
	if tale != "":
		hud(self).converse(tale, npc_name, npc_title, self, _end_talk)
		return
	if not services().is_empty():
		hud(self).open_panel(self)
		return
	prompt_text = "Kapat"
	hud(self).show_dialogue(npc_name, npc_title, _next_line())


func _next_line() -> String:
	_line += 1
	var mind := Folk.remark(String(name))
	if mind != "" and _line % 2 == 0:
		return mind
	return Story.fill(Street.fresh(dialogue_lines + Tales.BARKS.get(String(name), {}).get("day", [])))


func _end_talk() -> void:
	_talking = false
	prompt_text = "%s ile konuş" % npc_name
	hud(self).hide_dialogue()
