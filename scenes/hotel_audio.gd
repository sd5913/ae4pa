extends Node
## Presentation only. Gameplay decides when a cue is earned.
const GATE := preload("res://assets/sfx/gate_passed.wav")
const REPORT := preload("res://assets/sfx/escape_report.wav")
const WARNING := preload("res://assets/sfx/chase_warning.wav")
const CAUGHT := preload("res://assets/sfx/guard_caught.wav")
const PAPER := preload("res://assets/sfx/paper_pickup.wav")
const APPROVED := preload("res://assets/sfx/escape_approved.wav")
const SWITCH := preload("res://assets/sfx/credential_changed.wav")
const STOLEN := preload("res://assets/sfx/credential_stolen.wav")
const DELIVERED := preload("res://assets/sfx/task_delivered.wav")
const PLAYER_STEP := preload("res://assets/sfx/player_step.wav")
const GUARD_STEP := preload("res://assets/sfx/guard_step.wav")
const DOOR := preload("res://assets/sfx/door_hinge.wav")
const RAIN := preload("res://assets/sfx/exterior_rain.wav")

const STEP_DISTANCE := 52.0
const GUARD_STEP_DISTANCE := 56.0
const DOOR_AUDIBLE_DISTANCE := 460.0
const GUARD_AUDIBLE_DISTANCE := 650.0
const APPROVAL_DELAY := 0.16

var _pitch_rng := RandomNumberGenerator.new()
var _floor: Node
var _dialogue: Control
var _doors: Array[Node2D] = []
var _door_states: Dictionary = {}
var _position_valid := false
var _previous_x := 0.0
var _previous_guard_x := 0.0
var _player_distance := 0.0
var _guard_distance := 0.0
var _approval_remaining := 0.0
var _rain_gain := -60.0

var _feedback: AudioStreamPlayer
var _report: AudioStreamPlayer
var _chase: AudioStreamPlayer
var _player_step: AudioStreamPlayer
var _guard_step: AudioStreamPlayer
var _door: AudioStreamPlayer
var _rain: AudioStreamPlayer


func _ready() -> void:
	_feedback = _make_player("Feedback")
	_report = _make_player("Report")
	_chase = _make_player("Chase")
	_player_step = _make_player("PlayerStep")
	_guard_step = _make_player("GuardStep")
	_door = _make_player("Door")
	_rain = _make_player("Rain", &"Ambience")
	_rain.stream = RAIN
	GameManager.escape_gate_passed.connect(_play.bind(_feedback, GATE, -15.0))
	GameManager.escape_reported.connect(_play.bind(_report, REPORT, -12.0).unbind(2))
	GameManager.escape_chase_started.connect(_play.bind(_chase, WARNING, -11.0))
	GameManager.escape_form_picked_up.connect(_play.bind(_feedback, PAPER, -14.0))
	GameManager.escape_form_approved.connect(_on_approval)
	GameManager.game_failed.connect(_on_failure)
	GameManager.task_completed.connect(_play.bind(_feedback, DELIVERED, -13.0).unbind(1))
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.modal_changed.connect(_on_modal_changed)
	CardManager.identity_changed.connect(_play.bind(_feedback, SWITCH, -19.0).unbind(1))


func bind_dialogue(dialogue: Control) -> void:
	_dialogue = dialogue


func bind_floor(level: Node) -> void:
	_floor = level
	_doors.clear()
	_door_states.clear()
	var root: Node = level.get_node("DoorRoot")
	for marker: Node in root.get_children():
		var door: Node2D = marker.get_node_or_null("Door")
		if door != null:
			_doors.append(door)
			_door_states[door] = door.door_state
	level.card_acquired.connect(_play.bind(_feedback, STOLEN, -13.0).unbind(1))
	_reset_steps()


func _make_player(node_name: String, audio_bus: StringName = &"SFX") -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = audio_bus
	add_child(player)
	return player


func _play(player: AudioStreamPlayer, sound: AudioStream, volume: float, pitch: float = 1.0) -> void:
	player.stream = sound
	player.volume_db = volume
	player.pitch_scale = pitch
	player.play()


func _on_approval() -> void:
	if _feedback.playing and _feedback.stream == PAPER:
		_approval_remaining = APPROVAL_DELAY
	else:
		_play(_feedback, APPROVED, -12.0)


func _on_failure(reason: String) -> void:
	if reason == "ESCAPE_CAUGHT":
		_report.stop()
		_feedback.stop()
		_play(_chase, CAUGHT, -9.0)


