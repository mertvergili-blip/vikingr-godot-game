extends Node3D

## Lays out the settlement on the terrain.

@export var terrain_path: NodePath

const DOCK_Y := 0.62

## Comes down when the field is widened.
var east_fence: Node3D
## The hero's father's boat, until it is mended.
var old_boat := Structures.boat()

var _terrain: Node


## All that stands still for good.
func fixed() -> Array:
	return get_children().filter(func(n: Node) -> bool: return n is Node3D and n != east_fence and n != old_boat and n.get_script() == null)


func _ready() -> void:
	_terrain = get_node(terrain_path)
	# These two can be walked into.
	_stand(Structures.longhouse(17.7, 9.9, true, "", Interior.HALL), Transform3D(Basis(), Rites.HALL))
	_stand(Structures.longhouse(10.5, 7.5, false, "daub", Interior.HOME), Life.HOME)
	_put(Structures.longhouse(9.0, 5.0), -16, -5, 1.25)
	_put(Structures.longhouse(9.0, 5.0, false, "log"), 15, -9, -0.75)
	_put(Structures.longhouse(8.0, 4.6), -29, -17, 0.9)
	# Ragnhild and Ulf to the north-west, Gunnar and Sigrid by the fields.
	_put(Structures.longhouse(7.0, 4.4, false, "log"), -12.5, -17.5, 0.55)
	_put(Structures.longhouse(7.0, 4.4, false, "daub"), 23.5, 1.5, -1.9)
	_put(Structures.smithy(), 13.5, 3.0, -1.35)
	_put(Structures.campfire(), 0, 0, 0.0)
	for i in 4:
		var a := 0.75 + i * 1.57
		_put(Structures.bench(), cos(a) * 3.1, sin(a) * 3.1, -a + PI * 0.5)

	var s: float = _terrain.shore_z(3.0)
	var dock := Structures.dock(15.0)
	dock.position = Vector3(3, DOCK_Y, s - 4.0)
	add_child(dock)
	var ship := Structures.longship()
	ship.position = Vector3(7.2, -0.05, s + 6.5)
	ship.rotation.y = 0.06
	ship.set_script(load("res://scripts/bob.gd"))
	add_child(ship)
	get_node("../FishingSpot").position = Vector3(3, DOCK_Y, s + 10.2)

	_fence([Vector2(-20, 13), Vector2(-20, 20), Vector2(-11.5, 20), Vector2(-11.5, 15)])
	_fence([Vector2(-14.5, 13), Vector2(-20, 13)])
	_fence([Vector2(16, 8.5), Vector2(16, 18.5), Vector2(27, 18.5)])
	_fence([Vector2(27, 18.5), Vector2(27, 8.5)])
	east_fence = get_child(-1)

	for i in 7:
		var a := TAU * i / 7.0
		_put(Structures.rune_stone(2.4 + 0.7 * sin(i * 2.3), i), 28 + cos(a) * 4.6, -10 + sin(a) * 4.6, -a + PI * 0.5)
	var altar := Mats.instance(Flora.rock(1, Vector3(1.0, 0.4, 0.7)))
	_put(altar, 28, -10, 0.4)

	for p: Array in [[4.6, -8.6, 0.0], [5.5, -8.9, 1.0], [16.3, 5.4, 0.4], [10.3, 4.9, 0.0], [1.0, s - 5.2, 0.0], [-9.2, 14.2, 0.0]]:
		_put(Structures.barrel(), p[0], p[1], p[2])
	for p: Array in [[-5.0, -8.8, 0.2, 0.85], [-5.9, -8.5, 0.7, 0.6], [0.2, s - 6.1, 0.6, 0.75], [-10.8, 0.7, 0.3, 0.7]]:
		_put(Structures.crate(p[3]), p[0], p[1], p[2])
	_put(Structures.log_pile(), -8.2, -6.6, 0.5)
	_put(Structures.log_pile(), 9.6, -5.4, 1.2)
	_put(Structures.signpost(), 3.9, 6.4, 0.3)
	_put(old_boat, -4.6, s - 3.4, 0.5)
	_put(Structures.boat(), -7.4, s - 4.6, 0.9)
	for p: Vector2 in [Vector2(-3.2, -9.2), Vector2(3.2, -9.2), Vector2(1.4, 22), Vector2(-9.5, -1.5), Vector2(10.6, 0.3)]:
		_torch(p)
	_sounds()


func _sounds() -> void:
	Sound.loop_at("amb_fire", self, Vector3(0, 2, 0), 16.0, 2.0)
	Sound.loop_at("amb_fire", self, Vector3(12.9, 2.5, 3.6), 9.0, -5.0)
	var anvil := Timer.new()
	anvil.wait_time = 1.1
	anvil.autostart = true
	anvil.timeout.connect(_strike_anvil)
	add_child(anvil)


## Björn hammers in bursts while the sun is up.
func _strike_anvil() -> void:
	if GameClock.get_period() == "day" and fmod(Time.get_ticks_msec() / 1000.0, 23.0) < 7.0:
		Sound.play_at("anvil", Vector3(13.5, 2.3, 3.0), -7.0)


## A hollow house under the floor of its room.
func _stand(n: Node3D, floor_at: Transform3D) -> void:
	n.transform = floor_at.translated(Vector3.DOWN * Dwelling.SILL)
	add_child(n)


func _put(n: Node3D, x: float, z: float, yaw: float) -> void:
	n.position = Vector3(x, _terrain.get_height(x, z), z)
	n.rotation.y = yaw
	add_child(n)


func _fence(points: Array) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		add_child(Structures.wattle_fence(Vector3(a.x, _terrain.get_height(a.x, a.y), a.y), Vector3(b.x, _terrain.get_height(b.x, b.y), b.y)))


func _torch(p: Vector2) -> void:
	var root := Node3D.new()
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark"), [Vector3(0, -0.4, 0), Vector3(0, 1.9, 0)], [0.08, 0.065], 6)
	kit.tube(Mats.flat(Color(0.2, 0.2, 0.21), 0.6, 0.6), [Vector3(0, 1.8, 0), Vector3(0, 2.08, 0)], [0.08, 0.15], 7)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Structures.flames(Vector3(0, 2.1, 0), 0.42))
	root.add_child(Structures.fire_light(Vector3(0, 2.5, 0), 7.0, 1.1))
	_put(root, p.x, p.y, 0.0)
