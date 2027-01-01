class_name InteractPoint
extends Interactable

## Generic spot in the world: a prompt, optional work and a callback.

var action: Callable
var available: Callable


static func create(text: String, radius: float, on_use: Callable, time := 0.0, clip := "Interact") -> InteractPoint:
	var p := InteractPoint.new()
	p.prompt_text = text
	p.work_time = time
	p.work_clip = clip
	p.action = on_use
	p.add_range(radius)
	return p


func can_interact() -> bool:
	return not available.is_valid() or available.call()


func interact(_player: Node) -> void:
	action.call()
