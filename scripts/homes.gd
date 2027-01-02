class_name Homes

## The neighbours' one-room houses, each furnished by the trade of whoever
## lives there. Same frame as the hero's own house in Interior, door at +Z.

## Half the room, half the house round it, the doorway and the ridge.
const ROOM := {"half": Vector2(2.8, 4.0), "out": Vector2(3.15, 4.35), "gap": Vector2(1.2, 2.0), "ridge": 4.05, "double": false, "top": 3.1}
const WALL := 2.3

## at: middle and heading of the house. build: how Norse raises it.
const VILLAGE := {
	"Torstein": {"at": Vector3(-16, -5, 1.25), "build": "reed", "into": "Torstein'in evine gir"},
	"Bjorn": {"at": Vector3(15, -9, -0.75), "build": "log", "into": "Björn'ün evine gir"},
	"Steinar": {"at": Vector3(-29, -17, 0.9), "build": "reed", "into": "Steinar'ın evine gir"},
	"Ragnhild": {"at": Vector3(-12.5, -17.5, 0.55), "build": "log", "into": "Ragnhild'in evine gir"},
	"Sigrid": {"at": Vector3(23.5, 1.5, -1.9), "build": "daub", "into": "Sigrid'in evine gir"},
}
## Across the water, in world places. They stand on ground levelled for them.
const ACROSS := {
	"Arnkel": {"at": Vector3(48, 180, PI), "level": 1.75, "build": "", "into": "Arnkel'in salonuna gir"},
	"Yrsa": {"at": Vector3(33.6, 169, PI * 0.5), "level": 1.7, "build": "reed", "into": "Yrsa'nın evine gir"},
	"Ketil": {"at": Vector3(62.4, 169.5, -PI * 0.5), "level": 1.75, "build": "daub", "into": "Ketil'in evine gir"},
	"Orm": {"at": Vector3(35.1, 157.6, PI * 0.42), "level": 1.6, "build": "log", "into": "Orm'un evine gir"},
	"Davud": {"at": Vector3(60.6, 179.6, -PI * 0.75), "level": 1.85, "build": "reed", "into": "Davud'un evine gir"},
	"Gro": {"at": Vector3(-70.5, 109.4, PI * 0.85), "level": 2.0, "build": "log", "into": "Gro'nun evine gir"},
	"Kark": {"at": Vector3(-78.8, 92.2, PI * 0.28), "level": 2.1, "build": "log", "into": "Kark'ın evine gir"},
}
## The hall of Silfrvik is longer than a house.
const LODGE := {"half": Vector2(3.4, 5.4), "out": Vector2(3.75, 5.75), "gap": Vector2(1.25, 2.05), "ridge": 4.6, "double": false, "top": 3.4}
## Where someone stands who is at home: behind the fire, facing the door.
const AT_HOME := Vector3(0.1, 0, -1.75)
## Whose house, and where in it their bed stands.
static var BEDS := {
	"Torstein": ["Torstein", Vector2(-2.0, -2.75)], "Tove": ["Torstein", Vector2(2.15, -2.95)],
	"Bjorn": ["Bjorn", Vector2(-1.95, -2.75)], "Steinar": ["Steinar", Vector2(0.0, -2.75)],
	"Ragnhild": ["Ragnhild", Vector2(-2.0, -2.75)], "Ulf": ["Ragnhild", Vector2(2.15, -2.95)],
	"Sigrid": ["Sigrid", Vector2(-2.27, -2.75)], "Gunnar": ["Sigrid", Vector2(-1.5, -2.75)], "Leif": ["Sigrid", Vector2(2.15, -2.95)],
	"Toke": ["Toke", Vector2(-2.3, -2.75)], "Dalla": ["Toke", Vector2(-1.55, -2.75)],
}
## Colour of the boards, of the furs and of the cloth.
const LOOK := {
	"Torstein": [Color(0.80, 0.80, 0.78), Color(0.55, 0.52, 0.48), Color(0.30, 0.42, 0.50)],
	"Bjorn": [Color(0.74, 0.62, 0.52), Color(0.34, 0.26, 0.20), Color(0.50, 0.30, 0.16)],
	"Steinar": [Color(0.62, 0.52, 0.46), Color(0.20, 0.18, 0.17), Color(0.46, 0.10, 0.09)],
	"Ragnhild": [Color(0.96, 0.84, 0.70), Color(0.74, 0.66, 0.54), Color(0.58, 0.24, 0.36)],
	"Sigrid": [Color(1.0, 0.88, 0.70), Color(0.60, 0.44, 0.28), Color(0.74, 0.56, 0.22)],
	"Toke": [Color(1.25, 1.08, 0.82), Color(0.66, 0.56, 0.44), Color(0.34, 0.50, 0.36)],
	"Hero": [Color(0.80, 0.70, 0.60), Color(0.60, 0.46, 0.34), Color(0.55, 0.16, 0.12)],
	"Cabin": [Color(0.82, 0.70, 0.58), Color(0.42, 0.30, 0.20), Color(0.36, 0.30, 0.22)],
	"Arnkel": [Color(0.86, 0.66, 0.50), Color(0.26, 0.20, 0.16), Color(0.15, 0.26, 0.46)],
	"Yrsa": [Color(0.90, 0.74, 0.60), Color(0.62, 0.40, 0.22), Color(0.52, 0.14, 0.11)],
	"Ketil": [Color(1.0, 0.86, 0.66), Color(0.56, 0.46, 0.34), Color(0.66, 0.44, 0.14)],
	"Orm": [Color(0.70, 0.64, 0.60), Color(0.36, 0.33, 0.30), Color(0.16, 0.26, 0.38)],
	"Davud": [Color(0.96, 0.78, 0.60), Color(0.50, 0.38, 0.28), Color(0.16, 0.38, 0.30)],
	"Gro": [Color(0.84, 0.84, 0.82), Color(0.78, 0.75, 0.70), Color(0.30, 0.36, 0.46)],
	"Kark": [Color(0.76, 0.74, 0.70), Color(0.50, 0.46, 0.40), Color(0.34, 0.42, 0.34)],
}
## Something worth a closer look: words, where in the room, what it says.
const SIGHTS := {
	"Torstein": ["Küçük tekneye bak", Vector3(0.0, 0, -3.0), "Torstein oymuş. Yelkenine Tove'nin adını kazımış."],
	"Bjorn": ["Rafa bak", Vector3(1.55, 0, -1.9), "İki kupa yan yana. Biri yıllardır kullanılmamış. Kardeşininki."],
	"Steinar": ["Masaya bak", Vector3(1.2, 0, 0.6), "Dokuz kupa dizilmiş. Dokuzu da birini bekliyor."],
	"Ragnhild": ["Tezgâha bak", Vector3(-1.5, 0, 0.5), "Yarım bir kumaş. Kenarına küçük kurtlar işlemiş."],
	"Sigrid": ["El değirmenine bak", Vector3(-1.45, 0, 1.3), "Taşı hâlâ ılık. Az önce un çekilmiş."],
	"Toke": ["Beşiğe bak", Vector3(-1.2, 0, 0.9), "Yarım bir beşik. Kimseye bir şey söylememişler."],
	"Cabin": ["Direğe bak", Vector3(-1.7, 0, 1.0), "İki isim kazınmış. Biri Gunnar. Öbürü babanın."],
	"Arnkel": ["Duvardaki yaya bak", Vector3(-2.1, 0, 2.6), "Yirmi yıldır gerilmemiş. Ama her sabah tozu alınıyor."],
	"Yrsa": ["Gergideki posta bak", Vector3(-1.5, 0, 0.6), "Ortasında eski bir ok deliği. Dikmiş ama satmamış."],
	"Ketil": ["Rafa bak", Vector3(1.4, 0, -1.3), "On iki baharat. Yarısının adını o da bilmiyormuş."],
	"Orm": ["Uzun küreğe bak", Vector3(-1.5, 0, 0.9), "Üstüne 'Björn' kazınmış. Yıllardır teslim edilmemiş."],
	"Davud": ["Halıya bak", Vector3(0.0, 0, 1.9), "Kenarında yazı var. Okuyamıyorsun ama üstüne basmak istemiyorsun."],
	"Gro": ["Boş yataklara bak", Vector3(0.9, 0, -2.2), "İki oğlunun yatağı. Battaniyeler bu sabah yeniden serilmiş."],
	"Kark": ["Ağa bak", Vector3(-1.6, 0, 0.3), "Yarısı onarılmış. Kalanı rüzgâr kesilince."],
}


## The house of `who` with a room that can be walked into. The node stands
## on the ground; `floor_y` is the height of the floor.
static func raise(who: String, build: String, into: String) -> Node3D:
	var root := Node3D.new()
	var size := room(who)
	if who == "Bjorn":
		size = size.duplicate()
		size.fine = true
	var shell := Structures.longhouse(size.out.y * 2.0, size.out.x * 2.0, size == LODGE, build, size)
	shell.position.y = -Dwelling.SILL
	root.add_child(shell)
	# Rooms across the water are furnished when someone comes near.
	var d := Dwelling.create(size, Node3D.new() if ACROSS.has(who) else inside(who), into, "Dışarı çık")
	root.add_child(d)
	d.add_to_group("home_" + who)
	var s: Array = SIGHTS[who]
	var p := InteractPoint.create(s[0], 0.8, func() -> void: pass)
	p.action = func() -> void:
		var hero := p.get_tree().get_first_node_in_group("player")
		var line: String = s[2]
		if who == "Steinar" and not Folk.here(who):
			line = "Kupalar duruyor. Sahipleri gitti."
		Interactable.hud(p).bark(hero, line, 5.0)
	p.position = s[1]
	d.add_child(p)
	if BEDS.has(who):
		d.add_child(Crime.stash(who, BEDS[who][1]))
	return root


## Highest ground under such a house: its floor must clear it.
static func floor_over(terrain: Node, at: Vector3, out: Vector2 = ROOM.out) -> float:
	var turn := Basis(Vector3.UP, at.z)
	var top := -INF
	for i in range(-3, 4):
		for k in range(-4, 5):
			var p := turn * Vector3(i * out.x / 3.0, 0, k * out.y / 4.0)
			top = maxf(top, terrain.get_height(at.x + p.x, at.y + p.z))
	return top + 0.06


