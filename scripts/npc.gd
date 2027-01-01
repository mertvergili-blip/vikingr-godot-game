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


func _ready() -> void:
	_terrain = get_node(terrain_path)
	add_range(0.5)
	add_child(_rig)
	_rig.setup(outfit)
	_rig.scale = build
	var body := AnimatableBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	body.add_child(cs)
	body.sync_to_physics = false
	add_child(body)
	prompt_text = "%s ile konuş" % npc_name
	_pick_target()
	position = Vector3(_target.x, 0, _target.y)
	_rest = randf_range(0.0, 4.0)


func _pick_target() -> void:
	# Zones are (x, z, radius).
	var zone := night_zone if GameClock.get_period() == "night" else day_zone
	_target = Vector2(zone.x, zone.y) + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * zone.z


func _process(delta: float) -> void:
	position.y = _terrain.get_height(position.x, position.z)
	if _talking:
		var to := _listener.global_position - global_position
		_turn(Vector2(to.x, to.z), delta)
		_rig.play("Idle_Talking")
		if to.length() > 5.0:
			_end_talk()
		return
	var to_target := _target - Vector2(position.x, position.z)
	if _rest > 0.0:
		_rest -= delta
		_rig.play("Idle")
		if _rest <= 0.0:
			_pick_target()
	elif to_target.length() > 0.2:
		var d := to_target.normalized()
		position.x += d.x * walk_speed * delta
		position.z += d.y * walk_speed * delta
		_turn(d, delta)
		_rig.play("Walk", walk_speed / 1.25)
	else:
		_rest = randf_range(3.0, 9.0)


func _turn(d: Vector2, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-6.0 * delta))


## Rows for the service window; villagers without any just talk.
func services() -> Array:
	return []


func panel_text() -> String:
	return ""


func panel_closed() -> void:
	_line += 1
	_end_talk()


func interact(player: Node) -> void:
	if _talking:
		_end_talk()
		return
	_talking = true
	_listener = player
	if not services().is_empty():
		hud(self).open_panel(self)
		return
	prompt_text = "Kapat"
	hud(self).show_dialogue(npc_name, npc_title, _next_line())


func _next_line() -> String:
	_line += 1
	return dialogue_lines[(_line - 1) % dialogue_lines.size()]


func _end_talk() -> void:
	_talking = false
	prompt_text = "%s ile konuş" % npc_name
	hud(self).hide_dialogue()
