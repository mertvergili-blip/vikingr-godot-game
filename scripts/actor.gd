class_name Actor
extends Node3D

## Someone placed for a scene: stands, sits or follows, without a life of
## their own.

var rig := CharacterRig.new()
var clip := "Idle"
## Followed at a few steps' distance while set.
var leader: Node3D
## Turns to the hero while anyone talks.
var facing := false
var _terrain: Node
var _yaw := 0.0


static func of(outfit: Dictionary, build := Vector3.ONE, tall := 1.62) -> Actor:
	var a := Actor.new()
	a.set_meta("look", outfit)
	a.set_meta("build", build)
	a.set_meta("tall", tall)
	return a


## The same person as the villager, dressed the same.
static func double(npc: Node3D) -> Actor:
	var who := String(npc.name)
	var look: Dictionary = npc.outfit.duplicate()
	var grown := 1.0
	if Folk.PEOPLE.has(who):
		look["hair"] = Folk.greyed(npc.outfit["hair"], Folk.age(who))
		look["years"] = Folk.age(who) / 5 * 5
		look["child"] = Folk.age(who) < 16
		grown = Folk.growth(Folk.age(who))
	return of(look, npc.build * grown, 1.62 * grown)


func _ready() -> void:
	add_child(rig)
	rig.setup(get_meta("look"))
	rig.scale = get_meta("build")
	_yaw = rotation.y


func follow(who: Node3D, terrain: Node) -> void:
	leader = who
	_terrain = terrain


func _process(delta: float) -> void:
	if facing and Interactable.hud(self).talking():
		var hero: Node3D = get_tree().get_first_node_in_group("player")
		var at := (hero.global_position - global_position) * Vector3(1, 0, 1)
		_yaw = lerp_angle(_yaw, atan2(-at.x, -at.z), 1.0 - exp(-7.0 * delta))
		rotation.y = _yaw
		rig.talking = leader == null
		rig.play(clip)
		return
	rig.talking = false
	if leader == null or not is_instance_valid(leader):
		rig.play(clip)
		return
	var to := (leader.global_position - global_position) * Vector3(1, 0, 1)
	if to.length() > 25.0:
		# Left far behind: takes the short way.
		global_position = leader.global_position - to.normalized() * 6.0
	var pace := clampf((to.length() - 1.9) * 2.2, 0.0, 6.2)
	_yaw = lerp_angle(_yaw, atan2(-to.x, -to.z), 1.0 - exp(-7.0 * delta))
	rotation.y = _yaw
	global_position += to.normalized() * pace * delta
	global_position.y = _terrain.get_height(global_position.x, global_position.z)
	if pace < 0.3:
		rig.play(clip)
	elif pace < 2.4:
		rig.travel("Walk", pace)
	else:
		rig.travel("Jog_Fwd", pace)
