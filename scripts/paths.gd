class_name Paths
extends Node

## Walking map of the village or the monastery: which spots are free of walls,
## and the way around them. Built from the solid shapes a little at a time.

const HALF := 48.0
const CELL := 0.5
const PER_FRAME := 300
const BODY := 0.34

static var current: Paths

var ready_to_use := false
var _grid := AStarGrid2D.new()
var _next := 0
var _side := int(HALF * 2.0 / CELL)
var _ground: Node3D
var _probe := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	current = self
	_ground = get_parent()
	_grid.region = Rect2i(0, 0, _side, _side)
	_grid.cell_size = Vector2.ONE * CELL
	_grid.offset = Vector2.ONE * (CELL * 0.5 - HALF)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var ball := SphereShape3D.new()
	ball.radius = BODY
	_probe.shape = ball
	_probe.collision_mask = 1
	_probe.exclude = [(_ground as CollisionObject3D).get_rid()]


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(_delta: float) -> void:
	var space := _ground.get_world_3d().direct_space_state
	for i in PER_FRAME:
		if _next >= _side * _side:
			ready_to_use = true
			set_physics_process(false)
			return
		var id := Vector2i(_next % _side, _next / _side)
		var at := _grid.get_point_position(id)
		_probe.transform.origin = Vector3(at.x, _ground.get_height(at.x, at.y) + 0.8, at.y)
		if not space.intersect_shape(_probe, 1).is_empty():
			_grid.set_point_solid(id)
		_next += 1


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2.ONE * HALF) / CELL).floor())


func is_free(p: Vector2) -> bool:
	var c := _cell(p)
	return _grid.region.has_point(c) and not _grid.is_point_solid(c)


func is_clear(a: Vector2, b: Vector2) -> bool:
	var steps := int(a.distance_to(b) / (CELL * 0.5)) + 1
	for i in steps + 1:
		if not is_free(a.lerp(b, float(i) / steps)):
			return false
	return true


## The free spot closest to p, looking a short way around it.
func _free_near(p: Vector2) -> Vector2i:
	var c := _cell(p)
	var best := Vector2i(-1, -1)
	var near := INF
	for y in range(-4, 5):
		for x in range(-4, 5):
			var n := c + Vector2i(x, y)
			if _grid.region.has_point(n) and not _grid.is_point_solid(n) and Vector2(x, y).length() < near:
				near = Vector2(x, y).length()
				best = n
	return best


func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := _free_near(from)
	var b := _free_near(to)
	return PackedVector2Array() if a.x < 0 or b.x < 0 else _grid.get_point_path(a, b)


## One walker's memory of the way it is taking.
class Route:
	extends RefCounted

	var _way := PackedVector2Array()
	var _goal := Vector2.INF
	var _asked := -10000
	## The way is walked; the last bit (a seat, a doorstep) goes straight.
	var _done := false

	## Where to head for right now in order to reach `to`.
	func aim(from: Vector2, to: Vector2) -> Vector2:
		var map := Paths.current
		if map == null or not map.ready_to_use or map.is_clear(from, to):
			_way.clear()
			_goal = Vector2.INF
			return to
		var now := Engine.get_physics_frames()
		if not (_goal.distance_to(to) <= 1.0) and now - _asked > 24:
			_done = false
			_asked = now
			_goal = to
			_way = map.way(from, to)
		# Cut corners wherever the line is open.
		while _way.size() > 1 and (from.distance_to(_way[0]) < 0.3 or map.is_clear(from, _way[1])):
			_way.remove_at(0)
		if _way.is_empty() or (_way.size() == 1 and from.distance_to(_way[0]) < 0.3):
			_done = true
		if _done:
			return to
		return _way[0]
