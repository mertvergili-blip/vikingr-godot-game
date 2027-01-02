class_name Hunt
extends Node3D

## The woods as hunting ground: the hunter's stand with the father's bow, deer
## in two small herds, and the tracks and blood they leave.

const STAND := Vector2(18.5, -20.5)
const BUTT := Vector2(11.5, -27.5)
const PRINTS := 260
const PRINT_LAST := 260.0
const HARES := 5
## Where the three wolves of Gunnar's errand lie up.
const DEN := Vector2(-46, -44)
## Stag, does and how many of these have a fawn.
const HERDS := [[true, false, false], [false, false]]
const FAWNS := [1, 1]
## Where there is sweet water in the woods, one for each herd.
const SPRINGS := [Vector2(27, -55), Vector2(-49, -37)]
const PENS := Vector2(-16, 16.5)

var _terrain: Node
var _bow: Node3D
var _herds: Array = []
var _day := -1
var _prints := MultiMesh.new()
var _ink := StandardMaterial3D.new()
var _age := PackedFloat32Array()
var _tone := PackedColorArray()
var _next := 0
var _tick := 0.0
var _trail: InteractPoint
## Points along the fresh trail, and the one the hunter is heading for.
var _pack: Array = []
var _hares: Array = []
var _foxes: Array = []
var _was_night := false
var _carrying := false
var _way := PackedVector2Array()
var _ahead := Marker3D.new()
var _springs: Array[Vector2] = []
var _wild_in := 70.0
var _raven_in := 3.0
## Wolves come for the sheep tonight, in so many seconds.
var _raid_in := -1.0
var _raid: Array = []


func _ready() -> void:
	add_to_group("hunt")
	_terrain = get_node("../Terrain")
	_build_stand()
	_build_prints()
	add_child(_ahead)
	_lay_springs.call_deferred()
	SaveGame.loaded.connect(func() -> void: _day = -1)


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


# --- The stand ----------------------------------------------------------

func _build_stand() -> void:
	var root := Node3D.new()
	root.position = _ground(STAND)
	var to := BUTT - STAND
	root.rotation.y = atan2(-to.x, -to.y)
	add_child(root)
	var kit := MeshKit.new()
	var bark := Mats.textured("bark")
	# A rack of two forked posts and a pole, with a hide thrown over it.
	for s: float in [-1.0, 1.0]:
		kit.tube(bark, [Vector3(1.5, -0.3, s * 0.75), Vector3(1.5, 1.35, s * 0.75)], [0.055, 0.045], 7)
		kit.tube(bark, [Vector3(1.5, 1.25, s * 0.75), Vector3(1.5, 1.55, s * 0.84)], [0.035, 0.022], 6)
		kit.tube(bark, [Vector3(1.5, 1.25, s * 0.75), Vector3(1.5, 1.55, s * 0.66)], [0.035, 0.022], 6)
	kit.tube(bark, [Vector3(1.5, 1.40, -1.15), Vector3(1.5, 1.40, 1.15)], [0.038, 0.034], 7)
	var hide := Mats.textured("cloth", Color(0.42, 0.28, 0.18), 2.0)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var z0 := -0.05 + k * 0.17
			var drop0 := 0.62 + 0.12 * sin(k * 2.1)
			var drop1 := 0.62 + 0.12 * sin((k + 1) * 2.1)
			var p := [Vector3(1.5 + s * 0.04, 1.44, z0), Vector3(1.5 + s * 0.04, 1.44, z0 + 0.17), Vector3(1.5 + s * 0.11, 1.44 - drop1, z0 + 0.17), Vector3(1.5 + s * 0.11, 1.44 - drop0, z0)]
			if s < 0.0:
				p.reverse()
			kit.quad(hide, p, [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.7), Vector2(0, 0.7)], Color.WHITE, Vector3(s, 0.2, 0).normalized())
	root.add_child(Mats.instance(kit.commit()))
	var barrel := Structures.barrel()
	barrel.position = Vector3(1.3, 0, -1.55)
	root.add_child(barrel)
	for i in 6:
		var a := Arrow.make()
		a.position = Vector3(1.3 + sin(i * 1.9) * 0.14, 1.42, -1.55 + cos(i * 2.3) * 0.14)
		a.rotation = Vector3(-PI * 0.5 + sin(i * 3.1) * 0.10, 0, cos(i * 1.3) * 0.10)
		root.add_child(a)
	_bow = Bow.new()
	_bow.position = Vector3(1.38, 1.16, -0.42)
	_bow.rotation = Vector3(0, PI * 0.5, PI * 0.46)
	root.add_child(_bow)
	var use := InteractPoint.create("", 1.3, _use_stand)
	use.add_to_group("bow_stand")
	add_child(use)
	use.global_position = root.to_global(Vector3(0.9, 0, -0.6))
	_stand_point = use
	_build_butt()


