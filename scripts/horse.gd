class_name Horse
extends Deer

## A black fjord horse running wild on the western meadow. It lets itself be won
## in three steps: a quiet approach, grain from the hand, and staying on.

enum Mode { WILD, TRUST, TEST, TAME, RIDDEN }

const PASTURE := Vector2(-52, -4)
## Where it waits at home.
const HITCH := Vector2(-2.8, 9.4)
const GRAIN := 3
const HOLD := 9.0
## Height of the rider's hips over the ground.
const SADDLE := 1.50

var mode := Mode.WILD
## Wild horse: how frightened it is, 0 to 1. Then it bolts.
var fear := 0.0
var head_up := false

var _count := 3.0
var _since_up := 0.0
var _grip := 1.0
var _held := 0.0
var _throw := 1.0
var _throw_in := 0.0
var _toss := 0.0
var _beast := Beast.new()
var _tail := Node3D.new()
var _tack := Node3D.new()
var _reins := Node3D.new()
var _use: InteractPoint
var _solid := StaticBody3D.new()
var _shown := false
var _away := 0.0
## Stands still while someone gets on.
var steady := false
var _dip := 0.0


func _stature(_male: bool) -> float:
	leg = 1.0
	chest = 1.1
	amble = 1.2
	dash = 11.5
	voice = "neigh"
	shy = 30.0
	browse = Vector2(-2.3, 1.74)
	return 1.0


func _ready() -> void:
	add_to_group("horse")
	_use = InteractPoint.create("", 1.7, _touched, 1.6, "Interact")
	_use.available = _may_touch
	add_child(_use)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.55, 1.5, 1.7)
	cs.shape = box
	cs.position.y = 0.85
	_solid.collision_layer = 2
	_solid.collision_mask = 0
	_solid.add_child(cs)
	add_child(_solid)


# --- Body ---------------------------------------------------------------

func _build() -> void:
	add_child(_body)
	_beast.wear(self, "horse", Color(1.15, 1.1, 1.06), null, _tail)
	_wear()


## Woven blanket, girth and a rope bridle, once it has a master.
func _wear() -> void:
	_body.add_child(_tack)
	var facts := Beast.facts("horse")
	# Points on the skin with the way out of it: [x, y, z, out x, y, z].
	var on := func(p: Array, off: float) -> Vector3: return Vector3(p[0] + p[3] * off, p[1] + p[4] * off, p[2] + p[5] * off)
	var kit := MeshKit.new()
	var red := Mats.textured("cloth", Color(0.62, 0.16, 0.11), 2.0).duplicate() as StandardMaterial3D
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trim := Mats.textured("cloth", Color(0.85, 0.66, 0.30), 2.0).duplicate() as StandardMaterial3D
	trim.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hide := Mats.flat(Color(0.20, 0.11, 0.06), 0.7)
	var cloth: Array = facts["cloth"]
	var hem := func(row: int, k: int, f: float, off: float) -> Vector3: return (on.call(cloth[row][k], off) as Vector3).lerp(on.call(cloth[row + 1][k], off), f)
	for row in cloth.size() - 1:
		for k in cloth[row].size() - 1:
			var out := Vector3(cloth[row][k][3], cloth[row][k][4], 0).normalized()
			var t := Vector2(row * 0.2, k * 0.2)
			kit.quad(red, [hem.call(row, k, 0.0, 0.02), hem.call(row, k, 1.0, 0.02), hem.call(row, k + 1, 1.0, 0.02), hem.call(row, k + 1, 0.0, 0.02)], [t, t + Vector2(0.2, 0), t + Vector2(0.2, 0.2), t + Vector2(0, 0.2)], Color.WHITE, out)
			for edge: Array in [[0, 0.0, 0.5], [cloth.size() - 2, 0.5, 1.0]]:
				if row == edge[0]:
					kit.quad(trim, [hem.call(row, k, edge[1], 0.023), hem.call(row, k, edge[2], 0.023), hem.call(row, k + 1, edge[2], 0.023), hem.call(row, k + 1, edge[1], 0.023)], [t, t + Vector2(0.1, 0), t + Vector2(0.1, 0.2), t + Vector2(0, 0.2)], Color.WHITE, out)
	var loop := func(into: MeshKit, mat: Material, ring: Array, off: float, thick: float) -> void:
		var pts: Array = []
		var rad: Array = []
		for p: Array in ring:
			pts.append(on.call(p, off))
			rad.append(thick)
		into.tube(mat, pts, rad, 5)
	loop.call(kit, hide, facts["girth"], 0.006, 0.014)
	_tack.add_child(Mats.instance(kit.commit()))
	var rope := MeshKit.new()
	var cord := Mats.flat(Color(0.45, 0.34, 0.20), 0.9)
	var nose: Array = facts["noseband"]
	var crown: Array = facts["crown"]
	loop.call(rope, cord, nose, 0.004, 0.010)
	loop.call(rope, cord, crown, 0.004, 0.010)
	var half := nose.size() / 2
	for side: int in [0, half]:
		var a: Vector3 = on.call(nose[side], 0.008)
		var b: Vector3 = on.call(crown[side], 0.008)
		rope.tube(cord, [a, a.lerp(b, 0.5) + Vector3(signf(a.x) * 0.022, 0, 0), b], [0.009, 0.009, 0.009], 5)
		# Reins lie along the neck to the withers.
		rope.tube(cord, [a, Vector3(signf(a.x) * 0.20, 1.34, -0.72), Vector3(signf(a.x) * 0.22, 1.38, -0.45), Vector3(signf(a.x) * 0.06, 1.52, -0.18)], [0.009, 0.009, 0.009, 0.009], 5)
	_reins.add_child(Mats.instance(rope.commit()))
	_beast.tie("head", _reins)
	_dress()


