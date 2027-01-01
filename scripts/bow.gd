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
	var whole := CharacterRig._prop("bow")
	add_child(whole)
	for s: float in [1.0, -1.0]:
		var limb := Node3D.new()
		limb.position.y = s * 0.06
		add_child(limb)
		var wood: Node3D = whole.find_child("up" if s > 0.0 else "down", true, false)
		wood.get_parent().remove_child(wood)
		wood.owner = null
		limb.add_child(wood)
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
		var tip: Vector3 = _limbs[i].transform * Vector3(0, s * 0.565, -0.168)
		var y := tip - n
		var x := y.cross(Vector3.FORWARD).normalized()
		_strings[i].transform = Transform3D(Basis(x, y, x.cross(y.normalized())), n)
	_arrow.position = n