static func room(who: String) -> Dictionary:
	return LODGE if who == "Arnkel" else ROOM


static func inside(who: String) -> Node3D:
	var root := Node3D.new()
	var kit := MeshKit.new()
	_frame(kit, LOOK[who][0], room(who))
	_hearth(root, kit)
	match who:
		"Torstein": _fisher(root, kit)
		"Bjorn": _smith(root, kit)
		"Steinar": _rival(root, kit)
		"Ragnhild": _weaver(root, kit)
		"Sigrid": _farmer(root, kit)
		"Toke": _builder(root, kit)
		"Cabin": _hunter(root, kit)
		"Arnkel": _lord(root, kit)
		"Yrsa": _furrier(root, kit)
		"Ketil": _cook(root, kit)
		"Orm": _armourer(root, kit)
		"Davud": _easterner(root, kit)
		"Gro": _elder(root, kit)
		"Kark": _netter(root, kit)
	root.add_child(Mats.instance(kit.commit()))
	return root


# --- What every house has -----------------------------------------------

static func _frame(kit: MeshKit, tone: Color, size: Dictionary) -> void:
	var w: float = size.half.x
	var l: float = size.half.y
	var ridge: float = size.ridge
	var wood := Interior.plank(tone)
	var dark := _dark()
	var thatch := Mats.textured("thatch", Color(0.6, 0.55, 0.48))
	kit.box(Interior.plank(tone * Color(0.66, 0.62, 0.60)), Transform3D(Basis(), Vector3(0, -0.15, 0)), Vector3(w * 2 + 0.4, 0.3, l * 2 + 0.4), 2)
	var slope := atan2(ridge - WALL, w)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * (w + 0.1), WALL * 0.5, 0)), Vector3(0.2, WALL, l * 2))
		kit.box(thatch, Transform3D(Basis(Vector3.BACK, -s * slope), Vector3(s * w * 0.5, (ridge + WALL) * 0.5 + 0.1, 0)), Vector3(w / cos(slope) + 0.5, 0.2, l * 2 + 0.4), 0)
		for i in 4:
			var z := -l + 0.3 + i * (l * 2 - 0.6) / 3
			kit.beam(dark, Vector3(s * (w - 0.08), 0, z), Vector3(s * (w - 0.08), WALL, z), 0.17)
			kit.beam(dark, Vector3(s * (w - 0.05), WALL - 0.05, z), Vector3(0, ridge - 0.1, z), 0.14)
		kit.box(dark, Transform3D(Basis(), Vector3(s * 0.69, 1.02, l - 0.06)), Vector3(0.17, 2.05, 0.16))
	for i in 4:
		var z := -l + 0.3 + i * (l * 2 - 0.6) / 3
		kit.beam(dark, Vector3(-w, WALL, z), Vector3(w, WALL, z), 0.15)
	kit.beam(dark, Vector3(0, ridge - 0.12, -l), Vector3(0, ridge - 0.12, l), 0.18)
	kit.box(wood, Transform3D(Basis(), Vector3(0, ridge * 0.5, -l - 0.1)), Vector3(w * 2 + 0.4, ridge, 0.2))
	Interior._front(kit, wood, size)
	kit.box(dark, Transform3D(Basis(), Vector3(0, 2.05, l - 0.06)), Vector3(1.55, 0.18, 0.16), 0)


static func _hearth(root: Node3D, kit: MeshKit) -> void:
	var stone := Mats.textured("rock", Color.WHITE, 0.7, true)
	for s: float in [-1.0, 1.0]:
		kit.box(stone, Transform3D(Basis(), Vector3(s * 0.48, 0.12, -0.3)), Vector3(0.2, 0.28, 1.4))
		kit.box(stone, Transform3D(Basis(), Vector3(0, 0.12, -0.3 + s * 0.68)), Vector3(1.14, 0.28, 0.2))
	kit.box(Mats.flat(Color(0.08, 0.07, 0.06)), Transform3D(Basis(), Vector3(0, 0.04, -0.3)), Vector3(0.85, 0.1, 1.2))
	for i in 3:
		kit.tube(Mats.textured("bark", Color(0.5, 0.45, 0.4)), [Vector3(-0.3, 0.13 + i * 0.05, -0.5 + i * 0.18), Vector3(0.3, 0.15 + i * 0.05, -0.18 - i * 0.1)], [0.07, 0.06], 7)
	var iron := _iron()
	kit.tube(iron, [Vector3(0, WALL, -0.3), Vector3(0, 1.2, -0.3)], [0.012, 0.012], 4)
	kit.tube(iron, [Vector3(0, 0.78, -0.3), Vector3(0, 0.84, -0.3), Vector3(0, 1.0, -0.3), Vector3(0, 1.14, -0.3)], [0.09, 0.2, 0.23, 0.18], 12)
	root.add_child(Structures.flames(Vector3(0, 0.22, -0.3), 0.52))
	root.add_child(Structures.fire_light(Vector3(0, 1.3, -0.2), 9.5, 2.3))
	Sound.loop_at("amb_fire", root, Vector3(0, 0.6, -0.3), 8.0, -1.0)
	Structures._solid(root, Vector3(1.15, 0.9, 1.6), Vector3(0, 0.2, -0.3))


static func _dark() -> Material:
	return Interior.plank(Color(0.5, 0.45, 0.42))


static func _iron() -> Material:
	return Mats.flat(Color(0.2, 0.2, 0.21), 0.6, 0.6)


static func _cloth(c: Color) -> Material:
	return Mats.textured("cloth", c)


static func _clay() -> Material:
	return Mats.flat(Color(0.45, 0.27, 0.17), 0.8)


## Head towards -Z, `at` on the floor under its middle.
static func _bed(root: Node3D, kit: MeshKit, who: String, at: Vector3, size := Vector2(1.4, 2.2)) -> void:
	var dark := _dark()
	var h := size * 0.5
	kit.box(dark, Transform3D(Basis(), at + Vector3(0, 0.24, 0)), Vector3(size.x, 0.42, size.y))
	kit.box(Mats.textured("thatch", Color(1.1, 1.0, 0.8)), Transform3D(Basis(), at + Vector3(0, 0.48, 0)), Vector3(size.x - 0.12, 0.1, size.y - 0.12))
	kit.box(Mats.textured("fur", LOOK[who][1]), Transform3D(Basis(Vector3.RIGHT, 0.02), at + Vector3(0.02, 0.57, size.y * 0.13)), Vector3(size.x + 0.04, 0.12, size.y * 0.7))
	kit.box(_cloth(Color(0.85, 0.78, 0.64)), Transform3D(Basis(Vector3.RIGHT, -0.15), at + Vector3(0, 0.60, -h.y + 0.34)), Vector3(size.x * 0.64, 0.15, 0.4))
	kit.box(_cloth(LOOK[who][2]), Transform3D(Basis(Vector3.RIGHT, 0.02), at + Vector3(0.02, 0.645, size.y * 0.02)), Vector3(size.x + 0.05, 0.05, 0.34))
	for s: float in [-1.0, 1.0]:
		var x := s * (h.x - 0.05)
		kit.tube(dark, [at + Vector3(x, 0, -h.y + 0.04), at + Vector3(x, 1.0, -h.y + 0.04), at + Vector3(x, 1.18, -h.y + 0.12)], [0.07, 0.06, 0.03], 7)
	kit.box(dark, Transform3D(Basis(), at + Vector3(0, 0.78, -h.y + 0.04)), Vector3(size.x - 0.1, 0.34, 0.06), 0)
	Structures._solid(root, Vector3(size.x, 1.1, size.y), at + Vector3(0, 0.3, 0))


## Top of the board at 0.76.
static func _table(root: Node3D, kit: MeshKit, who: String, at: Vector3, size: Vector2) -> void:
	kit.box(Interior.plank(LOOK[who][0]), Transform3D(Basis(), at + Vector3(0, 0.72, 0)), Vector3(size.x, 0.08, size.y), 2)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var p := at + Vector3(x * (size.x * 0.5 - 0.1), 0, z * (size.y * 0.5 - 0.14))
			kit.beam(_dark(), p, p + Vector3.UP * 0.7, 0.09)
	Structures._solid(root, Vector3(size.x, 1.2, size.y), at + Vector3(0, 0.5, 0))


static func _stool(kit: MeshKit, at: Vector3) -> void:
	kit.tube(Mats.textured("bark"), [at, at + Vector3.UP * 0.44], [0.19, 0.19], 9)
	kit.tube(Interior.plank(Color(1.2, 1.1, 0.95)), [at + Vector3.UP * 0.44, at + Vector3.UP * 0.447], [0.19, 0.01], 9)


static func _shelf(kit: MeshKit, at: Vector3, size: Vector3) -> void:
	kit.box(_dark(), Transform3D(Basis(), at), size, 2 if size.z > size.x else 0)


static func _jug(kit: MeshKit, at: Vector3, s := 1.0) -> void:
	kit.tube(_clay(), [at, at + Vector3.UP * 0.13 * s, at + Vector3.UP * 0.28 * s, at + Vector3.UP * 0.33 * s], [0.07 * s, 0.13 * s, 0.06 * s, 0.08 * s], 10)


static func _cup(kit: MeshKit, at: Vector3, mat: Material) -> void:
	kit.tube(mat, [at, at + Vector3.UP * 0.02, at + Vector3.UP * 0.05, at + Vector3.UP * 0.13], [0.045, 0.02, 0.045, 0.055], 9)


static func _bowl(kit: MeshKit, at: Vector3) -> void:
	kit.tube(_dark(), [at, at + Vector3.UP * 0.07], [0.07, 0.14], 10)


static func _basket(kit: MeshKit, at: Vector3, r := 0.24, high := 0.3) -> void:
	kit.tube(Norse.sheet("wicker"), [at, at + Vector3.UP * high], [r * 0.85, r], 12)
	kit.tube(_dark(), [at + Vector3.UP * (high - 0.02), at + Vector3.UP * (high + 0.02)], [r + 0.015, r + 0.015], 12)


