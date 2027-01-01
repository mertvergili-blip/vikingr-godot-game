class_name Dog
extends Predator

## The hero's hound. Keeps to heel, points at game on the wind, holds what was
## only wounded, brings back small prey and goes for whatever attacks.

enum Mode { STRAY, HEEL, POINT, CHASE, FETCH, BRING, FIGHT, GUARD }

## Where the hungry stray hangs about.
const HAUNT := Vector2(27.0, -24.0)
const MEALS := 3
const NOSE := 55.0
const BITE := 7.0
const BITE_PAUSE := 3.2

var _told := -99.0
var mode := Mode.STRAY
## What it has on the wind or is after.
var prey: Deer
var bites := 0

var _spoil: Deer
var _foe: Node3D
var _look := 0.0
var _still := 0.0
var _rest_for := 0.0
var _bite_in := 0.0
var _bark_in := 0.0
var _snap := 0.0
var _sit := 0.0
var _lie := 0.0
var _point := 0.0
var _wag := 0.0
var _route := Paths.Route.new()
var _use: InteractPoint


func _ready() -> void:
	add_to_group("dog")
	_use = InteractPoint.create("", 0.9, _touched, 1.3, "Fixing_Kneeling")
	_use.available = _may_touch
	add_child(_use)


func _stature(_male: bool) -> float:
	kind = "dog"
	hoofed = false
	shaggy = true
	leg = 0.55
	chest = 0.58
	amble = 1.5
	dash = 13.0
	voice = ""
	shy = 0.0
	return 0.86


## Grey elkhound: dark saddle, pale legs and belly, tail curled over the back.
func _build() -> void:
	add_child(_body)
	hair = 0.6
	brawn = 1.32
	sock = 0.6
	_build_wolf(Color(0.47, 0.46, 0.45), Color(0.86, 0.82, 0.75), Color(0.20, 0.10, 0.04))
	# Broader skull, shorter muzzle.
	_head.scale = Vector3(1.20, 1.14, 0.90)
	_neck.scale = Vector3(1.08, 1.0, 1.0)


func _brush() -> Array:
	return [[Vector3(0, -0.03, -0.02), 0.03, 0.03], [Vector3(0, 0.05, 0.035), 0.046, 0.046], [Vector3(0, 0.13, 0.045), 0.056, 0.056], [Vector3(0, 0.19, 0.0), 0.060, 0.060], [Vector3(0, 0.205, -0.065), 0.055, 0.055], [Vector3(0, 0.175, -0.12), 0.040, 0.040], [Vector3(0, 0.14, -0.15), 0.006, 0.006]]


static func called() -> String:
	return Hero.flags.get("dog_name", "Köpek")


func settle(at: Vector2) -> void:
	mode = Mode.HEEL
	position = Vector3(at.x, _terrain.get_height(at.x, at.y), at.y)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _flat() -> Vector2:
	return Vector2(position.x, position.z)


static func _at(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x, n.global_position.z)


## Goes anywhere a person walks, but not out to sea.
func _open(p: Vector2) -> bool:
	return _terrain.get_height(p.x, p.y) > 0.75 and p.length() < 148.0


# --- Mind ---------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	var hero := _hero()
	var far := global_position.distance_to(hero.global_position)
	visible = far < 120.0
	_bite_in = maxf(_bite_in - delta, 0.0)
	_bark_in = maxf(_bark_in - delta, 0.0)
	_snap = maxf(_snap - delta, 0.0)
	_steer -= delta
	_wag = move_toward(_wag, 0.0, delta * 0.35)
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		if mode != Mode.STRAY:
			_choose(hero, far)
	var want := 0.0
	match mode:
		Mode.STRAY: want = _beg(hero, far)
		Mode.GUARD: want = 0.0
		Mode.HEEL: want = _heel(hero, far, delta)
		Mode.POINT: want = _show(hero)
		Mode.CHASE: want = _run_down()
		Mode.FETCH: want = _fetch()
		Mode.BRING: want = _bring(hero)
		Mode.FIGHT: want = _harry()
	_travel(want, delta, mode in [Mode.CHASE, Mode.FIGHT, Mode.FETCH] or want > 4.0, mode in [Mode.POINT, Mode.STRAY, Mode.FIGHT])
	if mode == Mode.BRING:
		_carry()


