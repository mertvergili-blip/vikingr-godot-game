class_name Arrow
extends Node3D

## One arrow: flies, drops, sticks, and can be picked up again.

const PULL := 7.0
const LAST := 150.0

var velocity := Vector3.ZERO
var power := 1.0
## Extra reach for fingers on glass.
var ease := 0.0
var _stuck := false
var _age := 0.0
var _shooter: CollisionObject3D
## Set when it was loosed by an enemy: what it does to whoever it meets.
var harm := 0.0


static func make() -> MeshInstance3D:
	var kit := MeshKit.new()
	# Point towards -Z, nock at the origin.
	kit.tube(Mats.textured("planks", Color(1.5, 1.25, 0.95)), [Vector3.ZERO, Vector3(0, 0, -0.70)], [0.0055, 0.0055], 6)
	kit.tube(Mats.flat(Color(0.45, 0.46, 0.48), 0.4, 0.8), [Vector3(0, 0, -0.69), Vector3(0, 0, -0.715), Vector3(0, 0, -0.77)], [0.007, 0.014, 0.001], 4)
	for i in 3:
		var side := Vector3(sin(TAU * i / 3.0), cos(TAU * i / 3.0), 0)
		for flip: bool in [false, true]:
			var p := [side * 0.004 + Vector3(0, 0, -0.03), side * 0.030 + Vector3(0, 0, -0.035), side * 0.026 + Vector3(0, 0, -0.13), side * 0.004 + Vector3(0, 0, -0.17)]
			if flip:
				p.reverse()
			kit.quad(Mats.flat(Color(0.78, 0.74, 0.66) if i > 0 else Color(0.55, 0.13, 0.09)), p, [Vector2.ZERO, Vector2.ONE, Vector2.ONE, Vector2.ZERO])
	return Mats.instance(kit.commit())


func launch(from: Vector3, v: Vector3, strength: float, shooter: CollisionObject3D) -> void:
	add_child(make())
	global_position = from
	velocity = v
	power = strength
	_shooter = shooter
	_aim()


func _aim() -> void:
	if velocity.length() > 0.1:
		look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	_age += delta
	if _stuck:
		if harm > 0.0:
			if _age > 8.0:
				queue_free()
			return
		_lie()
		return
	if _age > 6.0:
		queue_free()
		return
	var a := global_position
	velocity.y -= PULL * delta
	var b := a + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(a, b, 3)
	if is_instance_valid(_shooter):
		q.exclude = [_shooter.get_rid()]
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	if wall:
		b = wall.position
	for d: Deer in get_tree().get_nodes_in_group("game") if harm <= 0.0 else []:
		if d.global_position.distance_to(b) > 4.0:
			continue
		var where := d.struck(a, b, ease)
		if where != "":
			d.shot(where, power, _shooter.global_position)
			_shooter.shake(0.25)
			queue_free()
			return
	global_position = b
	_aim()
	if wall:
		_stick(wall)


func _stick(wall: Dictionary) -> void:
	_stuck = true
	_age = 0.0
	# The point is buried a hand deep.
	global_position -= velocity.normalized() * 0.62
	Sound.play_at("arrow_hit", wall.position, 1.0)
	if harm > 0.0:
		var who: Node = wall.collider
		if is_instance_valid(_shooter) and who.has_method("hit") and who.has_method("is_alive") and not (who is Fighter and who.side == _shooter.side):
			who.hit(harm, _shooter)
			queue_free()
		return
	var fighter := wall.collider as Fighter
	if fighter and fighter.side == "saxon":
		if fighter.shot(power, wall.position.y - fighter.global_position.y, _shooter):
			_shooter.shake(0.3)
		queue_free()
		return
	if wall.collider.collision_layer & 2:
		# People are not game: the arrow glances off, and they have a word to say.
		var who: Node = wall.collider.get_parent()
		if who.is_in_group("villager"):
			Interactable.hud(self).bark(who, "Hey! Nereye atıyorsun sen?")
		velocity = Vector3.ZERO
		global_position.y = _shooter.terrain.get_height(global_position.x, global_position.z) + 0.03
		rotation = Vector3(0, rotation.y, 0)
	if wall.collider.has_meta("butt"):
		var off: float = (wall.position - wall.collider.global_position).length()
		Interactable.hud(self).toast("Tam ortadan!" if off < 0.16 else ("İyi atış" if off < 0.38 else "Hedefi tutturdun"))
	for d: Deer in get_tree().get_nodes_in_group("game"):
		if d.global_position.distance_to(global_position) < 9.0:
			d.scare(_shooter.global_position)


func _lie() -> void:
	if _age > LAST:
		queue_free()
	elif _age > 0.4 and is_instance_valid(_shooter) and _shooter.global_position.distance_to(global_position - Vector3.UP * 0.5) < 1.2:
		# The hand goes down for it in passing.
		_shooter.scoop(global_position, _taken)


func _taken() -> void:
	Hero.arrows = mini(Hero.arrows + 1, Hero.MAX_ARROWS)
	Sound.play("gain", -12.0)
	queue_free()
