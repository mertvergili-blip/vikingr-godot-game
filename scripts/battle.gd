class_name Battle
extends Node3D

## What every fight for the village shares: calling people to arms, the camera
## on a face, who is still standing, and the morning after.

signal _talked()

## Who can hold a weapon, and which one.
const ARMS := {"Bjorn": "axe", "Halvard": "sword", "Freydis": "axe", "Gunnar": "spear", "Toke": "axe", "Kenneth": "spear", "Sigrid": "spear"}

## True from the horn to the morning; other trouble waits that long.
static var raging := false

var _terrain: Node
var _fighting := false
var _cry := 6.0
var _foes: Array[Fighter] = []
var _friends: Array[Fighter] = []
var _hurt: Array[String] = []
var _hidden: Array[Node3D] = []
var _cam := Camera3D.new()
var _glow := OmniLight3D.new()
## True when the enemy comes from the sea and everyone faces the other way.
var _from_sea := false


func _ready() -> void:
	raging = false
	_terrain = get_node("../Terrain")
	_cam.fov = 38.0
	_cam.far = 900.0
	add_child(_cam)
	# Someone off to the side holds a torch: faces have to be read.
	_glow.light_color = Color(1.0, 0.72, 0.45)
	_glow.omni_range = 5.0
	_glow.light_energy = 1.1
	_glow.position = Vector3(0.9, 0.5, 0.2)
	_glow.visible = false
	_cam.add_child(_glow)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


## Not in the middle of something else.
func _can_begin() -> bool:
	var hero := _hero()
	var hud := Interactable.hud(self)
	if not hero.enabled or hero.beaten or hero.boat or hero.arena.z > 0.0 or hud.talking() or hud.solemn or Curtain.is_closed():
		return false
	for b: Node3D in hero._foes():
		if b.is_alive() and b.global_position.distance_to(hero.global_position) < 50.0 and (b.angry() if b is Predator else b.state != Fighter.State.POST):
			return false
	return true


func _show_npc(n: Node3D, on: bool) -> void:
	n.visible = on
	n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	n.position.y = _terrain.get_height(n.position.x, n.position.z) if on else -60.0


static func _names(list: Array) -> String:
	var said: Array = list.map(func(w: String) -> String: return Folk.label(w))
	return said[0] if said.size() == 1 else ", ".join(said.slice(0, -1)) + " ve " + said[-1]


