class_name Bow
extends Node3D

## Yew bow: limbs along Y, arrow flying towards +Z. `pull` draws the string.

const TIP := 0.66
const BRACE := 0.17
const FULL := 0.66

var pull := 0.0:
	set(v):
		pull = v
		_bend()
var nocked := false:
	set(v):
		nocked = v
		_arrow.visible = v

var _limbs: Array[Node3D] = []
var _strings: Array[MeshInstance3D] = []
var _arrow := Node3D.new()


func _init() -> void:
	var yew := Mats.textured("planks", Color(1.05, 0.68, 0.42))
	var grip := MeshKit.new()
	grip.tube(Mats.textured("cloth", Color(0.30, 0.18, 0.11)), [Vector3(0, -0.075, 0), Vector3(0, 0, 0.004), Vector3(0, 0.075, 0)], [0.018, 0.020, 0.018], 8)
	add_child(Mats.instance(grip.commit()))
	for s: float in [1.0, -1.0]:
		var limb := Node3D.new()
		limb.position.y = s * 0.06
		var kit := MeshKit.new()
		kit.tube(yew, [Vector3(0, 0, 0), Vector3(0, s * 0.20, -0.012), Vector3(0, s * 0.42, -0.065), Vector3(0, s * 0.57, -0.145), Vector3(0, s * 0.615, -0.165)], [0.016, 0.0155, 0.012, 0.008, 0.005], 7)
		kit.tube(Mats.flat(Color(0.78, 0.72, 0.58), 0.5), [Vector3(0, s * 0.585, -0.150), Vector3(0, s * 0.625, -0.165)], [0.010, 0.004], 6)
		limb.add_child(Mats.instance(kit.commit()))
		add_child(limb)
		_limbs.append(limb)
		var cord := MeshKit.new()
		cord.tube(Mats.flat(Color(0.80, 0.74, 0.60)), [Vector3.ZERO, Vector3(0, 1, 0)], [0.0028, 0.0028], 4)
		var m := Mats.instance(cord.commit(), false)
		add_child(m)
		_strings.append(m)
	var a := Arrow.make()
	a.rotation.y = PI
	_arrow.add_child(a)
	_arrow.visible = false
	add_child(_arrow)
	_bend()


## Where the fingers hold the string.
func nock() -> Vector3:
	return Vector3(0, 0, -lerpf(BRACE, FULL, pull))


func _bend() -> void:
	var n := nock()
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		_limbs[i].rotation.x = -s * pull * 0.30
		var tip: Vector3 = _limbs[i].transform * Vector3(0, s * 0.60, -0.157)
		var y := tip - n
		var x := y.cross(Vector3.FORWARD).normalized()
		_strings[i].transform = Transform3D(Basis(x, y, x.cross(y.normalized())), n)
	_arrow.position = n