func _dress() -> void:
	_tack.visible = mode in [Mode.TAME, Mode.RIDDEN]
	_reins.visible = _tack.visible


## At home with its master from an earlier day.
func settle() -> void:
	mode = Mode.TAME
	home = HITCH
	_dress()


func label() -> String:
	return Hero.flags.get("horse_name", "At")


# --- What it does -------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	var hero: Node3D = _hero()
	var far := global_position.distance_to(hero.global_position)
	_solid.process_mode = Node.PROCESS_MODE_DISABLED if mode in [Mode.TEST, Mode.RIDDEN] else Node.PROCESS_MODE_INHERIT
	visible = far < 130.0
	_tail.rotation = Vector3(-0.10 - 0.55 * smoothstep(3.0, 9.0, _speed), 0, sin(_t * 1.9) * 0.14 * (1.0 if sin(_t * 0.7) > 0.0 else 0.2))
	_dip = maxf(_dip - delta * 0.35, 0.0)
	if steady:
		state = State.ALERT
		_heading = _yaw
		_travel(0.0, delta, false, true)
		_body.position.y -= _dip
		return
	match mode:
		Mode.WILD, Mode.TRUST:
			_wild(hero, far, delta)
		Mode.TEST:
			_test(hero, delta)
		Mode.TAME:
			_rest_at_home(hero, far, delta)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _wild(hero: Node3D, far: float, delta: float) -> void:
	if state == State.FLEE:
		_flee -= delta
		_steer -= delta
		if _steer <= 0.0:
			_steer = 0.22
			_heading = _way_out(hero.global_position)
		if _flee <= 0.0:
			state = State.GRAZE
			home = Vector2(position.x, position.z)
			_goal = home
			if home.distance_to(PASTURE) > 32.0:
				# It always drifts back to the good grass.
				home = PASTURE
				_goal = PASTURE
				state = State.WALK
		_travel(dash, delta, true)
		_tell(-1.0)
		return
	var here := Vector2(position.x, position.z)
	if state == State.WALK and far > 16.0:
		_heading = atan2(here.x - _goal.x, here.y - _goal.y)
		if here.distance_to(_goal) < 1.0:
			state = State.GRAZE
		_travel(amble * 1.8, delta, false)
		_tell(-1.0)
		return
	# Head down it is calm; head up it weighs every move.
	_count -= delta
	_since_up += delta
	if _count <= 0.0:
		head_up = not head_up
		_since_up = 0.0
		_count = randf_range(1.5, 2.3) if head_up else randf_range(2.6, 4.2)
		if head_up and far < 18.0:
			Sound.play_at("snort", global_position, 0.0)
	var pace := Vector2(hero.velocity.x, hero.velocity.z).length()
	var near: bool = far < 17.0 and hero.enabled and not Indoors.holds(hero.global_position)
	if mode == Mode.TRUST:
		fear = maxf(fear - delta, 0.0)
		near = false
	elif near and pace > 0.35:
		if pace > 3.0:
			fear += delta * 1.1
		elif head_up and _since_up > 0.55:
			fear += delta * 0.95
		elif not hero.sneaking:
			fear += delta * 0.30
	else:
		fear = maxf(fear - delta * 0.28, 0.0)
	state = State.ALERT if head_up else State.GRAZE
	if near or mode == Mode.TRUST:
		_heading = atan2(position.x - hero.global_position.x, position.z - hero.global_position.z) + 0.9
	_travel(0.0, delta, false, head_up)
	if fear >= 1.0:
		fear = 0.0
		head_up = false
		_tell(-1.0)
		Interactable.hud(self).toast("Ürküp kaçtı. Uzaktan dolan, eğilerek yaklaş")
		_start_run(hero.global_position, 3.2)
		return
	_tell(fear if near and not hero.armed else -1.0)


