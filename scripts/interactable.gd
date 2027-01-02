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

## Taken by hand: gives the place in the world the hand closes on, for the hero
## and the how-manieth reach. interact() fires when the last one touches.
var grasp := Callable()
var reaches := 1
## What is seen in the hand afterwards, as a function that makes it.
var held := Callable()
## Called with the number of every reach as the hand arrives.
var touched := Callable()

## Done with a tool, stroke after stroke (see Toil). spot(hero, n): where the
## n-th stroke lands. stand(hero, n): where the worker stands for it.
## stroke(n): what it does there. kit(): the things in right and left hand.
var toil := ""
var strokes := 1
## Strokes already done, when somebody left off in the middle.
var begun := 0
var spot := Callable()
var stand := Callable()
var stroke := Callable()
var kit := Callable()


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
	var good := Craft.harvest(resource, amount)
	Sound.play("gain", -9.0)
	hud(self).pop_gain(resource, amount, global_position + Vector3.UP * 1.7, good)


## A place on the ground an arm's length ahead of the hero, towards `goal`.
static func at_hand(hero: Node3D, goal: Vector3, up: float, aside := 0.0) -> Vector3:
	var to := (goal - hero.global_position) * Vector3(1, 0, 1)
	to = to.normalized() if to.length() > 0.25 else -(hero.get("rig") as Node3D).global_basis.z.normalized()
	return hero.global_position + to * 0.58 + to.cross(Vector3.UP) * aside + Vector3.UP * up
