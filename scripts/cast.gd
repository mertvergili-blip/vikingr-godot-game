class_name Cast

## People modelled in one piece from the concept pictures. Their bind matrices
## are made for the shared skeleton (tools/fit_character.py), so every clip and
## everything CharacterRig adds on top works on them unchanged.

const FOLDER := "res://assets/characters/cast/"

static var _bodies: Dictionary = {}


static func has(who: String) -> bool:
	return who != "" and ResourceLoader.exists(FOLDER + who + ".glb")


static func dress(model: Node, who: String, options: Dictionary) -> MeshInstance3D:
	var mi: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	if not _bodies.has(who):
		var scene: Node = (load(FOLDER + who + ".glb") as PackedScene).instantiate()
		var src: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		_bodies[who] = [src.mesh, src.skin]
		scene.free()
	var over: MeshInstance3D = null
	if options.get("pelt", false) or (options.get("cape", Color(0, 0, 0, 0)) as Color).a > 0.0:
		# The chief's cloak and the bear's hide are still sewn in code.
		over = mi.duplicate()
		mi.add_sibling(over)
		Outfit.cover(over, options)
	mi.mesh = _bodies[who][0]
	mi.skin = _bodies[who][1]
	mi.set_surface_override_material(0, _cloth(who, options))
	return mi


static func _cloth(who: String, options: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/cast.gdshader")
	m.set_shader_parameter("look", load(FOLDER + who + ("_s.jpg" if Mats.plain else ".jpg")))
	m.set_shader_parameter("fine", not Mats.plain)
	if not Mats.plain:
		m.set_shader_parameter("relief", load(FOLDER + who + "_n.jpg"))
	if options.has("dye"):
		m.set_shader_parameter("dye", options["dye"])
		m.set_shader_parameter("dyed", 1.0)
	return m
