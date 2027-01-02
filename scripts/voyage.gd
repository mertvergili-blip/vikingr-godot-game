extends Node3D

## Three days at sea in under a minute: keep the bow to the waves.

const SPEECH := ["Kıyı göründükçe küçülür, sonra yalnızca sen kalırsın.", "Babam bu dümeni sağ eliyle tutardı. Sen de öyle tutuyorsun.", "Rüzgâr kimsenin adamı değildir. Yelkeni ona göre çevir."]

var _ship: Node3D
var _hero: Node3D
var _t := 0.0
var _water: ShaderMaterial
var _storm := 0.0
var _storm_goal := 0.0
var _wave_side := 0
var _wave_in := 0.0
var _waves := 0
var _hits := 0
var _sail_node: Node3D
var _sheets: Array[MeshInstance3D] = []
var _gauge: WindGauge
## Side the wind comes from and where the yard stands, both -1..1.
var _wind := 0.0
var _wind_goal := 0.55
var _shift_in := 11.0
var _yard := 0.0
var _haul := 1.0
var _was_hauling := false
var _reef := 0.0
var _way := 0.0
var _filled := 0.0
var _sailed := 0.0
var _speaker := "Gemici"
var _asked := false
var _done := false
var _heel := 0.0
var _flash := 0.0
@onready var _weather: Node = $Weather


func _enter_tree() -> void:
	GameClock.time_of_day = 0.66
	GameClock.set_process(false)


