extends Node2D

@export var character_id := "an"
@export var visible_height := 190.0
const DISPLAY_HEIGHTS := {"an":190.0,"manager":190.0,"security":185.0,"cleaner":190.0}
var _master: Texture2D
var _atlas: Texture2D
var _master_rect: Rect2
var _cell: Vector2
var _cycle_ratio := 1.0
var _origins: Array[Vector2] = []
var _phase := 0.0
var _walking := false
var cleaning_active := false
var _owner_node: Node2D
var _previous_x := 0.0
var _refreshed: RefCounted
var _cleaner_art: RefCounted
var _security: RefCounted
var _sprint: RefCounted
@export var security_running := false

# AN: 160px/s / 96px per cycle * 6 frames = 10fps (previously 16fps).
const AN_WALK_CYCLE_DISTANCE := 96.0
const STAFF_WALK_CYCLE_DISTANCE := 60.0

func _ready() -> void:
	set_character(character_id)

func set_cleaning_visual(active: bool) -> void:
	if active and not cleaning_active:_phase=0.0
	cleaning_active = active
	if not active:rotation=0.0
	queue_redraw()

func set_character(id: String) -> void:
	character_id = id
	visible_height = DISPLAY_HEIGHTS[id]
	_refreshed = null
	_cleaner_art = null
	_security = null
	_sprint = null
	if id == "cleaner":
		_owner_node = get_parent()
		_previous_x = _owner_node.global_position.x
		_cleaner_art = preload("res://scenes/staff/cleaner_art.gd").new()
		_cleaner_art.update(_owner_node, 0.0, 0.0, false, false)
		queue_redraw()
		return
	if id == "an":
		_sprint = preload("res://scenes/sprint_motion.gd").new()
		_sprint.setup("an")
	if id == "security":
		_security = preload("res://scenes/security_motion.gd").new()
		_owner_node = get_parent().get_parent() if get_parent().name == "Visual" else get_parent()
		_previous_x = _owner_node.global_position.x
		queue_redraw()
		return
	if id in ["an", "manager"]:
		_refreshed = preload("res://scenes/ui/character_world_art_v2.gd").new()
		_refreshed.setup(id)
		_owner_node = get_parent().get_parent() if get_parent().name == "Visual" else get_parent()
		_previous_x = _owner_node.global_position.x
		queue_redraw()
		return
	if _refreshed == null:
		var master := (load("res://assets/final/characters/approved_static/%s.png" % id) as Texture2D).get_image()
		var side := master.get_region(Rect2i(master.get_width()/2,0,master.get_width()/2,master.get_height()))
		_master = ImageTexture.create_from_image(side)
		_master_rect = _solid_bounds(side)
	var image := (load("res://assets/final/characters/approved_actions/%s.png" % id) as Texture2D).get_image()
	_atlas = ImageTexture.create_from_image(image)
	_cell = Vector2(image.get_width()/3.0,image.get_height()/4.0)
	_origins.clear()
	var cycle_height := 0.0
	for i in 12:
		var frame := image.get_region(Rect2i(Vector2i(i%3,i/3)*Vector2i(_cell),Vector2i(_cell)))
		var bounds := _solid_bounds(frame)
		_origins.append(Vector2(bounds.get_center().x,bounds.end.y))
		if i < 6:
			cycle_height = maxf(cycle_height,bounds.size.y)
	_cycle_ratio = (200.0 if id == "security" else 190.0) / cycle_height
	_owner_node = get_parent().get_parent() if get_parent().name == "Visual" else get_parent()
	_previous_x = _owner_node.global_position.x
	queue_redraw()

func _solid_bounds(image: Image) -> Rect2:
	var lo := image.get_size()
	var hi := Vector2i.ZERO
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x,y).a >= 0.5:
				lo = Vector2i(mini(x,lo.x),mini(y,lo.y))
				hi = Vector2i(maxi(x,hi.x),maxi(y,hi.y))
	return Rect2(lo,hi-lo+Vector2i.ONE)

func set_walking(value: bool) -> void:
	_walking = value

func set_facing(direction: int, duration: float = -1.0) -> void:
	if _security != null:
		scale.x = 1.0
		_security.face(direction, duration)
	else:
		scale.x = float(direction)

func commit_patrol_facing(direction: int) -> void:
	if _security != null:
		_security.commit_facing(direction)
		queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(_owner_node):
		return
	if _security != null:
		return # Security samples movement once per physics tick, not render refresh.
	var distance := absf(_owner_node.global_position.x-_previous_x)
	_previous_x = _owner_node.global_position.x
	if _cleaner_art != null:
		_cleaner_art.update(_owner_node, delta, distance, _walking, GameManager.game_state == "PLAYING")
		queue_redraw()
		return
	if _sprint != null:
		if cleaning_active:
			_sprint.reset(_owner_node.facing_direction)
		elif GameManager.is_world_input_allowed():
			_sprint.advance(delta, _owner_node.is_running(), _walking, _owner_node.facing_direction)
		scale.x = float(_sprint.pose(visible_height).axis) * get_parent().scale.x if _sprint.active else 1.0
	if GameManager.game_state == "PLAYING":
		var cycle_distance := AN_WALK_CYCLE_DISTANCE if character_id == "an" else STAFF_WALK_CYCLE_DISTANCE
		_phase += distance/cycle_distance if _walking else delta*0.6
	if character_id=="an":rotation=0.0
	queue_redraw()