static func _sack(kit: MeshKit, at: Vector3, s := 1.0) -> void:
	kit.tube(_cloth(Color(0.80, 0.70, 0.52)), [at, at + Vector3(0, 0.06, 0) * s, at + Vector3(0.01, 0.3, 0) * s, at + Vector3(0.03, 0.52, 0.01) * s, at + Vector3(0.04, 0.58, 0.01) * s, at + Vector3(0.05, 0.68, 0.02) * s], [0.16 * s, 0.25 * s, 0.26 * s, 0.17 * s, 0.06 * s, 0.11 * s], 10)


static func _rug(kit: MeshKit, at: Vector3, size: Vector2, mat: Material) -> void:
	kit.box(mat, Transform3D(Basis(), at + Vector3.UP * 0.012), Vector3(size.x, 0.024, size.y), 2)


static func _axe(kit: MeshKit, xf: Transform3D, high := 0.8) -> void:
	kit.beam(Interior.plank(Color(0.8, 0.66, 0.5)), xf * Vector3(0, 0, 0), xf * Vector3(0, high, 0), 0.035)
	kit.box(_steel(), xf * Transform3D(Basis(), Vector3(0.07, high - 0.07, 0)), Vector3(0.16, 0.09, 0.025))
	kit.box(_steel(), xf * Transform3D(Basis(), Vector3(0.16, high - 0.08, 0)), Vector3(0.05, 0.19, 0.016))


static func _steel() -> Material:
	return Mats.flat(Color(0.55, 0.57, 0.60), 0.35, 0.85)


static func _spear(kit: MeshKit, a: Vector3, b: Vector3) -> void:
	kit.beam(Interior.plank(Color(0.8, 0.66, 0.5)), a, b, 0.035)
	var d := (b - a).normalized()
	kit.tube(_steel(), [b, b + d * 0.08, b + d * 0.28], [0.02, 0.045, 0.004], 4)


static func _put(root: Node3D, n: Node3D, at: Vector3, yaw := 0.0) -> void:
	n.position = at
	n.rotation.y = yaw
	root.add_child(n)


## A net over the left wall, with floats along its upper edge.
static func _net(kit: MeshKit) -> Material:
	var twine := Mats.textured("bark", Color(1.5, 1.3, 1.0))
	var pale := Interior.plank(Color(1.3, 1.1, 0.85))
	for i in 12:
		var z := -1.15 + i * 0.22
		for k in 6:
			var y0 := 2.02 - k * 0.2
			var bow := 0.10 * sin(PI * i / 11.0)
			kit.beam(twine, Vector3(-2.66 + k * 0.01, y0 - bow, z), Vector3(-2.65 + k * 0.01, y0 - 0.2 - bow, z + (0.11 if k % 2 == 0 else -0.11)), 0.012)
			if i < 11:
				kit.beam(twine, Vector3(-2.66 + k * 0.01, y0 - bow, z), Vector3(-2.65 + k * 0.01, y0 - 0.2 - bow, z + (0.11 if k % 2 == 0 else 0.33)), 0.012)
		if i % 2 == 0:
			kit.tube(pale, [Vector3(-2.62, 1.99, z), Vector3(-2.62, 2.07, z)], [0.05, 0.05], 7)
	return twine


## Fish drying on a line along the right wall.
static func _fishes(kit: MeshKit, twine: Material, from: float, count: int) -> void:
	kit.beam(twine, Vector3(2.35, 2.05, from - 0.25), Vector3(2.35, 2.05, from + count * 0.36), 0.014)
	var fish := Mats.flat(Color(0.50, 0.50, 0.47), 0.45, 0.25)
	for i in count:
		var z := from + i * 0.36
		kit.tube(fish, [Vector3(2.35, 2.04, z), Vector3(2.35, 1.98, z), Vector3(2.35, 1.84, z), Vector3(2.35, 1.68, z), Vector3(2.35, 1.63, z)], [0.055, 0.012, 0.05, 0.045, 0.01], 6)


static func _light(root: Node3D, at: Vector3) -> void:
	# Firelight thrown back by wood and cloth: paler than the fire, steady.
	var fill := OmniLight3D.new()
	fill.position = at
	fill.light_color = Color(1.0, 0.92, 0.80)
	fill.light_energy = 2.3
	fill.omni_range = 8.5
	fill.omni_attenuation = 0.8
	root.add_child(fill)


# --- Whose it is --------------------------------------------------------

## Torstein and his granddaughter: nets, oars and a boat he carved for her.
static func _fisher(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Torstein", Vector3(-2.0, 0, -2.75))
	_bed(root, kit, "Torstein", Vector3(2.15, 0, -2.95), Vector2(1.1, 1.8))
	_light(root, Vector3(0.3, 2.0, -0.9))
	# Her doll on the small bed.
	kit.tube(_cloth(Color(0.72, 0.30, 0.22)), [Vector3(2.3, 0.63, -2.9), Vector3(2.3, 0.66, -2.72)], [0.04, 0.09], 7)
	kit.tube(_cloth(Color(0.9, 0.82, 0.68)), [Vector3(2.3, 0.67, -3.06), Vector3(2.3, 0.67, -3.0), Vector3(2.3, 0.67, -2.92), Vector3(2.3, 0.67, -2.88)], [0.02, 0.06, 0.055, 0.02], 7)
	# The boat: hull, mast and sail, on a shelf of its own.
	_shelf(kit, Vector3(0, 1.18, -3.84), Vector3(1.5, 0.06, 0.34))
	var pale := Interior.plank(Color(1.3, 1.1, 0.85))
	kit.tube(pale, [Vector3(-0.5, 1.46, -3.82), Vector3(-0.36, 1.32, -3.82), Vector3(-0.1, 1.29, -3.82), Vector3(0.14, 1.29, -3.82), Vector3(0.38, 1.32, -3.82), Vector3(0.52, 1.46, -3.82)], [0.01, 0.06, 0.1, 0.1, 0.06, 0.01], 8)
	kit.beam(pale, Vector3(0, 1.3, -3.82), Vector3(0, 1.95, -3.82), 0.022)
	kit.box(_cloth(Color(0.86, 0.80, 0.66)), Transform3D(Basis(Vector3.UP, 0.1), Vector3(0, 1.72, -3.80)), Vector3(0.5, 0.36, 0.012))
	var twine := _net(kit)
	# Coiled rope, baskets and a keg below it.
	for k in 3:
		var ring: Array = []
		var thick: Array = []
		for i in 13:
			var a := TAU * i / 12.0
			ring.append(Vector3(-2.25 + cos(a) * (0.27 - k * 0.02), 0.05 + k * 0.08, 0.35 + sin(a) * (0.27 - k * 0.02)))
			thick.append(0.042)
		kit.tube(twine, ring, thick, 6)
	_basket(kit, Vector3(-2.3, 0, 1.25), 0.28, 0.34)
	_put(root, Structures.barrel(), Vector3(-2.3, 0, 3.25))
	# Fish drying on a line over the table.
	_table(root, kit, "Torstein", Vector3(2.2, 0, 0.7), Vector2(0.95, 1.7))
	_bowl(kit, Vector3(2.15, 0.76, 0.4))
	_jug(kit, Vector3(2.35, 0.76, 1.15))
	_stool(kit, Vector3(1.4, 0, 1.15))
	_fishes(kit, twine, -0.75, 8)
	for i in 2:
		var x := 2.66 - i * 0.14
		kit.beam(pale, Vector3(x - 0.15, 0, 3.0 + i * 0.16), Vector3(x, 1.75, 3.55 + i * 0.1), 0.045)
		kit.box(pale, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(x, 1.9, 3.58 + i * 0.1)), Vector3(0.03, 0.55, 0.15))


## Björn: a wall of iron, a bench to work at and two cups.
static func _smith(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Bjorn", Vector3(-1.95, 0, -2.75), Vector2(1.5, 2.3))
	_light(root, Vector3(0.6, 2.0, -0.7))
	_rug(kit, Vector3(0.2, 0, -2.6), Vector2(1.4, 1.9), Mats.textured("fur", Color(0.30, 0.22, 0.17)))
	# Weapons over the workbench.
	_table(root, kit, "Bjorn", Vector3(2.25, 0, 0.5), Vector2(0.95, 2.3))
	kit.beam(_dark(), Vector3(2.68, 1.95, -0.7), Vector3(2.68, 1.95, 1.8), 0.08)
	for i in 4:
		_axe(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2.62, 1.12 - 0.05 * (i % 2), 1.5 - i * 0.42)), 0.78 - 0.1 * (i % 2))
	for i in 2:
		var z := -0.25 - i * 0.28
		kit.box(_steel(), Transform3D(Basis(), Vector3(2.64, 1.35, z)), Vector3(0.014, 0.82, 0.055))
		kit.box(_iron(), Transform3D(Basis(), Vector3(2.64, 1.78, z)), Vector3(0.03, 0.035, 0.2))
		kit.beam(Mats.textured("bark"), Vector3(2.64, 1.78, z), Vector3(2.64, 1.93, z), 0.035)
	# Hammer, tongs, bars and a helmet half done.
	kit.beam(Mats.textured("bark"), Vector3(2.0, 0.79, 0.2), Vector3(2.35, 0.79, 0.05), 0.035)
	kit.box(_iron(), Transform3D(Basis(Vector3.UP, 0.4), Vector3(2.38, 0.81, 0.04)), Vector3(0.09, 0.09, 0.19))
	for i in 5:
		kit.box(_iron(), Transform3D(Basis(Vector3.UP, 0.05 * (i % 3)), Vector3(2.15 + i % 3 * 0.09, 0.785 + i / 3 * 0.05, 1.3)), Vector3(0.06, 0.045, 0.46))
	kit.tube(_steel(), [Vector3(2.3, 0.76, 0.66), Vector3(2.3, 0.86, 0.66), Vector3(2.3, 0.96, 0.66), Vector3(2.3, 1.02, 0.66)], [0.135, 0.135, 0.09, 0.01], 12)
	for s: float in [-1.0, 1.0]:
		kit.beam(_iron(), Vector3(2.05, 0.785, 0.86 + s * 0.05), Vector3(2.5, 0.785, 0.92 - s * 0.05), 0.022)
	# The shelf with the two cups.
	_shelf(kit, Vector3(2.6, 1.30, -2.1), Vector3(0.34, 0.06, 1.3))
	_cup(kit, Vector3(2.58, 1.33, -1.95), _steel())
	_cup(kit, Vector3(2.58, 1.33, -2.2), Mats.flat(Color(0.34, 0.31, 0.26), 0.9, 0.2))
	_jug(kit, Vector3(2.6, 1.33, -2.55), 0.8)
	_put(root, Structures.crate(0.62), Vector3(2.35, 0, -2.15), 0.06)
	# Shields and ale along the other wall.
	for i in 3:
		Structures.shield(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.72, 1.55, -0.75 + i * 1.05)), [Color(0.5, 0.45, 0.42), Color(1.4, 0.55, 0.28), Color(0.45, 0.62, 0.72)][i], 0.42)
	_put(root, Structures.barrel(), Vector3(-2.35, 0, 1.5))
	_put(root, Structures.barrel(), Vector3(-2.35, 0, 2.25), 0.7)
	_cup(kit, Vector3(-2.3, 1.0, 1.5), _dark())
	_stool(kit, Vector3(-1.35, 0, 0.55))
	_stool(kit, Vector3(1.35, 0, 0.9))
	Structures.shield(kit, Transform3D(Basis(), Vector3(0.9, 1.75, -3.94)), Color(1.4, 0.55, 0.28), 0.5)


