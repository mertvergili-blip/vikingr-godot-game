extends Node

## Time: hour, day, season and year. The sun, villagers, weather and the land
## itself all read from here so they never disagree.

signal time_changed(time_of_day: float)

@export var day_length_seconds: float = 240.0

const START_TIME := 0.36
const SEASON_DAYS := 4
const YEAR_DAYS := 16
## The story opens on the first day of autumn.
const FIRST := 8
const SEASONS := ["İlkbahar", "Yaz", "Sonbahar", "Kış"]
enum { SPRING, SUMMER, AUTUMN, WINTER }

var time_of_day: float = START_TIME
var day := 0
## Above 1 while the hero sits by the fire letting time pass.
var rate := 1.0
var _tick := 0.0


func _process(delta: float) -> void:
	time_of_day += delta * rate / day_length_seconds
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day += 1
	time_changed.emit(time_of_day)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		var scene := get_tree().current_scene
		var home := scene != null and scene.name == "Main"
		RenderingServer.global_shader_parameter_set("snow", snow() if home else 0.0)
		RenderingServer.global_shader_parameter_set("autumn", autumn() if home else 0.0)


func season(of := -1) -> int:
	return posmod((day if of < 0 else of) + FIRST, YEAR_DAYS) / SEASON_DAYS


func is_winter() -> bool:
	return season() == WINTER


## Years begin in spring; the first autumn and winter belong to year 1.
func year(of := -1) -> int:
	return ((day if of < 0 else of) + FIRST) / YEAR_DAYS + 1


func season_day(of := -1) -> int:
	return posmod((day if of < 0 else of) + FIRST, SEASON_DAYS) + 1


func date(of := -1) -> String:
	return "%d. yıl, %s %d" % [year(of), SEASONS[season(of)], season_day(of)]


func days_to_next_season() -> int:
	return SEASON_DAYS - season_day() + 1


func _in_year() -> float:
	return fposmod(day + time_of_day + FIRST, YEAR_DAYS)


## 0..1: how much snow lies on the ground.
func snow() -> float:
	var s := _in_year()
	return smoothstep(11.7, 12.6, s) if s > 8.0 else 1.0 - smoothstep(0.1, 1.0, s)


## 0..1: how far leaves and grass have turned.
func autumn() -> float:
	var s := _in_year()
	return smoothstep(7.5, 9.0, s) if s > 6.0 else 1.0 - smoothstep(0.3, 1.8, s)


## Sun height, -1..1 and a little beyond: long summer days, short winter ones.
func sun() -> float:
	return sin((time_of_day - 0.25) * TAU) + _tilt()


func _tilt() -> float:
	return 0.17 * cos((_in_year() - 6.0) / YEAR_DAYS * TAU)


## 0..1 along the sun's way across the day, or the moon's across the night.
func sky_progress() -> float:
	var off := asin(_tilt()) / TAU
	var rise := 0.25 - off
	var set_at := 0.75 + off
	if sun() >= 0.0:
		return clampf((time_of_day - rise) / (set_at - rise), 0.0, 1.0)
	return clampf(fposmod(time_of_day - set_at, 1.0) / (1.0 - set_at + rise), 0.0, 1.0)


func get_period() -> String:
	return "night" if sun() <= 0.0 else "day"