## Looks around a few times a second and settles on what matters most.
func _choose(hero: Node3D, far: float) -> void:
	if hero.global_position.y > 200.0:
		# Waits outside the door it was left at.
		mode = Mode.GUARD
		_still = 9.0
		return
	if far > 75.0 or (mode == Mode.GUARD and far > 30.0):
		_catch_up(hero)
	_foe = _enemy(hero)
	if _foe:
		if mode != Mode.FIGHT:
			_bark()
		_drop()
		mode = Mode.FIGHT
		return
	if mode == Mode.BRING and _spoil:
		return
	_spoil = null
	var best := 60.0
	for d: Deer in get_tree().get_nodes_in_group("spoils"):
		var gap := d.global_position.distance_to(hero.global_position)
		if d is Hare and gap > 4.5 and gap < best and is_instance_valid(d.get_meta("spoil")) and not d.has_meta("brought"):
			best = gap
			_spoil = d
	if _spoil:
		mode = Mode.FETCH
		return
	prey = _wounded(hero)
	if prey:
		mode = Mode.CHASE
		return
	prey = _scent(hero)
	mode = Mode.POINT if prey else Mode.HEEL


func _enemy(hero: Node3D) -> Node3D:
	if hero.arena.z > 0.0 or hero.beaten:
		return null
	var best: Node3D = null
	var near := 20.0
	for f: Node3D in hero._foes():
		var d := f.global_position.distance_to(hero.global_position)
		if f.is_alive() and d < near and (f.angry() if f is Predator else f.state != Fighter.State.POST and not f.yields):
			near = d
			best = f
	return best


func _wounded(hero: Node3D) -> Deer:
	for d: Deer in get_tree().get_nodes_in_group("game"):
		if d.wounded and not d is Predator and d.global_position.distance_to(hero.global_position) < 80.0:
			return d
	return null


## The nearest game on the wind once the hunter crouches; wolves and bears at
## any time.
func _scent(hero: Node3D) -> Deer:
	var hunting: bool = hero.sneaking and Hero.bow and hero.mount == null
	if hero.armed or _at(hero).length() < 26.0:
		return null
	if is_instance_valid(prey) and (hunting or prey is Predator) and prey.state in [State.GRAZE, State.WALK, State.ALERT] and prey.global_position.distance_to(hero.global_position) < NOSE + 8.0:
		return prey
	var best: Deer = null
	var near := NOSE
	for d: Deer in get_tree().get_nodes_in_group("game"):
		var gap := d.global_position.distance_to(hero.global_position)
		if gap < near and d.state != State.FLEE and (hunting or d is Predator):
			near = gap
			best = d
	# One word is enough; the marker shows the rest.
	if best and best != prey and _t - _told > 20.0:
		_told = _t
		if best is Predator:
			Sound.play_at("growl", global_position, -4.0)
			Interactable.hud(self).toast("%s hırlıyor. Yakında %s var" % [called(), "ayı" if best.kind == "bear" else "kurt"])
		else:
			Interactable.hud(self).toast("%s koku aldı: %s, %d adım" % [called(), "tavşan" if best is Hare else "geyik", roundi(near / 7.5) * 10])
	return best


func _catch_up(hero: Node3D) -> void:
	var back := Vector2(hero.rig.global_basis.z.x, hero.rig.global_basis.z.z).normalized()
	for turn: float in [0.0, 0.7, -0.7, 1.5, -1.5]:
		var at := _at(hero) + back.rotated(turn) * 11.0
		if _open(at) and not (Paths.current and Paths.current.ready_to_use and at.length() < 46.0 and not Paths.current.is_free(at)):
			_drop()
			position = Vector3(at.x, _terrain.get_height(at.x, at.y), at.y)
			mode = Mode.HEEL
			return


# --- What it does -------------------------------------------------------