## Steinar: the best bed, the longest table and nobody at it yet.
static func _rival(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Steinar", Vector3(0, 0, -2.75), Vector2(1.9, 2.3))
	_light(root, Vector3(0.3, 2.1, -0.9))
	var red := _cloth(LOOK["Steinar"][2])
	var black := _cloth(Color(0.14, 0.13, 0.14))
	for s: float in [-1.0, 1.0]:
		for i in 4:
			kit.box(red if i % 2 == 0 else black, Transform3D(Basis(), Vector3(s * (1.35 + i * 0.3), 1.35, -3.96)), Vector3(0.3, 1.7, 0.03))
		kit.tube(_dark(), [Vector3(s * 1.08, 0, -1.55), Vector3(s * 1.08, 1.5, -1.55), Vector3(s * 1.12, 1.75, -1.48), Vector3(s * 1.06, 1.82, -1.34)], [0.07, 0.06, 0.06, 0.02], 7)
	Structures.shield(kit, Transform3D(Basis(), Vector3(0, 2.0, -3.94)), Color(0.35, 0.33, 0.34), 0.55)
	# The table with nine cups and the one tall chair.
	_table(root, kit, "Steinar", Vector3(2.2, 0, 0.6), Vector2(1.0, 2.9))
	var silver := Mats.flat(Color(0.75, 0.74, 0.70), 0.3, 0.9)
	for i in 9:
		_cup(kit, Vector3(1.95 + (i % 2) * 0.48, 0.76, -0.6 + i * 0.30), silver)
	_jug(kit, Vector3(2.2, 0.76, 0.3), 1.2)
	kit.box(_dark(), Transform3D(Basis(), Vector3(2.2, 0.26, 2.55)), Vector3(0.66, 0.5, 0.55))
	kit.box(_dark(), Transform3D(Basis(), Vector3(2.2, 0.85, 2.84)), Vector3(0.66, 1.5, 0.08))
	kit.box(Mats.textured("fur", LOOK["Steinar"][1]), Transform3D(Basis(), Vector3(2.2, 0.54, 2.53)), Vector3(0.62, 0.07, 0.5))
	for s: float in [-1.0, 1.0]:
		kit.tube(_dark(), [Vector3(2.2 + s * 0.34, 0, 2.84), Vector3(2.2 + s * 0.34, 1.7, 2.84), Vector3(2.2 + s * 0.38, 1.9, 2.76)], [0.05, 0.05, 0.02], 7)
	Structures._solid(root, Vector3(0.7, 1.4, 0.7), Vector3(2.2, 0.6, 2.62))
	# Spears, shields and chests: enough for more than one man.
	for i in 6:
		_spear(kit, Vector3(-2.35, 0.02, 0.1 + i * 0.2), Vector3(-2.62, 2.0, 0.1 + i * 0.2))
	kit.beam(_dark(), Vector3(-2.6, 1.3, -0.05), Vector3(-2.6, 1.3, 1.25), 0.08)
	for i in 2:
		Structures.shield(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.72, 1.5, -1.25 + i * 3.35)), Color(0.35, 0.33, 0.34) if i == 0 else Color(1.3, 0.34, 0.28), 0.46)
	for i in 2:
		var at := Vector3(-2.25, 0, -1.25 + i * 3.3)
		kit.box(_dark(), Transform3D(Basis(), at + Vector3(0, 0.26, 0)), Vector3(0.62, 0.52, 1.0), 2)
		for z: float in [-0.34, 0.0, 0.34]:
			kit.box(Mats.flat(Color(0.62, 0.47, 0.2), 0.4, 0.8), Transform3D(Basis(), at + Vector3(0, 0.265, z)), Vector3(0.65, 0.54, 0.05))
		Structures._solid(root, Vector3(0.66, 0.9, 1.04), at + Vector3(0, 0.3, 0))
	_rug(kit, Vector3(0.1, 0, 1.7), Vector2(1.5, 1.9), Mats.textured("fur", Color(0.24, 0.22, 0.21)))


