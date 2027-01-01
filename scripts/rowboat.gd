class_name Rowboat
extends Node3D

## The father's rowing boat. Lies keel up on the beach until it is mended,
## then carries the hero across the fjord. The bow points along -Z; whoever
## rows sits with his back to it, as one does.

const WOOD := 8
const IRON := 2
## Share of a stroke the blades spend in the water.
const DRIVE := 0.42
const DRAG := 0.6
const SEAT := Vector3(0, 0.16, -0.15)
const LOCK := Vector3(0.74, 0.40, 0.38)
const INBOARD := 0.60
const OUTBOARD := 1.75
## Shallowest water the hull floats in.
const DRAUGHT := 0.22

var speed := 0.0
## 0..1, where in the stroke the oars are; 0 is the moment the blades bite.
var phase := 0.0
var rower: Node3D
var _effort := 0.0
var _turn := 0.0
var _t := 0.0
var _oars: Array[Node3D] = []
var _body: StaticBody3D
var _board: InteractPoint
var _mend: InteractPoint
var _old: Node3D
var _terrain: Node
var _sea: ShaderMaterial
var _probe := PhysicsShapeQueryParameters3D.new()
var _shore: Variant = null
var _look_in := 0.0
var _bump := 0.0
## Backing water: stern first, out of a place too tight to turn in.
var backing := false
## How long the keel has kept the boat from turning.
var _held := 0.0
## Someone jumped in or out: how far the hull is pressed down, and its roll.
var _sag := Vector2.ZERO
var _sag_v := Vector2.ZERO


func _ready() -> void:
	add_to_group("rowboat")
	_terrain = get_tree().get_first_node_in_group("terrain")
	_sea = _terrain.get_node("Water").material_override
	add_child(planks())
	add_child(Mats.instance(_hull()))
	for s: float in [1.0, -1.0]:
		var oar := Mats.instance(_oar())
		oar.position = LOCK * Vector3(s, 1, 1)
		add_child(oar)
		_oars.append(oar)
	_body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 0.8, 4.2)
	cs.shape = box
	_body.add_child(cs)
	add_child(_body)
	var hull := BoxShape3D.new()
	hull.size = Vector3(1.45, 0.7, 4.3)
	_probe.shape = hull
	_probe.collision_mask = 1
	# As far as one can step out, so the way back in is never out of reach.
	_board = InteractPoint.create("Kayığa bin", 3.5, _climb_in)
	_board.available = func() -> bool: return rower == null
	add_child(_board)
	_old = get_node("../Village").old_boat
	_mend = InteractPoint.create("", 2.2, _repair, 3.0, "Interact")
	_mend.work_sound = "chop0"
	_mend.available = _can_mend
	get_parent().add_child.call_deferred(_mend)
	_mend.position = _old.position
	SaveGame.loaded.connect(_restore)
	_restore()


static func mended() -> bool:
	return Hero.has("boat_mended")


static func rumors() -> Array[String]:
	if mended():
		return []
	return ["Kıyıdaki eski kayığı onar: odun %d/%d, demir %d/%d" % [mini(Inventory.get_amount("wood"), WOOD), WOOD, mini(Inventory.get_amount("iron"), IRON), IRON]]


func goal() -> Array:
	return [_mend, "Babanın kayığı"] if not mended() and _can_mend() else []


func _can_mend() -> bool:
	return Inventory.get_amount("wood") >= WOOD and Inventory.get_amount("iron") >= IRON


func _repair() -> void:
	if mended() or not _can_mend():
		return
	Inventory.add("wood", -WOOD)
	Inventory.add("iron", -IRON)
	Hero.flags["boat_mended"] = true
	Hero.write("Babamın kayığını onardım. Artık fiyort bana da açık.")
	Sound.play("quest", -6.0)
	_moor()
	_show()
	Interactable.hud(self).banner("Kayık yüzüyor", "İskelenin yanında seni bekliyor")
	Hero.changed.emit()
	SaveGame.request()


