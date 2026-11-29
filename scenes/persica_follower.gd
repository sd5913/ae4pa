extends Node2D
## Visual companion only; no collisions, task rewards or independent rescue state.
const FOLLOW_DISTANCE := 90.0 # Close companionship, with room for the leading face edge.
var player: Node2D
var _flip_h := false
var _art := preload("res://scenes/ui/character_world_art_v2.gd").new()
var _phase := 0.0
var _walking := false
var _running := false
var _sprint := preload("res://scenes/sprint_motion.gd").new()
var waiting_for_staff := false
func _ready() -> void:
	_art.setup("terese")
	_sprint.setup("terese")
	queue_redraw()
	var label := Label.new()
	label.text = "Terese"
	label.position = Vector2(-60, -210)
	label.size.x = 120
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	GameManager.safe_return_started.connect(snap_to_player.unbind(1))
func setup(target: Node2D) -> void:
	player = target
	if not is_instance_valid(player):return
	var floor_node:=player.get_parent()
	if is_instance_valid(floor_node) and floor_node.has_method("is_in_service_hub") and floor_node.is_in_service_hub():
		set_waiting_for_staff(true,floor_node.get_staff_companion_wait_position())
	else:snap_to_player()
func snap_to_player() -> void:
	if waiting_for_staff or not is_instance_valid(player): return
	global_position = player.global_position + Vector2(-FOLLOW_DISTANCE, 0)
	_sprint.reset(-1 if _flip_h else 1)
	_running = false
func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not GameManager.is_world_input_allowed():
		_walking = false
		_running = false
		queue_redraw()
		return
	var sprinting: bool = player.has_method("is_running") and player.is_running()
	var previous_x := global_position.x
	var dx := player.global_position.x - global_position.x
	if absf(dx) > FOLLOW_DISTANCE:
		global_position.x = move_toward(global_position.x, player.global_position.x - signf(dx)*FOLLOW_DISTANCE, 180.0 * (HotelPlayer.RunState.MULTIPLIER if sprinting else 1.0) * delta)
		_flip_h = dx < 0
	global_position.y = player.global_position.y
	var distance := absf(global_position.x - previous_x)
	_walking = distance > 0.001
	_running = _walking and sprinting
	_sprint.advance(delta, _running, _walking, -1 if _flip_h else 1)
	_phase += distance / 96.0
	queue_redraw()

func get_render_pose() -> Dictionary:
	if _sprint.active: return _sprint.pose(180.0)
	var pose := _art.pose(_walking, _phase, 180.0)
	pose["axis"] = -1 if _flip_h else 1
	return pose

func _draw() -> void:
	if not is_node_ready(): return
	var pose := get_render_pose()
	if pose.axis < 0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	draw_texture_rect_region(pose.texture, pose.destination, pose.source)
	draw_set_transform(Vector2.ZERO)


func set_waiting_for_staff(waiting: bool, at: Vector2) -> void:
	var changed:=waiting_for_staff!=waiting
	waiting_for_staff=waiting
	set_physics_process(not waiting)
	visible=not waiting # Corridor visual remains outside the interior area.
	if waiting:
		global_position=at
		_walking=false
		_running=false
		_sprint.reset(-1 if _flip_h else 1)
		queue_redraw()
	elif changed:
		snap_to_player()