func _tell(value: float) -> void:
	if value < 0.0:
		if _shown:
			_shown = false
			Interactable.hud(self).set_hold(-1.0)
		return
	_shown = true
	var crouch: bool = _hero().sneaking
	Interactable.hud(self).set_hold(value, "Başını kaldırdı. Dur!" if head_up else ("Otluyor. Yaklaş" if crouch else "Otluyor. Eğil ve yaklaş"), "Çubuk dolarsa kaçar")


func _may_touch() -> bool:
	match mode:
		Mode.WILD:
			_use.prompt_text = "Avucunda buğday uzat" if Inventory.get_amount("wheat") >= GRAIN else "%d buğday gerek" % GRAIN
			return state != State.FLEE and Inventory.get_amount("wheat") >= GRAIN
		Mode.TRUST:
			_use.prompt_text = "Yelesini tut ve bin"
			return true
		Mode.TAME:
			_use.prompt_text = "%s: bin" % label()
			_use.work_time = 0.0
			return true
	_use.prompt_text = ""
	return false


func _touched() -> void:
	match mode:
		Mode.WILD:
			Inventory.add("wheat", -GRAIN)
			mode = Mode.TRUST
			fear = 0.0
			_tell(-1.0)
			Sound.play_at("snort", global_position, 2.0)
			Interactable.hud(self).toast("Elinden yedi. Nefesi sıcak")
		Mode.TRUST:
			_hero().leap_on(self, _begin_test)
		Mode.TAME:
			_hero().leap_on(self, func() -> void: _hero().ride(self))


# --- Staying on ---------------------------------------------------------

func _begin_test() -> void:
	mode = Mode.TEST
	_grip = 1.0
	_held = 0.0
	_throw_in = 1.3
	_throw = 1.0 if randf() < 0.5 else -1.0
	_heading = _yaw
	Sound.play_at("neigh", global_position, 3.0)
	_hero().ride(self, false)


func _test(hero: Node3D, delta: float) -> void:
	if hero.mount != self:
		# Something else pulled the rider off.
		_end_test(false)
		return
	_held += delta
	_throw_in -= delta
	if _throw_in <= 0.0:
		_throw = -_throw if randf() < 0.75 else _throw
		_throw_in = lerpf(1.7, 1.15, _held / HOLD)
		Sound.play_at("snort", global_position, 2.0)
	_toss = lerpf(_toss, _throw, 1.0 - exp(-7.0 * delta))
	# The body pitches one way; the rider has to lean the other.
	var lean: float = hero.wish().x
	if lean * _throw < -0.35:
		_grip = minf(_grip + delta * 0.22, 1.0)
	else:
		_grip -= delta * (0.52 if lean * _throw > 0.35 else 0.34)
	_heading = _yaw + _toss * 0.9
	var here := Vector2(position.x, position.z)
	if here.distance_to(PASTURE) > 14.0:
		_heading = atan2(here.x - PASTURE.x, here.y - PASTURE.y)
	elif _blocked(_yaw, 4.0):
		_heading = _yaw + 1.6
	_travel(3.6, delta, true)
	var kick := absf(sin(_held * 7.0))
	_body.position.y += kick * 0.26
	_body.rotation.x = cos(_held * 7.0) * 0.24
	_body.rotation.z = _toss * 0.24
	_carry(hero)
	Interactable.hud(self).set_hold(maxf(_grip, 0.0), "Sola yaslan!" if _throw > 0.0 else "Sağa yaslan!", "Atın attığı yönün tersine  ·  %d" % ceili(HOLD - _held))
	_shown = true
	if _grip <= 0.0:
		_end_test(false)
	elif _held >= HOLD:
		_end_test(true)


