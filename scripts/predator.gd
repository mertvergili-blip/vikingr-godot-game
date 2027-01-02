class_name Predator
extends Deer

## Wolf or bear. Keeps to itself until it has made up its mind about the hero;
## then it stalks, strikes, staggers and, if it is a wolf, loses heart.

signal angered(who: Predator)
signal enraged()

enum Act { ROAM, STALK, WINDUP, STRIKE, REEL, RUN, HUNT, EAT }

static var _pelt: ShaderMaterial

var kind := "wolf"
var health := 34.0
var full_health := 34.0
var power := 9.0
## Half its length: blows land on the hide, not on the middle.
var girth := 0.55
var act := Act.ROAM
## Guard open after a parry; the next blow counts for much more.
var broken := false
var furious := false
## Set for a beast that will not run or wander off.
var stand_and_fight := false
var title := ""
## Comes for game or sheep of its own accord.
var hunts := false
## On its way to the pens, firelight or not.
var raider := false
## Only passing through: gone once it is out of sight.
var passing := false
var quarry: Node3D

var _hungry := randf_range(6.0, 24.0)
var _tear := 0.0
var _path := Paths.Route.new()

var _clock := 0.0
var _cool := 1.5
var _hit_done := false
var _charge := false
var _orbit := 1.0 if randf() < 0.5 else -1.0
var _rear := 0.0
var _maw := 0.0
var _bow_low := 0.0
var _jaw := Node3D.new()
var _tail := Node3D.new()
var _mark := Label3D.new()
var _shove := Vector2.ZERO
var _coat: Beast
## Where a bear stands in the water for fish, and how many it still wants.
var fishing := Vector2.INF
var _wants := 5
var _cast := 0.0
var _dip := 0.0
var _chew := 0.0
var _fish: Node3D


func setup_as(what: String, hunt: Node3D, terrain: Node, at: Vector2, big := false) -> void:
	kind = what
	setup(hunt, terrain, at, big)
	add_to_group("game")
	add_to_group("beast")
	_mark.position.y = 1.5 if kind == "wolf" else 2.5
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.font_size = 96
	_mark.outline_size = 24
	_mark.pixel_size = 0.006
	_mark.font = UI.title_font()
	add_child(_mark)


func _stature(male: bool) -> float:
	hoofed = false
	stride = "bear" if kind == "bear" else "trot"
	if kind == "bear":
		title = "Ayı"
		health = 340.0
		power = 20.0
		girth = 1.0
		leg = 0.55
		chest = 0.85
		amble = 0.95
		dash = 8.2
		ears = 0.8
		voice = "bear"
		shy = 45.0
		full_health = health
		return 1.12
	title = "Kurt"
	leg = 0.55
	chest = 0.58
	amble = 1.3
	dash = 9.2
	ears = 1.15
	voice = "growl"
	shy = 30.0
	health = 48.0 if male else 36.0
	full_health = health
	return 1.1 if male else 1.0


# --- Looks --------------------------------------------------------------

static func _hair() -> ShaderMaterial:
	if _pelt == null:
		_pelt = ShaderMaterial.new()
		_pelt.shader = preload("res://assets/shaders/pelt.gdshader")
		_pelt.set_shader_parameter("strands", Mats.tex("strands.png"))
	return _pelt