func _heel(hero: Node3D, _far: float, delta: float) -> float:
	var behind: Vector3 = hero.rig.global_basis.z.normalized() * (1.0 if not hero.mount else 2.6) - hero.rig.global_basis.x.normalized() * (1.35 if not hero.mount else 2.0)
	var goal := _at(hero) + Vector2(behind.x, behind.z)
	var pace := Vector2(hero.velocity.x, hero.velocity.z).length()
	var gap := _flat().distance_to(goal)
	if pace < 0.4 and _flat().distance_to(_at(hero)) < 3.4:
		_still += delta
		state = State.ALERT
		var to := _at(hero) - _flat()
		_heading = atan2(-to.x, -to.y) if _still < 1.0 else _heading
		return 0.0
	_still = 0.0
	state = State.WALK
	_go(goal)
	if gap < 0.5:
		return pace
	return clampf(pace + (gap - 0.7) * 1.7, 0.8, dash)


## Stands stock still, nose and paw towards the game.
func _show(hero: Node3D) -> float:
	if not is_instance_valid(prey):
		mode = Mode.HEEL
		return 0.0
	_still = 0.0
	state = State.ALERT
	var to := (_at(prey) - _at(hero)).normalized()
	var place := _at(hero) + to.rotated(0.55) * 3.0
	if _flat().distance_to(place) > (2.4 if _point > 0.5 else 0.7):
		_go(place)
		return clampf(_flat().distance_to(place) * 1.6, 1.2, dash * 0.8)
	_heading = atan2(-(_at(prey) - _flat()).x, -(_at(prey) - _flat()).y)
	return 0.0


func _run_down() -> float:
	if not is_instance_valid(prey) or prey.state == State.DOWN:
		mode = Mode.HEEL
		return 0.0
	state = State.WALK
	_go(_at(prey))
	if _bark_in <= 0.0:
		_bark()
	if _flat().distance_to(_at(prey)) < 1.3:
		_snap = 0.3
		prey._die()
		Interactable.hud(self).toast("%s yaralı geyiği tuttu" % called())
		mode = Mode.HEEL
	return dash


func _fetch() -> float:
	if not is_instance_valid(_spoil) or not is_instance_valid(_spoil.get_meta("spoil")):
		mode = Mode.HEEL
		return 0.0
	state = State.WALK
	_go(_at(_spoil))
	if _flat().distance_to(_at(_spoil)) > 0.9:
		return clampf(_flat().distance_to(_at(_spoil)) * 2.5, 1.5, dash)
	mode = Mode.BRING
	return 0.0


func _bring(hero: Node3D) -> float:
	if not is_instance_valid(_spoil) or not is_instance_valid(_spoil.get_meta("spoil")):
		_spoil = null
		mode = Mode.HEEL
		return 0.0
	_go(_at(hero))
	var gap := _flat().distance_to(_at(hero))
	if gap > 1.7:
		return clampf(gap * 1.5, 1.6, 7.5)
	_drop()
	_wag = 1.0
	Interactable.hud(self).toast("%s avı getirdi" % called())
	return 0.0


func _carry() -> void:
	if not is_instance_valid(_spoil):
		return
	var jaws := _head.global_transform * Vector3(0, -0.05, -0.17)
	_spoil.global_transform = Transform3D(Basis(Vector3.UP, _yaw + PI * 0.5).scaled(Vector3.ONE * _spoil.size), jaws - Vector3(0, 0.10, 0))
	_spoil.get_meta("spoil").global_position = jaws


func _drop() -> void:
	if mode == Mode.BRING and is_instance_valid(_spoil):
		var at := _flat() + Vector2(-sin(_yaw), -cos(_yaw)) * 0.45
		_spoil.global_position = Vector3(at.x, _terrain.get_height(at.x, at.y), at.y)
		_spoil.set_meta("brought", true)
		var p: Variant = _spoil.get_meta("spoil")
		if is_instance_valid(p):
			p.global_position = _spoil.global_position
	_spoil = null
	mode = Mode.HEEL


