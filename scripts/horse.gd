class_name Horse
extends Deer

## A dun fjord horse running wild on the western meadow. It lets itself be won
## in three steps: a quiet approach, grain from the hand, and staying on.

enum Mode { WILD, TRUST, TEST, TAME, RIDDEN }

const PASTURE := Vector2(-52, -4)
## Where it waits at home.
const HITCH := Vector2(-4.0, 8.5)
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
var _tail := Node3D.new()
var _tack := Node3D.new()
var _reins := Node3D.new()
var _use: InteractPoint
var _solid := StaticBody3D.new()
var _shown := false
var _away := 0.0


func _stature(_male: bool) -> float:
	leg = 1.0
	chest = 1.1
	amble = 1.2
	dash = 11.5
	voice = "neigh"
	shy = 30.0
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
	_wear()


# --- Body ---------------------------------------------------------------

func _build() -> void:
	var back := Color(0.60, 0.47, 0.31)
	var belly := Color(0.78, 0.68, 0.52)
	var cream := Color(0.86, 0.80, 0.68)
	var dark := Color(0.13, 0.10, 0.08)
	var sock := Color(0.24, 0.18, 0.14)
	add_child(_body)
	_body.add_child(_mesh(_trunk(), back, belly, 18))
	# The dark line every fjord horse carries along its spine.
	_body.add_child(_mesh([[Vector3(0, 1.345, 0.70), 0.010, 0.008], [Vector3(0, 1.405, 0.46), 0.030, 0.014], [Vector3(0, 1.362, 0.20), 0.030, 0.014], [Vector3(0, 1.357, -0.05), 0.030, 0.014], [Vector3(0, 1.375, -0.28), 0.030, 0.014], [Vector3(0, 1.40, -0.44), 0.010, 0.008]], dark, dark, 8))
	_neck.position = Vector3(0, 1.20, -0.54)
	_body.add_child(_neck)
	_neck.add_child(_mesh([
		[Vector3(0, -0.20, 0.16), 0.02, 0.03], [Vector3(0, -0.15, 0.11), 0.15, 0.23], [Vector3(0, -0.02, 0.0), 0.172, 0.285], [Vector3(0, 0.13, -0.13), 0.142, 0.235],
		[Vector3(0, 0.29, -0.26), 0.112, 0.185], [Vector3(0, 0.43, -0.37), 0.094, 0.148], [Vector3(0, 0.53, -0.44), 0.082, 0.115], [Vector3(0, 0.58, -0.475), 0.04, 0.05]], back, belly, 16))
	# Standing mane: pale on the outside, black in the middle.
	var crest := [Vector3(0, 0.20, 0.20), Vector3(0, 0.33, 0.045), Vector3(0, 0.47, -0.09), Vector3(0, 0.60, -0.225), Vector3(0, 0.685, -0.34), Vector3(0, 0.70, -0.45)]
	for layer: Array in [[cream, 0.030, 0.060, 0.0], [dark, 0.012, 0.060, 0.030]]:
		var rings: Array = []
		for i in crest.size():
			var k := [0.25, 0.9, 1.15, 1.15, 0.95, 0.35][i] as float
			rings.append([crest[i] + Vector3(0, 0.7, 0.7) * layer[3] * k, layer[1], layer[2] * k])
		_neck.add_child(_mesh(rings, layer[0], layer[0], 8))
	_head.position = Vector3(0, 0.53, -0.45)
	_neck.add_child(_head)
	_head.scale = Vector3.ONE * 1.10
	_head.add_child(_mesh([
		[Vector3(0, 0.06, 0.10), 0.03, 0.03], [Vector3(0, 0.05, 0.065), 0.082, 0.105], [Vector3(0, 0.02, -0.02), 0.106, 0.138], [Vector3(0, -0.035, -0.12), 0.095, 0.124],
		[Vector3(0, -0.105, -0.235), 0.072, 0.092], [Vector3(0, -0.175, -0.345), 0.060, 0.072], [Vector3(0, -0.225, -0.425), 0.064, 0.070], [Vector3(0, -0.252, -0.470), 0.050, 0.054], [Vector3(0, -0.262, -0.488), 0.012, 0.014]], back.lightened(0.04), belly, 14))
	# Pale muzzle and a forelock.
	_head.add_child(_mesh([[Vector3(0, -0.205, -0.395), 0.058, 0.064], [Vector3(0, -0.228, -0.432), 0.067, 0.073], [Vector3(0, -0.256, -0.478), 0.052, 0.055], [Vector3(0, -0.266, -0.495), 0.010, 0.012]], cream.darkened(0.14), cream.darkened(0.22), 12))
	_head.add_child(_mesh([[Vector3(0, 0.19, 0.03), 0.03, 0.02], [Vector3(0, 0.165, -0.05), 0.040, 0.022], [Vector3(0, 0.095, -0.13), 0.030, 0.016], [Vector3(0, 0.02, -0.20), 0.006, 0.006]], dark, cream, 8))
	var kit := MeshKit.new()
	var black := Mats.flat(Color(0.02, 0.015, 0.012), 0.35)
	for s: float in [-1.0, 1.0]:
		kit.tube(black, [Vector3(s * 0.078, 0.045, -0.100), Vector3(s * 0.096, 0.045, -0.104), Vector3(s * 0.101, 0.045, -0.105)], [0.022, 0.018, 0.002], 8)
		kit.tube(Mats.flat(Color(0.10, 0.07, 0.06), 0.9), [Vector3(s * 0.030, -0.235, -0.476), Vector3(s * 0.038, -0.235, -0.496), Vector3(s * 0.040, -0.235, -0.499)], [0.014, 0.011, 0.002], 7)
	_head.add_child(Mats.instance(kit.commit()))
	for s: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(s * 0.055, 0.145, 0.035)
		ear.rotation = Vector3(0.1, 0, -s * 0.22)
		ear.add_child(_mesh([[Vector3.ZERO, 0.022, 0.018], [Vector3(0, 0.05, 0), 0.034, 0.016], [Vector3(0, 0.10, -0.004), 0.022, 0.011], [Vector3(0, 0.135, -0.010), 0.003, 0.003]], back.darkened(0.1), cream, 8))
		_head.add_child(ear)
		_ears.append(ear)
	_tail.position = Vector3(0, 1.28, 0.74)
	_body.add_child(_tail)
	_tail.add_child(_mesh([[Vector3(0, 0.03, -0.03), 0.03, 0.03], [Vector3(0, 0.0, 0.05), 0.048, 0.045], [Vector3(0, -0.16, 0.13), 0.066, 0.060], [Vector3(0, -0.42, 0.15), 0.082, 0.070], [Vector3(0, -0.68, 0.13), 0.066, 0.055], [Vector3(0, -0.86, 0.12), 0.012, 0.012]], dark.lerp(cream, 0.22), dark, 10))
	for front: bool in [true, false]:
		for s: float in [-1.0, 1.0]:
			_leg(front, s, back, sock, dark)