## Loose hair over the same rings the skin was laid on, lying backwards.
static func _shag(rings: Array, count: int, length: float, back: Color, belly: Color, flow: Vector3, lift := 0.35) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = count * 7 + rings.size()
	if Mats.plain:
		count = count * 2 / 3
	for i in count:
		var f := rng.randf() * (rings.size() - 1.001)
		var k := int(f)
		var t := f - k
		var c: Vector3 = (rings[k][0] as Vector3).lerp(rings[k + 1][0], t)
		var w := lerpf(rings[k][1], rings[k + 1][1], t)
		var h := lerpf(rings[k][2], rings[k + 1][2], t)
		var along: Vector3 = (rings[k + 1][0] - rings[k][0]).normalized()
		var up := Vector3.RIGHT.cross(along).normalized()
		if up.y < 0.0 and absf(along.y) < 0.95:
			up = -up
		var a := rng.randf() * TAU
		var n := (Vector3.RIGHT * cos(a) / w + up * sin(a) / h).normalized()
		var root := c + Vector3.RIGHT * cos(a) * w * 0.96 + up * sin(a) * h * 0.96
		var long := length * rng.randf_range(0.7, 1.25)
		var run := (flow - n * flow.dot(n)).normalized()
		run = (run + Vector3(0, -0.35, 0) * (1.0 - absf(n.y))).normalized()
		var side := run.cross(n).normalized() * long * 0.36
		var tone := belly.lerp(back, smoothstep(-0.75, -0.1, sin(a))).lerp(Color(back.r * 1.35, back.g * 1.3, back.b * 1.2), rng.randf() * 0.5)
		var half := 0.5 * float(rng.randi() % 2)
		var tip := root + run * long + n * long * lift * 0.5
		var mid := root + run * long * 0.5 + n * long * lift * 0.5
		var q := [[root - side, 0.02, 0.0], [root + side, 0.48, 0.0], [mid + side, 0.48, 0.5], [mid - side, 0.02, 0.5], [tip + side * 0.5, 0.40, 1.0], [tip - side * 0.5, 0.10, 1.0]]
		for v: int in [0, 1, 2, 0, 2, 3, 3, 2, 4, 3, 4, 5]:
			st.set_color(tone.darkened(0.25 * (1.0 - q[v][2])))
			st.set_normal((n + Vector3(0, 0.15, 0)).normalized())
			st.set_uv(Vector2(half + q[v][1], q[v][2]))
			st.add_vertex(q[v][0])
	st.index()
	st.set_material(_hair())
	return Mats.instance(st.commit(), false)


func _build() -> void:
	add_child(_body)
	# The leader is darker; in winter the coat pales.
	var tint := Color.WHITE
	if kind == "wolf":
		tint = Color(0.62, 0.60, 0.60) if stag else (Color(1.12, 1.16, 1.22) if GameClock.is_winter() else Color(0.92, 0.90, 0.88))
	_skin(tint)


func _skin(tint: Color) -> void:
	var beast := Beast.new()
	beast.wear(self, kind, tint, _jaw, _tail if kind != "bear" else null)
	_coat = beast
	_head.add_child(_jaw)
	var m: Array = Beast.facts(kind)["mouth"]
	var at := Vector3(0, m[1], m[2])
	var long := 0.045 if kind == "bear" else 0.024
	var up := MeshKit.new()
	_teeth(up, at + Vector3(0, 0.006, 0), m[3], long, true)
	var low := MeshKit.new()
	low.box(Mats.flat(Color(0.45, 0.12, 0.12), 0.5), Transform3D(Basis(), at + Vector3(0, -0.006, long * 2.4)), Vector3(m[3] * 1.3, 0.008, long * 4.5))
	_teeth(low, at + Vector3(0, -0.008, 0.008), m[3] * 0.85, long * 0.8, false)
	beast.fangs(Mats.instance(up.commit()), Mats.instance(low.commit()))


func _teeth(kit: MeshKit, front: Vector3, wide: float, long: float, down: bool) -> void:
	var bone := Mats.flat(Color(0.86, 0.82, 0.70), 0.5)
	var d := -1.0 if down else 1.0
	for s: float in [-1.0, 1.0]:
		kit.tube(bone, [front + Vector3(s * wide, 0, 0.0), front + Vector3(s * wide, d * long * 0.6, -0.002), front + Vector3(s * wide, d * long, 0.004)], [long * 0.24, long * 0.17, 0.001], 6)
		for i in 3:
			var p := front + Vector3(s * wide * 1.08, 0, 0.03 + i * 0.022)
			kit.tube(bone, [p, p + Vector3(0, d * long * 0.42, 0)], [long * 0.16, 0.001], 5)


# --- Mind ---------------------------------------------------------------

func is_alive() -> bool:
	return state != State.DOWN


func angry() -> bool:
	return is_alive() and not act in [Act.ROAM, Act.RUN, Act.HUNT, Act.EAT]


