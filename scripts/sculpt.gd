class_name Sculpt

## The shape of a head, as a function: give it a turn (0 = straight ahead) and
## a height, and it answers with a point on the skin. Face, scalp, beard and
## hair are all laid out on it, so they always fit.

const CENTER := Vector3(0, 1.70, 0.004)
const EYE := Vector3(0.0305, 0.008, 0.0640)
const EYE_R := 0.0128

const _Y := [-0.118, -0.106, -0.088, -0.062, -0.03, 0.0, 0.03, 0.06, 0.09, 0.114, 0.128]
const _X := [0.020, 0.037, 0.0515, 0.0605, 0.068, 0.0725, 0.0755, 0.075, 0.064, 0.040, 0.0]
const _F := [0.064, 0.077, 0.083, 0.083, 0.083, 0.083, 0.087, 0.085, 0.070, 0.042, 0.0]
const _K := [0.012, -0.004, -0.026, -0.054, -0.080, -0.095, -0.102, -0.100, -0.083, -0.050, 0.0]

var woman := false
var old := 0.0
var nose := 1.0
var jaw := 1.0
var brow := 1.0
var cheek := 1.0


static func of(o: Dictionary) -> Sculpt:
	var s := Sculpt.new()
	s.woman = o.get("woman", false) or (o.beard <= 0.0 and o.long_hair)
	var child: bool = o.get("child", false)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([o.tunic.to_html(), o.trim.to_html()])
	s.nose = rng.randf_range(0.85, 1.2) * (0.78 if s.woman else 1.0) * (0.62 if child else 1.0)
	s.jaw = rng.randf_range(0.97, 1.07) * (0.90 if s.woman or child else 1.0)
	s.brow = rng.randf_range(0.8, 1.25) * (0.35 if s.woman or child else 1.0)
	s.cheek = rng.randf_range(0.8, 1.2) * (1.15 if child else 1.0)
	s.old = clampf(float(o.get("years", 30)) - 40.0, 0.0, 30.0) / 30.0
	return s


static func _along(list: Array, y: float) -> float:
	var i := 0
	while i < _Y.size() - 2 and y > _Y[i + 1]:
		i += 1
	var t := clampf((y - _Y[i]) / (_Y[i + 1] - _Y[i]), 0.0, 1.0)
	return maxf(cubic_interpolate(list[i], list[i + 1], list[maxi(i - 1, 0)], list[mini(i + 2, list.size() - 1)], t), 0.0) if list != _K else cubic_interpolate(list[i], list[i + 1], list[maxi(i - 1, 0)], list[mini(i + 2, list.size() - 1)], t)


static func _g(x: float, y: float, cx: float, cy: float, sx: float, sy: float) -> float:
	var a := (x - cx) / sx
	var b := (y - cy) / sy
	var e := a * a + b * b
	return exp(-e) if e < 7.0 else 0.0


## Point on the skin relative to CENTER.
func at(turn: float, y: float) -> Vector3:
	var low := smoothstep(-0.03, -0.09, y)
	var wide := _along(_X, y) * lerpf(1.0, jaw, low)
	var front := _along(_F, y)
	var back := _along(_K, y)
	var p := Vector3(sin(turn) * wide, y, (front + back) * 0.5 + cos(turn) * (front - back) * 0.5)
	if cos(turn) > 0.05:
		var x := absf(p.x)
		var z := 0.0
		z += 0.0065 * brow * _g(x, y, 0.022, 0.029, 0.026, 0.008)
		z -= 0.0165 * _g(x, y, EYE.x, EYE.y, 0.0165, 0.0115)
		z -= 0.004 * _g(x, y, 0.011, 0.010, 0.006, 0.010)
		# Nose: a ridge that grows towards the tip and ends abruptly.
		var t := clampf((0.018 - y) / 0.046, 0.0, 1.0)
		var under := smoothstep(-0.0385, -0.030, y)
		var bridge := smoothstep(0.034, 0.012, y)
		var w := lerpf(0.0068, 0.0098, t)
		z += (0.007 + 0.0185 * pow(t, 1.25)) * nose * exp(-pow(x / w, 2.0)) * under * bridge
		z += 0.0088 * nose * _g(x, y, 0.0122, -0.0295, 0.0055, 0.0062) * under
		z += 0.0062 * cheek * _g(x, y, 0.047, -0.014, 0.019, 0.013)
		z -= (0.0032 + 0.004 * old) * _g(x, y, 0.040, -0.046, 0.014, 0.018)
		# Fold from the nose to the corner of the mouth.
		z -= (0.0012 + 0.0022 * old) * _g(x, y, 0.0235 - (y + 0.042) * 0.55, -0.042, 0.0035, 0.014)
		# Mouth.
		z += 0.0068 * _g(x, y, 0.0, -0.056, 0.027, 0.019)
		var lips := 1.3 if woman else 1.0
		z += 0.0042 * lips * _g(x, y, 0.006, -0.0505, 0.0155, 0.0042)
		z += 0.0052 * lips * _g(x, y, 0.0, -0.0625, 0.0150, 0.0050)
		z -= 0.0052 * _g(x, y, 0.0, -0.0562, 0.0225, 0.0021)
		z -= 0.0045 * _g(x, y, 0.0, -0.0755, 0.018, 0.0055)
		z += 0.0060 * (0.6 if woman else 1.0) * _g(x, y, 0.0, -0.095, 0.020, 0.012)
		if old > 0.0:
			z -= 0.0011 * old * _g(x, y, 0.0, 0.055, 0.05, 0.02) * (0.5 + 0.5 * sin(y * 900.0))
			z -= 0.0025 * old * _g(x, y, 0.033, -0.010, 0.013, 0.004)
		p.z += z
	return p


func normal(turn: float, y: float) -> Vector3:
	var a := at(turn + 0.05, y) - at(turn - 0.05, y)
	var b := at(turn, minf(y + 0.004, 0.126)) - at(turn, y - 0.004)
	return b.cross(a).normalized() * -1.0


## Height of the hairline for a turn of the head.
static func hairline(turn: float) -> float:
	# A peak over the brow, receding beside it, then down past the temples.
	var t := absf(turn)
	if t < 0.55:
		return lerpf(0.074, 0.088, smoothstep(0.0, 0.55, t))
	if t < 1.30:
		return lerpf(0.088, 0.040, smoothstep(0.55, 1.30, t))
	if t < 1.75:
		return lerpf(0.040, -0.020, (t - 1.30) / 0.45)
	return lerpf(-0.020, -0.072, clampf((t - 1.75) / 0.7, 0.0, 1.0))
