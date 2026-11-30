extends RefCounted
## Presentation only: logical facing, patrol, detection and pursuit stay with owners.
const ROOT := "res://assets/final/characters/security_motion/"
const WALK_TURN_FRAME := 2 # Hold the authored three-quarter view, then resume opposite walk.
const RUN_TURN_TIMES := [0.07, 0.09, 0.12, 0.10, 0.14, 0.10, 0.09, 0.07]
const WALK_FPS := 4.0
const RUN_FPS := 10.0
const WALK_CYCLE_DISTANCE := 56.0 # 28px/s patrol: one cycle in two seconds.
const RUN_CYCLE_DISTANCE := 140.0 # 175px/s pursuit: ten distinct frames/second.
var textures: Dictionary = {}
var facing := 1
var target := 1
var initialized := false
var turning := false
var turn_from := 1
var turn_time := 0.0
var turn_duration := 0.82
var phase := 0.0
var running := false
var moving := false

func _init() -> void:
	for clip: String in ["walk_right", "walk_left", "walk_turn_rtl", "walk_turn_ltr", "run_right", "run_left", "run_turn_rtl", "run_turn_ltr"]:
		var filename := "walk_right_v2" if clip in ["walk_right","walk_left"] else clip
		textures[clip] = load(ROOT + filename + ".png")

func face(direction: int, duration: float = -1.0) -> void:
	target = 1 if direction >= 0 else -1
	if not initialized:
		facing = target
		initialized = true
		return
	if turning or target == facing: return
	turning = true
	turn_from = facing
	turn_time = 0.0
	turn_duration = duration if duration > 0.0 else (0.78 if running else 0.82)

func commit_facing(direction: int) -> void:
	# Staff owns the warning timer; it can finish while a modal freezes art.
	facing = 1 if direction >= 0 else -1
	target = facing
	initialized = true
	turning = false
	turn_time = 0.0
	phase = 0.0

func advance(delta: float, is_moving: bool, is_running: bool, travel: float = -1.0) -> void:
	moving = is_moving
	running = is_running
	if turning:
		turn_time += delta
		if turn_time >= turn_duration:
			facing = -turn_from
			turning = false
			phase = 0.0
			if target != facing: face(target)
	elif moving:
		var step := travel * 8.0 / (RUN_CYCLE_DISTANCE if running else WALK_CYCLE_DISTANCE) if travel >= 0.0 else delta * (RUN_FPS if running else WALK_FPS)
		phase = fmod(phase + step, 8.0)
	else:
		phase = 0.0

func pose(height: float) -> Dictionary:
	var mode := "run" if running else "walk"
	var clip := mode + ("_right" if facing > 0 else "_left")
	var frame := int(phase) % 8
	if turning:
		clip = mode + ("_turn_rtl" if turn_from > 0 else "_turn_ltr")
		if not running:
			frame = WALK_TURN_FRAME
		else:
			var elapsed := 0.0
			var progress := clampf(turn_time / turn_duration, 0.0, 0.99999) * 0.78
			frame = 7
			for i in range(8):
				elapsed += float(RUN_TURN_TIMES[i])
				if progress < elapsed:
					frame = i
					break
	elif not moving:
		clip = "walk_turn_rtl" if facing > 0 else "walk_turn_ltr"
		frame = 1
	var redrawn_walk: bool = clip in ["walk_right","walk_left"]
	var cell := Vector2(384,512) if redrawn_walk else Vector2(512,512)
	var ratio := height / (402.0 if redrawn_walk else 410.0)
	# Fixed contact baseline per clip, measured from opaque boot pixels. Keep
	# run flight frames airborne; never align each frame independently.
	var ground_y := 445.0 if redrawn_walk else 453.0 if clip.contains("_turn_") else 458.0 if clip.begins_with("run") else 448.0
	return {"frame":frame, "animation":clip, "texture":textures[clip], "source":Rect2(Vector2(frame % 4, frame / 4) * cell, cell), "destination":Rect2(-Vector2(cell.x*0.5,ground_y) * ratio, cell * ratio),"axis":-1 if redrawn_walk and facing < 0 else 1}