func _process(delta: float) -> void:
	_t += delta
	if state == State.DOWN:
		_collapse(delta)
		return
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var far := global_position.distance_to(hero.global_position)
	visible = far < 130.0
	if far > 115.0 and act == Act.ROAM:
		return
	_cool = maxf(_cool - delta, 0.0)
	_clock -= delta
	_steer -= delta
	var to := Vector2(hero.global_position.x - position.x, hero.global_position.z - position.z)
	var at_hero := atan2(-to.x, -to.y)
	var gap := to.length() - girth
	var want := 0.0
	var urgent := false
	match act:
		Act.ROAM:
			want = _roam(hero, far, delta)
		Act.HUNT:
			urgent = _clock > 0.0
			want = _hunt_down(hero, far, delta)
		Act.EAT:
			want = _feed(hero, far, delta)
		Act.STALK:
			urgent = true
			if not hero.is_alive() or Indoors.holds(hero.global_position) or (far > 46.0 and not stand_and_fight):
				_calm_down()
			elif kind == "wolf" and not raider and Vector2(hero.position.x, hero.position.z).length() < shy - 3.0:
				# It will not follow into the firelight.
				_calm_down()
			elif kind == "wolf" and (_cool > 0.0 or _others_strike()):
				# Circle at a distance, now one way, now the other.
				if randf() < delta * 0.25:
					_orbit = -_orbit
				var ring := clampf((to.length() - 5.5) * 0.35, -1.0, 1.0)
				_steer_to(at_hero + _orbit * lerpf(1.45, 0.3, maxf(ring, 0.0)) + _orbit * maxf(-ring, 0.0) * 1.2)
				want = 2.6 if to.length() < 8.0 else 5.5
			elif gap > (2.6 if kind == "wolf" else 1.9):
				_steer_to(at_hero)
				want = dash * (0.75 if kind == "wolf" else (0.42 if gap < 8.0 else 0.8))
				if kind == "bear" and gap > 4.0 and gap < 9.0 and _cool <= 0.0 and (furious or randf() < delta * 0.8):
					_wind_up(0.75, true)
			else:
				_heading = at_hero
				if _cool <= 0.0:
					_wind_up(0.50 if kind == "wolf" else (0.62 if furious else 0.78), false)
		Act.WINDUP:
			urgent = true
			_heading = at_hero
			if _clock <= 0.0:
				act = Act.STRIKE
				_hit_done = false
				_clock = 1.15 if _charge else (0.42 if kind == "wolf" else 0.40)
				Sound.play_at("swing1", global_position, -6.0)
		Act.STRIKE:
			urgent = true
			if _charge or kind == "wolf":
				want = 9.5
				if _charge and _clock > 0.5:
					_heading = rotate_toward(_heading, at_hero, delta * 0.9)
				if gap < 0.5:
					want = 0.0
			elif gap > 0.7:
				want = 3.0
			_try_to_land(hero, to, gap)
			if _clock <= 0.0:
				act = Act.STALK
				_charge = false
				_orbit = -_orbit
				_cool = randf_range(1.5, 2.8) if kind == "wolf" else randf_range(0.45, 1.0) * (0.6 if furious else 1.0)
		Act.REEL:
			if _clock <= 0.0:
				broken = false
				_mark.text = ""
				act = Act.STALK
		Act.RUN:
			want = dash * (0.8 if health < full_health * 0.5 else 1.0)
			urgent = true
			if _steer <= 0.0:
				_steer = 0.22
				_heading = _way_out(hero.global_position)
			if _clock <= 0.0:
				act = Act.ROAM
				raider = false
				home = Vector2(position.x, position.z)
	if act in [Act.WINDUP, Act.STRIKE]:
		_speed = move_toward(_speed, want, delta * 40.0)
	_travel(want, delta, urgent, act in [Act.WINDUP, Act.STALK, Act.EAT])
	if _shove.length() > 0.02:
		var p := Vector2(position.x, position.z) + _shove * delta
		if _open(p) or not _open(Vector2(position.x, position.z)):
			position.x = p.x
			position.z = p.y
		_shove *= exp(-7.0 * delta)
	if act in [Act.HUNT, Act.ROAM, Act.RUN]:
		for o: Node3D in get_tree().get_nodes_in_group("beast"):
			var gap_to := Vector2(position.x - o.position.x, position.z - o.position.z)
			if o != self and gap_to.length() < 1.5:
				gap_to = gap_to.normalized() if gap_to.length() > 0.01 else Vector2.RIGHT
				position.x += gap_to.x * delta * 2.0
				position.z += gap_to.y * delta * 2.0
	# Never stand inside the hero.
	if to.length() < girth * 0.85 and hero.is_alive():
		var off := -to.normalized() * (girth * 0.85 - to.length())
		position += Vector3(off.x, 0, off.y)


