class_name Dwelling
extends Node3D

## A house the hero really walks into: a door on hinges, a room behind it and
## a doorway between the two. The node stands on the floor in the middle of
## the room, with the door at +Z.

## The hero has gone out and the door is shut behind them.
signal emptied()

const SWING := 0.6
const WIDE := deg_to_rad(102.0)
## Height of the floor over the foot of the house.
const SILL := 0.25

var room: Dictionary
var entry: InteractPoint
var way_out: InteractPoint
## Asked before the door opens; false keeps it shut.
var allowed := Callable()
## 0 shut, 1 wide open.
var open := 0.0

var _inner: Node3D
var _leaves: Array[Node3D] = []
var _bar := StaticBody3D.new()
var _want := false
var _passing := false
var _clear := 0.0
## People of the house on their way through the door.
var guests := 0
var _inside := false


## what: Interior.HOME or Interior.HALL.
static func create(what: Dictionary, inner: Node3D, into: String, out: String) -> Dwelling:
	var d := Dwelling.new()
	d.room = what
	d._inner = inner
	d.add_child(inner)
	# The ground outside is on a layer of its own: fires do not shine on it
	# through the walls.
	for l: OmniLight3D in inner.find_children("*", "OmniLight3D", true, false):
		l.light_cull_mask &= ~2
	d._hang(into, out)
	return d


## Puts the things of a room in place once they are needed.
func furnish(things: Node3D) -> void:
	for l: OmniLight3D in things.find_children("*", "OmniLight3D", true, false):
		l.light_cull_mask &= ~2
	_inner.add_child(things)
	_inner.remove_meta("set")


## Someone who is at home.
func take_in(who: Node3D) -> void:
	_inner.add_child(who)


func is_bare() -> bool:
	return _inner.get_child_count() == 0


func _enter_tree() -> void:
	Indoors.rooms.append(self)


func _exit_tree() -> void:
	Indoors.rooms.erase(self)


func _ready() -> void:
	SaveGame.loaded.connect(_on_loaded)
	# The village stands before the grass has grown.
	_clear_ground.call_deferred()
	_shade()
	_show()


func _clear_ground() -> void:
	get_tree().call_group("vegetation", "clear_house", global_transform, Vector2(room.out.x + 0.3, room.out.y + 1.2))
	var ground := get_tree().get_first_node_in_group("terrain") as Terrain
	if ground:
		for far: float in [1.1, 2.6]:
			var step := global_transform * Vector3(0, 0, room.out.y + far)
			ground.wear(Vector2(step.x, step.z), 2.1 if far < 2.0 else 1.5, 0.95)


func holds(at: Vector3) -> bool:
	var p := to_local(at)
	return absf(p.x) < room.half.x + 0.15 and absf(p.z) < room.half.y + 0.15 and p.y > -1.5 and p.y < room.ridge + 0.3


func is_shut() -> bool:
	return open <= 0.0


## 1 in the doorway itself, 0 from two and a half metres away.
func tightness(at: Vector3) -> float:
	if is_shut():
		return 0.0
	var p := to_local(at) - Vector3(0, 0, room.half.y)
	return 1.0 - smoothstep(1.7, 2.5, Vector2(p.x, p.z).length())


# --- The door -----------------------------------------------------------

func _hang(into: String, out: String) -> void:
	var gap: Vector2 = room.gap
	var z: float = room.half.y + 0.07
	var wide: float = gap.x if not room.double else gap.x * 0.5
	for s: float in ([-1.0, 1.0] if room.double else [-1.0]):
		var leaf := Node3D.new()
		leaf.position = Vector3(s * gap.x * 0.5, 0.0, z)
		var boards := Mats.instance(_planks(wide - 0.02, gap.y - 0.03, -s))
		if room.get("fine", false):
			boards = Norse.made("leaf")
			boards.scale = Vector3(0.983, 0.983, 1.0)
		elif Mats.plain:
			Joinery.fold(boards)
		if Mats.plain:
			# A door is a few dots from across the water.
			boards.visibility_range_end = 95.0
		leaf.add_child(boards)
		add_child(leaf)
		_leaves.append(leaf)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(gap.x + 0.1, gap.y + 0.2, 0.12)
	cs.shape = box
	_bar.add_child(cs)
	_bar.position = Vector3(0, gap.y * 0.5, z)
	add_child(_bar)
	entry = InteractPoint.create(into, 0.9, pass_through.bind(true))
	entry.position = Vector3(0, -0.2, room.out.y + 0.9)
	way_out = InteractPoint.create(out, 0.9, pass_through.bind(false))
	way_out.position = Vector3(0, 0, room.half.y - 0.8)
	for p: InteractPoint in [entry, way_out]:
		p.available = func() -> bool: return not _passing and is_shut()
		add_child(p)


