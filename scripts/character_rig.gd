class_name CharacterRig
extends Node3D

## The shared humanoid model: dresses it and cross-fades animations.

const SCENE: PackedScene = preload("res://assets/characters/UAL1_Standard.glb")

var anim: AnimationPlayer
var _skeleton: Skeleton3D
var _current := ""


func setup(outfit: Dictionary) -> void:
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