func _roam(hero: Node3D, far: float, delta: float) -> float:
	var here := Vector2(position.x, position.z)
	_listen(hero, far, delta)
	if _notice >= 0.9 and not Indoors.holds(hero.global_position):
		turn_on_hero()
		return 0.0
	if fishing != Vector2.INF and state != State.ALERT:
		return _fish_for(here, delta)
	_hungry -= delta
	if hunts and _hungry <= 0.0:
		_hungry = 8.0
		_pick_quarry()
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(4.0, 9.0)
		_goal = home + Vector2.from_angle(randf() * TAU) * randf_range(3.0, 11.0)
		state = State.WALK if _open(_goal) else State.GRAZE
	if state == State.WALK:
		_heading = atan2(here.x - _goal.x, here.y - _goal.y)
		if here.distance_to(_goal) > 0.6 and not _blocked(_heading, 1.8):
			return amble
		state = State.GRAZE
	elif state == State.ALERT:
		_heading = atan2(position.x - hero.global_position.x, position.z - hero.global_position.z)
		if _notice <= 0.0:
			state = State.GRAZE
	return 0.0


## Stands over the pool, still as a stump, until something moves in it.
func _fish_for(here: Vector2, delta: float) -> float:
	var to := fishing - here
	_heading = atan2(-to.x, -to.y)
	if to.length() > 2.7:
		state = State.WALK
		return amble
	state = State.GRAZE
	_wait = 3.0
	var was := _cast
	_cast += delta
	if _chew > 0.0:
		_chew -= delta
		_cast = 0.0
		if _chew <= 0.0:
			_fish.hide()
			_wants -= 1
			if _wants <= 0:
				home = here + Vector2.from_angle(randf() * TAU) * 14.0
				fishing = Vector2.INF
	elif was < 5.0 and _cast >= 5.0:
		_dip = 1.0
		Sound.play_at("splash", _ground_at(fishing), 0.0)
	elif _cast > 5.7:
		_cast = randf_range(-3.0, 1.5)
		if randf() < 0.5:
			if _fish == null:
				_fish = Toil.fish()
				var m: Array = Beast.facts(kind)["mouth"]
				var held := Node3D.new()
				held.add_child(_fish)
				_coat.tie("jaw", held)
				_fish.position = Vector3(0, m[1] - 0.01, m[2] + 0.03)
				_fish.rotation = Vector3(0, PI * 0.5, 0)
				_fish.scale = Vector3.ONE * 1.5
			_fish.show()
			_chew = 6.0
			Sound.play_at("thrash", global_position, -4.0)
	return 0.0