static func _trunk() -> Array:
	return [
		[Vector3(0, 1.16, 0.80), 0.02, 0.03], [Vector3(0, 1.15, 0.76), 0.145, 0.16], [Vector3(0, 1.125, 0.66), 0.235, 0.255], [Vector3(0, 1.10, 0.48), 0.282, 0.31],
		[Vector3(0, 1.075, 0.24), 0.272, 0.298], [Vector3(0, 1.045, 0.0), 0.292, 0.318], [Vector3(0, 1.045, -0.24), 0.285, 0.335], [Vector3(0, 1.075, -0.44), 0.245, 0.33],
		[Vector3(0, 1.10, -0.60), 0.190, 0.265], [Vector3(0, 1.11, -0.70), 0.110, 0.16], [Vector3(0, 1.11, -0.75), 0.02, 0.03]]


func _leg(front: bool, s: float, back: Color, sock: Color, dark: Color) -> void:
	var hip := Node3D.new()
	hip.position = Vector3(s * 0.15, 1.00, -0.46) if front else Vector3(s * 0.155, 1.02, 0.56)
	# Short and sturdy.
	hip.scale = Vector3(1.18, 1.0, 1.14)
	_body.add_child(hip)
	var knee := Node3D.new()
	if front:
		knee.position = Vector3(0, -0.50, 0)
		hip.add_child(_mesh([[Vector3(0, 0.14, 0.02), 0.04, 0.07], [Vector3(0, 0.02, 0.01), 0.098, 0.150], [Vector3(0, -0.18, 0), 0.078, 0.098], [Vector3(0, -0.38, 0), 0.054, 0.060], [Vector3(0, -0.53, 0), 0.050, 0.054]], back, back, 10))
	else:
		knee.position = Vector3(0, -0.48, 0.10)
		hip.add_child(_mesh([[Vector3(0, 0.18, -0.02), 0.05, 0.10], [Vector3(0, 0.04, -0.02), 0.120, 0.220], [Vector3(0, -0.14, -0.04), 0.100, 0.165], [Vector3(0, -0.31, 0.02), 0.064, 0.084], [Vector3(0, -0.44, 0.09), 0.048, 0.060], [Vector3(0, -0.51, 0.10), 0.046, 0.054]], back, back, 10))
	hip.add_child(knee)
	var low := knee.position.y + hip.position.y
	knee.add_child(_mesh([[Vector3(0, 0.04, 0), 0.046, 0.050], [Vector3(0, -0.10, 0), 0.036, 0.042], [Vector3(0, -low + 0.19, 0), 0.032, 0.038], [Vector3(0, -low + 0.12, 0.006), 0.046, 0.054], [Vector3(0, -low + 0.07, -0.016), 0.044, 0.048]], sock, sock, 9))
	var hoof := MeshKit.new()
	hoof.tube(Mats.flat(dark, 0.55), [Vector3(0, -low + 0.085, -0.012), Vector3(0, -low + 0.05, -0.022), Vector3(0, -low, -0.036), Vector3(0, -low - 0.002, -0.036)], [0.044, 0.056, 0.068, 0.002], 10)
	knee.add_child(Mats.instance(hoof.commit()))
	_legs.append([hip, knee, 0.0 if s > 0.0 else PI, front])


