extends Node

## Saves progress automatically and restores it from the title screen. In the
## browser user:// lives in the site's own storage on that device.

signal loaded()

const SLOTS := 3
const TEMP := "user://save.tmp"
const VERSION := 1
const INTERVAL := 10.0
## Every backup code begins like this.
const CODE := "VIKINGR1."

## True once a game is under way; nothing is written from the title screen.
var active := false
## Which of the three lives is being played.
var slot := 0
var _due := INTERVAL


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Inventory.resource_changed.connect(func(_res: String, _n: int) -> void: request())
	QuestManager.quest_advanced.connect(func(_i: int) -> void: request())


func _process(delta: float) -> void:
	if not active or get_tree().paused:
		return
	_due -= delta
	if _due <= 0.0:
		save()


## Save shortly; several changes in a row become one write.
func request() -> void:
	_due = minf(_due, 0.5)


func path(of := slot) -> String:
	return "user://save.json" if of == 0 else "user://save%d.json" % (of + 1)


## A word or two on who lives in a slot, or nothing.
func who(of: int) -> String:
	var now := slot
	slot = of
	var data := _read()
	slot = now
	if data.is_empty():
		return ""
	var hero: Variant = data.get("hero")
	var called: String = str(hero.get("name", "")) if hero is Dictionary else ""
	return "%s, %d. gün" % [called if called != "" else "Kahraman", int(data.get("day", 0)) + 1]


func has_save() -> bool:
	return not _read().is_empty()


func save() -> bool:
	_due = INTERVAL
	if not active:
		return false
	var player: Node3D = get_tree().get_first_node_in_group("player")
	var fields: Dictionary = {}
	for field in get_tree().get_nodes_in_group("source_wheat"):
		fields[String(field.name)] = field.get_state()
	var at := player.global_position
	var data := {
		"version": VERSION,
		"resources": Inventory.resources,
		"fame": Fame.player_fame,
		"rival": Fame.steinar_fame,
		"quest": QuestManager.current_index,
		"raid": QuestManager.raid_completed,
		"time": GameClock.time_of_day,
		"day": GameClock.day,
		"perks": Perks.to_data(),
		"folk": Folk.to_data(),
		"hero": Hero.to_data(),
		"player": [at.x, at.y, at.z, player.get_yaw()],
		"fields": fields,
	}
	# Write beside the old save and swap, so a crash cannot leave half a file.
	var file := FileAccess.open(TEMP, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(TEMP, path()) == OK


## The stored game as a line of text the player can keep anywhere.
func to_code() -> String:
	if not FileAccess.file_exists(path()):
		return ""
	return CODE + Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(path()).compress(FileAccess.COMPRESSION_GZIP))


## Puts such a line back in place of the stored game; false leaves all as it was.
func from_code(code: String) -> bool:
	code = code.replace("\n", "").replace("\r", "").replace(" ", "")
	if not code.begins_with(CODE):
		return false
	var raw := Marshalls.base64_to_raw(code.trim_prefix(CODE))
	if raw.size() < 20:
		return false
	raw = raw.decompress_dynamic(4_000_000, FileAccess.COMPRESSION_GZIP)
	if raw.is_empty():
		return false
	var before := FileAccess.get_file_as_bytes(path())
	_write(raw)
	if has_save():
		return true
	if before.is_empty():
		DirAccess.remove_absolute(path())
	else:
		_write(before)
	return false


func _write(raw: PackedByteArray) -> void:
	var file := FileAccess.open(path(), FileAccess.WRITE)
	if file:
		file.store_buffer(raw)
		file.close()


func start_new() -> void:
	if FileAccess.file_exists(path()):
		DirAccess.remove_absolute(path())
	Fame.steinar_fame = 20.0
	GameClock.time_of_day = GameClock.START_TIME
	GameClock.day = 0
	Perks.from_data({})
	Folk.reset()
	active = true
	loaded.emit()
	save()


## True for games saved before heroes had names.
func lacks_hero() -> bool:
	return not _read().has("hero")


func continue_saved(keep_hero := false) -> void:
	var data := _read()
	for res: String in Inventory.resources:
		Inventory.resources[res] = int(data["resources"].get(res, 0))
	Fame.player_fame = int(data["fame"])
	Fame.steinar_fame = float(data["rival"])
	QuestManager.current_index = int(data["quest"])
	QuestManager.raid_completed = bool(data["raid"])
	GameClock.time_of_day = float(data["time"])
	# Saves from before the villagers had services lack these.
	GameClock.day = int(data.get("day", 0))
	Perks.from_data(data.get("perks", {}))
	if not keep_hero:
		Hero.from_data(data.get("hero", {}))
	Folk.from_data(data.get("folk", {}))
	_restore_fields(data)
	var p: Array = data["player"]
	var at := Vector3(p[0], p[1], p[2])
	# Rooms used to float high above the village.
	if at.y > 200.0:
		if at.x > 30.0:
			at += Rites.HALL - Vector3(60, 240, 0)
		else:
			at = Life.HOME * (at - Vector3(0, 240, 0))
			p[3] += 2.1
	get_tree().get_first_node_in_group("player").place(at, p[3])
	get_tree().call_group("player", "dress")
	loaded.emit()
	active = true


## Back from a journey: everything but the fields is still in memory.
func resume() -> void:
	_restore_fields(_read())
	active = true
	loaded.emit()
	save()


func _restore_fields(data: Dictionary) -> void:
	if data.is_empty():
		return
	# Ground the hero cleared himself has to be there first.
	get_tree().call_group("steading", "sync")
	for field in get_tree().get_nodes_in_group("source_wheat"):
		if data["fields"].has(String(field.name)):
			field.set_state(data["fields"][String(field.name)])


## The stored game, or {} when there is none or it is unreadable.
func _read() -> Dictionary:
	if not FileAccess.file_exists(path()):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path())) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if data.get("version") != float(VERSION):
		return {}
	for key: String in ["resources", "fame", "rival", "quest", "raid", "time", "player", "fields"]:
		if not data.has(key):
			return {}
	return data


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_inside_tree():
		save()