func _ground_at(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


## The pack settles on one animal: the nearest, but a fawn or a lame one first.
func _pick_quarry() -> void:
	var best: Node3D = null
	var least := 75.0
	var near: Array = get_tree().get_nodes_in_group("flock" if raider else "game")
	for g: Node3D in near:
		if g is Predator or not g.has_method("seized") or not g.visible and not raider:
			continue
		var d := g.global_position.distance_to(global_position)
		if g is Hare:
			d += 30.0
		elif g is Deer and (g.young or g.wounded):
			d *= 0.6
		if d < least or (raider and best == null):
			least = d
			best = g
	if best:
		for w: Predator in get_tree().get_nodes_in_group("beast"):
			if w.hunts and w.act == Act.ROAM and w.global_position.distance_to(global_position) < 40.0:
				w.hunt(best)


func hunt(what: Node3D) -> void:
	if act == Act.ROAM and is_alive():
		quarry = what
		act = Act.HUNT
		state = State.ALERT
		_clock = -1.0
		_tear = 0.0


func _gone_cold(rest: float) -> void:
	quarry = null
	act = Act.ROAM
	state = State.GRAZE
	_hungry = rest
	home = Vector2(position.x, position.z)


func _hunt_down(hero: Node3D, far: float, delta: float) -> float:
	# Blood up, it has eyes for little else; but nobody walks through the chase.
	_listen(hero, far, delta)
	if _notice >= 0.9 and far < (16.0 if raider else 11.0) and not Indoors.holds(hero.global_position):
		turn_on_hero()
		return 0.0
	if not is_instance_valid(quarry):
		_gone_cold(20.0)
		return 0.0
	var here := Vector2(position.x, position.z)
	var at := Vector2(quarry.global_position.x, quarry.global_position.z)
	if quarry.get("taken"):
		act = Act.EAT
		_clock = randf_range(32.0, 48.0)
		return 0.0
	if quarry is Deer and quarry.state == State.DOWN:
		_gone_cold(40.0)
		return 0.0
	var gap := here.distance_to(at)
	var running: bool = _tear > 0.0
	if _steer <= 0.0:
		var aim := _path.aim(here, at) if raider else at
		if running and gap > 5.0 and not raider:
			# Cuts the corner, one from each side.
			aim += Vector2(-sin(quarry.rotation.y), -cos(quarry.rotation.y)) * gap * 0.35 + (at - here).orthogonal().normalized() * _orbit * gap * 0.18
		_steer_to(atan2(here.x - aim.x, here.y - aim.y))
	if not running:
		if gap < (13.0 if raider else 15.0) or (gap < 40.0 and quarry is Deer and quarry.state == State.FLEE):
			_tear = 0.01
			_clock = 15.0
			quarry.chased(self)
			Sound.play_at("growl", global_position, 0.0)
		return 4.6 if gap > 28.0 else 2.6
	_tear += delta
	quarry.chased(self)
	if gap < girth + 0.55:
		if quarry.seized(self):
			_maw = 0.7
			act = Act.EAT
			_clock = randf_range(32.0, 48.0)
			for w: Predator in get_tree().get_nodes_in_group("beast"):
				if w != self and w.quarry == quarry and w.act == Act.HUNT:
					w.act = Act.EAT
					w._clock = _clock + randf_range(-5.0, 3.0)
			return 0.0
		# Shaken off; a step lost.
		_speed *= 0.35
	if _clock <= 0.0 or gap > 52.0:
		_gone_cold(45.0)
	return dash * 1.16


## At the kill: pulling, tearing, a growl at whoever comes too near.
func _feed(hero: Node3D, far: float, delta: float) -> float:
	_listen(hero, far, delta)
	if far < 9.0 and _notice > 0.5 and not Indoors.holds(hero.global_position):
		turn_on_hero()
		return 0.0
	if not is_instance_valid(quarry) or _clock <= 0.0:
		var full := quarry != null
		_gone_cold(300.0 if full else 30.0)
		if passing or raider:
			run_away(16.0)
		return 0.0
	var mid: Vector3 = quarry.belly()
	var to := Vector2(mid.x - position.x, mid.z - position.z)
	# Each at its own side of the body.
	var mine := mid + Vector3(cos(_orbit * 1.1 + 0.6), 0, sin(_orbit * 1.1 + 0.6)) * (girth + 0.38)
	var step := Vector2(mine.x - position.x, mine.z - position.z)
	if step.length() > (0.45 if _tear < 900.0 else 1.4):
		_tear = 1.0
		_heading = atan2(-step.x, -step.y)
		return minf(step.length() * 2.0 + 0.5, 5.0)
	_tear = 999.0
	_heading = atan2(-to.x, -to.y)
	if randf() < delta * 0.35:
		Sound.play_at("growl", global_position, -12.0)
	if randf() < delta * 0.5 and Blood.shown:
		Blood.of(self).drop(mid + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), randf_range(0.08, 0.2))
	return 0.0


func _open(p: Vector2) -> bool:
	if raider:
		return _terrain.get_height(p.x, p.y) > 0.7 and p.length() < 128.0
	return super._open(p)


func _calm_down() -> void:
	act = Act.ROAM
	state = State.GRAZE
	_notice = 0.0
	_mark.text = ""
	home = home if _open(home) else Vector2(position.x, position.z)