var _stand_point: InteractPoint


## Packed straw with painted rings.
func _build_butt() -> void:
	var at := _ground(BUTT)
	var to := STAND - BUTT
	var body := StaticBody3D.new()
	body.set_meta("butt", true)
	body.position = at + Vector3.UP * 1.25
	body.rotation.y = atan2(to.x, to.y)
	add_child(body)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.25, 1.25, 0.26)
	cs.shape = box
	body.add_child(cs)
	var kit := MeshKit.new()
	var straw := Mats.textured("thatch", Color(1.35, 1.2, 0.9))
	kit.tube(straw, [Vector3(0, 0, 0.13), Vector3(0, 0, 0.125), Vector3(0, 0, -0.12), Vector3(0, 0, -0.13)], [0.001, 0.64, 0.64, 0.001], 24)
	var rings := [[0.50, Color(0.75, 0.71, 0.62)], [0.38, Color(0.46, 0.11, 0.08)], [0.26, Color(0.75, 0.71, 0.62)], [0.13, Color(0.46, 0.11, 0.08)]]
	for i in rings.size():
		var z := 0.134 + i * 0.003
		kit.tube(Mats.flat(rings[i][1]), [Vector3(0, 0, z + 0.001), Vector3(0, 0, z)], [0.001, rings[i][0]], 24)
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.textured("bark"), [Vector3(s * 0.45, 0.75, -0.16), Vector3(s * 0.62, -1.5, 0.12)], [0.045, 0.055], 7)
	kit.tube(Mats.textured("bark"), [Vector3(0, 0.6, -0.17), Vector3(0, -1.5, -0.95)], [0.045, 0.055], 7)
	body.add_child(Mats.instance(kit.commit()))


func _use_stand() -> void:
	var hud := Interactable.hud(self)
	if not Hero.bow:
		Hero.bow = true
		Hero.arrows = 12
		get_tree().call_group("player", "dress")
		Sound.play("quest", -6.0)
		hud.banner("Babanın yayı", "Yay düğmesini basılı tut, nişan al, bırak" if UI.touch() else "Sağ tıkı basılı tut, nişan al, bırak")
		Hero.write("Gunnar babamın yayını saklamış. Kirişini gerdim, hâlâ sağlam.")
		Hero.changed.emit()
		SaveGame.request()
		return
	if Hero.arrows >= Hero.MAX_ARROWS:
		hud.toast("Sadağın dolu")
	elif Inventory.get_amount("wood") < 1:
		hud.toast("Ok yapmak için odun lazım")
	else:
		Inventory.add("wood", -1)
		Hero.arrows = mini(Hero.arrows + 4, Hero.MAX_ARROWS)
		Sound.play("chop1", -9.0)


# --- Herds --------------------------------------------------------------

func _process(delta: float) -> void:
	_bow.visible = not Hero.bow
	_stand_point.prompt_text = "Babanın yayını al" if not Hero.bow else "Ok yap  (1 odun, 4 ok)"
	_fade_prints(delta)
	if not SaveGame.active:
		return
	if _day != GameClock.day:
		_day = GameClock.day
		_new_day()
	_watch_night()
	_watch_wild(delta)
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero.beaten and hero.arena.z == 0.0 and not _carrying and not Journey.away():
		_carry_home(hero)


# --- Wolves, and what the night brings ----------------------------------

func _lay_springs() -> void:
	for i in 4:
		await get_tree().physics_frame
	var forge: Forge = get_node("../Forge")
	for i in SPRINGS.size():
		var at: Vector2 = forge._free_spot(SPRINGS[i])
		_springs.append(at)
		add_child(forge.spring(at, 10 + i))
	for i in _herds.size():
		for d: Variant in _herds[i]:
			if is_instance_valid(d):
				d.spring = _springs[i]
	var flock := get_tree().get_nodes_in_group("source_wool")
	for k in [0, 2]:
		if k < flock.size():
			flock[k].bear_lamb()


