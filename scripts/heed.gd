class_name Heed
extends RefCounted

## How much of the world is thought through. What the hero sees up close lives
## in every frame; the far, and all behind the eye, moves on in longer steps.
## The moment something comes into view its turn is at once. Made for phones.

## Over one when the phone falls behind: what is not near waits longer still.
static var strain := 1.0


## Frames between two turns of a living thing standing at `at`.
static func every(at: Vector3, cam: Camera3D) -> int:
	if not Mats.plain or cam == null:
		return 1
	var off := cam.global_position.distance_to(at)
	if off < 5.0:
		return 1
	var seen := cam.is_position_in_frustum(at + Vector3.UP) or (off < 20.0 and cam.is_position_in_frustum(at + Vector3.UP * 2.0))
	var n := 1.0
	if seen:
		n = 1.0 if off < 11.0 else 2.0 if off < 24.0 else 4.0 if off < 45.0 else 8.0
	else:
		n = 6.0 if off < 11.0 else 20.0
	return ceili(n * strain) if off > 11.0 else int(n)
