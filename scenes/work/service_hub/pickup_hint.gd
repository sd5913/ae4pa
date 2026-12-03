extends Node2D
## Visual only. Work availability, role checks and E input stay with the hub.
const PERIOD := 2.8
const CORE := Color("fff0bc")
var bounds := Rect2()
var elapsed := 0.0

func setup(rect: Rect2) -> void:
	bounds = rect
	# Hub is at Z=5; player is at Z=10 inside the workroom.
	z_index = 1
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	elapsed = fmod(elapsed + delta, PERIOD)
	queue_redraw()

func get_brightness() -> float:
	return 0.82 + 0.18 * (0.5 - 0.5 * cos(elapsed / PERIOD * TAU))

func _draw() -> void:
	# Match the approved preview in screen pixels even if the art is rescaled.
	var pixel := 1.0 / maxf(absf(global_scale.x), 0.01)
	var light := get_brightness()
	var points := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y), bounds.position])
	draw_polyline(points, Color(0.93, 0.78, 0.41, 0.07 * light), 7.0 * pixel, true)
	draw_polyline(points, Color(0.93, 0.78, 0.41, 0.18 * light), 5.0 * pixel, true)
	draw_polyline(points, Color(CORE, light), 3.0 * pixel, true)
	var tip := Vector2(bounds.get_center().x, bounds.position.y - 10.0 * pixel)
	var arrow := PackedVector2Array([tip + Vector2(-7.0, -5.0) * pixel, tip, tip + Vector2(7.0, -5.0) * pixel])
	draw_polyline(arrow, Color(0.93, 0.78, 0.41, 0.18 * light), 5.0 * pixel, true)
	draw_polyline(arrow, Color(CORE, light), 3.0 * pixel, true)