## Beside the home dock, bow to the sea.
func _moor() -> void:
	position = Vector3(0.55, 0.0, _terrain.shore_z(3.0) + 6.2)
	rotation = Vector3(0, PI, 0)
	speed = 0.0
	_note()


func _note() -> void:
	Hero.flags["boat_at"] = [position.x, position.z, rotation.y]


func _restore() -> void:
	if rower:
		_let_go()
	_moor_or(Hero.flags.get("boat_at", []))
	_show()
	# Saved in mid-stroke: whoever stands where the boat lies was rowing it.
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if mended() and hero and Vector2(hero.global_position.x - position.x, hero.global_position.z - position.z).length() < 0.9:
		_enter.call_deferred()


func _moor_or(at: Array) -> void:
	if at.size() != 3:
		_moor()
		Hero.flags.erase("boat_at")
		return
	position = Vector3(at[0], 0.0, at[1])
	rotation = Vector3(0, at[2], 0)
	speed = 0.0


func _show() -> void:
	var on := mended()
	visible = on
	_old.visible = not on
	for b: Node in _old.find_children("*", "CollisionShape3D", true, false):
		b.set_deferred("disabled", on)
	_body.get_child(0).set_deferred("disabled", not on or rower != null)
	_board.get_child(0).set_deferred("disabled", not on)
	_mend.get_child(0).set_deferred("disabled", on)
	_mend.prompt_text = "Babanın kayığını onar: %d odun, %d demir" % [WOOD, IRON]
	if not on:
		_sea.set_shader_parameter("has_boat", 0.0)


# --- aboard ------------------------------------------------------------------

## On foot: to the nearest spot beside the hull, a leap over the side, and
## down onto the bench.
func _climb_in() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if rower or not mended() or hero.is_led():
		return
	rower = hero
	var spot: Variant = _find_shore(hero.global_position)
	if await hero.leap_aboard(self, spot):
		return
	if rower == hero and hero.boat != self:
		_let_go()


## Weight comes down at `side` (local x) of the keel.
func rock(side: float, hard: float) -> void:
	_sag_v += Vector2(-1.3 * hard, -side * 1.6 * hard)


## Room for both feet between the benches, in the world.
func standing() -> Vector3:
	return global_transform * Vector3(0, -0.115, SEAT.z + 0.36)


func _enter() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if rower or not mended() or not hero.has_method("go_aboard"):
		return
	hero.go_aboard(self)
	settled(hero)


## The hero sits at the oars.
func settled(hero: Node3D) -> void:
	rower = hero
	phase = 0.9
	_effort = 0.0
	_body.get_child(0).set_deferred("disabled", true)
	Sound.play("step_wood1", -6.0)
	_note()
	if not Hero.has("rowed"):
		Hero.flags["rowed"] = true
		Interactable.hud(self).banner("Fiyort", "Gitmek istediğin yöne bas, kürekler gerisini yapar")


func _let_go() -> void:
	rower = null
	speed = 0.0
	_shore = null
	_body.get_child(0).set_deferred("disabled", not mended())


## The hero was put somewhere else, or steps out at `_shore`.
func leave(step_out := false) -> void:
	if rower == null:
		return
	var hero := rower
	var at: Variant = _find_shore(global_position) if step_out else null
	if step_out and at == null:
		at = _shore
	if at != null:
		speed = 0.0
		await hero.leap_ashore(at)
		if rower != hero:
			return
	_let_go()
	if hero.boat == self:
		hero.come_ashore(null)
	if step_out:
		_note()
		SaveGame.request()


func can_land() -> bool:
	return _shore != null


