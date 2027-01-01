class_name CharacterRig
extends Node3D

## The shared humanoid model: dresses it and cross-fades animations.

const SCENE: PackedScene = preload("res://assets/characters/UAL1_Standard.glb")

var anim: AnimationPlayer
var _skeleton: Skeleton3D
var _current := ""
## 0..1: how far the shield arm is raised, on top of any clip.
var guard := 0.0
var _guard_pose: Dictionary = {}


func setup(outfit: Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_current = ""
	_guard_pose.clear()
	var model := SCENE.instantiate()
	# The model faces +Z; gameplay code moves characters along -Z.
	model.rotation.y = PI
	add_child(model)
	Outfit.apply(model, outfit)
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	anim.playback_default_blend_time = 0.2


## Clip names have no "_Loop" suffix: Godot's importer strips it.
func play(clip: String, speed := 1.0) -> void:
	anim.speed_scale = speed
	if _current == clip and anim.is_playing():
		return
	_current = clip
	anim.play(clip)


func replay(clip: String, speed := 1.0) -> void:
	_current = clip
	anim.speed_scale = speed
	anim.stop(true)
	anim.play(clip)


func hold(bone: String, item: Node3D) -> void:
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = bone
	at.add_child(item)


## Straps a shield to the left arm so it faces forward when the arm is up.
func hold_shield(item: Node3D) -> void:
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = "lowerarm_l"
	at.add_child(item)
	anim.play("Idle_Torch", 0)
	anim.seek(0.2, true)
	for bone: String in ["clavicle_l", "upperarm_l", "lowerarm_l", "hand_l"]:
		var i := _skeleton.find_bone(bone)
		_guard_pose[i] = _skeleton.get_bone_pose_rotation(i)
	var arm := _skeleton.get_bone_global_pose(_skeleton.find_bone("lowerarm_l"))
	var hand := _skeleton.get_bone_global_pose(_skeleton.find_bone("hand_l"))
	var want := Transform3D(Basis(Vector3.UP, 0.25), arm.origin.lerp(hand.origin, 0.7) + Vector3(-0.02, 0.0, 0.09))
	item.transform = arm.affine_inverse() * want
	anim.mixer_applied.connect(_raise_guard)
	anim.stop()


func _raise_guard() -> void:
	if guard <= 0.01:
		return
	for i: int in _guard_pose:
		_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i).slerp(_guard_pose[i], guard))


static func make_shield(color: Color) -> Node3D:
	var kit := MeshKit.new()
	Structures.shield(kit, Transform3D(), color, 0.36)
	# Back side, seen by whoever carries it.
	Structures.shield(kit, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Color(0.8, 0.7, 0.6), 0.355)
	return Mats.instance(kit.commit())


static func make_sword() -> Node3D:
	var kit := MeshKit.new()
	var steel := Mats.flat(Color(0.66, 0.67, 0.70), 0.25, 0.85)
	var brass := Mats.flat(Color(0.62, 0.46, 0.20), 0.4, 0.8)
	kit.tube(Mats.flat(Color(0.2, 0.12, 0.08)), [Vector3(0, -0.07, 0), Vector3(0, 0.08, 0)], [0.017, 0.017], 6)
	kit.box(brass, Transform3D(Basis(), Vector3(0, 0.095, 0)), Vector3(0.17, 0.028, 0.035))
	kit.box(brass, Transform3D(Basis(), Vector3(0, -0.085, 0)), Vector3(0.065, 0.035, 0.035))
	kit.box(steel, Transform3D(Basis(), Vector3(0, 0.46, 0)), Vector3(0.052, 0.72, 0.011))
	kit.box(steel, Transform3D(Basis(Vector3.BACK, PI / 4), Vector3(0, 0.82, 0)), Vector3(0.037, 0.037, 0.011))
	return Mats.instance(kit.commit())


static func make_axe() -> Node3D:
	var kit := MeshKit.new()
	var steel := Mats.flat(Color(0.5, 0.51, 0.53), 0.35, 0.8)
	kit.tube(Mats.textured("bark", Color(1.6, 1.3, 1.0)), [Vector3(0, -0.22, 0), Vector3(0, 0.5, 0)], [0.016, 0.018], 6)
	kit.box(steel, Transform3D(Basis(), Vector3(0.03, 0.43, 0)), Vector3(0.12, 0.07, 0.035))
	var tip := [Vector3(0.09, 0.465, 0.012), Vector3(0.2, 0.53, 0), Vector3(0.2, 0.31, 0), Vector3(0.09, 0.395, 0.012)]
	var back: Array = tip.map(func(p: Vector3) -> Vector3: return p * Vector3(1, 1, -1))
	back.reverse()
	var uv := [Vector2.ZERO, Vector2.ONE, Vector2.ONE, Vector2.ZERO]
	kit.quad(steel, tip, uv)
	kit.quad(steel, back, uv)
	return Mats.instance(kit.commit())