## Ragnhild: the loom by the wall, dyed wool everywhere, and Ulf's corner.
static func _weaver(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Ragnhild", Vector3(-2.0, 0, -2.75))
	_bed(root, kit, "Ragnhild", Vector3(2.15, 0, -2.95), Vector2(1.1, 1.8))
	_light(root, Vector3(-1.2, 1.9, 1.5))
	# Warp-weighted loom, leaning on the left wall.
	var wood := Interior.plank(Color(0.9, 0.74, 0.58))
	for z: float in [-0.45, 1.45]:
		kit.beam(wood, Vector3(-2.05, 0, z), Vector3(-2.55, 2.1, z), 0.1)
	kit.tube(wood, [Vector3(-2.5, 2.0, -0.6), Vector3(-2.5, 2.0, 1.6)], [0.06, 0.06], 8)
	kit.beam(wood, Vector3(-2.18, 0.85, -0.5), Vector3(-2.18, 0.85, 1.5), 0.05)
	var lean := Basis(Vector3.BACK, -atan2(0.5, 2.1))
	kit.box(_cloth(LOOK["Ragnhild"][2]), Transform3D(lean * Basis(), Vector3(-2.35, 1.62, 0.5)), Vector3(0.022, 0.72, 1.6))
	for i in 3:
		kit.box(_cloth([Color(0.86, 0.72, 0.36), Color(0.90, 0.84, 0.70), Color(0.24, 0.36, 0.48)][i]), Transform3D(lean * Basis(), Vector3(-2.345 + i * 0.04, 1.62 - i * 0.17, 0.5)), Vector3(0.03, 0.05, 1.6))
	var yarn := _cloth(Color(0.92, 0.88, 0.78))
	for i in 20:
		var z := -0.27 + i * 0.081
		kit.beam(yarn, Vector3(-2.27, 1.28, z), Vector3(-2.05, 0.3, z), 0.01)
		if i % 2 == 0:
			kit.tube(_clay(), [Vector3(-2.05, 0.2, z), Vector3(-2.05, 0.3, z)], [0.05, 0.045], 7)
	Structures._solid(root, Vector3(0.7, 1.4, 2.1), Vector3(-2.35, 0.6, 0.5))
	_stool(kit, Vector3(-1.35, 0, 1.15))
	# Dyed cloth hung to dry under the beams.
	kit.beam(Mats.textured("bark"), Vector3(2.45, 2.12, -1.35), Vector3(2.45, 2.12, 2.0), 0.04)
	for i in 5:
		var c: Color = [Color(0.58, 0.18, 0.16), Color(0.80, 0.62, 0.24), Color(0.22, 0.34, 0.46), Color(0.36, 0.44, 0.24), Color(0.56, 0.26, 0.40)][i]
		kit.box(_cloth(c), Transform3D(Basis(Vector3.BACK, 0.03 * (i % 2)), Vector3(2.46, 1.62 + 0.08 * (i % 3), -1.0 + i * 0.64)), Vector3(0.03, 1.0 - 0.16 * (i % 3), 0.5))
	# Wool in baskets and balls of yarn on a low table.
	_table(root, kit, "Ragnhild", Vector3(2.25, 0, 0.9), Vector2(0.85, 1.5))
	for i in 6:
		var c: Color = [Color(0.58, 0.18, 0.16), Color(0.90, 0.84, 0.70), Color(0.22, 0.34, 0.46), Color(0.80, 0.62, 0.24), Color(0.36, 0.44, 0.24), Color(0.56, 0.26, 0.40)][i]
		var at := Vector3(2.05 + (i % 2) * 0.3, 0.76, 0.45 + i * 0.17)
		kit.tube(_cloth(c), [at, at + Vector3.UP * 0.03, at + Vector3.UP * 0.08, at + Vector3.UP * 0.13, at + Vector3.UP * 0.16], [0.02, 0.065, 0.08, 0.065, 0.02], 8)
	for i in 2:
		var at := Vector3(-2.25 + i * 0.08, 0, 2.25 + i * 0.75)
		_basket(kit, at, 0.3, 0.32)
		kit.tube(yarn, [at + Vector3.UP * 0.26, at + Vector3.UP * 0.40, at + Vector3.UP * 0.5], [0.27, 0.22, 0.05], 10)
	# What Ulf fights wolves with.
	kit.beam(wood, Vector3(1.75, 0.66, -2.4), Vector3(2.35, 0.66, -2.9), 0.045)
	kit.beam(wood, Vector3(1.82, 0.67, -2.58), Vector3(1.96, 0.67, -2.42), 0.04)
	Structures.shield(kit, Transform3D(Basis(), Vector3(2.15, 1.5, -3.94)), Color(1.2, 0.95, 0.35), 0.3)


## Sigrid, Gunnar and Leif: a laid table, grain, herbs and his antlers.
static func _farmer(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Sigrid", Vector3(-1.9, 0, -2.75), Vector2(1.6, 2.2))
	_bed(root, kit, "Sigrid", Vector3(2.15, 0, -2.95), Vector2(1.1, 1.8))
	_light(root, Vector3(1.2, 1.9, 1.4))
	_table(root, kit, "Sigrid", Vector3(2.15, 0, 0.8), Vector2(0.95, 2.0))
	var bread := Mats.flat(Color(0.62, 0.42, 0.22), 0.9)
	for i in 3:
		_bowl(kit, Vector3(2.0 + (i % 2) * 0.24, 0.76, 0.1 + i * 0.6))
		_stool(kit, Vector3(1.35, 0, 0.15 + i * 0.62))
	kit.tube(bread, [Vector3(2.3, 0.76, 0.42), Vector3(2.3, 0.83, 0.42), Vector3(2.3, 0.88, 0.42)], [0.15, 0.14, 0.03], 10)
	_jug(kit, Vector3(2.4, 0.76, 1.55))
	# Hand mill on a block, flour round it.
	kit.tube(Mats.textured("bark"), [Vector3(-2.2, 0, 1.3), Vector3(-2.2, 0.5, 1.3)], [0.34, 0.32], 11)
	var stone := Mats.textured("rock", Color(1.1, 1.08, 1.02), 0.9, true)
	kit.tube(stone, [Vector3(-2.2, 0.5, 1.3), Vector3(-2.2, 0.6, 1.3)], [0.32, 0.32], 14)
	kit.tube(stone, [Vector3(-2.2, 0.61, 1.3), Vector3(-2.2, 0.70, 1.3), Vector3(-2.2, 0.72, 1.3)], [0.27, 0.27, 0.06], 14)
	kit.beam(_dark(), Vector3(-2.02, 0.7, 1.42), Vector3(-2.02, 0.92, 1.42), 0.04)
	kit.tube(Mats.flat(Color(0.93, 0.89, 0.78), 1.0), [Vector3(-2.2, 0.502, 1.3), Vector3(-2.2, 0.53, 1.3)], [0.36, 0.33], 14)
	Structures._solid(root, Vector3(0.66, 1.1, 0.66), Vector3(-2.2, 0.4, 1.3))
	for i in 4:
		_sack(kit, Vector3(-2.4 + (i % 2) * 0.5, 0, 2.2 + i / 2 * 0.55), 0.95 - 0.1 * (i % 2))
	Structures._solid(root, Vector3(0.9, 0.9, 1.1), Vector3(-2.25, 0.3, 2.45))
	_put(root, Structures.barrel(), Vector3(-2.35, 0, -0.9))
	_put(root, Structures.barrel(), Vector3(-2.35, 0, -0.15), 0.5)
	# Herbs and onions under the beam.
	var twine := Mats.textured("bark", Color(1.5, 1.3, 1.0))
	kit.beam(twine, Vector3(-2.4, 2.1, -1.2), Vector3(-2.4, 2.1, 2.3), 0.02)
	for i in 9:
		var z := -1.0 + i * 0.38
		if i % 3 == 2:
			for k in 4:
				var y := 2.02 - k * 0.1
				kit.tube(Mats.flat(Color(0.74, 0.46, 0.22), 0.6), [Vector3(-2.4, y + 0.05, z), Vector3(-2.38, y, z), Vector3(-2.4, y - 0.05, z)], [0.01, 0.055, 0.01], 7)
		else:
			kit.tube(Mats.flat([Color(0.36, 0.42, 0.20), Color(0.52, 0.46, 0.24)][i % 2], 1.0), [Vector3(-2.4, 2.1, z), Vector3(-2.4, 1.98, z), Vector3(-2.4, 1.72, z)], [0.012, 0.03, 0.10], 7)
	# Gunnar's side: antlers, bow and a stretched hide.
	var horn := Mats.flat(Color(0.72, 0.64, 0.50), 0.7)
	kit.box(_dark(), Transform3D(Basis(), Vector3(0.25, 1.75, -3.95)), Vector3(0.3, 0.38, 0.06))
	for s: float in [-1.0, 1.0]:
		var c := Vector3(0.25, 1.85, -3.9)
		kit.tube(horn, [c + Vector3(s * 0.05, 0, 0), c + Vector3(s * 0.28, 0.16, 0.14), c + Vector3(s * 0.42, 0.45, 0.16), c + Vector3(s * 0.34, 0.72, 0.1)], [0.035, 0.03, 0.024, 0.006], 6)
		kit.tube(horn, [c + Vector3(s * 0.3, 0.2, 0.14), c + Vector3(s * 0.34, 0.36, 0.3)], [0.022, 0.005], 5)
		kit.tube(horn, [c + Vector3(s * 0.41, 0.42, 0.16), c + Vector3(s * 0.58, 0.58, 0.2)], [0.02, 0.005], 5)
	kit.tube(_dark(), [Vector3(2.66, 1.0, 2.7), Vector3(2.52, 1.4, 2.7), Vector3(2.52, 1.7, 2.7), Vector3(2.66, 2.1, 2.7)], [0.012, 0.022, 0.022, 0.012], 6)
	kit.beam(twine, Vector3(2.66, 1.0, 2.7), Vector3(2.66, 2.1, 2.7), 0.008)
	kit.box(Mats.textured("fur", Color(0.58, 0.38, 0.22)), Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(2.74, 1.45, -1.1)), Vector3(0.03, 1.1, 0.8))


## Toke and Dalla: new wood, shavings on the floor, something half built.
static func _builder(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Toke", Vector3(-1.95, 0, -2.75), Vector2(1.6, 2.2))
	_light(root, Vector3(-1.0, 1.9, 1.4))
	var fresh := Interior.plank(Color(1.45, 1.22, 0.90))
	# The cradle: two end boards on runners, one side still missing.
	var c := Vector3(-1.95, 0, 0.9)
	for z: float in [-0.42, 0.42]:
		kit.box(fresh, Transform3D(Basis(), c + Vector3(0, 0.44, z)), Vector3(0.52, 0.46, 0.05), 0)
		kit.tube(fresh, [c + Vector3(-0.36, 0.14, z), c + Vector3(-0.18, 0.05, z), c + Vector3(0.18, 0.05, z), c + Vector3(0.36, 0.14, z)], [0.03, 0.035, 0.035, 0.03], 6)
		kit.beam(fresh, c + Vector3(0, 0.05, z), c + Vector3(0, 0.25, z), 0.06)
	kit.box(fresh, Transform3D(Basis(), c + Vector3(0, 0.26, 0)), Vector3(0.48, 0.04, 0.84), 2)
	kit.box(fresh, Transform3D(Basis(Vector3.BACK, 0.12), c + Vector3(-0.27, 0.44, 0)), Vector3(0.04, 0.36, 0.84), 2)
	Structures._solid(root, Vector3(0.75, 0.9, 1.0), c + Vector3(0, 0.3, 0))
	# The missing side leans on the wall among its shavings.
	kit.box(fresh, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(-2.66, 0.24, 2.0)), Vector3(0.04, 0.44, 0.84), 2)
	for i in 22:
		var a := i * 2.4
		kit.box(fresh, Transform3D(Basis.from_euler(Vector3(0.3 * sin(i * 1.7), a, 0.5)), c + Vector3(cos(a) * (0.35 + i * 0.022), 0.02, sin(a) * (0.35 + i * 0.022) + 0.3)), Vector3(0.11, 0.008, 0.04))
	# Workbench with plane, adze and a carved stem for a new boat.
	_table(root, kit, "Toke", Vector3(2.2, 0, 0.6), Vector2(0.95, 2.2))
	kit.tube(fresh, [Vector3(2.15, 0.84, -0.3), Vector3(2.2, 0.84, 0.3), Vector3(2.25, 0.9, 0.7), Vector3(2.3, 1.12, 1.02), Vector3(2.3, 1.32, 0.98), Vector3(2.28, 1.28, 0.84)], [0.08, 0.08, 0.075, 0.06, 0.05, 0.015], 8)
	_axe(kit, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(2.55, 0.79, 1.4)), 0.5)
	for i in 4:
		kit.box(fresh, Transform3D(Basis(Vector3.BACK, 0.16), Vector3(2.58 - i * 0.06, 0.95, -1.5 - i * 0.04)), Vector3(0.04, 1.9, 0.22))
	# Dalla's baskets, eggs in the first one.
	for i in 2:
		_basket(kit, Vector3(1.75 + i * 0.62, 0, -3.35), 0.27, 0.26)
	for i in 6:
		var at := Vector3(1.75 + cos(i * 1.05) * 0.12, 0.24, -3.35 + sin(i * 1.05) * 0.12)
		kit.tube(Mats.flat(Color(0.93, 0.86, 0.74), 0.6), [at, at + Vector3.UP * 0.03, at + Vector3.UP * 0.07, at + Vector3.UP * 0.1], [0.01, 0.036, 0.033, 0.008], 7)
	_shelf(kit, Vector3(1.9, 1.35, -3.84), Vector3(1.4, 0.06, 0.32))
	for i in 3:
		_jug(kit, Vector3(1.45 + i * 0.42, 1.38, -3.84), 0.75 + 0.1 * i)
	_put(root, Structures.barrel(), Vector3(-2.3, 0, 3.2))
	_stool(kit, Vector3(1.35, 0, 0.3))
	_rug(kit, Vector3(-0.3, 0, -2.6), Vector2(1.3, 1.7), Mats.textured("fur", LOOK["Toke"][1]))


# --- Silfrvik and Hrafney -----------------------------------------------

static func _chest(root: Node3D, kit: MeshKit, at: Vector3, tone := Color(0.5, 0.45, 0.42)) -> void:
	var box := Interior.plank(tone)
	kit.box(box, Transform3D(Basis(), at + Vector3(0, 0.24, 0)), Vector3(0.6, 0.48, 1.0), 2)
	kit.tube(box, [at + Vector3(0, 0.46, -0.5), at + Vector3(0, 0.46, 0.5)], [0.29, 0.29], 10)
	for z: float in [-0.34, 0.34]:
		kit.box(_iron(), Transform3D(Basis(), at + Vector3(0, 0.25, z)), Vector3(0.625, 0.5, 0.05))
	Structures._solid(root, Vector3(0.64, 0.9, 1.04), at + Vector3(0, 0.3, 0))


