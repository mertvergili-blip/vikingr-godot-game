class_name Cast

## People modelled in one piece from the concept pictures. Their bind matrices
## are made for the shared skeleton (tools/fit_character.py), so every clip and
## everything CharacterRig adds on top works on them unchanged.

const FOLDER := "res://assets/characters/cast/"

static var _bodies: Dictionary = {}

## Bodies others may borrow: [height, one cloth takes the dye, no beard].
## Masks for hair and cloth are in the vertex colours (tools/mask_cast.py).
const LENT := {
	"heroine": [1.72, true, true], "ragnhild": [1.68, true, true], "freydis": [1.72, true, true],
	"groa": [1.66, true, true], "audur": [1.68, true, true], "bjorn": [1.84, false, false], "torstein": [1.74, false, false],
	"gunnar": [1.80, true, false], "steinar": [1.84, false, false], "halvard": [1.83, true, false],
}


## Whoever has no picture of their own borrows the body that suits them, in
## other wool and with other hair.
static func lend(o: Dictionary) -> Dictionary:
	if o.get("cast", "") != "":
		return o
	var years := int(o.get("years", 30))
	var bald: bool = float(o.get("beard", 1.0)) < 0.15
	var woman: bool = o.get("woman", false) or (bald and o.get("long_hair", false))
	var tunic: Color = o.get("tunic", Color(0.3, 0.3, 0.3))
	var fur: bool = o.get("fur", false) or int(o.get("armor", 0)) > 0
	var who := "gunnar"
	if o.get("child", false):
		who = "freydis" if woman else "heroine"
	elif woman:
		who = ("audur" if fur else "groa") if years >= 55 else "heroine" if fur else ["ragnhild", "freydis"][int(tunic.r * 100.0) % 2]
	elif o.get("apron", false):
		who = "bjorn"
	elif years >= 50:
		who = "halvard" if fur else "torstein"
	elif o.has("nth") and (fur or o.get("hood", false) or o.get("helmet", false)):
		# Men who stand in one line are not brothers.
		who = ["steinar", "gunnar", "steinar", "torstein", "gunnar"][int(o["nth"]) % 5]
	elif o.get("hood", false) or int(o.get("armor", 0)) > 0:
		who = "steinar"
	elif bald:
		who = "heroine"
	elif not fur:
		who = ["gunnar", "bjorn", "steinar"][int(tunic.b * 100.0) % 3]
	var out := o.duplicate()
	out["cast"] = who
	out["dye"] = tunic
	out["lent"] = true
	if o.has("nth") and not o.get("leader", false):
		out["hair"] = [Color(0.45, 0.33, 0.18), Color(0.16, 0.10, 0.06), Color(0.50, 0.24, 0.09), Color(0.30, 0.20, 0.12)][int(o["nth"]) % 4]
	return out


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
	if options.get("lent", false):
		var body: Array = LENT[who]
		m.set_shader_parameter("beardless", 1.0 if body[2] else 0.0)
		m.set_shader_parameter("mane", options.get("hair", Color(0.3, 0.2, 0.1)))
		m.set_shader_parameter("maned", 0.0 if who in ["freydis", "halvard", "torstein"] else 1.0)
		m.set_shader_parameter("keyed", 1.0 if body[1] else 0.0)
		m.set_shader_parameter("wash", 0.9 if body[1] else 0.4 if who == "steinar" else 0.7)
		m.set_shader_parameter("dye", options["dye"])
		return m
	if options.has("dye"):
		m.set_shader_parameter("dye", options["dye"])
		m.set_shader_parameter("dyed", 1.0)
	return m