## Out in the woods the hunt goes on without anybody: wolves run down a deer
## where the hero can see it. And some nights they come for the sheep.
func _watch_wild(delta: float) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_raid = _raid.filter(func(w: Variant) -> bool: return is_instance_valid(w) and w.is_alive() and w.raider)
	if _raid_in > 0.0:
		_raid_in -= delta
		if _raid_in <= 0.0 and hero.arena.z == 0.0 and not Uprising.raging and not Journey.away():
			raid()
	for w: Variant in _pack:
		if is_instance_valid(w) and w.passing and w._hungry > 30.0 and w.act == Predator.Act.ROAM and w.global_position.distance_to(hero.global_position) > 55.0:
			w.queue_free()
	_raven_in -= delta
	if _raven_in <= 0.0:
		_raven_in = 3.0
		for c: Node3D in get_tree().get_nodes_in_group("carcass"):
			c.set_meta("lain", int(c.get_meta("lain", 0)) + 1)
			if int(c.get_meta("lain")) == 4:
				for i in 4:
					var r := Raven.new()
					r.feast = c
					r.rank = i
					add_child(r)
	_wild_in -= delta
	if _wild_in > 0.0:
		return
	_wild_in = randf_range(70.0, 130.0)
	var at := Vector2(hero.global_position.x, hero.global_position.z)
	if at.length() < 36.0 or hero.arena.z != 0.0 or not Hero.has("first_hunt") or not _pack.is_empty() or Uprising.raging or Journey.away() or Hero.has("wolf_hunt") and not Hero.has("wolves_gone"):
		return
	stage_hunt(at)


## Lets two wolves loose behind the nearest herd. False if none is about.
func stage_hunt(at: Vector2) -> bool:
	var herd: Array = []
	var near := 75.0
	for h: Array in _herds:
		for d: Variant in h:
			if is_instance_valid(d) and d.state != Deer.State.DOWN and at.distance_to(Vector2(d.position.x, d.position.z)) < near:
				near = at.distance_to(Vector2(d.position.x, d.position.z))
				herd = [d]
	if herd.is_empty():
		return false
	var mark: Deer = herd[0]
	var p := Vector2(mark.position.x, mark.position.z)
	var away := at.direction_to(p)
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var from := p + away.rotated(turn) * 27.0
		if mark._open(from):
			for i in 2:
				var w := release("wolf", from + Vector2(i * 2.0, i * 1.3), i == 0)
				w.passing = true
				w.hunts = true
				w._hungry = 0.5 + i * 0.1
				_pack.append(w)
			return true
	return false


## Down from the hills to the pens, through the dark between the houses.
func raid() -> void:
	var from := Vector2(-52, 20)
	for turn in 80:
		var p := Vector2(randf_range(-62, -42), randf_range(-8, 24))
		if _terrain.get_height(p.x, p.y) > 1.2 and _terrain.slope(p.x, p.y) < 0.5:
			from = p
			break
	for i in (1 if Steading.built("tower") else 2):
		var w := release("wolf", from + Vector2(i * 1.8, i), i == 0)
		w.raider = true
		w.hunts = true
		w.passing = true
		w._hungry = 0.2
		_pack.append(w)
		_raid.append(w)
	Hero.flags["raid_day"] = GameClock.day
	Sound.play("howl", -5.0)
	Interactable.hud(self).toast("Kuleden haber: batıdan bir kurt iniyor" if Steading.built("tower") else "Kurtlar ağıla iniyor! Koyunları koru")
	get_tree().call_group("dog", "bark_at_night")


## Some nights a pack comes down from the hills; winter makes them bold.
func _watch_night() -> void:
	var night := GameClock.get_period() == "night"
	_pack = _pack.filter(func(w: Variant) -> bool: return is_instance_valid(w) and w.is_alive())
	if night and not _was_night and not Uprising.raging and _pack.is_empty() and Hero.has("first_hunt") and not Hero.favour("thor") and randf() < (0.65 if GameClock.is_winter() else 0.3):
		var hero: Node3D = get_tree().get_first_node_in_group("player")
		release_pack(_wild(randf() * TAU, hero.global_position), 3 if GameClock.is_winter() else 2)
		Sound.play("howl", -9.0)
		Interactable.hud(self).toast("Ormanda kurtlar uluyor")
	if _was_night and not night and not Hero.has("wolf_hunt"):
		for w: Predator in _pack:
			if w.act == Predator.Act.ROAM:
				w.queue_free()
		_pack.clear()
	if night and not _was_night and _pack.is_empty() and GameClock.day >= 3 and Hero.has("met_halvard") and GameClock.day - int(Hero.flags.get("raid_day", -9)) >= 5 and not Hero.favour("thor") and randf() < 0.4:
		_raid_in = randf_range(8.0, 30.0)
	if not night:
		_raid_in = -1.0
	_was_night = night
	if Hero.has("wolf_hunt") and not Hero.has("wolves_gone") and _pack.is_empty() and not _carrying:
		release_pack(DEN, 3)


