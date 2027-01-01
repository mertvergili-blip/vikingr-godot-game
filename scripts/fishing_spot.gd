extends Interactable

## Fishing: cast, wait for the bite, then pull within the reaction window.

enum State { IDLE, WAITING, BITE }

@export var min_wait := 2.0
@export var max_wait := 5.0
@export var bite_window := 1.4

var _state := State.IDLE
var _left := 0.0
var _player: Node3D
var _float: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	add_to_group("source_fish")
	work_sound = "cast"
	add_range(2.2)
	var kit := MeshKit.new()
	kit.tube(Mats.flat(Color(0.75, 0.16, 0.1)), [Vector3(0, -0.1, 0), Vector3(0, 0.02, 0), Vector3(0, 0.14, 0)], [0.03, 0.09, 0.02], 8)
	_float = Mats.instance(kit.commit())
	_float.visible = false
	add_child(_float)
	_set_state(State.IDLE)


func _set_state(s: State) -> void:
	_state = s
	_float.visible = s != State.IDLE
	work_time = 0.7 if s == State.IDLE else 0.0
	prompt_text = {State.IDLE: "Olta at", State.WAITING: "Bekle…", State.BITE: "ÇEK!"}[s]


func _process(delta: float) -> void:
	if _state == State.IDLE:
		return
	_t += delta
	_float.position = Vector3(0, -global_position.y + sin(_t * 2.2) * 0.04, 3.6)
	if _state == State.BITE:
		_float.position.y -= 0.12 + absf(sin(_t * 14.0)) * 0.1
	_left -= delta
	if _player and _player.global_position.distance_to(global_position) > 4.0:
		_set_state(State.IDLE)
	elif _left <= 0.0:
		if _state == State.WAITING:
			_left = bite_window * (1.5 if Perks.allied else 1.0)
			_set_state(State.BITE)
			hud(self).toast("Balık vurdu, çek!")
			Sound.play("bite", 0.0)
		else:
			hud(self).toast("Balık kaçtı!")
			Sound.play("fail", -7.0)
			_set_state(State.IDLE)


func interact(player: Node) -> void:
	_player = player
	match _state:
		State.IDLE:
			# Under the ice they bite slowly.
			_left = randf_range(min_wait, max_wait) * (1.8 if GameClock.is_winter() else 1.0)
			_set_state(State.WAITING)
		State.WAITING:
			hud(self).toast("Çok erken çektin!")
			Sound.play("fail", -7.0)
			_set_state(State.IDLE)
		State.BITE:
			Sound.play("catch", -4.0)
			gain("fish", (2 if randf() < 0.25 else 1) + Perks.tools["hook"])
			_set_state(State.IDLE)
