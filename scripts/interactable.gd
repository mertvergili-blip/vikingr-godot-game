class_name Interactable
extends Area3D

## Anything the player can use. Subclasses override can_interact/interact and
## set how long the action takes and which clip plays meanwhile.

var prompt_text := ""
## Seconds of work before interact() fires; 0 = instant.
var work_time := 0.0
var work_clip := "Interact"
## Keep working while the key is held (e.g. chopping).
var repeats := false
var uses_axe := false
## Sound played when the work starts.
var work_sound := ""


func _init() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	add_to_group("interactable")


func add_range(radius: float, height := 3.0) -> void:
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	cs.position.y = height * 0.5 - 0.5
	add_child(cs)


func can_interact() -> bool:
	return true


func interact(_player: Node) -> void:
	pass


static func hud(node: Node) -> Node:
	return node.get_tree().get_first_node_in_group("hud")


func gain(resource: String, amount: int) -> void:
	amount = Perks.yield_of(amount)
	Inventory.add(resource, amount)
	Sound.play("gain", -9.0)
	hud(self).pop_gain(resource, amount, global_position + Vector3.UP * 1.7)
