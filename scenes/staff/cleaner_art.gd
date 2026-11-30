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
const CLOTH_TAKE_FPS := 5.0
const CLOTH_TAKE_SECONDS := 1.2
const CLOTH_HOLD_FPS := 4.0
const MOP_FPS := 5.0
const TURN_FRAME := 2 # One half-side pose per authored direction.
const ALERT_FRAME := 3 # One surprised pose per authored direction.
const FRAMES := preload("res://scenes/staff/cleaner_frames.gd").DATA
var _state := ""
var _facing := 1
var _elapsed := 0.0
var _walk_phase := 0.0

func update(staff: Node, delta: float, distance: float, walking: bool, active: bool) -> void:
	var next_state: String = staff.get_cleaner_behavior_state()
	if staff.is_alerted(): next_state = "CAUGHT"
	elif staff.is_suspicious(): next_state = "ALERT"
	var facing: int = staff.facing_direction
	if next_state != _state:
		_elapsed = 0.0
		if next_state.begins_with("WALK"): _walk_phase = 0.0
		_state = next_state
	_facing = facing
	if active or (_state == "CAUGHT" and GameManager.game_state == "FAILED"):
		_elapsed += delta
		if walking: _walk_phase += distance / WALK_CYCLE_DISTANCE

func pose(height: float) -> Dictionary:
	var side := 0 if _facing > 0 else 8
	if _state in ["ALERT", "CAUGHT"]:
		return _pose("alert", side + ALERT_FRAME, height, "alert")
	if _state.begins_with("TURN"):
		return _pose("alert", side + TURN_FRAME, height, "turn")
	if _state.begins_with("WALK"):
		var first := 0 if _facing > 0 else 16
		return _pose("walk", first + int(_walk_phase * 8.0) % 8, height, "walk")
	var work_time := _elapsed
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