## Beasts that noticed the hero make up their mind together.
func turn_on_hero(tell := true) -> void:
	if not act in [Act.ROAM, Act.HUNT, Act.EAT] or not is_alive():
		return
	act = Act.STALK
	state = State.ALERT
	_cool = randf_range(0.8, 2.6) if kind == "wolf" else 0.8
	_mark.text = "!"
	_mark.modulate = Color(1.0, 0.35, 0.25)
	create_tween().tween_callback(func() -> void:
		if not broken:
			_mark.text = "").set_delay(1.3)
	Sound.play_at(voice, global_position, 3.0)
	if tell:
		angered.emit(self)


## A startled beast does not bolt like a deer: it comes to see.
func scare(_from: Vector3) -> void:
	if act == Act.ROAM:
		_notice = maxf(_notice, 0.0 if hunts else 0.6)


func run_away(time := 9.0) -> void:
	if is_alive():
		act = Act.RUN
		state = State.FLEE
		broken = false
		_mark.text = ""
		_clock = time
		_steer = 0.0
		Sound.play_at("whine" if kind == "wolf" else voice, global_position, 0.0)


func _others_strike() -> bool:
	for b: Predator in get_tree().get_nodes_in_group("beast"):
		if b != self and b.act in [Act.WINDUP, Act.STRIKE]:
			return true
	return false


## Heads for an angle, or the nearest open one beside it.
func _steer_to(a: float) -> void:
	if _steer > 0.0:
		return
	_steer = 0.15
	var here := Vector2(position.x, position.z)
	for off: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		if not _blocked(a + off, 1.6 + girth) and _open(here + Vector2(-sin(a + off), -cos(a + off)) * 1.5):
			_heading = a + off
			return
	_heading = a


func _wind_up(time: float, charge: bool) -> void:
	act = Act.WINDUP
	_clock = time
	_charge = charge
	if kind == "bear" or randf() < 0.5:
		Sound.play_at(voice, global_position, 2.0 if charge else -3.0)


func _try_to_land(hero: Node3D, to: Vector2, gap: float) -> void:
	if _hit_done:
		return
	# Jaws meet, or the paw comes down, at one exact moment.
	var moment := gap < 1.0 if (_charge or kind == "wolf") else _clock <= 0.17
	if not moment:
		return
	_hit_done = true
	var ahead := Vector2(-sin(_yaw), -cos(_yaw)).dot(to.normalized())
	if gap < (1.15 if kind == "wolf" or _charge else 1.75) and ahead > 0.3 and hero.is_alive():
		hero.hit(power * (1.3 if _charge else 1.0), self)
		if _charge:
			_clock = minf(_clock, 0.2)


# --- Taking blows -------------------------------------------------------

func break_guard() -> void:
	reel(1.9)
	broken = true
	_mark.text = "Bitir!"
	_mark.modulate = Color(1.0, 0.3, 0.2)


func reel(time: float) -> void:
	if is_alive():
		act = Act.REEL
		_charge = false
		_clock = time
		_speed = 0.0


## A blow from a blade.
func hit(amount: float, from: Node3D) -> void:
	_take(amount * (2.6 if broken else 1.0), from, true)


## An arrow.
func shot(where: String, strength: float, _from: Vector3) -> void:
	arrows_in += 1
	_take((48.0 if where == "heart" else 24.0) * strength, get_tree().get_first_node_in_group("player"), false)


func _take(amount: float, from: Node3D, close: bool) -> void:
	if not is_alive():
		return
	health -= amount * (1.5 if act == Act.ROAM else 1.0)
	_by_hero = from.is_in_group("player")
	wounded = health < full_health * 0.5
	Sound.play_at("hit%d" % (randi() % 2), global_position, 0.0)
	_tufts_fly()
	bleed(global_position - from.global_position, clampf(amount / 30.0, 0.5, 1.6))
	var was_broken := broken
	broken = false
	_mark.text = ""
	var away := Vector2(position.x - from.global_position.x, position.z - from.global_position.z).normalized()
	_shove = away * (4.5 if kind == "wolf" else 1.4)
	_rear = maxf(_rear, 0.15)
	if health <= 0.0:
		_die()
		return
	if act in [Act.ROAM, Act.HUNT, Act.EAT]:
		turn_on_hero()
		return
	if kind == "wolf":
		if health < full_health * 0.35 and not stand_and_fight and randf() < 0.6:
			run_away()
		elif act != Act.RUN:
			reel(0.45)
			Sound.play_at("whine", global_position, -5.0)
		return
	if not furious and health < full_health * 0.5:
		furious = true
		power *= 1.15
		enraged.emit()
		reel(1.1)
		Sound.play_at("bear", global_position, 5.0)
	elif was_broken or (close and act == Act.STALK and randf() < 0.4):
		reel(0.5)


