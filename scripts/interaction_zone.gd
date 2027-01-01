extends Area3D

## Finds the interactable the player is closest to and facing.


func get_best(facing: Vector3) -> Interactable:
	var best: Interactable = null
	var best_score := INF
	var here := Indoors.room(global_position)
	for area in get_overlapping_areas():
		var it := area as Interactable
		if it == null or (it is InteractPoint and not it.can_interact()):
			continue
		# Nothing is used through a wall.
		if Indoors.room(it.global_position) != here:
			continue
		var to := (it.global_position - global_position) * Vector3(1, 0, 1)
		var score := to.length() - to.normalized().dot(facing) * 0.9 + (0.0 if it.can_interact() else 2.0)
		if score < best_score:
			best_score = score
			best = it
	return best
