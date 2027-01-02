extends "res://scripts/terrain_england.gd"

## The other coasts, all on one plan: sea to the south, the place itself on
## level ground around (0, -6), wild land behind.

## level: of the ground; hill, rough: of the land behind; shift: where in the noise.
const LANDS := {
	"town": {"level": 2.4, "hill": 4.0, "rough": 8.0, "shift": 900.0, "ways": [
		[Vector2(3, 33), Vector2(1, 12), 1.8], [Vector2(1, 12), Vector2(0, -6), 2.0], [Vector2(0, -2), Vector2(0, -2), 9.0], [Vector2(0, -4), Vector2(-19, -8), 1.1], [Vector2(0, -4), Vector2(19, -8), 1.1], [Vector2(0, -6), Vector2(0, -24), 1.2]]},
	"isle": {"level": 3.0, "hill": 16.0, "rough": 26.0, "shift": 1700.0, "ways": [
		[Vector2(3, 33), Vector2(1, 10), 0.9], [Vector2(1, 10), Vector2(-2, -6), 0.9], [Vector2(-2, -6), Vector2(-2, -6), 4.0], [Vector2(-2, -6), Vector2(-14, -12), 0.6], [Vector2(-2, -6), Vector2(13, -9), 0.6]]},
	"fort": {"level": 2.0, "hill": 2.5, "rough": 6.0, "shift": 2600.0, "ways": [
		[Vector2(3, 33), Vector2(0, 14), 1.4], [Vector2(0, 14), Vector2(0, -12), 1.7], [Vector2(0, -12), Vector2(0, -12), 7.0], [Vector2(0, -12), Vector2(-11, -19), 0.9], [Vector2(0, -12), Vector2(11, -18), 0.9]]},
	"mist": {"level": 2.6, "hill": 6.0, "rough": 12.0, "shift": 3500.0, "ways": [
		[Vector2(3, 33), Vector2(-2, 21), 0.8], [Vector2(-2, 21), Vector2(-15, 12), 0.7], [Vector2(-15, 12), Vector2(-6, 0), 0.7], [Vector2(-6, 0), Vector2(9, -6), 0.7], [Vector2(9, -6), Vector2(2, -24), 0.7],
		[Vector2(-2, 21), Vector2(16, 14), 0.7], [Vector2(-6, 0), Vector2(-21, -12), 0.7], [Vector2(9, -6), Vector2(24, -14), 0.7], [Vector2(2, -27), Vector2(2, -27), 5.0]]},
}

var _land: Dictionary = LANDS[Journey.place() if LANDS.has(Journey.place()) else "town"]


func _paths() -> Array:
	return _land["ways"]


func is_cleared(p: Vector2) -> bool:
	if Journey.place() == "isle":
		return true
	return Rect2(-32, -44, 64, 86).has_point(p)


func is_bare(_p: Vector2) -> bool:
	return false


func shore_z(x: float) -> float:
	return 37.0 + _noise.get_noise_2d(x * 1.4, 300.0 + _land["shift"]) * 7.0


func _raw(x: float, z: float) -> float:
	var d := Vector2(x, (z + 12.0) * 0.9).length()
	var n := _noise.get_noise_2d(x + 500.0 + _land["shift"], z)
	var hill := smoothstep(32.0, 110.0, d)
	var y: float = _land["level"] + n * 0.3 + hill * (float(_land["hill"]) + n * float(_land["rough"])) + smoothstep(90.0, 190.0, d) * 9.0
	if Journey.place() == "fort":
		# A low mound, dug out of the wet ground around it.
		y += 1.7 * (1.0 - smoothstep(19.0, 26.0, maxf(absf(x), absf(z + 12.0)))) - 0.7 * smoothstep(3.0, 0.0, absf(maxf(absf(x), absf(z + 12.0)) - 27.0)) * smoothstep(2.0, 5.0, absf(x))
	var s := shore_z(x)
	y = lerpf(y, 1.0 + n * 0.2, smoothstep(s - 21.0, s - 7.0, z) * (1.0 - smoothstep(40.0, 75.0, absf(x)) * 0.8))
	return lerpf(y, -8.0, smoothstep(s - 5.0, s + 28.0, z))
