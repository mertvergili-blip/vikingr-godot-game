extends Node

## Global day/night clock. day_night_cycle.gd (the sun) and any NPC schedule
## both read from this so they never disagree about what time it is.

signal time_changed(time_of_day: float)

@export var day_length_seconds: float = 240.0

const START_TIME := 0.36

var time_of_day: float = START_TIME
var day := 0
## Above 1 while the hero sits by the fire letting time pass.
var rate := 1.0


func _process(delta: float) -> void:
	time_of_day += delta * rate / day_length_seconds
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day += 1
	time_changed.emit(time_of_day)


## Rough day/night split used for NPC schedules, matching the sun's own
## elevation formula so lighting and NPC behavior never disagree.
func get_period() -> String:
	var elevation_sign := sin((time_of_day - 0.25) * TAU)
	return "night" if elevation_sign <= 0.0 else "day"