## One leaf with its hinge at the origin, reaching towards `s`.
static func _planks(wide: float, high: float, s: float) -> ArrayMesh:
	var kit := MeshKit.new()
	var wood := Norse.sheet("tar", Color(1.25, 0.98, 0.76))
	var iron := Structures._iron()
	kit.box(wood, Transform3D(Basis(), Vector3(s * wide * 0.5, high * 0.5 + 0.015, 0)), Vector3(wide, high, 0.07), 1, 1.0)
	for f: float in [-1.0, 1.0]:
		for y: float in [0.2, 0.8]:
			kit.box(iron, Transform3D(Basis(), Vector3(s * wide * 0.4, high * y, f * 0.045)), Vector3(wide * 0.76, 0.07, 0.025))
			kit.box(iron, Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(s * wide * 0.8, high * y, f * 0.045)), Vector3(0.1, 0.1, 0.025))
		var ring: Array = []
		for i in 9:
			var a := TAU * i / 8.0
			ring.append(Vector3(s * (wide - 0.14) + sin(a) * 0.065, high * 0.5 + cos(a) * 0.075, f * 0.065))
		kit.tube(iron, ring, [0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013, 0.013], 5)
	# Cross battens on the inner side.
	for y: float in [0.32, 0.68]:
		kit.box(Norse.timber(true), Transform3D(Basis(), Vector3(s * wide * 0.5, high * y, -0.055)), Vector3(wide * 0.92, 0.13, 0.05))
	return kit.commit()


func swing(wide: bool) -> void:
	if wide == _want:
		return
	_want = wide
	_clear = 0.0
	if wide:
		Sound.play_at("door", to_global(Vector3(0, 1.0, room.half.y)), -3.0)


func _process(delta: float) -> void:
	var hero := get_tree().get_first_node_in_group("player") as Node3D
	if hero == null:
		return
	var was := open
	open = move_toward(open, 1.0 if _want else 0.0, delta / SWING)
	if open != was:
		# Heavy wood: slow to start, slow to stop.
		var turn := smoothstep(0.0, 1.0, open) * WIDE
		for i in _leaves.size():
			_leaves[i].rotation.y = turn * (1.0 if i == 0 else -1.0)
		_shade()
		if is_shut():
			Sound.play_at("land", to_global(Vector3(0, 1.0, room.half.y)), -4.0)
	_bar.process_mode = Node.PROCESS_MODE_INHERIT if is_shut() else Node.PROCESS_MODE_DISABLED
	var now := holds(hero.global_position)
	if _want and not _passing:
		# Falls shut once nobody stands in its way.
		var p := to_local(hero.global_position) - Vector3(0, 0, room.half.y)
		_clear = _clear + delta if Vector2(p.x, p.z).length() > 1.75 else 0.0
		if _clear > 0.25 and guests <= 0:
			swing(false)
	if is_shut() and now != _inside:
		_inside = now
		if not now:
			emptied.emit()
	_show()


## A shut door lies in the wall and throws no shadow of its own.
func _shade() -> void:
	for leaf in _leaves:
		(leaf.get_child(0) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_shut() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## The room is only there to be drawn and heard while it can be seen.
func _show() -> void:
	var cam := get_viewport().get_camera_3d()
	var on := not is_shut() or _inside or (cam != null and holds(cam.global_position))
	if on != _inner.visible or not _inner.has_meta("set"):
		_inner.set_meta("set", true)
		_inner.visible = on
		for p: AudioStreamPlayer3D in _inner.find_children("*", "AudioStreamPlayer3D", true, false):
			p.stream_paused = not on


# --- Through it ---------------------------------------------------------

func pass_through(inward: bool) -> void:
	if _passing or (allowed.is_valid() and not allowed.call()):
		return
	var hero := get_tree().get_first_node_in_group("player")
	_passing = true
	var side := 0.0 if room.double else 0.12
	# Within reach of the ring, yet clear of the leaf when it swings inwards.
	var spot := Vector3(side, 0, room.out.y + 0.45) if inward else Vector3(0.0 if room.double else 0.72, 0, room.half.y - 0.85)
	var yaw: float = global_rotation.y + (0.0 if inward else PI)
	await hero.lead([to_global(spot)], yaw)
	if not is_instance_valid(hero) or not is_inside_tree():
		return
	if hero.global_position.distance_to(to_global(spot)) > 1.2:
		# Something stood in the way, or the hero was called elsewhere.
		_passing = false
		return
	hero.reach_out(to_global(Vector3(side, 1.1, room.half.y)))
	# The hand is on the wood.
	await get_tree().create_timer(0.28).timeout
	swing(true)
	await get_tree().create_timer(0.4).timeout
	if not is_instance_valid(hero) or not is_inside_tree():
		return
	var z: Array = [room.half.y, room.half.y - 2.1] if inward else [room.half.y - 0.1, room.out.y + 1.9]
	await hero.lead([to_global(Vector3(0, 0, z[0])), to_global(Vector3(0, 0, z[1]))], yaw, true)
	_passing = false


## Saves from before the houses grew may stand where a wall is now.
func _on_loaded() -> void:
	var hero := get_tree().get_first_node_in_group("player") as Node3D
	var p := to_local(hero.global_position)
	_inside = holds(hero.global_position)
	if absf(p.y) < 4.0 and absf(p.x) < room.out.x + 0.5 and absf(p.z) < room.out.y + 0.5 and not (absf(p.x) < room.half.x - 0.3 and absf(p.z) < room.half.y - 0.3):
		_inside = false
		hero.place(to_global(Vector3(0, 0.1, room.out.y + 1.9)), global_rotation.y + PI)
