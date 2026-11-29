extends RefCounted
## Presentation only: Staff owns movement, facing, timers, suspicion and theft.
const ROOT := "res://assets/final/characters/cleaner_20261129/"
const TEXTURES := {
	"walk": preload(ROOT + "walk.png"),
	"alert": preload(ROOT + "alert.png"),
	"cloth": preload(ROOT + "cloth.png"),
	"mop": preload(ROOT + "mop.png"),
}
const WALK_CYCLE_DISTANCE := 96.0
const BRAKE_SECONDS := 0.28
const START_SECONDS := 0.24
const ALERT_FPS := 8.0
const ALERT_RETURN_SECONDS := 0.5
const TURN_FRAMES := [0, 2, 3, 5] # Keep the existing turn window with fewer visual changes.
const CLOTH_TAKE_FPS := 5.0
const CLOTH_TAKE_SECONDS := 1.2
const CLOTH_HOLD_FPS := 4.0
const MOP_FPS := 5.0
const ALERT_LAST_FRAME := 3 # Hold the surprised three-quarter pose before the front-facing cels.
const FRAMES := preload("res://scenes/staff/cleaner_frames.gd").DATA
var _state := ""
var _previous_state := ""
var _facing := 1
var _turn_from := 1
var _elapsed := 0.0
var _walk_phase := 0.0
var _turn_seconds := 0.4
var _braking := false
var _returning_from_alert := false

func update(staff: Node, delta: float, distance: float, walking: bool, active: bool) -> void:
	var next_state: String = staff.get_cleaner_behavior_state()
	if staff.is_alerted(): next_state = "CAUGHT"
	elif staff.is_suspicious(): next_state = "ALERT"
	var facing: int = staff.facing_direction
	if next_state != _state:
		_previous_state = _state
		_braking = _state.begins_with("WALK") and next_state in ["CLEANING", "ORGANIZING"]
		_returning_from_alert = _state in ["ALERT", "CAUGHT"] and next_state not in ["ALERT", "CAUGHT"]
		_turn_from = _facing
		_elapsed = 0.0
		if next_state.begins_with("WALK"): _walk_phase = 0.0
		_state = next_state
	_facing = facing
	_turn_seconds = maxf(staff.turn_warning_time, 0.01)
	if active or (_state == "CAUGHT" and GameManager.game_state == "FAILED"):
		_elapsed += delta
		if walking: _walk_phase += distance / WALK_CYCLE_DISTANCE

func pose(height: float) -> Dictionary:
	var side := 0 if _facing > 0 else 8
	if _state in ["ALERT", "CAUGHT"]:
		return _pose("alert", side + mini(int(_elapsed * ALERT_FPS), ALERT_LAST_FRAME), height, "alert")
	if _returning_from_alert and _elapsed < ALERT_RETURN_SECONDS:
		return _pose("alert", side + maxi(ALERT_LAST_FRAME - int(_elapsed * ALERT_FPS), 0), height, "alert_return")
	if _state.begins_with("TURN"):
		var target := 1 if _state == "TURN_TO_CART" else -1
		if target != _turn_from:
			var first := 8 if _turn_from > 0 else 24
			var frame: int = TURN_FRAMES[mini(int(_elapsed / _turn_seconds * TURN_FRAMES.size()), TURN_FRAMES.size() - 1)]
			return _pose("walk", first + frame, height, "turn")
		return _idle(height)
	if _state.begins_with("WALK"):
		if _previous_state.begins_with("TURN") and _turn_from != _facing and _elapsed < START_SECONDS:
			var first := 14 if _facing < 0 else 30
			return _pose("walk", first + mini(int(_elapsed / START_SECONDS * 2.0), 1), height, "start")
		var first := 0 if _facing > 0 else 16
		return _pose("walk", first + int(_walk_phase * 8.0) % 8, height, "walk")
	if _braking and _elapsed < BRAKE_SECONDS:
		var first := 8 if _facing > 0 else 24
		return _pose("walk", first + mini(int(_elapsed / BRAKE_SECONDS * 2.0), 1), height, "stop")
	var work_time := maxf(_elapsed - (BRAKE_SECONDS if _braking else 0.0), 0.0)
	if _state == "ORGANIZING":
		if work_time < CLOTH_TAKE_SECONDS:
			return _pose("cloth", side + mini(int(work_time * CLOTH_TAKE_FPS), 5), height, "cloth_take")
		var loop := [5, 6, 7, 6]
		return _pose("cloth", side + loop[int((work_time - CLOTH_TAKE_SECONDS) * CLOTH_HOLD_FPS) % 4], height, "cloth_hold")
	if _state == "CLEANING":
		return _pose("mop", side + int(work_time * MOP_FPS) % 8, height, "mop")
	return _idle(height)

func _idle(height: float) -> Dictionary:
	return _pose("walk", 9 if _facing > 0 else 25, height, "idle")

func _pose(sheet: String, frame: int, height: float, animation: String) -> Dictionary:
	var data: Dictionary = FRAMES[sheet]
	var entry: Dictionary = data.frames[frame]
	var rect: Array = entry.rect
	var pivot: Array = entry.pivot
	var source := Rect2(rect[0], rect[1], rect[2], rect[3])
	var ratio := height / float(data.height)
	return {
		"frame": frame, "animation": animation, "sheet": sheet, "new_art": true,
		"texture": TEXTURES[sheet], "source": source,
		"destination": Rect2(-Vector2(pivot[0], pivot[1]) * ratio, source.size * ratio),
	}