func release_pack(at: Vector2, count: int) -> void:
	for i in count:
		var w := release("wolf", at + Vector2.from_angle(i * 2.1) * randf_range(1.5, 4.0), i == 0)
		w.hunts = at != DEN
		_pack.append(w)


func release(kind: String, at: Vector2, big := false) -> Predator:
	var b := Predator.new()
	add_child(b)
	b.setup_as(kind, self, _terrain, at, big)
	b.bolted.connect(_alarm.bind(b))
	b.fell.connect(_down)
	b.angered.connect(func(who: Predator) -> void:
		for o: Predator in _pack:
			if is_instance_valid(o) and o != who and o.global_position.distance_to(who.global_position) < 30.0:
				o.turn_on_hero(false))
	return b


func clear_beasts() -> void:
	for b: Predator in get_tree().get_nodes_in_group("beast"):
		b.queue_free()
	_pack.clear()


## Somewhere in the deep woods, in about this direction.
func _wild(a: float, hero: Vector3, near := 62.0, far := 92.0) -> Vector2:
	for turn in 200:
		a += randf_range(-0.5, 0.5)
		var p := Vector2(cos(a), sin(a)) * randf_range(near, far)
		var y: float = _terrain.get_height(p.x, p.y)
		if y > 1.6 and y < 30.0 and _terrain.slope(p.x, p.y) < 0.5 and p.distance_to(Vector2(hero.x, hero.z)) > 34.0:
			return p
	return DEN


## Found in the snow and brought home: it costs half a day and some pride.
func _carry_home(hero: Node3D) -> void:
	_carrying = true
	Sound.battle = false
	await get_tree().create_timer(2.2).timeout
	hero.set_enabled(false)
	await Curtain.close(1.0)
	for b: Predator in get_tree().get_nodes_in_group("beast"):
		if not b.stand_and_fight:
			b.queue_free()
	_pack.clear()
	hero.recover()
	Hero.health = 45.0
	var lost := Inventory.get_amount("meat") / 2
	Inventory.add("meat", -lost)
	hero.place(Life.HOME * Vector3(-1.2, 0.1, -1.2), 2.1)
	var found: Array = get_tree().get_first_node_in_group("feud").lines()
	if found.is_empty():
		found = get_tree().get_first_node_in_group("errands").beaten()
	if found.is_empty():
		found = get_tree().get_first_node_in_group("long_foe").beaten()
	get_tree().call_group("cabin", "abandon")
	get_tree().call_group("feud", "abandon")
	if found.is_empty():
		found = ["Karanlık. Sonra birinin omzu. Sonra hiçbir şey.", "Gunnar seni ormanda bulmuş. 'Bir dahaki sefere' demiş, 'dizinin üstünde değil, ayakta bekle.'"]
		Hero.write("Ormanda yere düştüm. Gunnar beni sırtında taşımış.")
	await Curtain.tell(found)
	GameClock.time_of_day = fmod(GameClock.time_of_day + 0.25, 1.0)
	hero.set_enabled(true)
	await Curtain.open(1.2)
	Interactable.hud(self).banner("Babanın evi", "Yaraların sarılmış" + ("" if lost == 0 else "  ·  %d et yolda kaldı" % lost))
	_carrying = false
	SaveGame.save()


