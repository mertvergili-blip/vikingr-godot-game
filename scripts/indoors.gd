class_name Indoors

## Which places count as being under a roof.


static func holds(at: Vector3) -> bool:
	return at.y > 200.0