func _ready() -> void:
	_water = ShaderMaterial.new()
	_water.shader = load("res://assets/shaders/water.gdshader")
	_water.set_shader_parameter("normal_tex", Mats.tex("water_n.jpg"))
	_water.set_shader_parameter("noise_tex", Mats.tex("noise.jpg"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 110
	for z in n + 1:
		for x in n + 1:
			# Finer near the ship, coarse towards the horizon.
			var u := (x / float(n) - 0.5) * 2.0
			var v := (z / float(n) - 0.5) * 2.0
			st.set_color(Color(1, 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(u * absf(u) * 420.0 + u * 60.0, 0, v * absf(v) * 420.0 + v * 60.0))
	for z in n:
		for x in n:
			var i := z * (n + 1) + x
			for k: int in [i, i + n + 1, i + 1, i + 1, i + n + 1, i + n + 2]:
				st.add_index(k)
	var sea := $Terrain/Water as MeshInstance3D
	sea.mesh = st.commit()
	sea.material_override = _water
	_ship = Structures.longship(Color(0.50, 0.12, 0.09), Color(0.88, 0.79, 0.62), true)
	add_child(_ship)
	for c: Node in _ship.find_children("*", "StaticBody3D", true, false):
		c.queue_free()
	_hero = $Player
	_hero.reparent(_ship, false)
	_hero.position = Vector3(0.3, 0.62, 4.75)
	# Raised stern deck and the tiller under the hero's hand.
	var kit := MeshKit.new()
	var wood := Mats.textured("planks", Color(0.8, 0.7, 0.6))
	for i in 5:
		var z := 4.2 + i * 0.35
		kit.box(wood, Transform3D(Basis(), Vector3(0, 0.56, z)), Vector3(Structures.ship_room(z) * 2.0 + 0.12, 0.1, 0.33), 0)
	kit.tube(Mats.textured("bark", Color(1.2, 1.0, 0.9)), [Vector3(0.95, 1.5, 5.5), Vector3(0.5, 1.62, 4.95), Vector3(0.12, 1.66, 4.4)], [0.05, 0.045, 0.03], 7)
	_ship.add_child(Mats.instance(kit.commit()))
	_crew()
	_rig()
	_weather.forced = 0.0
	_begin.call_deferred()


func _crew() -> void:
	var looks := [[Color(0.16, 0.33, 0.33), Color(0.72, 0.48, 0.2), true], [Color(0.30, 0.20, 0.14), Color(0.45, 0.2, 0.08), false], [Color(0.2, 0.3, 0.22), Color(0.62, 0.42, 0.18), true], [Color(0.33, 0.28, 0.22), Color(0.16, 0.1, 0.07), false], [Color(0.28, 0.14, 0.12), Color(0.5, 0.48, 0.44), false], [Color(0.22, 0.22, 0.26), Color(0.36, 0.22, 0.12), false]]
	var names: Array = Journey.plan.get("crew", [])
	for i in looks.size():
		var l: Array = looks[i]
		var rig := CharacterRig.new()
		rig.name = "Crew%d" % i
		_ship.add_child(rig)
		if i < names.size():
			rig.setup(Raids.CREW[names[i]]["look"] if Raids.CREW.has(names[i]) else Kin.look(names[i]))
		else:
			rig.setup({"tunic": l[0], "hair": l[1], "long_hair": l[2], "beard": 0.0 if l[2] else 1.0, "fur": i % 2 == 1})
		rig.position = Vector3(0.62 if i % 2 == 0 else -0.62, 0.21, [0.99, -1.54, -3.84][int(i / 2)])
		# Rowers face the stern, and so the hero.
		rig.rotation.y = PI
		rig.play("Sitting_Idle")
		rig.anim.seek(i * 0.23)


## The sheets that hold the corners, and the dial on the screen.
func _rig() -> void:
	_sail_node = _ship.get_node("Sail")
	var rope := Mats.flat(Color(0.30, 0.24, 0.17), 0.95)
	for i in 4:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.026, 0.026, 1.0)
		m.mesh = box
		m.material_override = rope
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ship.add_child(m)
		_sheets.append(m)
	_gauge = WindGauge.new()
	_gauge.hide()
	Interactable.hud(self).add_child(_gauge)


func _trim() -> float:
	return (1.0 - smoothstep(0.16, 0.85, absf(_wind - _yard))) * (1.0 - _reef)


func _work_sail(delta: float) -> void:
	_shift_in -= delta
	if _shift_in <= 0.0 and _storm_goal == 0.0:
		_shift_in = randf_range(8.0, 11.0)
		_wind_goal = clampf(-signf(_wind) * randf_range(0.25, 0.9), -0.9, 0.9)
		Sound.play_at("flap", _ship.to_global(Vector3(0, 5, 0)), 4.0, 0.6)
		Interactable.hud(self).toast("Rüzgâr %s döndü" % ("sağa" if _wind_goal > 0.0 else "sola"))
	_wind = move_toward(_wind, _wind_goal, delta * 0.35)
	var storm := _storm_goal > 0.0
	if _hero.hauling:
		var pace := 1.5 if "Freydis" in Journey.plan.get("crew", []) else 1.0
		if storm:
			var was := _reef
			_reef = minf(_reef + delta * 0.34 * pace, 1.0)
			if _reef >= 1.0 and was < 1.0:
				Sound.play_at("flap", _ship.to_global(Vector3(0, 5, 0)), 6.0, 0.5)
				Interactable.hud(self).toast("Yelken toplandı. Artık yalnızca dümen")
		else:
			if not _was_hauling:
				_haul = 1.0 if _wind > _yard else -1.0
				Sound.play_at("bow_draw", _ship.to_global(Vector3(0, 2, 2)), 2.0, 0.6)
			_yard += _haul * delta * 0.55 * pace
			if absf(_yard) > 1.0:
				_yard = clampf(_yard, -1.0, 1.0)
				_haul = -_haul
	_was_hauling = _hero.hauling
	if not storm:
		_sailed += delta
		_filled += _trim() * delta
		_way += delta * (0.55 + 0.75 * _trim())


## Yard, belly of the cloth and sheets, as the wind has them.
func _pose_sail() -> void:
	var full := _trim()
	var flap := (1.0 - full) * (1.0 - _reef)
	_sail_node.rotation.y = -_yard * 0.62 + flap * 0.03 * sin(_t * 9.0)
	_sail_node.scale = Vector3(1.0, 1.0 - _reef * 0.76, lerpf(0.30, 1.0, full) + flap * 0.28 * sin(_t * 7.3) * sin(_t * 2.1) + _storm * 0.1 * sin(_t * 11.0))
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var top := i < 2
		var a := _sail_node.transform * (Vector3(s * 3.0, -0.02, -0.16) if top else Structures._sail_at(0.5 + s * 0.5, 1.0) - Vector3(0, 6.7, 0))
		var b := Vector3(s * 0.95, 1.1, 4.4) if top else Vector3(s * 1.35, 0.95, 2.2)
		_sheets[i].transform = Transform3D(Basis.looking_at(b - a) * Basis.from_scale(Vector3(1, 1, a.distance_to(b))), (a + b) * 0.5)


func _begin() -> void:
	_hero.set_enabled(false)
	_speaker = Raids.label(Journey.plan["crew"][0]) if not Journey.plan.get("crew", []).is_empty() else "Gemici"
	await Curtain.tell(["Köyün dumanı ufukta ince bir çizgiye döndü.", "Önünde yalnızca deniz var."])
	_hero.set_enabled(true)
	await Curtain.open(1.6)
	var hud := Interactable.hud(self)
	_gauge.show()
	hud.set_mission(Raids.PLACES[Journey.place()]["n"], [["İbre yeşile gelene dek yelkeni çek", false], ["Dalga gelen yana dümen kır", false]])
	hud.banner("Açık deniz", "Rüzgârı yelkene doldur")
	for i in SPEECH.size():
		get_tree().create_timer(3.5 + i * 5.0).timeout.connect(func() -> void:
			if not _asked:
				hud.bark(_ship.get_node("Crew%d" % [0, 1, 0][i]), SPEECH[i], 4.5))
	_wave_in = 8.0


func _process(delta: float) -> void:
	_t += delta
	_storm = move_toward(_storm, _storm_goal, delta * 0.16)
	_water.set_shader_parameter("swell", 0.35 + _storm * 0.9)
	_weather.forced = _storm
	GameClock.time_of_day = lerpf(0.66, 0.755, minf(_t / 24.0, 1.0)) if _storm_goal == 0.0 else GameClock.time_of_day
	GameClock.time_changed.emit(GameClock.time_of_day)
	var steer: float = _hero.steer()
	var amp := 0.35 + _storm * 0.9
	_heel = lerpf(_heel, -steer * 0.10 + _wave_side * 0.10 * smoothstep(2.2, 0.0, _wave_in), 1.0 - exp(-3.0 * delta))
	# The ship rides the same swell that is drawn.
	_water.set_shader_parameter("sea_clock", _t)
	var bow := _swell(0.0, -5.0) * amp
	var stern := _swell(0.0, 5.0) * amp
	var port := _swell(-2.0, 0.0) * amp
	var starboard := _swell(2.0, 0.0) * amp
	_ship.position.y = -0.05 + (bow + stern + port + starboard) * 0.25
	_ship.rotation = Vector3(atan2(bow - stern, 10.0), steer * 0.05, _heel + atan2(starboard - port, 4.0) + sin(_t * 0.8) * 0.05 * amp)
	Structures.keep_dry(_ship, _water)
	_pose_sail()
	_gauge.show_state(_wind, _yard, _storm_goal > 0.0, _reef)
	_gauge.visible = _hero.enabled and not _done and not Curtain.is_closed()
	_flash = maxf(_flash - delta * 3.0, 0.0)
	$Sun.light_energy += _flash * 2.5
	if _storm > 0.6 and randf() < delta * 0.12:
		_flash = 1.0
		get_tree().create_timer(0.6).timeout.connect(Sound.play.bind("thunder", -4.0))
	if _hero.enabled and not _done and not Curtain.is_closed():
		_work_sail(delta)
		_sail(delta, steer)


## Height of the big waves, as in water.gdshader.
func _swell(x: float, z: float) -> float:
	return sin(z * 0.16 + _t * 1.1) * 0.6 + sin(x * 0.11 + z * 0.05 + _t * 0.8) * 0.45


func _sail(delta: float, steer: float) -> void:
	_wave_in -= delta
	if _way > 17.0 and not _asked and _wave_side == 0:
		_asked = true
		_storm_goal = 0.45
		Sound.play("thunder", -4.0)
		Interactable.hud(self).converse("storm", _speaker, "Pruvada", _ship.get_node("Crew0"), func() -> void:
			_storm_goal = 1.0 if Hero.has("arrive_dawn") else 0.55
			_waves = -5 if Hero.has("arrive_dawn") else -3
			_wave_in = 4.0)
		return
	if _wave_side == 0:
		if _wave_in < 2.2:
			_wave_side = -1 if randf() < 0.5 else 1
			_wave_in = 2.2
			var left := _wave_side < 0
			Interactable.hud(self).toast("Dalga %s!  %s" % ["soldan" if left else "sağdan", "◄ A" if left else "D ►"])
			Sound.play("splash", -12.0)
		return
	if _wave_in > 0.0:
		return
	if steer * _wave_side > 0.4:
		Sound.play("splash", -6.0)
		_hero.shake(0.3)
	else:
		_hits += 1
		Hero.health = maxf(Hero.health - ((9.0 if _storm > 0.7 else 5.0) * (1.0 if not _asked or _reef >= 1.0 else 1.7)), 15.0)
		Hero.hurt.emit(14.0)
		_hero.shake(1.4)
		Sound.play("splash", 0.0)
		Sound.play("grunt", -8.0)
	_wave_side = 0
	_wave_in = randf_range(3.8, 5.0)
	if _asked:
		_waves += 1
		if _waves >= 0:
			_done = true
			_arrive()


func _arrive() -> void:
	_hero.set_enabled(false)
	var good := _filled / maxf(_sailed, 1.0)
	# Broken strakes are mended with the timber aboard, or cost days.
	if _hits >= 3:
		if int(Journey.plan.get("wood", 0)) > 0:
			Journey.plan["wood"] = int(Journey.plan["wood"]) - 1
			Interactable.hud(self).toast("Gemi yara aldı. Ambardaki keresteyle onarıldı")
		else:
			good *= 0.4
			Interactable.hud(self).toast("Gemi yara aldı. Keresteniz yok, yol uzayacak")
	Journey.trim = good
	Hero.write("Fırtınada dümeni tuttum. Gemi bir kez bile yan yatmadı." if _hits == 0 else "Kuzey fırtınası bizi dövdü ama kıyıya vardık.")
	await get_tree().create_timer(1.2).timeout
	await Curtain.close(1.2)
	Journey.land()