## Fresh deer for those taken, and a fresh trail from the wood's edge.
func _new_day() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_herds.resize(HERDS.size())
	for i in HERDS.size():
		var alive: Array = (_herds[i] if _herds[i] else []).filter(func(d: Variant) -> bool: return is_instance_valid(d) and d.state != Deer.State.DOWN)
		if alive.is_empty():
			var at := _pasture(i, hero.global_position)
			for male: bool in HERDS[i]:
				alive.append(_birth(at + Vector2.from_angle(randf() * TAU) * randf_range(1.5, 5.0), male))
			for k: int in FAWNS[i]:
				var dam: Deer = alive[alive.size() - 1 - k]
				alive.append(_birth(dam.home + Vector2(1.2, 0.8), false, dam))
			if i < _springs.size():
				for d: Deer in alive:
					d.spring = _springs[i]
		_herds[i] = alive
	_hares = _hares.filter(func(h: Variant) -> bool: return is_instance_valid(h) and h.state != Deer.State.DOWN)
	while _hares.size() < HARES:
		var h := Hare.new()
		add_child(h)
		h.setup(self, _terrain, _wild(randf() * TAU, hero.global_position, 33.0, 60.0), false)
		h.add_to_group("game")
		h.fell.connect(_down)
		_hares.append(h)
	_foxes = _foxes.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.state != Deer.State.DOWN)
	while _foxes.size() < 2:
		var f := Fox.new()
		add_child(f)
		f.setup(self, _terrain, _wild(randf() * TAU, hero.global_position, 38.0, 66.0), false)
		f.add_to_group("game")
		f.fell.connect(_down)
		_foxes.append(f)
	# When the salmon run, a bear may come down to fish; it means no harm yet.
	var bears := get_tree().get_nodes_in_group("bear")
	if GameClock.season() in [1, 2] and not _springs.is_empty() and bears.is_empty() and GameClock.day > 2 and randf() < 0.35:
		bear_to_fish(randi() % _springs.size())
	if GameClock.is_winter():
		# Asleep under the snow until spring.
		for b: Predator in bears:
			if b.act == Predator.Act.ROAM and not b.stand_and_fight and b.global_position.distance_to(hero.global_position) > 60.0:
				b.queue_free()
	# Once in a long while something much bigger leaves its mark.
	if Hero.has("first_hunt") and not GameClock.is_winter() and randf() < 0.05 and get_tree().get_nodes_in_group("bear").is_empty():
		release("bear", _wild(randf() * TAU, hero.global_position, 78.0, 108.0)).add_to_group("bear")
		Folk.untold.append("Gunnar ormanda kocaman pençe izleri görmüş. Ayı inmiş.")
	_lay_trail()


func bear_to_fish(i: int) -> Predator:
	var at: Vector2 = _springs[i]
	var b := release("bear", at + at.normalized() * 9.0)
	b.add_to_group("bear")
	b.fishing = at
	Folk.untold.append("Gunnar söyledi: ormandaki kaynakta bir ayı balık tutuyormuş. Uzaktan izleyen zarar görmezmiş.")
	return b


func _birth(at: Vector2, male: bool, dam: Deer = null) -> Deer:
	var d := Deer.new()
	d.young = dam != null
	d.mother = dam
	add_child(d)
	d.setup(self, _terrain, at, male)
	d.add_to_group("game")
	d.bolted.connect(_alarm.bind(d))
	d.fell.connect(_down)
	return d


## One herd feeds in the woods above the stand, the other further west.
func _pasture(i: int, hero: Vector3) -> Vector2:
	# Near water, if nobody is standing there.
	var by: Vector2 = _springs[i] if i < _springs.size() else SPRINGS[i]
	for turn in 60:
		var p := by + Vector2.from_angle(randf() * TAU) * randf_range(9.0, 20.0)
		var y: float = _terrain.get_height(p.x, p.y)
		if p.length() > 36.0 and y > 1.6 and y < 24.0 and _terrain.slope(p.x, p.y) < 0.5 and p.distance_to(Vector2(hero.x, hero.z)) > 32.0:
			return p
	for turn in 200:
		var a: float = [-1.1, -2.5][i] + randf_range(-0.45, 0.45)
		var p := Vector2(cos(a), sin(a)) * randf_range(56.0, 78.0)
		var y: float = _terrain.get_height(p.x, p.y)
		if y > 1.6 and y < 24.0 and _terrain.slope(p.x, p.y) < 0.5 and p.distance_to(Vector2(hero.x, hero.z)) > 32.0:
			return p
	return Vector2(cos([-1.1, -2.5][i]), sin([-1.1, -2.5][i])) * 62.0


func _alarm(from: Vector3, who: Deer) -> void:
	for d: Deer in get_tree().get_nodes_in_group("game"):
		if d != who and d.global_position.distance_to(who.global_position) < 22.0:
			d.scare(from)