func _spot(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	for i in 12:
		if Paths.current == null or not Paths.current.ready_to_use or Paths.current.is_free(p):
			break
		p = Vector2(x, z) + Vector2.from_angle(i * 1.9) * (0.5 + i * 0.12)
	return _ground(p) + Vector3.UP * 0.05


func _fighter(called: String, side: String, at: Vector3, look: Dictionary, arm: String) -> Fighter:
	var f := Fighter.new()
	f.side = side
	f.fighter_name = called
	f.outfit = look
	f.weapon = arm
	f.position = at
	f.rotation.y = PI if (side == "saxon") != _from_sea else 0.0
	add_child(f)
	f.set_physics_process(false)
	f.rig.play("Sword_Idle")
	return f


## A villager steps out armed, with their own face.
func _rouse(who: String, side: String, at: Vector3) -> Fighter:
	var n: Node3D = get_node("../" + who)
	var look: Dictionary = n.outfit.duplicate()
	look["hair"] = Folk.greyed(n.outfit["hair"], Folk.age(who))
	look["years"] = Folk.age(who) / 5 * 5
	var f := _fighter(n.npc_name, side, at, look, ARMS.get(who, "sword"))
	f.rig.scale = n.build
	f.set_meta("who", who)
	f.set_meta("tall", 1.62 * n.build.y)
	# Nobody of the village dies by the hand of another tonight.
	f.yields = true
	return f


func _hide_village() -> void:
	_hidden.clear()
	for n: Node3D in get_tree().get_nodes_in_group("villager"):
		if n.get_parent() == get_parent() and not n.is_queued_for_deletion() and n.visible:
			if n.get("_theft"):
				n._theft = 0
			_show_npc(n, false)
			_hidden.append(n)


func _look(f: Fighter, back: float) -> void:
	var head := f.global_position + Vector3.UP * float(f.get_meta("tall", 1.62))
	var out := Vector3(-sin(f.rotation.y), 0, -cos(f.rotation.y))
	# The one who kneels looks up at whoever stands over him.
	var low := 0.42 if f.has_meta("head") else 0.0
	_cam.look_at_from_position(head + out * back + out.cross(Vector3.UP) * 0.8 + Vector3.UP * (0.05 - low), head - Vector3.UP * (0.42 + low))
	_cam.make_current()
	_glow.visible = true
	if low > 0.0:
		f.rig.gaze = _cam.global_position


func _converse(id: String, who: String, role: String, focus: Node3D = null) -> void:
	Interactable.hud(self).converse(id, who, role, focus, func() -> void: _talked.emit.call_deferred())
	await _talked
	_hero().set_enabled(false)
	get_tree().call_group("touch_controls", "set_playing", false)


func _say(who: String, text: String, time: float) -> void:
	Interactable.hud(self).caption(who, text, time)
	await get_tree().create_timer(time + 0.3).timeout


static func _up(f: Fighter) -> bool:
	return is_instance_valid(f) and f.is_alive() and f.is_in_group(f.side)


func _loose(f: Fighter) -> void:
	f.add_to_group(f.side)
	f.set_physics_process(true)
	f.alert(false)


func _kneel(f: Fighter) -> void:
	f.set_physics_process(false)
	f.remove_from_group(f.side)
	f.collision_layer = 0
	f._mark.text = ""
	f.rig.guard = 0.0
	f.rig.cut = ""
	f.rig.thrust = 0.0
	f.rig.play("Crouch_Idle")
	f.set_meta("head", 1.05)


func _way(from: Vector2) -> Vector2:
	return Vector2(-1.0, -0.25).normalized() if from.x < 0.0 else Vector2(1.0, 0.35).normalized()


## Away into the dark, by the shortest way out of the light.
func _run_off(f: Fighter) -> void:
	if not is_instance_valid(f):
		return
	f.set_physics_process(false)
	f.remove_from_group(f.side)
	f.collision_layer = 0
	f._mark.text = ""
	f.rig.guard = 0.0
	f.rig.cut = ""
	var from := Vector2(f.global_position.x, f.global_position.z)
	var way := _way(from)
	f.rotation.y = atan2(-way.x, -way.y)
	f.rig.travel("Jog_Fwd", 5.0)
	var tw := f.create_tween()
	tw.tween_method(func(d: float) -> void: f.global_position = _ground(from + way * d), 0.0, 20.0, 4.0)
	tw.tween_callback(f.queue_free)


func _still() -> void:
	Sound.battle = false
	var hud := Interactable.hud(self)
	hud.set_champion("", 0.0)
	for f: Fighter in _friends:
		if _up(f):
			f.set_physics_process(false)
			f.rig.guard = 0.0
			f.rig.cut = ""
			f.rig.play("Idle")


func _clear() -> void:
	_glow.visible = false
	for f: Node in get_children():
		if f is Fighter:
			f.queue_free()
	_foes.clear()
	_friends.clear()
	for n: Node3D in _hidden:
		if is_instance_valid(n):
			_show_npc(n, n.name != "Steinar" or Folk.here("Steinar"))
	_hidden.clear()
	var hero := _hero()
	hero.arena = Vector3.ZERO
	hero._arm(false)
	hero.dress()
	Interactable.hud(self).end_mission()


func _morning(title: String, sub: String) -> void:
	var hud := Interactable.hud(self)
	var hero := _hero()
	GameClock.day += 1
	GameClock.time_of_day = 0.29
	GameClock.time_changed.emit(0.29)
	Folk.catch_up()
	for who: String in _hurt:
		if Folk.here(who):
			Folk.ill[who] = 0
	hero.place(_ground(Vector2(0, 6.4)) + Vector3.UP * 0.1, 0.0)
	hero.camera.make_current()
	hud.solemn = false
	get_tree().call_group("menu", "close_panel")
	get_tree().call_group("menu", "resume_control")
	GameClock.set_process(true)
	hero.set_enabled(true)
	raging = false
	SaveGame.save()
	await Curtain.open(1.2)
	hud.banner(title, sub)
