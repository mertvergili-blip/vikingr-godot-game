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
const LOOPS: Array[String] = ["music_day", "music_night", "amb_day", "amb_night", "amb_sea", "amb_rain", "music_raid", "amb_fire"]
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
	for file in EFFECTS + LOOPS:
		var stream: AudioStreamOggVorbis = load(DIR + file + ".ogg")
		stream.loop = file in LOOPS
		_streams[file] = stream
		# The web player decodes a sound on first use; do it now, not mid-game.
		if OS.has_feature("web"):
			AudioServer.register_stream_as_sample(stream)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_voices.append(p)
	for bed: String in ["music_day", "music_night", "amb_day", "amb_night", "amb_sea", "amb_rain", "music_raid"]:
		var p := AudioStreamPlayer.new()
		p.stream = _streams[bed]
		p.bus = "Music" if bed.begins_with("music") else "Effects"
		p.volume_db = SILENT
		add_child(p)
		p.play()
		_beds[bed] = p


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


func play_at(sound: String, at: Vector3, volume := 0.0) -> void:
	var p := _spatial(sound, 45.0, volume)
	p.pitch_scale = randf_range(0.94, 1.06)
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.global_position = at
	p.play()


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
	var night := GameClock.get_period() == "night"
	_fade("music_day", SILENT if night or battle else 0.0, delta)
	_fade("music_night", 0.0 if night and not battle else SILENT, delta)
	_fade("music_raid", 1.0 if battle else SILENT, delta * 3.0)
	_fade("amb_rain", linear_to_db(maxf(rain, 0.0001)) + 2.0, delta * 2.0)
	_fade("amb_day", SILENT if night or rain > 0.4 else 1.0, delta)
	_fade("amb_night", 2.0 if night else SILENT, delta)
	_fade("amb_sea", _sea_volume(), delta * 4.0)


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
	# Fade in amplitude, not decibels, so both halves of a cross-fade overlap.
	var now := move_toward(db_to_linear(p.volume_db), db_to_linear(target), delta / FADE)
	p.volume_db = maxf(linear_to_db(maxf(now, 0.0001)), SILENT)