## In and out again: a nip that spoils the other's stroke, then away.
func _harry() -> float:
	if not is_instance_valid(_foe) or not _foe.is_alive():
		mode = Mode.HEEL
		return 0.0
	_still = 0.0
	state = State.ALERT
	var wide: float = _foe.girth if _foe is Predator else 0.3
	var to := _at(_foe) - _flat()
	if _bite_in > 0.0:
		if _bark_in <= 0.0:
			_bark()
		# Circles on the side away from the hero.
		var off := (_at(_foe) - _at(_hero())).normalized().rotated(0.6) * (2.8 + wide)
		var place := _at(_foe) + off
		if _flat().distance_to(place) < 0.8:
			_heading = atan2(-to.x, -to.y)
			return 0.0
		_go(place)
		return 6.0
	_go(_at(_foe))
	# An opening belongs to the hero.
	if to.length() < wide + 0.75 and not _foe.broken:
		_bite()
	return dash * 0.8 if to.length() > 1.2 + wide else 2.0


func _bite() -> void:
	_bite_in = BITE_PAUSE
	_snap = 0.35
	bites += 1
	Sound.play_at("bite", global_position, -2.0)
	if _foe is Predator:
		_foe.hit(BITE, self)
	else:
		_foe._hurt(BITE, self, false)
		_foe.reel(0.9)


func _bark() -> void:
	_bark_in = randf_range(0.9, 2.2)
	_snap = maxf(_snap, 0.22)
	Sound.play_at("bark%d" % (randi() % 2), global_position, 1.0)


## Heads for a spot: by the village paths, or round trees in the open.
func _go(goal: Vector2) -> void:
	if _steer > 0.0:
		return
	_steer = 0.12
	var here := _flat()
	var to := goal - here
	if Paths.current and Paths.current.ready_to_use and here.length() < 45.0 and goal.length() < 45.0:
		to = _route.aim(here, goal) - here
		if to.length() < 0.05:
			to = goal - here
		_heading = atan2(-to.x, -to.y)
		return
	var a := atan2(-to.x, -to.y)
	_heading = a
	for off: float in [0.0, 0.45, -0.45, 0.9, -0.9, 1.5, -1.5]:
		if not _blocked(a + off, minf(2.4, to.length())):
			_heading = a + off
			return