func _tufts_fly() -> void:
	var p := Structures._particles(Vector3(0, chest, 0), 10, 0.6, 0.07, false, [Color(0.35, 0.27, 0.2, 0.9), Color(0.3, 0.06, 0.04, 0.8), Color(0.3, 0.2, 0.15, 0.0)], [1.0, 0.5])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -7, 0)
	add_child(p)
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


var _by_hero := false


func _die() -> void:
	if _by_hero:
		Craft.learn("fight", 4)
		Calling.did("fight", 1)
	_mark.text = ""
	remove_from_group("beast")
	Sound.play_at("whine" if kind == "wolf" else "bear", global_position, 0.0)
	super._die()


func struck(a: Vector3, b: Vector3, ease: float) -> String:
	if state == State.DOWN:
		return ""
	var spots: Array = [[_neck.position + _neck.basis * (_head.position + Vector3(0, 0, -0.08)), 0.13, "heart"], [Vector3(0, 0.60, -0.20), 0.20, "heart"], [Vector3(0, 0.62, 0.10), 0.19, "body"], [Vector3(0, 0.62, 0.32), 0.17, "body"]]
	if kind == "bear":
		spots = [[_neck.position + _neck.basis * (_head.position + Vector3(0, 0, -0.10)), 0.19, "heart"], [Vector3(0, 0.82, -0.35), 0.42, "body"], [Vector3(0, 0.78, 0.15), 0.40, "body"], [Vector3(0, 0.80, 0.60), 0.36, "body"]]
	for s: Array in spots:
		var c: Vector3 = _body.global_transform * s[0]
		if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < (s[1] + ease) * size:
			return s[2]
	return ""


# --- Movement of the body ----------------------------------------------