## One physics frame of rowing. `want` is where to go on the ground plane,
## its length how hard.
func row(want: Vector2, hard: bool, delta: float) -> void:
	var push := minf(want.length(), 1.0)
	var bend := 0.0
	if push > 0.15:
		bend = angle_difference(rotation.y, atan2(-want.x, -want.y))
	_think(push, bend)
	if backing:
		# The bow swings the other way while the stern leads.
		bend = clampf(angle_difference(bend, signf(bend) * PI) * -1.0, -0.6, 0.6)
	_turn = lerpf(_turn, clampf(bend * 1.6, -1.0, 1.0), 1.0 - exp(-4.0 * delta))
	_effort = move_toward(_effort, push, delta * 1.6)
	var pace := (6.4 if hard else 4.7) * (1.25 if Hero.has("long_oars") else 1.0)
	if _effort > 0.05:
		var was := phase
		phase = fmod(phase + delta / (1.35 if hard else 1.85), 1.0)
		if phase < was:
			_bite()
		if phase < DRIVE:
			var pull := pow(sin(phase / DRIVE * PI), 2.0)
			speed += (-0.6 if backing else 1.0) * pull * pace * DRAG / (DRIVE * 0.5) * _effort * maxf(cos(bend), 0.15) * delta
	elif phase > 0.04 and phase < 0.96:
		# Finishes the stroke and rests with the blades out of the water.
		phase = minf(phase + delta * 0.6, 0.96)
	speed *= exp(-DRAG * delta)
	var spin := _turn * _effort * 0.85 * delta
	if _bump > 0.0:
		_bump -= delta
	_move(spin, -global_basis.z * speed * delta)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.2
		_shore = _find_shore() if absf(speed) < 3.5 else null
		_note()


## Whoever wants to go back from a beach backs water until there is room to
## come about.
func _think(push: float, bend: float) -> void:
	if push <= 0.15 or absf(bend) < 0.6:
		backing = false
	elif not backing:
		backing = (absf(bend) > 1.75 or _held > 0.5) and not _can_come_about(0.4)
	elif _can_come_about(1.2):
		backing = false


## Room for the whole hull to turn on the spot, and this much to spare.
func _can_come_about(spare: float) -> bool:
	var ahead := -global_basis.z * spare
	for k in 8:
		if _trouble(position + (ahead if k < 4 else Vector3.ZERO), rotation.y + k % 4 * PI / 4.0) > 0.02:
			return false
	return true


func _bite() -> void:
	Sound.play_any("swim", 3, -9.0)


## How badly the hull would sit here: 0 is free water.
func _trouble(at: Vector3, yaw: float) -> float:
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(ahead.z, 0, -ahead.x)
	var bad := 0.0
	for o: Vector2 in [Vector2(2.1, 0), Vector2(-2.1, 0), Vector2(0.9, 0.65), Vector2(0.9, -0.65), Vector2(-0.9, 0.65), Vector2(-0.9, -0.65)]:
		var p := at + ahead * o.x + side * o.y
		bad += maxf(_terrain.get_height(p.x, p.z) + DRAUGHT, 0.0)
	var edge := Terrain.edge(Vector2(at.x, at.z), 150.0).distance_to(Vector2(at.x, at.z))
	_probe.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, 0.25, at.z))
	var skip: Array[RID] = [(_terrain as CollisionObject3D).get_rid(), _body.get_rid()]
	if rower:
		skip.append((rower as CollisionObject3D).get_rid())
	_probe.exclude = skip
	return bad + edge + get_world_3d().direct_space_state.intersect_shape(_probe, 6).size() * 0.5