func _end_test(won: bool) -> void:
	var hero := _hero()
	var hud := Interactable.hud(self)
	_tell(-1.0)
	_body.rotation = Vector3.ZERO
	_toss = 0.0
	if won:
		mode = Mode.RIDDEN
		_dress()
		Hero.flags["horse_tame"] = true
		Fame.add_player_fame(10)
		Sound.play("rank", -4.0)
		Folk.deed("horse")
		Hero.write("Batı çayırında yabani bir at vardı. Beni üç kez düşürmek istedi. Sonra başını eğdi.")
		hero.dismount()
		hud.converse("horse_name", "Yabani at", "Artık senin", self, func() -> void:
			hud.toast("%s artık senin  ·  +10 Şöhret" % label())
			SaveGame.request())
		return
	hero.dismount(true)
	mode = Mode.TRUST
	hero.shake(1.0)
	Hero.health = maxf(Hero.health - 6.0, 5.0)
	Sound.play("land", 0.0)
	hud.toast("Seni yere attı. Kalk ve yeniden dene")
	head_up = false


# --- With its master ----------------------------------------------------

func _rest_at_home(hero: Node3D, far: float, delta: float) -> void:
	state = State.GRAZE
	_travel(0.0, delta, false)
	# Left far behind it finds its own way home, out of sight.
	var left := far > 55.0 and not Indoors.holds(hero.global_position)
	_away = _away + delta if left else 0.0
	if _away > 4.0 and Vector2(position.x, position.z).distance_to(HITCH) > 2.0:
		_away = 0.0
		go_home()


func go_home() -> void:
	position = Vector3(HITCH.x, _terrain.get_height(HITCH.x, HITCH.y), HITCH.y)
	_yaw = 0.6


func mounted(own: bool) -> void:
	_tell(-1.0)
	if own:
		mode = Mode.RIDDEN
	state = State.WALK


func left() -> void:
	if mode == Mode.RIDDEN:
		mode = Mode.TAME
		_speed = 0.0
		_body.rotation = Vector3.ZERO


## Under the rider: goes where the rider's own body goes.
func follow(hero: Node3D, yaw: float, pace: float, delta: float) -> void:
	_speed = pace
	_yaw = yaw
	var at := hero.global_position
	position = at
	var ahead: float = _terrain.get_height(at.x - sin(yaw) * 0.7, at.z - cos(yaw) * 0.7) - _terrain.get_height(at.x + sin(yaw) * 0.7, at.z + cos(yaw) * 0.7)
	_pitch = lerpf(_pitch, atan(ahead / 1.4), 1.0 - exp(-8.0 * delta)) if hero.is_on_floor() else lerpf(_pitch, clampf(hero.velocity.y * 0.05, -0.3, 0.3), 1.0 - exp(-8.0 * delta))
	rotation = Vector3(_pitch, yaw, 0)
	state = State.WALK
	_since_print += pace * delta
	if _since_print > (0.9 if pace < 5.0 else 1.9) and hero.is_on_floor():
		_since_print = 0.0
		_hunt.print_hoof(Vector2(at.x, at.z), yaw)
		Sound.play_any("hoof", 3, -7.0 if pace > 4.0 else -12.0)
	_move_limbs(delta)
	_body.position.y -= _dip
	_carry(hero)


## Sets the rider on the back, wherever the back is now.
func _carry(hero: Node3D) -> void:
	if mode == Mode.TEST:
		hero.global_position = global_position
		hero.velocity = Vector3.ZERO
	hero.rig.seat(seat(), _body.global_basis.orthonormalized())


## Where a rider's hips rest.
func seat() -> Vector3:
	return _body.global_transform * Vector3(0, SADDLE - 0.10, 0.07)


## Mane and croup, for the hands of someone getting on.
func holds() -> Array:
	return [_body.global_transform * Vector3(0, SADDLE + 0.02, -0.42), _body.global_transform * Vector3(0, SADDLE - 0.06, 0.30)]


## The back gives under a weight that lands on it.
func sink() -> void:
	_dip = 0.07


func struck(_a: Vector3, _b: Vector3, _ease: float) -> String:
	return ""