func _move_limbs(delta: float) -> void:
	super._move_limbs(delta)
	var ease := 1.0 - exp(-10.0 * delta)
	var bear := kind == "bear"
	var wind := act == Act.WINDUP
	var strike := act == Act.STRIKE
	# The bear gets up on its hind legs to strike; the wolf gathers itself low.
	var up := 0.0
	if bear and not _charge:
		up = 1.0 if wind else (0.35 if strike else 0.0)
	if act == Act.REEL and _clock > 0.5:
		up = 0.25 if bear else 0.0
	_rear = lerpf(_rear, up, 1.0 - exp(-(6.0 if wind else 13.0) * delta))
	_bow_low = lerpf(_bow_low, 1.0 if (wind and (not bear or _charge)) else 0.0, ease)
	var tilt := _rear * (0.95 if bear else 0.2)
	_body.rotation.x += tilt - _bow_low * 0.10
	# Pivot at the hind feet.
	var pivot := Vector3(0, _legs[2][0].position.y, _legs[2][0].position.z)
	var turned := Basis(Vector3.RIGHT, tilt) * pivot
	_body.position.y += pivot.y - turned.y - _bow_low * 0.10
	_body.position.z = pivot.z - turned.z
	for i in [2, 3]:
		_legs[i][0].rotation.x -= tilt * 0.95
	if bear and _rear > 0.05:
		for i in 2:
			var swipe := 0.0
			if strike:
				swipe = sin(clampf(1.0 - _clock / 0.40, 0.0, 1.0) * PI) * (1.8 if i == 0 else 0.5)
			_legs[i][0].rotation.x = lerpf(_legs[i][0].rotation.x, 0.9 + swipe * 0.4, _rear)
			_legs[i][0].rotation.z = (1.0 if i == 0 else -1.0) * (0.55 * _rear - swipe * 0.8)
			_legs[i][1].rotation.x = lerpf(_legs[i][1].rotation.x, -0.9 + swipe * 0.5, _rear)
	else:
		for i in 2:
			_legs[i][0].rotation.z = lerpf(_legs[i][0].rotation.z, 0.0, ease)
	if not bear and strike and _clock > 0.1:
		_body.position.y += sin(clampf(1.0 - _clock / 0.42, 0.0, 1.0) * PI) * 0.35
	var hot := act in [Act.STALK, Act.WINDUP, Act.STRIKE]
	_maw = lerpf(_maw, 0.62 if wind or (strike and not _hit_done) else (0.16 if hot or act == Act.HUNT else 0.05), ease)
	_jaw.rotation.x = -_maw
	if act == Act.EAT and _speed < 0.6:
		# Forelegs braced, it pulls and shakes.
		var pull := maxf(sin(_t * 3.1 + _orbit), 0.0)
		_neck.rotation.x = lerpf(_neck.rotation.x, -1.35 + pull * 0.35, ease)
		_neck.rotation.y = sin(_t * 17.0) * 0.16 * pull
		_head.rotation.x = lerpf(_head.rotation.x, 0.30 - pull * 0.2, ease)
		_jaw.rotation.x = -(0.10 + 0.35 * maxf(sin(_t * 6.0), 0.0) * (1.0 - pull))
		_body.rotation.x -= 0.10
		_body.position.z += pull * 0.06
	elif act != Act.ROAM:
		_neck.rotation.y = 0.0
		# Head low and level, eyes on the hero.
		_neck.rotation.x = lerpf(_neck.rotation.x, (-0.50 if not bear else -0.12) - _pitch * 0.6 - tilt * 0.55 + _maw * 0.2, ease)
		_head.rotation.x = lerpf(_head.rotation.x, 0.38 if not bear else 0.0, ease)
		for e in _ears:
			e.rotation.x = lerpf(e.rotation.x, -0.9, ease)
	elif state == State.GRAZE and fmod(_t, 13.0) > 3.0:
		# Nose to the ground, not grazing.
		_neck.rotation.x = lerpf(_neck.rotation.x, -1.0 if not bear else -0.55, ease)
		_head.rotation.x = lerpf(_head.rotation.x, 0.3, ease)
	if _fish and act != Act.ROAM:
		_fish.hide()
		fishing = Vector2.INF
	if fishing != Vector2.INF and act == Act.ROAM and state == State.GRAZE and _speed < 0.3:
		_dip = move_toward(_dip, 0.0, delta * 1.1)
		var down := sin(clampf(_dip, 0.0, 1.0) * PI)
		var chew := clampf(_chew, 0.0, 1.0)
		_neck.rotation.x = lerpf(_neck.rotation.x, lerpf(-0.62 - down * 0.75, -0.30, chew), 1.0 - exp(-14.0 * delta))
		_head.rotation.x = lerpf(_head.rotation.x, lerpf(-0.10 + down * 0.3, 0.15 + sin(_t * 7.0) * 0.06, chew), 1.0 - exp(-14.0 * delta))
		_jaw.rotation.x = -maxf(down * 0.65, chew * (0.20 + 0.10 * sin(_t * 9.0)))
		_body.rotation.x -= 0.06 + down * 0.20
		_body.position.y -= down * 0.10
		for i in 2:
			_legs[i][0].rotation.x += 0.06 + down * 0.20 + (down * 0.5 if i == 0 else 0.0)
	_body.position.y += _leap_fence()
	_tail.rotation.x = lerpf(_tail.rotation.x, -0.45 if hot else (-0.25 if act == Act.RUN else 0.1 + sin(_t * 1.4) * 0.05), ease)
	_tail.rotation.y = sin(_t * 2.0) * 0.12


## Over the fence of the pens in one bound.
func _leap_fence() -> float:
	if not raider:
		return 0.0
	var p := Vector2(position.x, position.z)
	var r := Rect2(-20.0, 13.0, 8.5, 7.0)
	var near := p.clamp(r.position, r.end)
	var d := p.distance_to(near) if not r.has_point(p) else minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y))
	return 1.25 * (1.0 - pow(minf(d / 1.5, 1.0), 2.0))


func _collapse(delta: float) -> void:
	super._collapse(delta)
	_jaw.rotation.x = -0.25
	if kind == "bear":
		var over := smoothstep(0.30, 0.78, _fall)
		_body.rotation = Vector3(_body.rotation.x, 0, _side * over * 1.35)
		_body.position = Vector3(_side * over * 0.62, _body.position.y * (1.0 - over) + over * 0.02, 0)