## Goes as far as the water allows. Something already touching never holds
## the boat fast: any move that does not make matters worse is allowed.
func _move(spin: float, step: Vector3) -> void:
	var now := _trouble(position, rotation.y)
	if absf(spin) > 0.0005:
		if _trouble(position, rotation.y + spin) <= now + 0.0001:
			rotation.y = wrapf(rotation.y + spin, -PI, PI)
			_held = 0.0
		else:
			_held += get_physics_process_delta_time()
	if step.length_squared() < 0.0000001:
		return
	for part: Vector3 in [step, Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
		if _trouble(position + part, rotation.y) <= now + 0.0001:
			position += part
			if part != step:
				speed *= exp(-2.5 * get_physics_process_delta_time())
			return
	if absf(speed) > 1.6 and _bump <= 0.0:
		_bump = 1.0
		Sound.play("land", -6.0)
		get_tree().call_group("player", "shake", 0.35)
	speed = 0.0


## Dry ground or planks within a step of the boat; the handiest for someone at
## `near`, if given.
func _find_shore(near := Vector3.INF) -> Variant:
	var best: Variant = null
	var least := INF
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [_body.get_rid(), (rower as CollisionObject3D).get_rid()]
	for r: float in [1.5, 2.1, 2.7, 3.3]:
		for k in 16:
			var a := k * TAU / 16.0
			var p := position + Vector3(sin(a), 0, cos(a)) * r
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 2.6, p.z), Vector3(p.x, -0.3, p.z), 1, skip)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or hit.position.y > 1.3 or hit.normal.y < 0.8:
				continue
			var body := PhysicsShapeQueryParameters3D.new()
			var man := CapsuleShape3D.new()
			man.radius = 0.32
			man.height = 1.5
			body.shape = man
			body.collision_mask = 1
			body.exclude = skip
			body.transform.origin = hit.position + Vector3.UP * 1.1
			if space.intersect_shape(body, 1).is_empty():
				if not near.is_finite():
					return hit.position
				# Dry feet are worth a longer leap.
				var cost := r + 0.7 * Vector2(near.x - p.x, near.z - p.z).length() + clampf(0.25 - hit.position.y, 0.0, 0.6) * 6.0
				if cost < least:
					least = cost
					best = hit.position
	return best


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var h := minf(delta, 0.05)
	_sag_v += (_sag * -30.0 - _sag_v * 3.2) * h
	_sag += _sag_v * h
	position.y = sin(_t * 0.95) * 0.035 + _sag.x
	rotation.z = sin(_t * 0.8) * 0.022 - _turn * _effort * 0.03 + _sag.y
	var drive := sin(clampf(phase / DRIVE, 0.0, 1.0) * PI) * _effort
	rotation.x = sin(_t * 0.6 + 1.0) * 0.012 + drive * 0.018
	_set_oars()
	Structures.keep_boat_dry(self, _sea)
	if rower:
		rower.sit_in_boat(self)
	elif mended():
		_drift_home()


## Left far off while the hero is home again: neighbours bring it.
func _drift_home() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if not hero or hero.global_position.z > 30.0 or Indoors.holds(hero.global_position):
		return
	var home := Vector2(0.55, _terrain.shore_z(3.0) + 6.2)
	var here := Vector2(position.x, position.z)
	if here.distance_to(home) > 45.0 and here.distance_to(Vector2(hero.global_position.x, hero.global_position.z)) > 45.0:
		_moor()
		Interactable.hud(self).toast("Balıkçılar kayığını iskeleye getirdi")


func _set_oars() -> void:
	var sweep: float
	var lift: float
	if phase < DRIVE:
		var u := phase / DRIVE
		sweep = lerpf(-0.62, 0.55, (1.0 - cos(u * PI)) * 0.5)
		lift = -0.26
	else:
		var u := (phase - DRIVE) / (1.0 - DRIVE)
		sweep = lerpf(0.55, -0.62, (1.0 - cos(u * PI)) * 0.5)
		lift = -0.26 + 0.32 * minf(sin(u * PI) * 1.7, 1.0)
	if backing:
		# The same stroke, pushed instead of pulled.
		sweep = -sweep
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		# The oar on the outside of the turn does the work.
		var share := clampf(1.0 + s * _turn * 0.75, 0.3, 1.25)
		var a := sweep * _effort * share
		var h := lerpf(0.03, lift, _effort)
		var out := Vector3(s * cos(a) * cos(h), sin(h), sin(a) * cos(h))
		_oars[i].basis = _along(out)


## Basis whose X runs out along the oar.
static func _along(out: Vector3) -> Basis:
	var z := out.cross(Vector3.UP).normalized()
	return Basis(out, z.cross(out).normalized(), z)


## Where the hand on side `i` (0 starboard, 1 port) holds its oar.
func handle(i: int) -> Vector3:
	return _oars[i].global_transform * Vector3(-INBOARD + 0.07, 0, 0)


## Lowest point of a blade, for measuring when it meets the water.
func blade(i: int) -> Vector3:
	return _oars[i].global_transform * Vector3(OUTBOARD - 0.2, -0.05, 0)


