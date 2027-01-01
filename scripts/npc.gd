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
		if Folk.PEOPLE[who]["age"] < 18 and Folk.age(who) >= 19:
			look["beard"] = 0.5
	_rig.setup(look)
	# Free people do not go unarmed.
	match str(name):
		"Gunnar": _rig.wear_spear()
		"Bjorn", "Steinar", "Halvard": _rig.wear_sword()
	if not look.get("child", false):
		_rig.wear_seax()
	set_meta("tall", 1.62 * tall)
	# A child is slight as well as short.
	var slim := lerpf(0.84, 1.0, clampf((tall - 0.72) / 0.28, 0.0, 1.0))
	_rig.scale = build * tall * Vector3(slim, 1.0, slim)


func _pick_target() -> void:
	# Zones are (x, z, radius).
	var zone := night_zone if GameClock.get_period() == "night" else day_zone
	_target = Vector2(zone.x, zone.y) + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * zone.z
	if Paths.current and Paths.current.ready_to_use and not Paths.current.is_free(_target):
		_rest = 0.2
		_target = Vector2(position.x, position.z)


func _process(delta: float) -> void:
	_rig.hail = move_toward(_rig.hail, 1.0 if cheering else 0.0, delta * 2.6)
	position.y = _terrain.get_height(position.x, position.z)
	_notice_hero()
	if watching.is_finite():
		_turn(watching - Vector2(position.x, position.z), delta)
		_rig.play("Idle")
		return
	_maybe_bark(delta)
	if _talking:
		var to := _listener.global_position - global_position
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
	if seat != Vector3.ZERO and evening():
		_go_sit(delta)
		return
	if _sat > 0.0:
		# Up from the log before walking off.
		_sat = minf(_sat, 0.7) - delta
		_rig.play("Sitting_Exit", 1.5)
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
func _notice_hero() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var near: bool = hero != null and hero.global_position.distance_to(global_position) < 4.5
	_rig.gaze = hero.global_position + Vector3.UP * 1.62 if near else Vector3.INF
	_rig.talking = _talking
	_rig.smile = clampf(Folk.bond(String(name)) / 40.0, -0.4, 0.8) if near and Folk.PEOPLE.has(String(name)) else 0.0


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
		hud(self).bark(self, Story.bark(String(name)))


func _turn(d: Vector2, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-6.0 * delta))


## Rows for the service window; villagers without any just talk.
func services() -> Array:
	return Folk.rows(self) + Steading.offers(self)


func panel_text() -> String:
	return _spoken()


## What they say first: thanks, a wish, a memory or small talk.
var say_next := ""


func _spoken() -> String:
	var who := String(name)
	if say_next != "":
		return say_next
	if Folk.is_ill(who):
		return "Başım ateş gibi, ellerim buz. Yaklaşma... ya da yaklaş. Yalnız kalmak daha kötü."
	if _opening == "":
		var w := Folk.wish(who)
		var mind := Folk.remark(who)
		if mind != "" and randf() < 0.6:
			_opening = mind
		else:
			_opening = dialogue_lines[_line % dialogue_lines.size()]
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
	return dialogue_lines[(_line - 1) % dialogue_lines.size()]


func _end_talk() -> void:
	_talking = false
	prompt_text = "%s ile konuş" % npc_name
	hud(self).hide_dialogue()
