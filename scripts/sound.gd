extends Node

## All game audio: effects, positional sounds, ambience and the music that
## follows the time of day.

const DIR := "res://assets/audio/"
const EFFECTS: Array[String] = [
	"bark0", "bark1", "kee", "flap", "whistle", "cluck0", "cluck1", "crow", "chick", "neigh", "snort", "hoof0", "hoof1", "hoof2", "growl", "whine", "howl", "bear", "whip", "plop", "thrash",
	"alarm", "anvil", "bell", "bite", "bless", "block", "bow_draw", "bow_shot", "arrow_hit", "deer", "cast", "catch", "cheer", "chop0", "chop1", "chop2", "clang0", "clang1", "click", "coin", "dig", "door", "eat", "fail", "gain", "goat", "grunt",
	"harvest", "hit0", "hit1", "hover", "jump", "land", "milk", "page", "quest", "rank", "shear", "sheep0", "sheep1", "splash",
	"step_grass0", "step_grass1", "step_grass2", "step_grass3", "step_wood0", "step_wood1", "step_wood2",
	"step_wood3", "swim0", "swim1", "swim2", "swing0", "swing1", "talk", "thunder", "tree_fall",
]
const LOOPS: Array[String] = ["music_day", "music_night", "amb_day", "amb_night", "amb_sea", "amb_rain", "music_raid", "amb_fire", "music_village", "music_tension"]
## Heard only now and then, so read when first wanted.
const RARE: Array[String] = ["music_mourn", "music_rite"]
const STEPS: Array[String] = ["snow", "stone", "mud", "water"]
## These also exist as they sound through a wall or from far off.
const MUFFLED: Array[String] = ["anvil", "bark0", "bark1", "chop0", "chop1", "chop2", "cheer", "clang0", "clang1", "sheep0", "sheep1", "goat", "crow", "cluck0", "cluck1", "neigh", "howl"]
const SAID := {"greet": 2, "talk": 4, "angry": 1, "alarm": 1}
const WOMEN: Array[String] = ["Auður", "Audur", "Freydis", "Groa", "Gro", "Ragnhild", "Sigrid", "Dalla", "Tove", "Inga", "Runa", "Yrsa", "Völva", "Thora", "Astrid", "Helga", "Signy", "Svala", "Gormla", "Muirne", "Niamh", "Unn", "Laima"]
const CHILDREN: Array[String] = ["Ulf", "Tove", "Leif", "Niamh"]
const OLD: Array[String] = ["Torstein", "Halvard", "Groa"]
const VOICES := 12
const SILENT := -60.0
## Music and ambience cross-fade time in seconds.
const FADE := 5.0

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _beds: Dictionary = {}
## 0..1, set by the weather.
var rain := 0.0
## True once a raid turns into open battle.
var battle := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var files: Array[String] = EFFECTS + LOOPS
	files.append("victory")
	for kind in STEPS:
		for i in 4:
			files.append("step_%s%d" % [kind, i])
	for file in MUFFLED:
		files.append("far_" + file)
	for voice: String in ["man0", "man1", "woman0", "woman1"]:
		for kind: String in SAID:
			for i: int in SAID[kind]:
				files.append("say_%s_%s%d" % [voice, kind, i])
	for voice: String in ["man0_talk0", "man1_talk1", "woman0_talk0", "woman1_talk1"]:
		files.append("far_say_" + voice)
	for file in files:
		_read(file)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_voices.append(p)
	for bed: String in ["music_day", "music_night", "music_village", "music_tension", "music_raid", "music_mourn", "music_rite", "amb_day", "amb_night", "amb_sea", "amb_rain"]:
		var p := AudioStreamPlayer.new()
		p.bus = "Music" if bed.begins_with("music") else "Effects"
		p.volume_db = SILENT
		add_child(p)
		_beds[bed] = p


func _read(file: String) -> AudioStreamOggVorbis:
	if not _streams.has(file):
		var stream: AudioStreamOggVorbis = load(DIR + file + ".ogg")
		stream.loop = file in LOOPS or file in RARE
		_streams[file] = stream
		# The web player decodes a sound on first use; do it now, not mid-game.
		if OS.has_feature("web"):
			AudioServer.register_stream_as_sample(stream)
	return _streams[file]


