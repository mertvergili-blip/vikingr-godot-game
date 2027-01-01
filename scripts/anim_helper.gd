class_name AnimHelper

## Finds the first AnimationPlayer anywhere under root, regardless of its
## node name or depth — glTF imports don't always put it where you'd expect.
static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := find_animation_player(child)
		if found:
			return found
	return null


## Godot's scene importer strips a trailing "_Loop" from clip names (and turns
## looping on), so the glTF clip "Idle_Loop" ends up as "Idle".
static func resolve_animation_name(anim_player: AnimationPlayer, anim_name: String) -> String:
	for candidate: String in [anim_name, anim_name.trim_suffix("_Loop")]:
		if anim_player.has_animation(candidate):
			return candidate
	return ""
