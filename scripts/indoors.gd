class_name Indoors

## Which places count as being under a roof.

## Houses that can be walked into; each one signs itself in.
static var rooms: Array[Dwelling] = []


static func room(at: Vector3) -> Dwelling:
	for r in rooms:
		if r.holds(at):
			return r
	return null


static func holds(at: Vector3) -> bool:
	return room(at) != null


## Behind a closed door: nothing outside can be seen from there.
static func sealed(at: Vector3) -> bool:
	var r := room(at)
	return r != null and r.is_shut()


static func tightness(at: Vector3) -> float:
	var t := 0.0
	for r in rooms:
		t = maxf(t, r.tightness(at))
	return t