## value is 0..1 as shown on the slider.
func set_volume(bus: String, value: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, value <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(value * value, 0.0001)))


func play(sound: String, volume := 0.0, pitch_spread := 0.05) -> void:
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = _streams[sound]
	p.volume_db = volume
	p.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	p.play()


## Plays one of sound0..sound<count-1>.
func play_any(sound: String, count: int, volume := 0.0) -> void:
	play(sound + str(randi() % count), volume, 0.08)


## From a place in the world. Walls between it and the ear, and distance, take
## the sharpness away as well as the loudness.
func play_at(sound: String, at: Vector3, volume := 0.0, pitch := 0.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var walled := Indoors.room(cam.global_position) != Indoors.room(at)
		if walled or cam.global_position.distance_to(at) > 24.0:
			if _streams.has("far_" + sound):
				sound = "far_" + sound
			elif walled:
				volume -= 6.0
		if walled:
			volume -= 7.0
	var p := _spatial(sound, 45.0, volume)
	p.pitch_scale = pitch if pitch > 0.0 else randf_range(0.94, 1.06)
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.global_position = at
	p.play()


## A few words in the old tongue, in the voice that belongs to `who`. Without a
## place it is heard close by, as in a talk.
func say(who: String, kind: String, at: Variant = null, volume := 0.0) -> void:
	var key := who.get_slice(" ", 0)
	var child := key in CHILDREN
	var woman: bool = key in WOMEN or key == "Ulf" or key == "Leif"
	for p: Dictionary in Kin.people().values():
		if p["n"] == key:
			woman = p["woman"] or p.has("kid") and Folk.years_passed() + int(p["age"]) < 14
			child = p.has("kid") and Folk.years_passed() + int(p["age"]) < 14
	if key == "Player" or key == Hero.hero_name:
		woman = Hero.woman
	var n := absi(key.hash())
	var i: int = randi() % int(SAID[kind])
	if kind == "talk" and _said == key:
		i = (_said_last + 1 + randi() % 3) % 4
	_said = key
	_said_last = i
	var file := "say_%s%d_%s%d" % ["woman" if woman else "man", n % 2, kind, i]
	# Everyone keeps a pitch of their own.
	var pitch := 1.0 + ((n / 7) % 9 - 4) * 0.018
	if child:
		pitch *= 1.28
	elif key in OLD:
		pitch *= 0.92
	if at is Vector3:
		play_at(file, at, volume, pitch)
	else:
		play(file, volume, 0.0)
		_voices[(_next + VOICES - 1) % VOICES].pitch_scale = pitch


var _said := ""
var _said_last := 0


## What a foot meets at this spot.
static func ground_at(at: Vector3, terrain: Node) -> String:
	if Indoors.holds(at):
		return "wood"
	var y: float = terrain.get_height(at.x, at.z)
	if at.y > y + 0.25:
		return "stone" if terrain.get("paved") == true else "wood"
	if y < 0.06:
		return "water"
	var path: float = terrain.path_amount(at.x, at.z) if terrain.has_method("path_amount") else 0.0
	if GameClock.snow() > 0.3 and path < 0.7:
		return "snow"
	if y < 0.5 and y > 0.0:
		return "mud" if path < 0.5 else "grass"
	if path > 0.45:
		return "mud" if Sound.wet() > 0.35 or GameClock.snow() > 0.3 else "grass"
	return "grass"


func step(at: Vector3, terrain: Node, volume: float) -> void:
	play_any("step_" + ground_at(at, terrain), 4, volume)


## How soaked the earth is: rain now, and for a while after.
func wet() -> float:
	return _wet


var _wet := 0.0


func loop_at(sound: String, parent: Node3D, at: Vector3, radius: float, volume := 0.0) -> void:
	var p := _spatial(sound, radius, volume)
	p.position = at
	# The parent may not be in the tree yet.
	p.autoplay = true
	parent.add_child(p)


func _spatial(sound: String, radius: float, volume: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[sound]
	p.bus = "Effects"
	p.max_distance = radius
	p.unit_size = 5.0
	p.volume_db = volume
	p.attenuation_filter_cutoff_hz = 20500.0
	return p


func _process(delta: float) -> void:
	_wet = maxf(rain, move_toward(_wet, 0.0, delta / 90.0))
	var night := GameClock.get_period() == "night"
	var tune := _tune(night, delta)
	for bed: String in _beds:
		if bed.begins_with("music"):
			_fade(bed, (1.0 if bed == "music_raid" else 0.0) if bed == tune else SILENT, delta * (3.0 if battle or bed == "music_raid" else 1.5))
	var roof := _under_roof()
	_fade("amb_rain", linear_to_db(maxf(rain, 0.0001)) + 2.0 - 9.0 * roof, delta * 2.0)
	_fade("amb_day", SILENT if night or rain > 0.4 else 1.0 - 11.0 * roof, delta)
	_fade("amb_night", 2.0 - 11.0 * roof if night else SILENT, delta)
	_fade("amb_sea", _sea_volume(), delta * 4.0)


## Scenes say what they are about: "mourn", "rite" or "tension". It lasts until
## they take it back or are gone.
func set_mood(owner_: Node, mood: String) -> void:
	if mood == "":
		_moods.erase(owner_.get_instance_id())
	else:
		_moods[owner_.get_instance_id()] = mood


var _moods := {}
var _rest := 0.0
var _played := 0.0
var _was := ""
var _fought := 0.0
## Seconds something dangerous has been near but not yet upon the hero.
var unease := 0.0


## Which piece belongs to this moment. In peace music comes and goes: a tune,
## then a while of wind and waves.
func _tune(night: bool, delta: float) -> String:
	if battle:
		_fought += delta
		return "music_raid"
	if _fought > 12.0 and SaveGame.active and Hero.health > 0.0:
		play("victory", -4.0, 0.0)
		_rest = 14.0
		_was = ""
	_fought = 0.0
	for id: int in _moods.keys():
		if not is_instance_id_valid(id):
			_moods.erase(id)
	for mood: String in ["mourn", "rite", "tension"]:
		if mood in _moods.values():
			_rest = 6.0
			return "music_" + mood
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.get("solemn") == true:
		_rest = 6.0
		return "music_rite"
	unease = move_toward(unease, 0.0, delta)
	if unease > 1.0:
		_rest = 8.0
		return "music_tension"
	_rest -= delta
	if _rest > 0.0:
		return ""
	if _was == "":
		_was = "music_night" if night else "music_village" if _among_people() else "music_day"
		_played = 0.0
	_played += delta
	# Twice through at most; night falling or leaving home ends it sooner.
	if _played > float(_read(_was).get_length()) * 1.5 or night != (_was == "music_night"):
		_was = ""
		_rest = randf_range(25.0, 55.0)
		return ""
	return _was


func _among_people() -> bool:
	var hero := get_tree().get_first_node_in_group("player") as Node3D
	return hero != null and not Journey.away() and Vector2(hero.global_position.x, hero.global_position.z).length() < 34.0


func _under_roof() -> float:
	var cam := get_viewport().get_camera_3d()
	return 1.0 if cam and Indoors.holds(cam.global_position) else 0.0


## Waves grow louder towards the shoreline.
func _sea_volume() -> float:
	var cam := get_viewport().get_camera_3d()
	var terrain := get_tree().get_first_node_in_group("terrain")
	if cam == null or terrain == null:
		return SILENT
	if Indoors.holds(cam.global_position):
		return SILENT
	var inland: float = terrain.shore_z(cam.global_position.x) - cam.global_position.z
	return lerpf(-8.0, -32.0, smoothstep(-4.0, 34.0, inland))


func _fade(bed: String, target: float, delta: float) -> void:
	var p: AudioStreamPlayer = _beds[bed]
	if target <= SILENT and not p.playing:
		return
	if not p.playing:
		p.stream = _read(bed)
		p.play()
	# Fade in amplitude, not decibels, so both halves of a cross-fade overlap.
	var now := move_toward(db_to_linear(p.volume_db), db_to_linear(target), delta / FADE)
	p.volume_db = maxf(linear_to_db(maxf(now, 0.0001)), SILENT)
	if target <= SILENT and p.volume_db <= SILENT + 0.5:
		p.stop()