## A hide laced into a square frame of poles, leaning on the left wall.
static func _stretched(kit: MeshKit, z: float, tone: Color) -> void:
	var pole := Mats.textured("bark", Color(1.2, 1.05, 0.85))
	var twine := Mats.textured("bark", Color(1.6, 1.4, 1.1))
	var lean := Transform3D(Basis(Vector3.BACK, -0.2), Vector3(-2.2, 0, z))
	for s: float in [-1.0, 1.0]:
		kit.beam(pole, lean * Vector3(0, 0, s * 0.62), lean * Vector3(0, 1.95, s * 0.62), 0.055)
		kit.beam(pole, lean * Vector3(0, 1.0 + s * 0.78, -0.75), lean * Vector3(0, 1.0 + s * 0.78, 0.75), 0.05)
	kit.box(Mats.textured("fur", tone), lean * Transform3D(Basis(), Vector3(0.0, 1.0, 0)), Vector3(0.025, 1.24, 0.86))
	for i in 5:
		for s: float in [-1.0, 1.0]:
			var y := 0.5 + i * 0.25
			kit.beam(twine, lean * Vector3(0, y, s * 0.42), lean * Vector3(0, y + 0.06, s * 0.62), 0.012)


## Arnkel: silver, a great bed and the bow he can no longer hunt with.
static func _lord(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Arnkel", Vector3(0, 0, -4.1), Vector2(2.0, 2.3))
	_light(root, Vector3(0.3, 2.2, -1.9))
	_light(root, Vector3(0.0, 2.2, 2.9))
	var blue := _cloth(LOOK["Arnkel"][2])
	var gold := _cloth(Color(0.80, 0.62, 0.24))
	for s: float in [-1.0, 1.0]:
		for i in 5:
			kit.box(blue if i % 2 == 0 else gold, Transform3D(Basis(), Vector3(s * (1.35 + i * 0.36), 1.4, -5.36)), Vector3(0.36 if i % 2 == 0 else 0.18, 1.7, 0.03))
		kit.tube(_dark(), [Vector3(s * 1.14, 0, -2.95), Vector3(s * 1.14, 1.5, -2.95), Vector3(s * 1.18, 1.8, -2.87), Vector3(s * 1.1, 1.9, -2.7)], [0.08, 0.07, 0.06, 0.02], 7)
		_chest(root, kit, Vector3(s * 2.8, 0, -3.4))
	Structures.shield(kit, Transform3D(Basis(), Vector3(0, 2.2, -5.34)), Color(0.4, 0.7, 1.1), 0.56)
	# The long table: scales, silver in little heaps, cups.
	_table(root, kit, "Arnkel", Vector3(2.55, 0, 1.0), Vector2(1.0, 3.2))
	var silver := Mats.flat(Color(0.78, 0.77, 0.73), 0.3, 0.9)
	kit.tube(silver, [Vector3(2.55, 0.76, 1.0), Vector3(2.55, 0.78, 1.0), Vector3(2.55, 1.24, 1.0)], [0.09, 0.02, 0.015], 9)
	kit.beam(silver, Vector3(2.55, 1.2, 0.72), Vector3(2.55, 1.24, 1.28), 0.018)
	for s: float in [-1.0, 1.0]:
		var pan := Vector3(2.55, 0.97 + s * 0.02, 1.0 + s * 0.27)
		kit.tube(silver, [pan, pan + Vector3.UP * 0.03], [0.05, 0.11], 10)
		for k in 3:
			var a := TAU * k / 3.0
			kit.beam(silver, pan + Vector3(cos(a) * 0.1, 0.03, sin(a) * 0.1), Vector3(2.55, 1.22 + s * 0.02, 1.0 + s * 0.27), 0.006)
	for i in 16:
		var a := i * 2.4
		kit.tube(silver, [Vector3(2.45 + cos(a) * 0.02 * i * 0.5, 0.76 + (i % 3) * 0.012, 0.25 + sin(a) * 0.014 * i), Vector3(2.45 + cos(a) * 0.02 * i * 0.5, 0.772 + (i % 3) * 0.012, 0.25 + sin(a) * 0.014 * i)], [0.032, 0.032], 8)
	for i in 4:
		_cup(kit, Vector3(2.3 + (i % 2) * 0.5, 0.76, 1.6 + i * 0.22), silver)
	_jug(kit, Vector3(2.6, 0.76, 1.9), 1.2)
	for i in 3:
		_stool(kit, Vector3(1.75, 0, -0.1 + i * 1.0))
	# The unstrung bow over a bear skin, antlers of old hunts beside it.
	kit.box(Mats.textured("fur", Color(0.30, 0.20, 0.13)), Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(-3.32, 1.45, 2.6)), Vector3(0.04, 1.5, 1.5))
	kit.tube(Interior.plank(Color(1.0, 0.7, 0.42)), [Vector3(-3.26, 1.75, 1.8), Vector3(-3.24, 1.62, 2.2), Vector3(-3.24, 1.58, 2.6), Vector3(-3.24, 1.62, 3.0), Vector3(-3.26, 1.75, 3.4)], [0.012, 0.022, 0.028, 0.022, 0.012], 7)
	var horn := Mats.flat(Color(0.72, 0.64, 0.50), 0.7)
	for z: float in [0.7, 4.4]:
		kit.box(_dark(), Transform3D(Basis(), Vector3(-3.35, 1.7, z)), Vector3(0.06, 0.36, 0.28))
		for s: float in [-1.0, 1.0]:
			kit.tube(horn, [Vector3(-3.3, 1.8, z + s * 0.05), Vector3(-3.15, 1.95, z + s * 0.26), Vector3(-3.12, 2.15, z + s * 0.36)], [0.032, 0.026, 0.006], 6)
	_rug(kit, Vector3(0.0, 0, 2.7), Vector2(1.9, 2.4), _cloth(Color(0.42, 0.12, 0.10)))
	_rug(kit, Vector3(0.0, 0.006, 2.7), Vector2(1.5, 2.0), blue)
	_put(root, Structures.barrel(), Vector3(-2.95, 0, -0.6))
	_put(root, Structures.barrel(), Vector3(-2.95, 0, 0.1), 0.8)


## Yrsa: hides on their frames, furs in piles, a scraper on the block.
static func _furrier(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Yrsa", Vector3(1.95, 0, -2.75), Vector2(1.5, 2.2))
	_light(root, Vector3(0.0, 2.0, -0.9))
	_stretched(kit, 0.6, Color(0.66, 0.46, 0.28))
	_stretched(kit, 2.2, Color(0.50, 0.47, 0.43))
	Structures._solid(root, Vector3(0.7, 1.6, 3.1), Vector3(-2.4, 0.7, 1.4))
	var tones := [Color(0.34, 0.24, 0.16), Color(0.62, 0.58, 0.52), Color(0.60, 0.36, 0.18), Color(0.82, 0.78, 0.70), Color(0.28, 0.26, 0.25)]
	_table(root, kit, "Yrsa", Vector3(2.2, 0, 0.7), Vector2(0.95, 2.1))
	for i in 5:
		kit.box(Mats.textured("fur", tones[i]), Transform3D(Basis(Vector3.UP, 0.06 * (i % 3 - 1)), Vector3(2.2, 0.80 + i * 0.075, 0.25)), Vector3(0.74, 0.08, 0.84))
	kit.beam(_steel(), Vector3(2.05, 0.78, 1.2), Vector3(2.4, 0.78, 1.3), 0.03)
	_jug(kit, Vector3(2.35, 0.76, 1.55), 0.8)
	# Pelts over a pole by the far wall.
	kit.beam(Mats.textured("bark"), Vector3(-2.7, 1.9, -3.7), Vector3(0.6, 1.9, -3.7), 0.06)
	for i in 5:
		kit.box(Mats.textured("fur", tones[(i + 2) % 5]), Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(-2.4 + i * 0.62, 1.38 + 0.06 * (i % 2), -3.68)), Vector3(0.5, 1.0 - 0.12 * (i % 2), 0.05))
	_chest(root, kit, Vector3(-2.35, 0, -2.3))
	_rug(kit, Vector3(0.0, 0, 2.2), Vector2(1.6, 1.7), Mats.textured("fur", Color(0.56, 0.52, 0.47)))
	_stool(kit, Vector3(1.35, 0, 0.9))
	_basket(kit, Vector3(2.35, 0, 2.6), 0.3, 0.34)


