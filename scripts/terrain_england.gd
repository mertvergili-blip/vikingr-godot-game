extends "res://scripts/terrain.gd"

## What stands above the ground here is stone, not planks.
var paved := true

## Northumbrian coast: a beach to the south, a monastery on level ground
## behind it and soft hills beyond.

const LANES := [
	[Vector2(3, 32), Vector2(2, 16), 1.6], [Vector2(2, 16), Vector2(0, 2), 1.5], [Vector2(0, 2), Vector2(0, -11), 1.8],
	[Vector2(0, -4), Vector2(0, -4), 5.0], [Vector2(2, 15), Vector2(22, 13), 1.2], [Vector2(-4, -6), Vector2(-16, -14), 0.9],
	[Vector2(4, -6), Vector2(14, -20), 1.0], [Vector2(24, 12), Vector2(24, 12), 4.0],
]


func _paths() -> Array:
	return LANES


func is_cleared(p: Vector2) -> bool:
	return Rect2(-32, -44, 64, 86).has_point(p)


func is_bare(p: Vector2) -> bool:
	return Rect2(-5.5, -31, 11, 20).has_point(p)


func shore_z(x: float) -> float:
	return 37.0 + _noise.get_noise_2d(x * 1.4, 300.0) * 7.0


func _raw(x: float, z: float) -> float:
	var d := Vector2(x, (z + 12.0) * 0.9).length()
	var n := _noise.get_noise_2d(x + 500.0, z)
	var hill := smoothstep(32.0, 110.0, d)
	var y := 3.4 + n * 0.25 + hill * (5.0 + n * 11.0) + smoothstep(90.0, 190.0, d) * 9.0
	# Level ground under the church, so grass stays out of the nave.
	if absf(x) < 5.6 and absf(z + 21.5) < 10.2:
		return 3.35
	var s := shore_z(x)
	y = lerpf(y, 1.0 + n * 0.2, smoothstep(s - 21.0, s - 7.0, z) * (1.0 - smoothstep(40.0, 75.0, absf(x)) * 0.8))
	return lerpf(y, -8.0, smoothstep(s - 5.0, s + 28.0, z))