## Woven blanket, girth and a rope bridle, once it has a master.
func _wear() -> void:
	_body.add_child(_tack)
	_head.add_child(_reins)
	var rows := _trunk().slice(4, 7)
	var kit := MeshKit.new()
	var red := Mats.textured("cloth", Color(0.62, 0.16, 0.11), 2.0).duplicate() as StandardMaterial3D
	red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trim := Mats.textured("cloth", Color(0.85, 0.66, 0.30), 2.0).duplicate() as StandardMaterial3D
	trim.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hide := Mats.flat(Color(0.20, 0.11, 0.06), 0.7)
	var at := func(t: float, a: float, off: float) -> Vector3:
		var i := mini(int(t), rows.size() - 2)
		var r: Array = [rows[i][0].lerp(rows[i + 1][0], t - i), lerpf(rows[i][1], rows[i + 1][1], t - i), lerpf(rows[i][2], rows[i + 1][2], t - i)]
		return r[0] + Vector3(cos(a) * (r[1] + off), sin(a) * (r[2] + off), 0)
	for band: Array in [[red, 0.10, 1.90, -0.12, 0.022], [trim, 0.02, 0.10, -0.12, 0.021], [trim, 1.90, 1.98, -0.12, 0.021]]:
		for i in 14:
			var a0 := lerpf(band[3], PI - band[3], i / 14.0)
			var a1 := lerpf(band[3], PI - band[3], (i + 1) / 14.0)
			for k in 2:
				var t0 := lerpf(band[1], band[2], k / 2.0)
				var t1 := lerpf(band[1], band[2], (k + 1) / 2.0)
				var mid := (a0 + a1) * 0.5
				kit.quad(band[0], [at.call(t0, a0, band[4]), at.call(t1, a0, band[4]), at.call(t1, a1, band[4]), at.call(t0, a1, band[4])], [Vector2(t0, a0), Vector2(t1, a0), Vector2(t1, a1), Vector2(t0, a1)], Color.WHITE, Vector3(cos(mid), sin(mid), 0))
	var girth: Array = []
	var thick: Array = []
	for i in 19:
		girth.append(at.call(1.25, TAU * i / 18.0, 0.022))
		thick.append(0.016)
	kit.tube(hide, girth, thick, 5)
	_tack.add_child(Mats.instance(kit.commit()))
	var rope := MeshKit.new()
	var cord := Mats.flat(Color(0.45, 0.34, 0.20), 0.9)
	var ring := func(c: Vector3, w: float, h: float, lean: float) -> void:
		var pts: Array = []
		var rad: Array = []
		for i in 13:
			var a := TAU * i / 12.0
			pts.append(c + Vector3(cos(a) * w, sin(a) * h * cos(lean), -sin(a) * h * sin(lean)))
			rad.append(0.010)
		rope.tube(cord, pts, rad, 5)
	ring.call(Vector3(0, -0.150, -0.305), 0.073, 0.088, 0.95)
	ring.call(Vector3(0, 0.035, 0.035), 0.100, 0.135, 0.25)
	for s: float in [-1.0, 1.0]:
		rope.tube(cord, [Vector3(s * 0.073, -0.150, -0.305), Vector3(s * 0.104, 0.0, -0.06), Vector3(s * 0.100, 0.035, 0.035)], [0.009, 0.009, 0.009], 5)
		# Reins lie along the neck to the withers.
		rope.tube(cord, [Vector3(s * 0.073, -0.160, -0.300), Vector3(s * 0.150, -0.26, 0.02), Vector3(s * 0.165, -0.24, 0.30), Vector3(s * 0.05, -0.08, 0.56)], [0.009, 0.009, 0.009, 0.009], 5)
	_reins.add_child(Mats.instance(rope.commit()))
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
	var near: bool = far < 17.0 and hero.enabled and hero.global_position.y < 200.0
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
	_tell(fear if near else -1.0)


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
			return not _hero().armed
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
			_begin_test()
		Mode.TAME:
			_hero().ride(self)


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
	var left := far > 55.0 and hero.global_position.y < 200.0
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
	_carry(hero)


## Sets the rider on the back, wherever the back is now.
func _carry(hero: Node3D) -> void:
	if mode == Mode.TEST:
		hero.global_position = global_position
		hero.velocity = Vector3.ZERO
	var seat := _body.global_transform * Vector3(0, SADDLE - 0.10, 0.07)
	hero.rig.seat(seat, _body.global_basis.orthonormalized())


func struck(_a: Vector3, _b: Vector3, _ease: float) -> String:
	return ""