## The cabin in the woods: one bed, hides, antlers and traps.
static func _hunter(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Cabin", Vector3(1.95, 0, -2.75), Vector2(1.5, 2.2))
	_light(root, Vector3(0.0, 2.0, -0.9))
	_stretched(kit, 2.3, Color(0.56, 0.38, 0.24))
	Structures._solid(root, Vector3(0.7, 1.6, 1.5), Vector3(-2.4, 0.7, 2.3))
	var bark := Mats.textured("bark", Color(1.0, 0.9, 0.8))
	# The post with the two names.
	kit.tube(bark, [Vector3(-2.35, 0, 0.9), Vector3(-2.35, WALL + 0.1, 0.9)], [0.13, 0.11], 8)
	kit.box(Mats.flat(Color(0.80, 0.62, 0.42)), Transform3D(Basis(), Vector3(-2.235, 1.35, 0.9)), Vector3(0.03, 0.42, 0.13), 0)
	for i in 5:
		kit.beam(Mats.flat(Color(0.20, 0.13, 0.08)), Vector3(-2.21, 1.20 + i * 0.07, 0.86), Vector3(-2.21, 1.23 + i * 0.07, 0.94 - 0.02 * (i % 2)), 0.012)
	_table(root, kit, "Cabin", Vector3(2.2, 0, 1.0), Vector2(0.9, 1.5))
	_cup(kit, Vector3(2.15, 0.76, 0.7), _clay())
	_cup(kit, Vector3(2.35, 0.76, 1.3), _clay())
	_jug(kit, Vector3(2.4, 0.76, 1.0), 0.8)
	_stool(kit, Vector3(1.4, 0, 0.8))
	_stool(kit, Vector3(1.45, 0, 1.5))
	_axe(kit, Transform3D(Basis(Vector3.BACK, 0.16), Vector3(-1.2, 0.0, -3.7)))
	_spear(kit, Vector3(-2.45, 0.0, -3.65), Vector3(-2.0, 2.0, -3.8))
	_spear(kit, Vector3(-2.15, 0.0, -3.65), Vector3(-1.7, 2.0, -3.8))
	# Hides over a pole, antlers by the bed.
	kit.beam(bark, Vector3(-2.72, 1.75, -2.9), Vector3(-2.72, 1.75, -0.4), 0.06)
	for i in 3:
		kit.box(Mats.textured("fur", [Color(0.44, 0.30, 0.20), Color(0.60, 0.56, 0.50), Color(0.56, 0.36, 0.20)][i]), Transform3D(Basis(Vector3.BACK, 0.04), Vector3(-2.68, 1.25, -2.5 + i * 0.8)), Vector3(0.05, 1.0 - 0.1 * (i % 2), 0.66))
	var bone := Mats.flat(Color(0.80, 0.72, 0.58), 0.7)
	for s: float in [-1.0, 1.0]:
		kit.tube(bone, [Vector3(s * 0.05, 1.75, -3.86), Vector3(s * 0.30, 1.98, -3.78), Vector3(s * 0.38, 2.28, -3.70)], [0.03, 0.024, 0.01], 6)
		kit.tube(bone, [Vector3(s * 0.24, 1.93, -3.80), Vector3(s * 0.16, 2.16, -3.66)], [0.02, 0.008], 5)
	kit.box(Interior.plank(Color(0.6, 0.5, 0.42)), Transform3D(Basis(), Vector3(0, 1.72, -3.90)), Vector3(0.26, 0.34, 0.05))
	_chest(root, kit, Vector3(-2.35, 0, -1.6))
	_rug(kit, Vector3(0.0, 0, 2.2), Vector2(1.5, 1.8), Mats.textured("fur", Color(0.40, 0.29, 0.20)))
	_basket(kit, Vector3(2.4, 0, 2.7), 0.28, 0.34)


## Ketil: sausages, onions, a wall of jars and more pots than he needs.
static func _cook(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Ketil", Vector3(-1.95, 0, -2.75), Vector2(1.5, 2.2))
	_light(root, Vector3(0.5, 2.0, -0.9))
	for y: float in [1.1, 1.5, 1.9]:
		_shelf(kit, Vector3(2.62, y, -1.9), Vector3(0.3, 0.05, 2.6))
	var glaze := [Color(0.45, 0.27, 0.17), Color(0.30, 0.34, 0.30), Color(0.62, 0.48, 0.26)]
	for i in 12:
		var at := Vector3(2.6, 1.125 + (i / 4) * 0.4, -2.95 + (i % 4) * 0.68)
		kit.tube(Mats.flat(glaze[i * 7 % 3], 0.7), [at, at + Vector3.UP * 0.1, at + Vector3.UP * 0.2, at + Vector3.UP * 0.25], [0.07, 0.10, 0.055, 0.065], 9)
	_table(root, kit, "Ketil", Vector3(2.15, 0, 1.0), Vector2(1.0, 2.2))
	kit.box(_dark(), Transform3D(Basis(Vector3.UP, 0.2), Vector3(2.1, 0.785, 0.5)), Vector3(0.4, 0.05, 0.6), 2)
	var meat := Mats.flat(Color(0.48, 0.16, 0.12), 0.6)
	kit.tube(meat, [Vector3(2.1, 0.86, 0.3), Vector3(2.1, 0.88, 0.45), Vector3(2.12, 0.87, 0.65), Vector3(2.14, 0.85, 0.8)], [0.05, 0.11, 0.08, 0.03], 9)
	kit.box(_steel(), Transform3D(Basis(Vector3.UP, 0.5), Vector3(2.4, 0.775, 0.62)), Vector3(0.05, 0.012, 0.3))
	for i in 3:
		_bowl(kit, Vector3(2.0 + (i % 2) * 0.3, 0.76, 1.25 + i * 0.28))
	# Sausages and onions from the beams.
	var twine := Mats.textured("bark", Color(1.5, 1.3, 1.0))
	kit.beam(twine, Vector3(-2.35, 2.1, -0.9), Vector3(-2.35, 2.1, 2.6), 0.02)
	for i in 8:
		var z := -0.7 + i * 0.44
		if i % 2 == 0:
			kit.tube(meat, [Vector3(-2.35, 2.08, z - 0.12), Vector3(-2.34, 1.86, z - 0.1), Vector3(-2.33, 1.78, z), Vector3(-2.34, 1.86, z + 0.1), Vector3(-2.35, 2.08, z + 0.12)], [0.012, 0.035, 0.038, 0.035, 0.012], 7)
		else:
			for k in 4:
				var y := 2.02 - k * 0.1
				kit.tube(Mats.flat(Color(0.74, 0.46, 0.22), 0.6), [Vector3(-2.35, y + 0.05, z), Vector3(-2.33, y, z), Vector3(-2.35, y - 0.05, z)], [0.01, 0.055, 0.01], 7)
	for i in 3:
		var at := Vector3(-2.3 + (i % 2) * 0.12, 0, -0.2 + i * 0.72)
		kit.tube(_iron(), [at, at + Vector3.UP * 0.1, at + Vector3.UP * 0.3, at + Vector3.UP * 0.4], [0.12, 0.26, 0.28, 0.23], 12)
	_sack(kit, Vector3(-2.3, 0, 2.5))
	_sack(kit, Vector3(-2.35, 0, 3.15), 0.85)
	_put(root, Structures.barrel(), Vector3(2.35, 0, 3.1))
	_stool(kit, Vector3(1.3, 0, 1.3))


## Orm: oars, iron bars and blades that wait for buyers.
static func _armourer(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Orm", Vector3(1.95, 0, -2.75), Vector2(1.5, 2.2))
	_light(root, Vector3(-0.2, 2.0, -0.9))
	var ash := Interior.plank(Color(1.35, 1.12, 0.84))
	# One long oar on pegs, others standing in the corner.
	kit.beam(ash, Vector3(-2.66, 1.62, -0.9), Vector3(-2.66, 1.62, 2.0), 0.05)
	kit.box(ash, Transform3D(Basis(), Vector3(-2.66, 1.62, 2.4)), Vector3(0.03, 0.17, 0.9), 2)
	for z: float in [-0.5, 1.6]:
		kit.box(_dark(), Transform3D(Basis(), Vector3(-2.66, 1.54, z)), Vector3(0.2, 0.05, 0.05))
	for i in 4:
		var x := -2.6 + i * 0.22
		kit.beam(ash, Vector3(x, 0, -3.45), Vector3(x, 1.5, -3.8), 0.045)
		kit.box(ash, Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(x, 1.8, -3.87)), Vector3(0.15, 0.62, 0.03))
	_table(root, kit, "Orm", Vector3(2.2, 0, 0.7), Vector2(0.95, 2.3))
	kit.beam(_dark(), Vector3(2.68, 1.95, -0.6), Vector3(2.68, 1.95, 2.0), 0.08)
	for i in 5:
		var z := -0.3 + i * 0.5
		if i % 2 == 0:
			kit.box(_steel(), Transform3D(Basis(), Vector3(2.64, 1.38, z)), Vector3(0.014, 0.82, 0.055))
			kit.box(_iron(), Transform3D(Basis(), Vector3(2.64, 1.81, z)), Vector3(0.03, 0.035, 0.2))
			kit.beam(Mats.textured("bark"), Vector3(2.64, 1.81, z), Vector3(2.64, 1.95, z), 0.035)
		else:
			_axe(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2.62, 1.1, z)), 0.78)
	for i in 6:
		kit.box(_iron(), Transform3D(Basis(Vector3.UP, 0.04 * (i % 3)), Vector3(2.05 + i % 3 * 0.1, 0.785 + i / 3 * 0.05, 0.3)), Vector3(0.06, 0.045, 0.5))
	for i in 2:
		kit.tube(_steel(), [Vector3(2.2, 0.76, 1.1 + i * 0.4), Vector3(2.2, 0.88, 1.1 + i * 0.4), Vector3(2.2, 0.97, 1.1 + i * 0.4), Vector3(2.2, 1.03, 1.1 + i * 0.4)], [0.135, 0.135, 0.09, 0.01], 12)
	for i in 2:
		Structures.shield(kit, Transform3D(Basis(), Vector3(-0.9 + i * 1.3, 1.7, -3.94)), [Color(0.4, 0.7, 1.1), Color(1.4, 1.2, 0.7)][i], 0.44)
	_chest(root, kit, Vector3(-2.35, 0, 0.3))
	_chest(root, kit, Vector3(-2.35, 0, 1.6))
	_put(root, Structures.barrel(), Vector3(-2.35, 0, 3.0))
	_stool(kit, Vector3(1.35, 0, 0.9))