func _blocked(heading: float, reach: float) -> bool:
	var a := global_position + Vector3.UP * 0.45
	var q := PhysicsRayQueryParameters3D.create(a, a + Vector3(-sin(heading), 0.12, -cos(heading)) * reach, 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# --- Won with food ------------------------------------------------------

func _beg(hero: Node3D, far: float) -> float:
	var to := _at(hero) - _flat()
	state = State.ALERT
	if far > 16.0:
		state = State.GRAZE
		return 0.0
	_heading = atan2(-to.x, -to.y)
	var fed := int(Hero.flags.get("dog_fed", 0))
	# Someone who comes running is not to be trusted yet.
	if far < 5.0 and Vector2(hero.velocity.x, hero.velocity.z).length() > 5.5 and fed < 2 and _open(_flat() - to.normalized() * 3.0) and _flat().distance_to(home) < 9.0:
		_heading += PI
		return 4.0
	if fed > 0 and far > 2.2 and far < 9.0 and _flat().distance_to(home) < 10.0:
		_go(_at(hero))
		return 1.3
	return 0.0


static func _morsel() -> String:
	return "meat" if Inventory.get_amount("meat") > 0 else ("fish" if Inventory.get_amount("fish") > 0 else "")


func _may_touch() -> bool:
	if mode == Mode.STRAY:
		_use.prompt_text = "Et ya da balık gerek" if _morsel() == "" else "Köpeğe %s ver  (%d / %d)" % ["et" if _morsel() == "meat" else "balık", int(Hero.flags.get("dog_fed", 0)), MEALS]
		return true
	_use.prompt_text = "%s: sev" % called()
	return mode == Mode.HEEL and _still > 2.0


func _touched() -> void:
	_wag = 1.0
	if mode != Mode.STRAY:
		Sound.play_at("bark0", global_position, -6.0)
		_still = 2.0
		return
	if _morsel() == "":
		Interactable.hud(self).toast("Elin boş. Avucunu kokladı, geri çekildi")
		return
	Inventory.add(_morsel(), -1)
	Sound.play("eat", -8.0)
	var fed := int(Hero.flags.get("dog_fed", 0)) + 1
	Hero.flags["dog_fed"] = fed
	var hud := Interactable.hud(self)
	if fed < MEALS:
		hud.toast(["Kapıp geri çekildi. Ama gitmedi", "Bu kez elinden aldı. Kuyruğu kıpırdadı"][fed - 1])
		SaveGame.request()
		return
	Hero.flags["dog_tame"] = true
	mode = Mode.HEEL
	Sound.play_at("bark1", global_position, 1.0)
	Hero.changed.emit()
	hud.converse("dog_name", "Aç köpek", "Artık senin", self, func() -> void:
		hud.banner(called(), "Eğilince avın kokusunu alır  ·  yaralıyı tutar, tavşanı getirir")
		SaveGame.save())


# --- The body -----------------------------------------------------------

func _move_limbs(delta: float) -> void:
	super._move_limbs(delta)
	var ease := 1.0 - exp(-7.0 * delta)
	var quiet := _speed < 0.25
	var down := quiet and (_still > 14.0 or (mode == Mode.STRAY and state == State.GRAZE))
	_lie = lerpf(_lie, 1.0 if down else 0.0, ease * 0.6)
	_sit = lerpf(_sit, 1.0 if quiet and not down and (_still > 1.6 or mode == Mode.GUARD) else 0.0, ease * 0.6)
	_point = lerpf(_point, 1.0 if quiet and mode == Mode.POINT else 0.0, ease)
	if _sit > 0.01:
		var tilt := 0.60 * _sit
		var front: Vector3 = _legs[0][0].position
		var turned := Basis(Vector3.RIGHT, tilt) * front
		_body.rotation.x += tilt
		_body.position.y += front.y - turned.y
		_body.position.z += (front.z - turned.z) * 0.6
		for i in 2:
			_legs[i][0].rotation.x -= tilt
			_legs[i + 2][0].rotation.x = lerpf(_legs[i + 2][0].rotation.x, 0.90, _sit)
			_legs[i + 2][1].rotation.x = lerpf(_legs[i + 2][1].rotation.x, -1.85, _sit)
	if _lie > 0.01:
		_body.position.y -= 0.36 * _lie
		for i in 2:
			_legs[i][0].rotation.x = lerpf(_legs[i][0].rotation.x, -0.9, _lie)
			_legs[i][1].rotation.x = lerpf(_legs[i][1].rotation.x, 2.4, _lie)
			_legs[i + 2][0].rotation.x = lerpf(_legs[i + 2][0].rotation.x, 1.2, _lie)
			_legs[i + 2][1].rotation.x = lerpf(_legs[i + 2][1].rotation.x, -2.35, _lie)
	if _point > 0.01:
		_legs[0][0].rotation.x = lerpf(_legs[0][0].rotation.x, 0.55, _point)
		_legs[0][1].rotation.x = lerpf(_legs[0][1].rotation.x, -1.5, _point)
	var up := 0.30 - _pitch * 0.6 - 0.55 * _sit - 0.35 * _point
	if _lie > 0.5:
		up = -0.55
	elif mode == Mode.BRING:
		up = 0.35
	_neck.rotation.x = lerpf(_neck.rotation.x, up - 0.30 * smoothstep(3.0, 9.0, _speed), ease)
	_head.rotation.x = lerpf(_head.rotation.x, 0.15 * _point - 0.12, ease)
	var pant := 0.16 + sin(_t * 15.0) * 0.06 if mode == Mode.HEEL and _still > 1.0 and _still < 14.0 else 0.03
	_jaw.rotation.x = -(0.55 if _snap > 0.12 else (0.28 if mode == Mode.BRING else pant))
	# Curled over the back; straight out behind when it points.
	_tail.rotation.x = lerpf(_tail.rotation.x, 1.15 * _point + 0.5 * _lie, ease)
	_tail.rotation.y = sin(_t * 13.0) * (0.12 + 0.45 * maxf(_wag, 0.35 if mode == Mode.HEEL and _still > 0.3 and _still < 14.0 else 0.0)) * (1.0 - _point)