func _physics_process(delta: float) -> void:
	if _security == null or not is_instance_valid(_owner_node): return
	var distance := absf(_owner_node.global_position.x-_previous_x)
	_previous_x = _owner_node.global_position.x
	if GameManager.is_world_input_allowed():
		var travel := distance if distance < 250.0 else 0.0
		_security.advance(delta, _walking or travel > 0.01, security_running, travel)
	queue_redraw()

func get_render_pose() -> Dictionary:
	if _cleaner_art != null:
		return _cleaner_art.pose(visible_height)
	if _security != null: return _security.pose(visible_height)
	if _sprint != null and _sprint.active and not cleaning_active: return _sprint.pose(visible_height)
	var frame := -1 if _walking else _stationary_staff_frame()
	if character_id == "manager" and not _walking:
		var midpoint: float = _owner_node._cleaner_home_position.x + _owner_node.cleaner_walk_distance * 0.5
		return _refreshed.standing_pose(frame, visible_height, _owner_node.position.x < midpoint)
	if _refreshed != null and frame < 9:
		return _refreshed.pose(_walking, _phase, visible_height, cleaning_active)
	if _atlas == null:
		return {}
	if character_id == "an" and cleaning_active:
		frame = 8
	elif _walking:
		frame = int(_phase*6.0)%6
	if frame < 0:
		var ratio := (200.0 if character_id == "security" else 190.0)/_master_rect.size.y
		return {"frame":frame,"texture":_master,"source":Rect2(Vector2.ZERO,_master.get_size()),"destination":Rect2(-Vector2(_master_rect.get_center().x,_master_rect.end.y)*ratio,_master.get_size()*ratio)}
	var source := Rect2(Vector2(frame%3,frame/3)*_cell,_cell)
	return {"frame":frame,"texture":_atlas,"source":source,"destination":Rect2(-_origins[frame]*_cycle_ratio,_cell*_cycle_ratio)}

func _stationary_staff_frame() -> int:
	if not is_instance_valid(_owner_node) or not _owner_node.has_method("is_alerted"):
		return -1
	if _owner_node.is_alerted(): return 11
	if _owner_node.is_suspicious(): return 10
	var state: String = _owner_node.get_cleaner_behavior_state()
	if state.begins_with("TURN"): return 9
	if character_id == "cleaner" and state == "CLEANING": return 6+int(_phase*2.0)%2
	if character_id == "cleaner" and state == "ORGANIZING": return 8
	if character_id in ["manager", "security"] and state in ["CLEANING", "ORGANIZING"]:
		return 6 # Neutral standing pose.
	return -1


func _draw() -> void:
	var pose := get_render_pose()
	if pose.is_empty(): return
	if _cleaner_art != null:
		# Left cels are already authored facing left; cancel Staff's legacy mirror.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(_owner_node.facing_direction), 1.0))
		draw_texture_rect_region(pose["texture"],pose["destination"],pose["source"])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif cleaning_active and character_id=="an":
		_draw_cleaning_mesh(pose)
	else:
		if character_id == "manager" and not _walking:
			# Endpoint poses keep the exact orientation of the two user references.
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale.x, 1.0))
		if _security != null and pose.get("axis",1) < 0:
			draw_set_transform(Vector2.ZERO,0.0,Vector2(-1,1))
		draw_texture_rect_region(pose["texture"],pose["destination"],pose["source"])
		draw_set_transform(Vector2.ZERO)

func cleaning_vertex(uv: Vector2, destination: Rect2) -> Vector2:
	# Deform the existing hand/mop portion only. Face, original colors and feet
	# remain fixed; collision and player movement never use this visual mesh.
	var point:=destination.position+destination.size*uv
	var grip:=smoothstep(0.43,0.78,uv.x)*smoothstep(0.46,0.86,uv.y)
	point.x+=sin(_phase*TAU*2.0)*6.0*grip
	return point

func _draw_cleaning_mesh(pose: Dictionary) -> void:
	var destination: Rect2=pose.destination
	var colors:=PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE])
	const COLUMNS:=12
	const ROWS:=16
	for row in ROWS:
		for column in COLUMNS:
			var uv:=PackedVector2Array([Vector2(column/float(COLUMNS),row/float(ROWS)),Vector2((column+1)/float(COLUMNS),row/float(ROWS)),Vector2((column+1)/float(COLUMNS),(row+1)/float(ROWS)),Vector2(column/float(COLUMNS),(row+1)/float(ROWS))])
			var polygon:=PackedVector2Array()
			for point in uv:polygon.append(cleaning_vertex(point,destination))
			draw_polygon(polygon,colors,uv,pose.texture)