func _on_state_changed(state: String) -> void:
	if state != "PLAYING":
		_reset_steps()
		_approval_remaining = 0.0
	if state in ["MENU", "LOADING", "RESTORING"]:
		for player: AudioStreamPlayer in [_feedback, _report, _chase, _door, _rain]:
			player.stop()
		_rain_gain = -60.0


func _on_modal_changed() -> void:
	if not GameManager.is_world_input_allowed():
		_reset_steps()


func _reset_steps() -> void:
	_position_valid = false
	_player_distance = 0.0
	_guard_distance = 0.0
	_player_step.stop()
	_guard_step.stop()


func _process(delta: float) -> void:
	if _approval_remaining > 0.0 and GameManager.get_open_modals().is_empty():
		_approval_remaining = maxf(0.0, _approval_remaining - delta)
		if _approval_remaining == 0.0: _play(_feedback, APPROVED, -12.0)
	_sync_rain(delta)
	if not is_instance_valid(_floor): return
	var can_hear_world := GameManager.is_world_input_allowed()
	var x: float = _floor.player.global_position.x
	var in_hub: bool = _floor.has_method("is_in_service_hub") and _floor.is_in_service_hub()
	_sample_doors(x, can_hear_world and not in_hub)
	if not can_hear_world: return
	_sample_steps(x, not in_hub)


func _sample_steps(x: float, hear_guard: bool) -> void:
	var escape: Dictionary = GameManager.escape_view()
	var guard_x: float = escape.guard_x
	if not _position_valid:
		_previous_x = x
		_previous_guard_x = guard_x
		_position_valid = true
		return
	var stride := absf(x - _previous_x)
	var guard_stride := absf(guard_x - _previous_guard_x)
	_previous_x = x
	_previous_guard_x = guard_x
	# Scene changes, safe returns and test positioning are not footsteps.
	if _floor.player.is_moving and stride < STEP_DISTANCE:
		_player_distance += stride
		if _player_distance >= STEP_DISTANCE:
			_player_distance -= STEP_DISTANCE
			_play(_player_step, PLAYER_STEP, -24.0, _pitch_rng.randf_range(0.94, 1.08))
	var separation := absf(guard_x - x)
	if hear_guard and escape.chase and escape.grace <= 0.0 and separation <= GUARD_AUDIBLE_DISTANCE and guard_stride < GUARD_STEP_DISTANCE:
		_guard_distance += guard_stride
		if _guard_distance >= GUARD_STEP_DISTANCE:
			_guard_distance -= GUARD_STEP_DISTANCE
			var volume := lerpf(-30.0, -12.0, 1.0 - separation / GUARD_AUDIBLE_DISTANCE)
			_play(_guard_step, GUARD_STEP, volume, _pitch_rng.randf_range(0.95, 1.05))
	else:
		_guard_distance = 0.0


func _sample_doors(x: float, can_hear_world: bool) -> void:
	var nearest := DOOR_AUDIBLE_DISTANCE
	var pitch := 1.0
	for door: Node2D in _doors:
		if not is_instance_valid(door): continue
		var state: String = door.door_state
		var previous: String = _door_states[door]
		_door_states[door] = state
		var distance := absf(door.global_position.x - x)
		if can_hear_world and state != previous and (state == "OPEN" or previous == "OPEN") and distance < nearest:
			nearest = distance
			pitch = 0.83 if state == "CLOSED" else 1.0
	if nearest < DOOR_AUDIBLE_DISTANCE:
		_play(_door, DOOR, lerpf(-25.0, -15.0, 1.0 - nearest / DOOR_AUDIBLE_DISTANCE), pitch)


func _sync_rain(delta: float) -> void:
	var open_modals: Array[String] = GameManager.get_open_modals()
	var outside: bool = is_instance_valid(_dialogue) and _dialogue.has_visible_exterior() and GameManager.game_state in ["PLAYING", "WON"]
	var target := -27.0 if outside and not open_modals.has("PAUSE") and not open_modals.has("MEMORY_UI") else -60.0
	if target > -60.0 and not _rain.playing:
		_rain.volume_db = _rain_gain
		_rain.play()
	_rain_gain = move_toward(_rain_gain, target, 72.0 * delta)
	_rain.volume_db = _rain_gain
	if _rain.playing and target == -60.0 and _rain_gain <= -60.0: _rain.stop()


func _exit_tree() -> void:
	for player: AudioStreamPlayer in [_feedback, _report, _chase, _player_step, _guard_step, _door, _rain]:
		player.stop()
		player.stream = null