# --- shape -------------------------------------------------------------------

## The planks come from the pictures; floor, benches and rowlocks are added.
static func planks(tone := Color(1.05, 0.95, 0.82)) -> Node3D:
	var hull: Node3D = (load("res://assets/props/rowboat.glb") as PackedScene).instantiate()
	var key := "rowboat%s" % tone
	if not Mats._cache.has(key):
		var wood := StandardMaterial3D.new()
		wood.albedo_texture = load("res://assets/props/rowboat.jpg")
		wood.albedo_color = tone
		wood.roughness = 0.8
		wood.metallic_specular = 0.25
		wood.cull_mode = BaseMaterial3D.CULL_DISABLED
		Mats._cache[key] = wood
	for m: MeshInstance3D in hull.find_children("*", "MeshInstance3D", true, false):
		m.material_override = Mats._cache[key]
	return hull


## Half the width inside, at bench height.
static func _room(z: float) -> float:
	return 0.78 * pow(maxf(1.0 - pow(z / 2.2, 2.0), 0.0), 0.7) - 0.08


static func _hull() -> ArrayMesh:
	var kit := MeshKit.new()
	var pale := Mats.textured("planks", Color(1.25, 0.98, 0.66))
	var dark := Mats.textured("planks", Color(0.80, 0.60, 0.42))
	for s: float in [-1.0, 1.0]:
		# Rowlock: a grown fork of wood pegged to the gunwale.
		var at := LOCK * Vector3(s, 1, 1)
		kit.beam(dark, at + Vector3(0, 0.03, -0.16), at + Vector3(0, 0.03, 0.16), 0.07)
		kit.tube(dark, [at + Vector3(0, 0.0, 0.06), at + Vector3(0, 0.13, 0.10)], [0.03, 0.018], 6)
	# Floor boards and thwarts.
	for x: float in [-0.22, 0.0, 0.22]:
		kit.box(pale, Transform3D(Basis(), Vector3(x, -0.13, 0.0)), Vector3(0.20, 0.03, 2.9 if x == 0.0 else 2.1), 2)
	for z: float in [SEAT.z, 1.25, -1.3]:
		kit.box(pale, Transform3D(Basis(), Vector3(0, 0.13 if z == SEAT.z else 0.19, z)), Vector3(_room(z) * 2.0, 0.045, 0.26), 0)
	# The stringer the benches rest against, all along the inside.
	for s: float in [-1.0, 1.0]:
		for i in 14:
			var a := -1.75 + i * 0.25
			kit.beam(pale, Vector3(s * (_room(a) - 0.03), 0.29, a), Vector3(s * (_room(a + 0.25) - 0.03), 0.29, a + 0.25), 0.12)
	# A coil of rope in the bow.
	for r in 3:
		var ring: Array = []
		var thick: Array = []
		for k in 13:
			var a := k * TAU / 12.0
			ring.append(Vector3(cos(a) * (0.17 - r * 0.012), -0.07 + r * 0.035, -0.85 + sin(a) * (0.17 - r * 0.012)))
			thick.append(0.02)
		kit.tube(Mats.flat(Color(0.50, 0.40, 0.25)), ring, thick, 5)
	return kit.commit()


static func _oar() -> ArrayMesh:
	var kit := MeshKit.new()
	var wood := Mats.textured("planks", Color(0.92, 0.78, 0.60))
	kit.tube(wood, [Vector3(-INBOARD, 0, 0), Vector3(-INBOARD + 0.16, 0, 0), Vector3(-INBOARD + 0.18, 0, 0), Vector3(0, 0, 0), Vector3(OUTBOARD - 0.6, 0, 0)], [0.019, 0.019, 0.028, 0.031, 0.024], 8)
	kit.box(wood, Transform3D(Basis(), Vector3(OUTBOARD - 0.32, 0, 0)), Vector3(0.66, 0.15, 0.022), 0)
	kit.tube(Mats.flat(Color(0.20, 0.12, 0.07)), [Vector3(-0.07, 0, 0), Vector3(0.07, 0, 0)], [0.036, 0.036], 8)
	return kit.commit()