func _down(d: Deer) -> void:
	d.remove_from_group("game")
	var wolf: bool = d is Predator and d.kind == "wolf"
	var fox := d is Fox
	var bear: bool = d is Predator and d.kind == "bear"
	if wolf and Hero.has("wolf_hunt") and not Hero.has("wolves_gone"):
		_count_wolf()
	var young: bool = not d is Predator and d.young
	if wolf and d.raider:
		_guarded()
	var what := "wolf" if fox else "hare" if d is Hare else String(d.kind) if d is Predator else "fawn" if young else "deer" if d.stag else "doe"
	var p := Carcass.lay(d, what, "Tilkiyi yüz" if fox else "Kurdu yüz" if wolf else ("Ayıyı yüz" if bear else ("Tavşanı yüz" if d is Hare else "Geyiği yüz")))
	p.reward = func() -> void:
		if not wolf and not fox:
			var whole := 10 if bear else (1 if d is Hare else (2 if young else 6 if d.stag else 4))
			# Wolves leave the worse half.
			p.gain("meat", maxi(whole / 2, 1) if d.taken else whole)
		if not d is Hare:
			p.gain.call_deferred("hide", 3 if bear else 1)
		Hero.arrows = mini(Hero.arrows + d.arrows_in, Hero.MAX_ARROWS)
		if bear:
			_bear_skinned()
		if not Hero.has("first_hunt") and not d is Hare and not fox and not wolf and not d.taken:
			Hero.flags["first_hunt"] = true
			Hero.write("İlk geyiğimi vurdum. Ormana eti için teşekkür ettim.")
			Fame.add_player_fame(5)
			Hero.changed.emit()
	add_child(p)
	p.global_position = d.global_position
	d.set_meta("spoil", p)
	d.add_to_group("spoils")


## The last of the raiders is dead or gone, and the sheep are alive.
func _guarded() -> void:
	if _raid.any(func(w: Variant) -> bool: return is_instance_valid(w) and w.is_alive() and w.raider and w.act != Predator.Act.RUN):
		return
	if get_tree().get_nodes_in_group("flock").any(func(s: Node) -> bool: return s.taken):
		return
	Fame.add_player_fame(4)
	Interactable.hud(self).toast("Sürüyü korudun  ·  +4 şöhret")
	Hero.write("Gece kurtlar ağıla indi. Koyunların önünde ben duruyordum.")


## Three are asked for. The last one, a she-wolf, would rather run.
func _count_wolf() -> void:
	var left := _pack.filter(func(w: Variant) -> bool: return is_instance_valid(w) and w.is_alive()).size()
	var hud := Interactable.hud(self)
	if left == 1:
		for w: Predator in _pack:
			if is_instance_valid(w) and w.is_alive():
				w.run_away(25.0)
				w.health = minf(w.health, 20.0)
		hud.toast("Sonuncusu kaçıyor. Karnı şiş, yavrulu bir dişi")
		Hero.flags["wolves_gone"] = true
		Hero.flags["wolf_spared"] = true
	elif left == 0:
		Hero.flags["wolves_gone"] = true
		Hero.flags.erase("wolf_spared")
	else:
		hud.toast("Kalan kurt: %d" % left)
	Hero.changed.emit()
	SaveGame.request()


## The hide of a bear is worn, not sold.
func _bear_skinned() -> void:
	if Hero.has("bear_slain"):
		return
	Hero.flags["bear_slain"] = true
	Hero.pelt = true
	Hero.might += 2
	Fame.add_player_fame(20)
	Hero.write("Bir ayıyla tek başıma yüz yüze geldim. Postu şimdi omuzlarımda, hâlâ sıcak.")
	get_tree().call_group("player", "dress")
	Sound.play("rank", -3.0)
	Interactable.hud(self).banner("Ayı postu", "Onu omuzlarına attın  ·  +2 cesaret, +20 şöhret")
	get_tree().call_group("cabin", "done")
	Folk.on_flag("bear_slain")
	get_tree().create_timer(3.2).timeout.connect(func() -> void:
		Interactable.hud(self).converse("bear_name", "Dağ", "Kimse yok, yalnız sen", null))
	Hero.changed.emit()
	SaveGame.request()


# --- Tracks -------------------------------------------------------------

