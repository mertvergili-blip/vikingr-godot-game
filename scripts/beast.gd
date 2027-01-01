class_name Beast
extends Node3D

## An animal modelled in one piece from the concept pictures (tools/fit_beast.py),
## worn over the joints a Deer already moves: it copies their turns each frame.

const FOLDER := "res://assets/animals/"

static var _looks: Dictionary = {}

var _beat := randi() % 5
var _who: Deer
var _bones: Skeleton3D
var _hock := 1.0
var _hocks: Array[int] = []
var _hips: Array[int] = []
var _knees: Array[int] = []
var _jaw: Node3D
var _tail: Node3D
var _fangs: Array[Node3D] = []
## Extra turn of the hocks, for animals that sit on them.
var hock_bend := 0.0


static func facts(kind: String) -> Dictionary:
	if not _looks.has(kind):
		_looks[kind] = (load(FOLDER + kind + ".json") as JSON).data
	return _looks[kind]


static func at(kind: String, joint: String) -> Vector3:
	var p: Array = facts(kind)["joints"][joint]
	return Vector3(p[0], p[1], p[2])


## Lays out the empty joints and puts the skin on them.
func wear(who: Deer, kind: String, tint := Color.WHITE, jaw: Node3D = null, tail: Node3D = null, frost := 0.0) -> void:
	_who = who
	_jaw = jaw
	_tail = tail
	_hock = facts(kind)["hock"]
	who.leg = facts(kind)["leg"]
	process_priority = 10
	who._body.add_child(self)
	who._neck.position = at(kind, "neck_a")
	who._body.add_child(who._neck)
	who._head.position = at(kind, "head") - at(kind, "neck_a")
	who._neck.add_child(who._head)
	if tail:
		tail.position = at(kind, "tail")
		who._body.add_child(tail)
	for i in 2:
		var ear := Node3D.new()
		who._head.add_child(ear)
		who._ears.append(ear)
	var skin := hide_of(kind, tint, frost)
	add_child(skin)
	_bones = skin.find_children("*", "Skeleton3D", true, false)[0]
	for i in 4:
		var hip := Node3D.new()
		hip.position = at(kind, "hip_%d" % i)
		who._body.add_child(hip)
		var knee := Node3D.new()
		knee.position = at(kind, "knee_%d" % i) - hip.position
		hip.add_child(knee)
		who._legs.append([hip, knee, PI if i % 2 == 0 else 0.0, i < 2])
		_hips.append(_bones.find_bone("hip_%d" % i))
		_knees.append(_bones.find_bone("knee_%d" % i))
		if i > 1:
			_hocks.append(_bones.find_bone("hock_%d" % i))


## The skin on its skeleton, with its picture.
static func hide_of(kind: String, tint := Color.WHITE, frost := 0.0) -> Node3D:
	var skin: Node3D = (load(FOLDER + kind + ".glb") as PackedScene).instantiate()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/beast.gdshader")
	# The doe shares the stag's picture.
	var pic := FOLDER + ("deer" if kind == "doe" else kind)
	var small := pic + "_s.jpg"
	mat.set_shader_parameter("look", load(small if Mats.plain and ResourceLoader.exists(small) else pic + ".jpg"))
	mat.set_shader_parameter("frost", frost)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("glow", 0.9 if kind == "wolf" else 0.0)
	for m: MeshInstance3D in skin.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
		m.extra_cull_margin = 0.6
	return skin


## Something that stays on one bone. It is placed in the animal's own space.
func tie(bone: String, what: Node3D) -> Node3D:
	var hold := BoneAttachment3D.new()
	_bones.add_child(hold)
	hold.bone_name = bone
	what.position = -_bones.get_bone_global_rest(_bones.find_bone(bone)).origin
	hold.add_child(what)
	return what


func fangs(upper: Node3D, lower: Node3D) -> void:
	_fangs = [tie("head", upper), tie("jaw", lower)]


func _process(_delta: float) -> void:
	if not _who.visible:
		return
	if Mats.plain:
		_beat += 1
		var cam := get_viewport().get_camera_3d()
		var off := cam.global_position.distance_to(_who.global_position) if cam else 0.0
		if off > 12.0 and _beat % (2 if off < 35.0 and cam.is_position_in_frustum(_who.global_position + Vector3.UP * 0.6) else 5) != 0:
			return
	# The neck bends along its length, most of it at the withers.
	_turn("neck_a", Quaternion.IDENTITY.slerp(_who._neck.quaternion, 0.65))
	_turn("neck_b", Quaternion.IDENTITY.slerp(_who._neck.quaternion, 0.35))
	_turn("head", _who._head.quaternion)
	if _who.reach > 0.0:
		for b: String in ["neck_b", "head"]:
			var i := _bones.find_bone(b)
			_bones.set_bone_pose_position(i, _bones.get_bone_rest(i).origin * (1.0 + _who.stretch))
	for i in 2:
		_turn("ear_%d" % i, _who._ears[i].quaternion)
	if _jaw:
		_turn("jaw", _jaw.quaternion)
		for f in _fangs:
			f.visible = _jaw.rotation.x < -0.2
	if _tail:
		_turn("tail", _tail.quaternion)
	for i in 4:
		_bones.set_bone_pose_rotation(_hips[i], (_who._legs[i][0] as Node3D).quaternion)
		_bones.set_bone_pose_rotation(_knees[i], (_who._legs[i][1] as Node3D).quaternion)
	for i in 2:
		# A hind leg folds like a Z: the hock gives the other way.
		_bones.set_bone_pose_rotation(_hocks[i], Quaternion(Vector3.RIGHT, -(_who._legs[i + 2][1] as Node3D).rotation.x * _hock + hock_bend))


func _turn(bone: String, q: Quaternion) -> void:
	_bones.set_bone_pose_rotation(_bones.find_bone(bone), q)
