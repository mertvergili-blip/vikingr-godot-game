class_name Foreigner
extends Interactable

## Someone from a neighbouring village. Lives only while the hero is near.

var npc_name := ""
var npc_title := ""
## Returns [words, rows] for the panel; without it they only speak.
var deals: Callable
var lines: Array = []
var actor: Actor
var _line := 0
var _yaw := 0.0
var _said := 20.0


static func create(called: String, title: String, outfit: Dictionary, clip: String, spoken: Array, on_deal := Callable(), build := Vector3.ONE) -> Foreigner:
	var f := Foreigner.new()
	f.npc_name = called
	f.npc_title = title
	f.lines = spoken
	f.deals = on_deal
	f.prompt_text = "%s ile konuş" % called
	f.actor = Actor.of(outfit, build, 1.62 * build.y)
	f.actor.clip = clip
	f.add_child(f.actor)
	f.add_range(2.4)
	return f


func _ready() -> void:
	_yaw = rotation.y


func _process(delta: float) -> void:
	_said -= delta
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero == null or not is_visible_in_tree() or actor.clip.begins_with("Sitting"):
		return
	var to := (hero.global_position - global_position) * Vector3(1, 0, 1)
	var near := to.length() < 6.0
	var want := atan2(-to.x, -to.z) if near else _yaw
	rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-4.0 * delta))
	if near and _said <= 0.0 and not lines.is_empty() and hero.get("enabled"):
		_said = randf_range(28.0, 50.0)
		hud(self).bark(self, lines[randi() % lines.size()])


func interact(_player: Node) -> void:
	if deals.is_valid():
		hud(self).open_panel(self)
		return
	_line = (_line + 1) % lines.size()
	_said = 25.0
	hud(self).bark(self, lines[_line], 5.0)
	Sound.play("talk", -9.0)


func panel_text() -> String:
	return deals.call()[0]


func services() -> Array:
	return deals.call()[1]


func panel_closed() -> void:
	pass