func _build_prints() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.25, 0.32)
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.vertex_color_use_as_albedo = true
	_ink.albedo_texture = Mats.tex("hoof.png")
	_ink.roughness = 1.0
	_ink.render_priority = -1
	_ink.emission_enabled = true
	_ink.emission = Color(1.0, 0.72, 0.30)
	_ink.emission_energy_multiplier = 0.0
	quad.material = _ink
	_prints.transform_format = MultiMesh.TRANSFORM_3D
	_prints.use_colors = true
	_prints.mesh = quad
	_prints.instance_count = PRINTS
	_age.resize(PRINTS)
	_age.fill(PRINT_LAST)
	_tone.resize(PRINTS)
	for i in PRINTS:
		_prints.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
		_prints.set_instance_color(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _prints
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))
	add_child(mi)


func print_hoof(at: Vector2, yaw: float, blood := false, hoof := true) -> void:
	var side := Vector2(cos(yaw), -sin(yaw)) * (0.10 if _next % 2 == 0 else -0.10)
	if hoof:
		_mark(at + side, yaw, Color(0.07, 0.045, 0.03, 0.55), 1.0)
	if blood:
		_mark(at - side * randf_range(0.2, 1.6), randf() * TAU, Color(0.34, 0.015, 0.01, 0.92), randf_range(0.7, 1.5))


func _mark(p: Vector2, yaw: float, tone: Color, size: float) -> void:
	var y: float = _terrain.get_height(p.x, p.y)
	var n := Vector3(_terrain.get_height(p.x - 0.2, p.y) - _terrain.get_height(p.x + 0.2, p.y), 0.4, _terrain.get_height(p.x, p.y - 0.2) - _terrain.get_height(p.x, p.y + 0.2)).normalized()
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := ahead.cross(n).normalized()
	ahead = n.cross(side).normalized()
	_prints.set_instance_transform(_next, Transform3D(Basis(side * size, n, -ahead * size), Vector3(p.x, y + 0.03, p.y)))
	_prints.set_instance_color(_next, tone)
	_tone[_next] = tone
	_age[_next] = 0.0
	_next = (_next + 1) % PRINTS


## Crouching, the hunter reads the ground: tracks catch the eye.
func _fade_prints(delta: float) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_ink.emission_energy_multiplier = move_toward(_ink.emission_energy_multiplier, 1.8 if hero and hero.sneaking and Hero.bow else 0.0, delta * 2.5)
	if hero and not _way.is_empty():
		_ahead.global_position = _ground(_way[0])
		if _ahead.global_position.distance_to(hero.global_position) < 5.0 and Hero.has("read_tracks"):
			_way.remove_at(0)
	_tick += delta
	if _tick < 1.0:
		return
	for i in PRINTS:
		if _age[i] < PRINT_LAST:
			_age[i] += _tick
			var c := _tone[i]
			c.a *= 1.0 - smoothstep(PRINT_LAST * 0.7, PRINT_LAST, _age[i])
			_prints.set_instance_color(i, c)
	_tick = 0.0


## Hoof prints lead from near the stand to where the nearer herd feeds now.
func _lay_trail() -> void:
	if is_instance_valid(_trail):
		_trail.queue_free()
	var herd: Array = _herds[0]
	if herd.is_empty():
		return
	var goal: Vector2 = herd[0].home
	var p := goal.normalized() * 35.0
	_trail = InteractPoint.create("İzlere bak", 1.2, _read_trail)
	_trail.available = func() -> bool: return Hero.bow
	_trail.add_to_group("fresh_tracks")
	add_child(_trail)
	_trail.global_position = _ground(p)
	_way.clear()
	var count := int(p.distance_to(goal) / 0.62)
	for i in mini(count, 110):
		var on := atan2(p.x - goal.x, p.y - goal.y) + sin(i * 0.16) * 0.5
		p += Vector2(-sin(on), -cos(on)) * 0.62
		print_hoof(p, on)
		if i % 14 == 13:
			_way.append(p)


func _read_trail() -> void:
	var goal: Vector2 = _herds[0][0].home if is_instance_valid(_herds[0][0]) else Vector2(0, -60)
	var far := Vector2(_trail.position.x, _trail.position.z).distance_to(goal)
	Interactable.hud(self).toast("Taze geyik izi. %d adım ötede otluyorlar. Eğil, yavaş git" % (roundi(far / 7.5) * 10))
	Hero.flags["read_tracks"] = true
	Hero.changed.emit()
	_trail.queue_free()