## Davud: a house of this coast with another country inside it.
static func _easterner(root: Node3D, kit: MeshKit) -> void:
	_light(root, Vector3(0.0, 2.0, -1.2))
	_light(root, Vector3(0.0, 2.0, 2.0))
	var red := Color(0.50, 0.11, 0.10)
	var gold := Color(0.82, 0.60, 0.20)
	var green := Color(0.14, 0.36, 0.30)
	# Carpets: border, field and a row of diamonds.
	for r: Array in [[Vector3(0, 0, 2.2), Vector2(1.9, 2.5), red, green], [Vector3(-1.95, 0, -2.6), Vector2(1.5, 2.3), green, red]]:
		_rug(kit, r[0], r[1], _cloth(r[2]))
		_rug(kit, r[0] + Vector3.UP * 0.005, r[1] - Vector2(0.2, 0.2), _cloth(gold))
		_rug(kit, r[0] + Vector3.UP * 0.01, r[1] - Vector2(0.28, 0.28), _cloth(r[3]))
		for i in 3:
			for k: Array in [[0.44, gold], [0.3, r[2]]]:
				kit.box(_cloth(k[1]), Transform3D(Basis(Vector3.UP, PI * 0.25), r[0] + Vector3(0, 0.027 + (0.004 if k[0] < 0.4 else 0.0), -0.66 + i * 0.66)), Vector3(k[0], 0.02, k[0]), 2)
	# A low couch of cushions instead of a bed.
	kit.box(_cloth(red), Transform3D(Basis(), Vector3(1.95, 0.16, -2.7)), Vector3(1.5, 0.32, 2.3))
	kit.box(_cloth(green), Transform3D(Basis(), Vector3(1.95, 0.35, -2.5)), Vector3(1.52, 0.07, 1.6))
	for i in 3:
		kit.box(_cloth([gold, green, red][i]), Transform3D(Basis.from_euler(Vector3(-0.5, 0.2 * (i - 1), 0)), Vector3(1.48 + i * 0.47, 0.5, -3.6)), Vector3(0.44, 0.4, 0.15))
	Structures._solid(root, Vector3(1.5, 0.9, 2.3), Vector3(1.95, 0.2, -2.7))
	# Hangings on the walls.
	for i in 4:
		kit.box(_cloth([green, red, gold, red][i]), Transform3D(Basis(), Vector3(-2.72, 1.4, -0.9 + i * 0.95)), Vector3(0.025, 1.5, 0.8))
		kit.box(_cloth([gold, gold, red, gold][i]), Transform3D(Basis(Vector3.RIGHT, PI * 0.25), Vector3(-2.70, 1.5, -0.9 + i * 0.95)), Vector3(0.025, 0.36, 0.36))
	# Brass lamps on chains.
	var brass := Mats.flat(Color(0.80, 0.58, 0.24), 0.35, 0.85)
	var glow := Mats.flat(Color(1.0, 0.75, 0.35), 0.5)
	for at: Vector3 in [Vector3(1.5, 1.75, 1.6), Vector3(-1.5, 1.75, 1.6), Vector3(-1.5, 1.75, -1.5)]:
		kit.beam(brass, at, at + Vector3.UP * 0.55, 0.01)
		kit.tube(brass, [at, at - Vector3.UP * 0.05, at - Vector3.UP * 0.16, at - Vector3.UP * 0.22], [0.02, 0.08, 0.11, 0.03], 10)
		kit.tube(glow, [at - Vector3.UP * 0.08, at - Vector3.UP * 0.13], [0.114, 0.116], 10)
	# A brass tray with cups, scrolls, little jars of spice.
	kit.tube(_dark(), [Vector3(2.05, 0, 0.9), Vector3(2.05, 0.42, 0.9)], [0.3, 0.34], 8)
	kit.tube(brass, [Vector3(2.05, 0.43, 0.9), Vector3(2.05, 0.46, 0.9), Vector3(2.05, 0.445, 0.9)], [0.48, 0.5, 0.02], 18)
	Structures._solid(root, Vector3(0.95, 0.9, 0.95), Vector3(2.05, 0.3, 0.9))
	kit.tube(brass, [Vector3(2.15, 0.46, 0.8), Vector3(2.15, 0.56, 0.8), Vector3(2.15, 0.68, 0.8), Vector3(2.15, 0.78, 0.8)], [0.08, 0.11, 0.04, 0.05], 10)
	for i in 3:
		_cup(kit, Vector3(1.8 + i * 0.1, 0.455, 0.95 + (i % 2) * 0.16), brass)
	for i in 3:
		_put_sack(kit, Vector3(2.35, 0, 2.1 + i * 0.55), [Color(0.72, 0.34, 0.10), Color(0.84, 0.66, 0.16), Color(0.40, 0.12, 0.08)][i])
	_chest(root, kit, Vector3(-2.3, 0, 0.6), Color(0.9, 0.5, 0.36))
	var page := Mats.flat(Color(0.88, 0.80, 0.62), 0.9)
	for i in 4:
		kit.tube(page, [Vector3(-2.42 + i * 0.09, 0.79, 0.35), Vector3(-2.42 + i * 0.09, 0.79, 0.85)], [0.035, 0.035], 8)


## An open sack of spice.
static func _put_sack(kit: MeshKit, at: Vector3, tone: Color) -> void:
	kit.tube(_cloth(Color(0.80, 0.70, 0.52)), [at, at + Vector3.UP * 0.06, at + Vector3.UP * 0.3, at + Vector3.UP * 0.42], [0.14, 0.21, 0.22, 0.2], 10)
	kit.tube(Mats.flat(tone, 1.0), [at + Vector3.UP * 0.38, at + Vector3.UP * 0.5], [0.19, 0.02], 10)


## Gro and Inga. Two beds nobody sleeps in, made every morning.
static func _elder(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Gro", Vector3(-1.95, 0, -2.75), Vector2(1.5, 2.2))
	_bed(root, kit, "Gro", Vector3(1.35, 0, -2.95), Vector2(0.95, 1.9))
	_bed(root, kit, "Gro", Vector3(2.32, 0, -2.95), Vector2(0.9, 1.9))
	_light(root, Vector3(-0.2, 2.0, -0.9))
	# Both brothers' oars crossed above, a wreath of dry heather between.
	var grey := Interior.plank(Color(0.95, 0.92, 0.86))
	for s: float in [-1.0, 1.0]:
		kit.beam(grey, Vector3(1.83 - s * 0.7, 1.25, -3.93), Vector3(1.83 + s * 0.62, 2.25, -3.93), 0.045)
		kit.box(grey, Transform3D(Basis(Vector3.BACK, s * -0.9), Vector3(1.83 - s * 0.82, 1.17, -3.93)), Vector3(0.15, 0.42, 0.03))
	var ring: Array = []
	var thick: Array = []
	for i in 13:
		ring.append(Vector3(1.83 + sin(TAU * i / 12.0) * 0.16, 1.75 + cos(TAU * i / 12.0) * 0.16, -3.88))
		thick.append(0.035 + 0.012 * (i % 2))
	kit.tube(Mats.flat(Color(0.46, 0.30, 0.42), 1.0), ring, thick, 6)
	# Driftwood shelf with raven feathers and whale bone.
	_shelf(kit, Vector3(-2.64, 1.35, 0.6), Vector3(0.3, 0.06, 2.2))
	var bone := Mats.flat(Color(0.86, 0.83, 0.74), 0.8)
	kit.tube(bone, [Vector3(-2.62, 1.45, -0.2), Vector3(-2.62, 1.55, 0.0), Vector3(-2.62, 1.55, 0.3), Vector3(-2.62, 1.45, 0.5)], [0.03, 0.06, 0.06, 0.03], 7)
	_jug(kit, Vector3(-2.62, 1.38, 1.1), 0.8)
	var black := Mats.flat(Color(0.05, 0.05, 0.08), 0.35)
	for i in 5:
		kit.beam(black, Vector3(-2.62, 1.6, 1.1), Vector3(-2.60 + 0.02 * i, 1.98, 0.92 + i * 0.09), 0.035, 0.008)
	_table(root, kit, "Gro", Vector3(2.2, 0, 0.9), Vector2(0.9, 1.6))
	_bowl(kit, Vector3(2.1, 0.76, 0.6))
	_bowl(kit, Vector3(2.1, 0.76, 1.15))
	_stool(kit, Vector3(1.4, 0, 0.6))
	_stool(kit, Vector3(1.4, 0, 1.25))
	# The wood that has to last: seven sticks, counted.
	for i in 7:
		kit.tube(Mats.textured("bark"), [Vector3(-2.35 + (i % 4) * 0.13 + i / 4 * 0.06, 0.06 + i / 4 * 0.11, 1.9), Vector3(-2.35 + (i % 4) * 0.13 + i / 4 * 0.06, 0.06 + i / 4 * 0.11, 2.5)], [0.055, 0.05], 7)
	_rug(kit, Vector3(0.0, 0, 2.2), Vector2(1.5, 1.6), Mats.textured("fur", Color(0.84, 0.82, 0.76)))
	_basket(kit, Vector3(2.35, 0, 2.6), 0.28, 0.3)
	kit.tube(_cloth(Color(0.90, 0.87, 0.80)), [Vector3(2.35, 0.24, 2.6), Vector3(2.35, 0.38, 2.6), Vector3(2.35, 0.46, 2.6)], [0.25, 0.2, 0.05], 10)


## Kark: everything he owns has held fish.
static func _netter(root: Node3D, kit: MeshKit) -> void:
	_bed(root, kit, "Kark", Vector3(1.95, 0, -2.75), Vector2(1.4, 2.1))
	_light(root, Vector3(0.0, 2.0, -0.9))
	var twine := _net(kit)
	_fishes(kit, twine, -0.9, 11)
	for i in 3:
		_basket(kit, Vector3(2.3, 0, 0.1 + i * 0.7), 0.3, 0.36)
		for k in 4:
			var a := k * 1.57 + i
			MarketKit._fish(kit, Vector3(2.3 + cos(a) * 0.1, 0.38, 0.1 + i * 0.7 + sin(a) * 0.1), Vector3(cos(a + 0.6), 0.1, sin(a + 0.6)), 0.3)
	_put(root, Structures.barrel(), Vector3(-2.35, 0, -2.0))
	_put(root, Structures.barrel(), Vector3(-2.35, 0, -2.75), 0.4)
	_put(root, Structures.crate(0.6), Vector3(-1.5, 0, -3.3), 0.15)
	kit.tube(_steel(), [Vector3(-2.2, 1.0, 2.9), Vector3(-2.2, 1.2, 2.9), Vector3(-2.2, 1.28, 2.95)], [0.01, 0.01, 0.005], 5)
	kit.beam(Interior.plank(Color(0.8, 0.66, 0.5)), Vector3(-2.4, 0, 3.1), Vector3(-2.62, 2.0, 3.3), 0.04)
	for k in 3:
		var ring: Array = []
		var thick: Array = []
		for i in 13:
			var a := TAU * i / 12.0
			ring.append(Vector3(-2.2 + cos(a) * (0.27 - k * 0.02), 0.05 + k * 0.08, 1.9 + sin(a) * (0.27 - k * 0.02)))
			thick.append(0.042)
		kit.tube(twine, ring, thick, 6)
	_stool(kit, Vector3(-1.4, 0, 1.1))
