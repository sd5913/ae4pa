extends Node2D
## A owns floor assembly and E routing; B/C retain their component implementations.

signal floor_selection_requested()
signal notice_requested(text: String)
signal formatted_notice_requested(template: String, arguments: Array)
signal manager_talk_requested()
signal task_offer_requested(task_id: String)
signal task_dialogue_requested(task_id: String)
signal task_reminder_requested(task_id: String)
signal rescue_open_requested()
signal card_acquired(card_id: String)

const EscapeRun = preload("res://scripts/escape_run.gd")
const ESCAPE_GATE_DISTANCE := 104.0
const ESCAPE_REVEAL_DISTANCE := 275.0
const ESCAPE_FORM_RADIUS := 54.0
var _escape_guard: Node2D

const CARD_NAMES: Dictionary = {"SECURITY": "保安", "CLEANER": "保洁", "MANAGER": "经理"}
const STAFF_TARGET_IDS: Dictionary = {"CLEANER": "STAFF_CLEANER_1F", "SECURITY": "STAFF_SECURITY_1F", "MANAGER": "STAFF_MANAGER_1F"}

@export_range(1, 5) var floor_number: int = 1
const DEFAULT_CORRIDOR_WIDTH := 3600.0
const CORRIDOR_PLAYER_Y := 560.0
@export var corridor_width: float = DEFAULT_CORRIDOR_WIDTH
# Floor-local foot positions across the first visible step, independent of arrivals.
@export var downstairs_stair_range := Vector2.ZERO
@export var upstairs_stair_range := Vector2.ZERO
@export var task_01_barrier_x: float = 0.0
@export var task_02_barrier_x: float = 0.0
@export_range(1.0, 160.0) var manager_talk_radius: float = 90.0

var _held_staff: Node
var _held_work: CleaningSpot
var _work: CleaningSpot
var _works: Array[CleaningSpot] = []
var _needs_e_release: bool = false
var _doors: Array[Node2D] = []
var _door_scheduler: Node

@onready var player: HotelPlayer = $Player
@onready var exit_point: Marker2D = $Interactions/ExitPoint
@onready var exit_hint: Label = $Interactions/ExitPoint/Hint
@onready var return_point: Marker2D = $Interactions/ReturnPoint
@onready var return_hint: Label = $Interactions/ReturnPoint/Hint


func _ready() -> void:
	add_to_group("current_identity_observer")
	CardManager.set_identity_change_guard(Callable(self, "get_identity_change_block_reason"))
	player.global_position = $SpawnPoint.global_position
	player.set_walk_bounds(_left_walk_bound(), corridor_width - 64.0)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = roundi(_left_walk_bound() - 64.0)
	camera.limit_right = roundi(corridor_width)
	camera.reset_smoothing()
	for slot: Node2D in $StaffRoot.get_children():
		_add_caption(slot, "", -165.0)
		var staff: Node = slot.get_node("Staff")
		staff.setup(player)
		var guide := preload("res://scenes/staff/staff_interaction_guide.gd").new()
		guide.name = "InteractionGuide"
		staff.add_child(guide)
		if staff.target_id.is_empty():
			staff.target_id = STAFF_TARGET_IDS[staff.card_id]
		staff.requires_task_eligibility = true
		staff.task_failure_requested.connect(_on_staff_failure.bind(staff))
		staff.card_stolen.connect(_on_card_stolen)
		staff.task_item_stolen.connect(_on_task_item_stolen.bind(staff))
		# A dispatches formal-floor E; B's own F6 adapter remains unchanged.
		staff.set_process_unhandled_input(false)
	if has_node("Floor2Art/BackFurniture/Sofa"): $Floor2Art/BackFurniture/Sofa.hide()
	_setup_doors()
	_work = get_node_or_null("Interactions/Stain201Slot/CleaningSpot")
	for path: String in ["Interactions/Stain201Slot/CleaningSpot", "Interactions/ParcelCabinet2F", "Interactions/Register309", "Interactions/RoomService203", "Interactions/Stain204", "Interactions/PatrolCabinet204", "Interactions/TransitPickup205", "Interactions/TransitRegister205", "Interactions/ExitRegister5F"]:
		var work: CleaningSpot = get_node_or_null(path)
		if work != null:
			_works.append(work)
			work.setup(player)
			work.work_requested.connect(_on_work_requested.bind(work))
	if $Interactions.has_node("RescuePoint") and not has_node("Floor3Art"):
		_add_caption($Interactions/RescuePoint, "309 · 救援接入位\n对白与救援尚未实现", -165.0)
	_refresh_exit_hint()
	_refresh_staff_captions()
	GameManager.modal_changed.connect(_on_modal_changed)
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.task_updated.connect(_apply_task_route)
	CardManager.identity_changed.connect(_on_identity_changed)
	_needs_e_release = Input.is_action_pressed("interact")
	_apply_task_route()
	queue_redraw()


func _process(delta: float) -> void:
	_refresh_component_eligibility()
	_try_offer_task_02()
	_try_offer_task_03()
	_try_offer_tutorials()
	_resolve_known_card_encounter()
	if is_instance_valid(_held_staff):
		if not GameManager.is_world_input_allowed() or not _held_staff.is_player_in_range() or player.is_moving or Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right") or not GameManager.is_interaction_allowed(_held_staff.target_id):
			_cancel_held_interaction()
		elif not _held_staff.is_stealing():
			_held_staff = null
	if is_instance_valid(_held_work):
		if not GameManager.is_world_input_allowed() or player.is_moving or Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right") or not _held_work.can_interact():
			_cancel_held_interaction()
		else:
			_held_work.advance_interaction(delta)
			if is_instance_valid(_held_work) and not _held_work.is_interacting():
				_held_work = null
	_refresh_exit_hint()
	_refresh_staff_captions()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_id") and not GameManager.is_world_input_allowed():
		get_viewport().set_input_as_handled()
	# Observe release even when a UI consumes it before _unhandled_input.
	if event.is_action_released("interact"):
		_cancel_held_interaction()
		_needs_e_release = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or event.is_echo():
		return
	if _needs_e_release or not GameManager.is_world_input_allowed():
		return
	var target: Dictionary = _choose_interaction_target()
	if target.is_empty():
		return
	get_viewport().set_input_as_handled()
	_needs_e_release = true
	if target["kind"] == "EXIT":
		if not GameManager.request_escape():
			_emit_notice(GameManager.get_escape_exit_notice())
	elif target["kind"] == "ESCAPE_PICKUP":
		if GameManager.interact_escape_form(false) and GameManager.escape_view().form == 1:
			_emit_notice("已领取空白离店单。请到本层员工室批准。")
	elif target["kind"] == "ESCAPE_APPROVAL":
		if not GameManager.interact_escape_form(true):
			_emit_notice("请先领取离店单，并切换为当前经理身份。")
	elif target["kind"] == "STAIR":
		if floor_number == 4:
			GameManager.request_floor_travel(target["floor"])
		elif floor_selection_requested.has_connections():
			floor_selection_requested.emit()
		else:
			GameManager.request_floor_travel(target["floor"])
	elif target["kind"] == "OFFER":
		task_offer_requested.emit(target["node"].task_id)
	elif target["kind"] == "REMINDER":
		if target["node"].task_id == GameManager.TASK_03_ID:
			_on_story_progress(target["node"].task_id)
		else:
			task_reminder_requested.emit(target["node"].task_id)
	elif target["kind"] == "STORY":
		target["node"].request_interaction()
	elif target["kind"] == "TALK":
		if GameManager.has_completed_manager_intro():
			_emit_notice("到右端楼梯按 E 上 2F，再向右找到 201 房门；任务在那里接取。")
		else:
			manager_talk_requested.emit()
	elif target["kind"] == "RESCUE_GATE":
		if GameManager.has_friend:
			_emit_notice(GameManager.get_story_objective())
		elif not GameManager.get_completed_task_ids().has(GameManager.TASK_03_ID) or not GameManager.get_world_flags().get("registration_309_approved", false):
			_emit_notice("309尚未获准；先完成302的管理授权任务。")
		else:
			rescue_open_requested.emit()
	elif target["kind"] == "WORK":
		var work: CleaningSpot = target["node"]
		if work.begin_interaction():
			_held_work = work if work.is_interacting() else null
			if work.interaction_type == "CLEAN":
				GameManager.record_work_started(work.target_id)
		else:
			var notice := _work_interaction_notice(work)
			_emit_notice(notice["template"], notice["arguments"])
	elif GameManager.is_interaction_allowed(target["id"]):
		var staff: Node = target["node"]
		if staff.begin_steal():
			_held_staff = staff
	else:
		var staff: Node = target["node"]
		if staff.reward_type == "CARD" and CardManager.has_card(staff.card_id):
			_emit_notice("已取得%s工作证，请按当前任务目标继续。", [CARD_NAMES[staff.card_id]])
		else:
			_emit_notice("先接受对应任务；此处不会开始偷窃")


func get_interaction_target_id() -> String:
	if not GameManager.is_world_input_allowed():
		return ""
	if is_instance_valid(_held_staff):
		return _held_staff.target_id
	if is_instance_valid(_held_work):
		return _held_work.target_id
	return _choose_interaction_target().get("id", "")


func _choose_interaction_target() -> Dictionary:
	var candidates: Array[Dictionary] = []
	if floor_number == 5:
		var form: int = GameManager.escape_view().form
		if form == 0 and is_at_escape_form_point(false):
			candidates.append({"id": "ESCAPE_FORM", "kind": "ESCAPE_PICKUP", "priority": 0, "distance": 0.0})
		elif form < 2 and is_at_escape_form_point(true):
			candidates.append({"id": "ESCAPE_APPROVAL", "kind": "ESCAPE_APPROVAL", "priority": 0, "distance": 0.0})
	if floor_number == 5 and player.global_position.distance_to(exit_point.global_position) <= 70.0:
		candidates.append({"id": "EXIT_5F", "kind": "EXIT", "priority": 2, "distance": player.global_position.distance_to(exit_point.global_position)})
	if floor_number == 3 and has_node("Interactions/RescuePoint") and absf(player.global_position.x - $Interactions/RescuePoint.global_position.x) <= 70.0:
		candidates.append({"id": "RESCUE_309", "kind": "RESCUE_GATE", "priority": 1, "distance": absf(player.global_position.x - $Interactions/RescuePoint.global_position.x)})
	for work: CleaningSpot in _works:
		if work.visible and not work.is_completed() and absf(player.global_position.x - work.global_position.x) <= 70.0:
			candidates.append({"id": work.target_id, "kind": "WORK", "node": work, "priority": 1 if work.can_interact() else 3, "distance": absf(player.global_position.x - work.global_position.x)})
	for door: Node2D in _doors:
		if door.door_mode == "STORY":
			var current: bool = GameManager.current_task_id == door.task_id
			var completed: bool = GameManager.get_completed_task_ids().has(door.task_id)
			var distance: float = absf(player.global_position.x - door.global_position.x)
			if distance <= door.story_radius and (completed or (current and GameManager.task_status in ["AVAILABLE", "ACTIVE", "READY_TO_SUBMIT"])):
				var kind := "REMINDER" if completed or GameManager.task_status == "ACTIVE" else "OFFER" if GameManager.task_status == "AVAILABLE" else "STORY"
				candidates.append({"id": "ROOM_" + door.room_id, "kind": kind, "node": door, "priority": 0, "distance": distance})
	for slot: Node in $StaffRoot.get_children():
		var staff: Node2D = slot.get_node("Staff")
		if _can_talk_to_manager(staff):
			candidates.append({"id": "MANAGER_TALK", "kind": "TALK", "node": staff, "priority": 3 if GameManager.has_completed_manager_intro() else 0, "distance": absf(player.global_position.x - staff.global_position.x)})
			continue
		if staff.is_player_in_range():
			var target_id: String = staff.target_id
			candidates.append({"id": target_id, "kind": "STAFF", "node": staff, "priority": 1 if GameManager.is_interaction_allowed(target_id) else 3, "distance": absf(player.global_position.x - staff.global_position.x)})
	for destination: int in [floor_number - 1, floor_number + 1]:
		if destination < 1 or destination > 5 or (floor_number >= 4 and not GameManager.get_available_floors().has(destination)):
			continue
		var upstairs := destination > floor_number
		if is_player_at_stair(upstairs):
			var distance := absf(to_local(player.global_position).x - get_stair_interaction_center(upstairs))
			candidates.append({"id": "STAIRS_%s_%dF" % ["UP" if upstairs else "DOWN", floor_number], "kind": "STAIR", "floor": destination, "priority": 2, "distance": distance})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["priority"] != b["priority"]:
			return a["priority"] < b["priority"]
		if a["distance"] != b["distance"]:
			return a["distance"] < b["distance"]
		return a["id"] < b["id"]
	)
	return candidates[0] if not candidates.is_empty() else {}


func _can_talk_to_manager(staff: Node2D) -> bool:
	# Conversation has its own symmetric range; theft keeps B's facing/Area rules.
	return staff.card_id == "MANAGER" and not GameManager.is_interaction_allowed(STAFF_TARGET_IDS["MANAGER"]) and absf(player.global_position.x - staff.global_position.x) <= manager_talk_radius


func _cancel_held_interaction() -> void:
	if is_instance_valid(_held_staff):
		var staff: Node = _held_staff
		_held_staff = null
		staff.cancel_steal()
	if is_instance_valid(_held_work):
		var work: CleaningSpot = _held_work
		_held_work = null
		work.cancel_interaction()


func _refresh_component_eligibility() -> void:
	for slot: Node in $StaffRoot.get_children():
		var staff: Node = slot.get_node("Staff")
		if staff.reward_type == "TASK_ITEM":
			var available: bool = not GameManager.get_world_flags().get(GameManager.get_work_flag(staff.target_id), false)
			if staff.is_reward_available() != available: staff.set_reward_available(available)
		staff.set_interaction_enabled(GameManager.is_world_input_allowed())
		staff.set_task_eligible(GameManager.is_interaction_allowed(staff.target_id))
	for work: CleaningSpot in _works:
		var flag: String = GameManager.get_work_flag(work.target_id)
		if flag.is_empty():
			work.set_task_active(false)
			continue
		var completed: bool = GameManager.get_world_flags().get(flag, false)
		if work.is_completed() != completed:
			work.set_completed(completed)
		work.visible = not completed if work.interaction_type == "CLEAN" else true
		work.set_task_active(GameManager.is_interaction_allowed(work.target_id))
		var hint: Label = work.get_node("Hint")
		hint.text = tr("长按E清理" if work.interaction_type == "CLEAN" else "按E领取" if work.interaction_type == "PICKUP" else "按E批准")
		hint.visible = not completed and work.can_interact() and _choose_interaction_target().get("id", "") == work.target_id


func _work_interaction_notice(work: CleaningSpot) -> Dictionary:
	var message := ""
	var arguments: Array[String] = []
	var definition := GameManager.get_task_definition(GameManager.current_task_id)
	var work_task := ""
	for task_id: String in GameManager.ENABLED_TASKS:
		var candidate := GameManager.get_task_definition(task_id)
		if candidate.get("target_id", "") == work.target_id or candidate.get("work_steps", []).any(func(step: Dictionary): return step["target_id"] == work.target_id):
			work_task = task_id
			break
	if work.is_completed():
		message = "此处工作已完成，请返回任务房间交付。"
	elif GameManager.current_task_id != work_task or GameManager.task_status != "ACTIVE":
		message = "此工作尚未开放，先在%s接取对应任务。"
		arguments.append(str(GameManager.get_task_definition(work_task).get("room_id", "")))
	elif not GameManager.has_required_equipment(work_task):
		message = "需同时装备%s；收藏中持有不算装备。"
		var names: Array[String] = []
		for card: String in definition.get("required_cards", []): names.append(tr(CARD_NAMES[card]))
		arguments.append(" / ".join(names))
	elif not work.is_task_active():
		message = "此步骤尚未开放，请先完成上一项工作。"
	elif work.get_interaction_block_reason() == "PLAYER_MOVING":
		message = "先停下，再重新按E操作。"
	elif CardManager.active_card != work.required_card:
		message = "需要当前%s身份；在安全位置按Q切换。"
		arguments.append(CARD_NAMES[work.required_card])
	elif not work.is_player_in_range():
		message = "再靠近工作点一点，然后按E。"
	else:
		message = "长按E清理 · 当前%s身份" if work.interaction_type == "CLEAN" else "按E领取 · 当前%s身份" if work.interaction_type == "PICKUP" else "按E批准 · 当前%s身份"
		arguments.append(CARD_NAMES[work.required_card])
	return {"template": message, "arguments": arguments}


func get_work_interaction_hint(target_id: String) -> String:
	# Presentation only: use existing task and component truth; never grant eligibility.
	for work: CleaningSpot in _works:
		if work.target_id == target_id:
			var notice := _work_interaction_notice(work)
			var arguments: Array = notice["arguments"].map(func(value: String): return tr(value))
			var hint := tr(notice["template"]) if arguments.is_empty() else tr(notice["template"]) % arguments
			return tr("%s：%s") % [work.get_display_name(), hint]
	return ""


func _on_staff_failure(reason: String, target_id: String, staff: Node) -> void:
	if is_inside_tree() and floor_number == GameManager.current_floor and reason == "STAFF_CAUGHT" and is_ancestor_of(staff) and target_id == staff.target_id and GameManager.is_interaction_allowed(target_id):
		GameManager.request_task_failure(reason)


func _on_work_requested(target_id: String, source: CleaningSpot) -> void:
	if not is_inside_tree() or floor_number != GameManager.current_floor or not _works.has(source) or not is_ancestor_of(source) or target_id != source.target_id:
		return
	if not GameManager.record_work_result(target_id):
		source.reset_completion_report()
	elif source.interaction_type == "AUTHORIZE":
		source.show_result_feedback()
		if GameManager.current_task_id == GameManager.TASK_03_ID:
			_emit_notice("302授权完成：309入住已获准。直接前往309寻找Terese，无需切换身份。")
		else:
			_emit_notice("%s已批准。请返回任务房间按E交付。", [source.DISPLAY_NAMES.get(target_id, "审批单")])
	elif GameManager.get_task_definition(GameManager.current_task_id).has("work_steps") or GameManager.LATE_TASKS.has(GameManager.current_task_id):
		_emit_notice(GameManager.get_task_view()["step"])
	_refresh_component_eligibility()


func _on_task_item_stolen(item_id: String, target_id: String, source: Node) -> void:
	if not is_inside_tree() or floor_number != GameManager.current_floor or not $StaffRoot.is_ancestor_of(source) or source != _held_staff or target_id != source.target_id or source.reward_type != "TASK_ITEM" or item_id != source.reward_id or source.is_reward_available():
		return
	if GameManager.record_task_item_result(item_id, target_id):
		_emit_notice("巡房记录已取得，返回403按E交付；交付前仍会计时。")
	_refresh_component_eligibility()


func _on_modal_changed() -> void:
	_cancel_held_interaction()
	_refresh_component_eligibility()
	_needs_e_release = _needs_e_release or Input.is_action_pressed("interact")
	for door: Node2D in _doors:
		door.set_physics_process(floor_number < 4 and GameManager.is_world_input_allowed())
	_apply_task_route() # Refresh work/staff eligibility after the task modal closes.


func _on_state_changed(state: String) -> void:
	if state != "PLAYING":
		_cancel_held_interaction()
	_refresh_component_eligibility()
	for door: Node2D in _doors:
		door.set_physics_process(floor_number < 4 and GameManager.is_world_input_allowed())


func _on_identity_changed(_action: String) -> void:
	_cancel_held_interaction()
	_resolve_known_card_encounter()


func _exit_tree() -> void:
	_cancel_held_interaction()
	CardManager.clear_identity_change_guard(self)

func can_capture_memory_state() -> bool:
	return not is_instance_valid(_held_staff) and not is_instance_valid(_held_work) and not _needs_e_release and not Input.is_action_pressed("interact")

func capture_memory_state() -> Dictionary:
	var door_states: Array[Dictionary] = []
	for door: Node2D in _doors:
		door_states.append(door.capture_memory_state())
	return {"version": 1, "floor_number": floor_number, "doors": door_states, "scheduler": _door_scheduler.capture_memory_state()}

static func is_memory_position_on_corridor(position: Array) -> bool:
	return float(position[0]) >= 64.0 and float(position[0]) <= DEFAULT_CORRIDOR_WIDTH - 64.0 and is_equal_approx(float(position[1]), CORRIDOR_PLAYER_Y)

static func validate_memory_state(value: Dictionary) -> bool:
	if (value.get("version") != 1 and value.get("version") != 2) or not (value.get("floor_number") is int or value.get("floor_number") is float) or not is_equal_approx(float(value.floor_number), roundf(float(value.floor_number))) or value.floor_number < 1 or value.floor_number > 5: return _memory_validation_reject("scenes/levels/floor.gd: if (value.get(\"version\") != 1 and value.get(\"version\") != 2) or not (value.get(\"floor_number\") is int or value.get(\"floor_number\") is float) or not is_equal_approx(float(value.floor_number), roundf(float(value.floor_number))) or value.floor_number < 1 or value.floor_number > 5")
	if not preload("res://scenes/work/service_hub/service_hub_state.gd").valid_area_context(value.get("area_context"),int(value.get("floor_number",0))): return _memory_validation_reject("scenes/levels/floor.gd: if not preload(\"res://scenes/work/service_hub/service_hub_state.gd\").valid_area_context(value.get(\"area_context\"),int(value.get(\"floor_number\",0)))")
	if not value.get("doors") is Array or not value.get("scheduler") is Dictionary: return _memory_validation_reject("scenes/levels/floor.gd: if not value.get(\"doors\") is Array or not value.get(\"scheduler\") is Dictionary")
	if not preload("res://scenes/doors/door_scheduler.gd").validate_memory_state(value.scheduler): return _memory_validation_reject("scenes/levels/floor.gd: if not preload(\"res://scenes/doors/door_scheduler.gd\").validate_memory_state(value.scheduler)")
	if value.get("version")==2 and (not preload("res://scenes/work/service_hub/service_hub_state.gd").FLOORS.has(int(value.floor_number)) or not value.has("area_context")):return _memory_validation_reject("scenes/levels/floor.gd: if value.get(\"version\")==2 and (not preload(\"res://scenes/work/service_hub/service_hub_state.gd\").FLOORS.has(int(value.floor_number)) or not value.has(\"area_context\"))")
	var room_ids: Dictionary = {}
	var expected: Array[String] = []
	var catalog := preload("res://scenes/doors/v4_door_catalog.gd")
	for row: Dictionary in catalog.get_rows(int(value.floor_number)):
		expected.append(row.room)
	if value.doors.size() != expected.size(): return _memory_validation_reject("scenes/levels/floor.gd:validate_memory_state:399 if value.doors.size() != expected.size()")
	for door_state: Variant in value.doors:
		if not door_state is Dictionary or not preload("res://scenes/doors/monster_door.gd").validate_memory_state(door_state): return _memory_validation_reject("scenes/levels/floor.gd:validate_memory_state:401 if not door_state is Dictionary or not preload(\"res://scenes/doors/monster_door.gd\").validate_memory_state(door_state)")
		if not expected.has(door_state.room_id) or room_ids.has(door_state.room_id): return _memory_validation_reject("scenes/levels/floor.gd:validate_memory_state:402 if not expected.has(door_state.room_id) or room_ids.has(door_state.room_id)")
		room_ids[door_state.room_id] = true
	var active_room: String = value.scheduler.active_room_id
	return _memory_validation_check(((active_room.is_empty() or room_ids.has(active_room)) and value.scheduler.story_dialogue_room.is_empty() and value.scheduler.tutorial_mode == (value.floor_number == 2)), "scenes/levels/floor.gd:validate_memory_state:405 (active_room.is_empty() or room_ids.has(active_room)) and value.scheduler.story_dialogue_room.is_empty() and value.scheduler.tutorial_mode == (value.floor_number == 2)")

func restore_memory_state(value: Dictionary) -> bool:
	if not validate_memory_state(value) or int(value.floor_number) != floor_number or value.doors.size() != _doors.size(): return false
	var by_room: Dictionary = {}
	for state: Dictionary in value.doors: by_room[state.room_id] = state
	for door: Node2D in _doors:
		if not by_room.has(door.room_id) or not door.restore_memory_state(by_room[door.room_id]): return false
	return _door_scheduler.restore_memory_state(value.scheduler)


func _apply_task_route() -> void:
	_refresh_component_eligibility()
	var right_bound: float = corridor_width - 64.0
	if task_01_barrier_x > 0.0 and not GameManager.get_world_flags().get("passage_201_unlocked", false):
		right_bound = task_01_barrier_x - 24.0
		if not _doors.is_empty() and GameManager.task_status in ["NONE", "AVAILABLE"]:
			right_bound = minf(right_bound, $DoorRoot/Room201.global_position.x - 112.0)
	if task_02_barrier_x > 0.0 and not GameManager.get_world_flags().get("passage_202_unlocked", false):
		right_bound = minf(right_bound, task_02_barrier_x - 24.0)
	if floor_number == 2:
		for task_id: String in [GameManager.TUTORIAL_03_ID, GameManager.TUTORIAL_04_ID, GameManager.TUTORIAL_05_ID]:
			if GameManager.get_completed_task_ids().has(task_id): continue
			var room: Node2D = get_node("DoorRoot/Room" + GameManager.get_task_definition(task_id)["room_id"])
			right_bound = minf(right_bound, room.global_position.x - 24.0)
			if GameManager.can_offer_task(task_id) or (GameManager.current_task_id == task_id and GameManager.task_status == "AVAILABLE"):
				right_bound = minf(right_bound, room.global_position.x - 112.0)
			break
	# 302 is compulsory from either approach; a normal door cannot leave the player
	# beyond this story gate before accepting the management task.
	if floor_number == 3 and not GameManager.get_completed_task_ids().has(GameManager.TASK_03_ID):
		if GameManager.current_task_id != GameManager.TASK_03_ID or GameManager.task_status not in ["ACTIVE", "READY_TO_SUBMIT"]:
			right_bound = minf(right_bound, $DoorRoot/Room302.global_position.x - 112.0)
	player.set_walk_bounds(_left_walk_bound(), minf(right_bound, _escape_right_bound()) if floor_number >= 4 else right_bound)
	if has_node("Interactions/Task01Barrier"):
		$Interactions/Task01Barrier.visible = not GameManager.get_world_flags().get("passage_201_unlocked", false)
	if has_node("Interactions/Task02Barrier"):
		$Interactions/Task02Barrier.visible = GameManager.get_world_flags().get("passage_201_unlocked", false) and not GameManager.get_world_flags().get("passage_202_unlocked", false)
	for door: Node2D in _doors:
		if door.door_mode == "STORY":
			door.set_story_state("COMPLETED" if GameManager.get_completed_task_ids().has(door.task_id) else GameManager.task_status if GameManager.current_task_id == door.task_id else "NONE")
	if floor_number == 3 and has_node("Interactions/RescuePoint/TaskHint"):
		$Interactions/RescuePoint/TaskHint.text = "Terese已同行" if GameManager.has_friend else "309 · 登记已批准 · E 开门" if GameManager.get_world_flags().get("registration_309_approved", false) else "309 · 先取得管理批准"
	if floor_number == 2 and is_instance_valid(_door_scheduler): _door_scheduler.sync_tutorial_visuals()
	queue_redraw()


func set_monster_dialogue_room(room_id: String) -> void:
	if floor_number == 2 and is_instance_valid(_door_scheduler): _door_scheduler.set_story_dialogue_room(room_id)


func get_identity_restriction_room() -> String:
	for door: Node2D in _doors:
		if door.monster_type == "CHECKER" and door.door_state == "OPEN" and absf(player.global_position.x-door.global_position.x) <= door.radius:
			return door.room_id
	return ""


func get_identity_change_block_reason(apply_checker_penalty: bool = true) -> String:
	if floor_number >= 4:
		return "ESCAPE_GATE_ZONE" if not get_escape_gate_at_player().is_empty() else ""
	var restricted_room := get_identity_restriction_room()
	if not restricted_room.is_empty():
		var checker: Node = get_node_or_null("DoorRoot/Room" + restricted_room + "/Door")
		if apply_checker_penalty and checker != null and checker.report_blocked_checker_switch():
			return "CHECKER_PENALTY"
		return "CHECKER_RESTRICTION"
	for slot: Node in $StaffRoot.get_children():
		var staff: Node = slot.get_node("Staff")
		if staff.has_method("is_observing_player") and staff.is_observing_player():
			return "NPC_OBSERVATION"
	for door: Node2D in _doors:
		if door.has_method("is_observing_player") and door.is_observing_player():
			return "NPC_OBSERVATION"
	return ""


func get_task_checkpoint_position(task_id: String) -> Dictionary:
	if not GameManager.ENABLED_TASKS.has(task_id) or floor_number != GameManager.get_task_definition(task_id)["offer_floor"] or _doors.is_empty():
		return {}
	var marker: Node2D = get_node_or_null(GameManager.get_task_checkpoint_marker_path(task_id))
	if marker == null: return {}
	var room: Node2D = get_node("DoorRoot/Room" + GameManager.get_task_definition(task_id)["room_id"])
	var destination: Vector2 = marker.global_position
	if destination.x < 64.0 or destination.x > room.global_position.x - 120.0 or not is_equal_approx(destination.y, player.global_position.y):
		return {}
	for door: Node2D in _doors:
		var exclusion_radius: float = door.story_radius if door.door_mode == "STORY" else door.radius
		if absf(destination.x - door.global_position.x) <= exclusion_radius:
			return {}
	return {"position": destination}


func _setup_doors() -> void:
	var scheduler := preload("res://scenes/doors/door_scheduler.gd").new()
	_door_scheduler = scheduler
	scheduler.tutorial_mode = floor_number == 2
	scheduler.player = player
	for slot: Node2D in $DoorRoot.get_children():
		var room := str(slot.get_meta("room_number"))
		if preload("res://scenes/doors/v4_door_catalog.gd").pool(room).is_empty():
			continue
		var door: Node2D = preload("res://scenes/doors/monster_door.tscn").instantiate()
		door.name = "Door"
		preload("res://scenes/doors/v4_door_catalog.gd").configure(door,room)
		if room == "302":
			door.door_mode = "STORY" # Later independent309 task, never a second first tutorial.
			door.task_id = GameManager.TASK_03_ID
			door.monster_type = "HAT"
		# Coordinated production floors; old standalone component adapters keep their API.
		door.managed_cycle = true
		slot.set_meta("monster_type",door.monster_type)
		slot.add_child(door)
		door.set_managed_state("CLOSED")
		door.setup(player)
		if floor_number >= 4:
			door.set_process(false)
			door.set_physics_process(false)
		door._last_managed_x = player.global_position.x
		door.rule_violated.connect(_on_door_violation.bind(door))
		if door.door_mode == "STORY":
			door.story_intercept_requested.connect(_on_story_intercept.bind(door))
			door.task_submit_requested.connect(_on_task_submit.bind(door))
			door.story_progress_requested.connect(_on_story_progress)
		_doors.append(door)
		scheduler.doors.append(door)
		if has_node("Floor2Art"):
			$Floor2Art.bind_door(room,door)
		elif has_node("Floor3Art"):
			$Floor3Art.bind_door(room,door)
		elif has_node("Floor4Art"):
			$Floor4Art.bind_door(room,door)
		elif has_node("Floor5Art"):
			$Floor5Art.bind_door(room,door)
	add_child(scheduler)
	if floor_number >= 4:
		scheduler.set_process(false)
		if floor_number == 5:
			_add_caption($Interactions/EscapeFormPickup, tr("离店单须经本层员工室批准 · E 领取" if has_escape_approval_point() else "E 领取并批准离店单"), -160.0)
	GameManager.monster_encounter_requested.connect(_on_monster_encounter)


func _on_monster_encounter(context: Dictionary) -> void:
	if not _doors.any(func(door: Node2D): return door.room_id == context.room_id):
		return
	for door: Node2D in _doors:
		if door.room_id == context.room_id and door.door_mode == "STORY":
			if floor_number == 2 and door.door_state != "OPEN": return
			# The UI can freeze C before its next physics sample. Preserve approach
			# side synchronously, including a frame that crossed the door centre.
			if not GameManager.get_completed_task_ids().has(door.task_id) and absf(player.global_position.x - door.global_position.x) <= door.story_radius:
				var side := -1.0 if door._last_managed_x <= door.global_position.x else 1.0
				if (player.global_position.x - door.global_position.x) * side < 16.0:
					player.global_position.x = door.global_position.x + side * 16.0
			if door.task_id in [GameManager.TASK_02_ID, GameManager.TASK_03_ID] or GameManager.LATE_TASKS.has(door.task_id):
				_try_offer_followup(door.task_id)
			else:
				GameManager.offer_task(door.task_id)
			return
	if floor_number >= 2 and not context.first_encounter and context.monster_type == "EAR":
		_emit_notice("门开时停下脚步，等待门关闭后再经过。")
		return
	if floor_number >= 2 and not context.first_encounter and context.monster_type == "CHECKER":
		_emit_notice("核验范围内不得换证；先退回门外安全位置准备证件，再重新通过。")
		return
	if floor_number >= 2 and not context.first_encounter and context.monster_type in ["NOSE", "EYE", "HAT"]:
		_emit_notice("%s需要当前%s身份；按Q切换到对应工作证后通过。", [context.room_id, {"NOSE": "保洁", "EYE": "保安", "HAT": "经理"}[context.monster_type]])
		return
	var message := (
		"%s：首次遇见 %s。已登记强制任务请求，等待聊天／任务接入。" if context.first_encounter
		else "%s：未满足 %s 的通行规则。已登记强制任务请求，等待聊天／任务接入。"
	)
	_emit_notice(message, [context.room_id, context.monster_type])


func _try_offer_task_02() -> void:
	_try_offer_followup(GameManager.TASK_02_ID)


func _try_offer_task_03() -> void:
	# Formal302 intercept is independent of C's ordinary door animation phase.
	if floor_number == 3 and GameManager.is_world_input_allowed() and GameManager.can_offer_task(GameManager.TASK_03_ID) and GameManager.get_pending_monster_encounter().is_empty() and absf(player.global_position.x - $DoorRoot/Room302.global_position.x) <= 120.0:
		GameManager.request_monster_encounter("302", "HAT", "STORY_TASK")
	_try_offer_followup(GameManager.TASK_03_ID)


func _try_offer_tutorials() -> void:
	if floor_number != 2 or not GameManager.is_world_input_allowed(): return
	for task_id: String in GameManager.TUTORIAL_TASKS:
		if not GameManager.can_offer_task(task_id): continue
		var room: Node2D = get_node("DoorRoot/Room" + GameManager.get_task_definition(task_id)["room_id"])
		if absf(player.global_position.x - room.global_position.x) > 120.0 or room.get_node("Door").door_state != "OPEN": return
		if GameManager.get_pending_monster_encounter().is_empty():
			GameManager.request_monster_encounter(room.get_node("Door").room_id, room.get_node("Door").monster_type, "STORY_TASK")
		elif task_id != GameManager.TASK_02_ID:
			GameManager.offer_task(task_id)
		return


func _try_offer_followup(task_id: String) -> void:
	if not GameManager.is_world_input_allowed() or not GameManager.can_offer_task(task_id):
		return
	var room_id: String = GameManager.get_task_definition(task_id)["room_id"]
	if GameManager.get_pending_monster_encounter().get("room_id", "") != room_id:
		return
	var room: Node2D = get_node_or_null("DoorRoot/Room" + room_id)
	if room == null or absf(player.global_position.x - room.global_position.x) > 120.0 or (floor_number == 2 and room.get_node("Door").door_state != "OPEN"):
		return
	if task_dialogue_requested.has_connections():
		task_dialogue_requested.emit(task_id)
	else:
		GameManager.offer_task(task_id) # Explicit core adapter; F5 uses real task dialogue.


func _resolve_known_card_encounter() -> void:
	if floor_number < 2 or not GameManager.is_world_input_allowed():
		return
	var context: Dictionary = GameManager.get_pending_monster_encounter()
	if context.is_empty() or context.get("first_encounter", true):
		return
	var required: Dictionary = {"NOSE": "CLEANER", "EYE": "SECURITY", "HAT": "MANAGER"}
	for door: Node2D in _doors:
		if door.room_id != context.room_id: continue
		if door.door_mode == "STORY":
			if door.monster_type == "CHECKER" and absf(player.global_position.x - door.global_position.x) > door.radius:
				GameManager.resolve_monster_encounter(context.room_id)
			continue
		var resolved: bool = required.has(door.monster_type) and required[door.monster_type] == CardManager.active_card
		if door.monster_type == "EAR": resolved = not player.is_moving
		if door.monster_type == "CHECKER": resolved = absf(player.global_position.x - door.global_position.x) > door.radius
		if resolved:
			GameManager.resolve_monster_encounter(context.room_id)
			_emit_notice("%s规则核对通过；大耳门开时保持静止，核验门前不要换证。", [context.room_id])
			return


func _on_story_intercept(task_id: String, _room_id: String, door: Node2D) -> void:
	if not GameManager.is_world_input_allowed():
		return
	if task_id in [GameManager.TASK_02_ID, GameManager.TASK_03_ID] or GameManager.LATE_TASKS.has(task_id):
		_try_offer_followup(task_id)
		return
	GameManager.offer_task(task_id)
	door.set_story_state(GameManager.task_status if GameManager.current_task_id == task_id else "NONE")


func _on_task_submit(task_id: String, door: Node2D) -> void:
	if GameManager.is_world_input_allowed() and absf(player.global_position.x - door.global_position.x) <= door.story_radius:
		_door_scheduler.prepare_delivery(door)
		if not GameManager.submit_task(task_id):
			if GameManager.get_pending_monster_encounter().get("reason", "") == "SWITCHED_NEAR_CHECKER":
				_emit_notice("先退到门外安全区准备证件，再回来交付核验。")
			elif task_id==GameManager.TUTORIAL_04_ID:
				_emit_notice("204交付需完成清理与记录领取，并保留保洁＋保安双证件；无需切换当前身份。")
			else:
				_emit_notice("交付时请切为当前%s身份，并保留本任务所需装备。", [CARD_NAMES.get(GameManager.get_submission_card(task_id), "工作")])
	door.set_story_state(GameManager.task_status if GameManager.current_task_id == task_id else "NONE")


func _on_story_progress(task_id: String) -> void:
	if GameManager.LATE_TASKS.has(task_id):
		_emit_notice(GameManager.get_task_view()["step"])
		return
	if task_id in [GameManager.TUTORIAL_03_ID, GameManager.TUTORIAL_04_ID, GameManager.TUTORIAL_05_ID]:
		_emit_notice("工作完成后返回%s按E交付；未完成时按E询问进度。", [GameManager.get_task_definition(task_id)["room_id"]])
		return
	if task_id == GameManager.TASK_03_ID:
		_emit_notice("沿用已有经理证，装备并切为当前身份，再到员工工作间按E批准309。")
		return
	if task_id == GameManager.TASK_02_ID:
		_emit_notice("包裹已领取，在202按E交付。" if GameManager.task_status == "READY_TO_SUBMIT" else "202任务进行中：取得保安证，切为当前身份，再去保管柜领取包裹。")
		return
	_emit_notice("工作完成后回 201 按 E 交付" if GameManager.task_status == "READY_TO_SUBMIT" else "当前任务进行中，请完成清理后返回")


func _on_door_violation(reason: String, approach_side: int, door: Node2D) -> void:
	GameManager.request_safe_return(door, reason, approach_side)
	if GameManager.game_state == "SAFE_RETURN":
		var guide: Dictionary = GameManager.get_monster_guide(door.monster_type)
		var explanations := {"WRONG_CARD": "当前身份不符", "MOVED_NEAR_EAR": "开门时仍在移动", "SWITCHED_NEAR_CHECKER": "在核验区换证"}
		_emit_notice("已退回本层楼梯。%s：%s。%s", [guide.get("name", ""), explanations.get(reason, reason), guide.get("text", "")])


func get_safe_return_position(door: Node2D, approach_side: int) -> Dictionary:
	if floor_number not in [2, 3, 4, 5] or approach_side not in [-1, 1] or not _doors.has(door):
		return {}
	if not is_ancestor_of(door) or not door.has_method("finish_safe_return"):
		return {}
	# The left stair landing is this floor's memory point, from either approach.
	# Teleporting backwards across intervening doors/route locks is intentional.
	var destination: Vector2 = return_point.global_position
	if destination.x < 64.0 or destination.x > corridor_width - 64.0:
		return {}
	if not is_equal_approx(destination.y, player.global_position.y):
		return {}
	for other: Node2D in _doors:
		var exclusion_radius: float = other.story_radius if other.door_mode == "STORY" else other.radius
		if absf(destination.x - other.global_position.x) <= exclusion_radius:
			return {}
	return {"position": destination}


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_exit_hint()
		_refresh_staff_captions()


func get_stair_interaction_range(upstairs: bool) -> Vector2:
	var artwork_range := upstairs_stair_range if upstairs else downstairs_stair_range
	if artwork_range != Vector2.ZERO:
		return artwork_range
	var stair_x := to_local((exit_point if upstairs else return_point).global_position).x
	var radius := GameManager.STAIR_INTERACTION_RADIUS
	return Vector2(stair_x - radius, stair_x + radius)


func get_stair_interaction_center(upstairs: bool) -> float:
	var interaction_range := get_stair_interaction_range(upstairs)
	return (interaction_range.x + interaction_range.y) * 0.5


func is_player_at_stair(upstairs: bool) -> bool:
	if (upstairs and floor_number == 5) or (not upstairs and floor_number == 1):
		return false
	var player_x := to_local(player.global_position).x
	var interaction_range := get_stair_interaction_range(upstairs)
	return player_x >= interaction_range.x and player_x <= interaction_range.y


func get_escape_gate_at_player() -> String:
	if floor_number < 4: return ""
	var x := player.global_position.x
	for door: Node2D in _doors:
		if absf(x - door.global_position.x) <= ESCAPE_GATE_DISTANCE + 2.0:
			return door.room_id
	return ""


func has_escape_approval_point() -> bool:
	return get_node_or_null("Interactions/EscapeApprovalPoint") is Node2D


func is_at_escape_form_point(approval: bool) -> bool:
	var path := "Interactions/EscapeApprovalPoint" if approval else "Interactions/EscapeFormPickup"
	var point: Node2D = get_node_or_null(path)
	return point != null and player.global_position.distance_to(point.global_position) <= ESCAPE_FORM_RADIUS


func _left_walk_bound() -> float:
	var point: Node2D = get_node_or_null("Interactions/EscapeRoomLeft") if floor_number == 5 else null
	return point.position.x if point != null else 64.0


func _escape_right_bound() -> float:
	var result := corridor_width - 64.0
	for door: Node2D in _doors:
		if not GameManager.escape_room_passed(door.room_id):
			result = minf(result, door.global_position.x - ESCAPE_GATE_DISTANCE)
	return result


func _physics_process(delta: float) -> void:
	if floor_number < 4 or GameManager.current_floor != floor_number: return
	var view: Dictionary = GameManager.escape_view()
	if not view.active: return
	var right_edge := _escape_right_bound()
	for door: Node2D in _doors:
		var visible_resident := absf(player.global_position.x - door.global_position.x) <= ESCAPE_REVEAL_DISTANCE
		door.set_managed_state("OPEN" if visible_resident else "CLOSED")
	player.set_walk_bounds(_left_walk_bound(), right_edge)
	if not GameManager.is_world_input_allowed(): return
	GameManager.check_escape_gate(get_escape_gate_at_player())
	if view.chase:
		GameManager.advance_escape_guard(delta, self)
		_update_escape_guard()
	var pickup := get_node_or_null("Interactions/EscapeFormPickup")
	if pickup != null: pickup.visible = view.form == 0


func _update_escape_guard() -> void:
	if _escape_guard == null:
		_escape_guard = Node2D.new()
		_escape_guard.name = "EscapeGuard"
		_escape_guard.z_index = 2
		var art := preload("res://scenes/character_visual.gd").new()
		art.character_id = "security"
		art.name = "Artwork"
		art.security_running = true
		_escape_guard.add_child(art)
		add_child(_escape_guard)
	var x: float = GameManager.escape_view().guard_x
	_escape_guard.global_position = Vector2(x, player.global_position.y)
	_escape_guard.get_node("Artwork").set_facing(1 if player.global_position.x >= x else -1)


static func validate_escape_position(floor_index: int, x: float, y: float, snapshot: Dictionary) -> bool:
	var scene: PackedScene = load("res://scenes/levels/floor_%d.tscn" % floor_index)
	if scene == null: return false
	var level: Node = scene.instantiate()
	var left: float = level._left_walk_bound()
	var valid: bool = is_equal_approx(y, CORRIDOR_PLAYER_Y) and x >= left and x <= level.corridor_width - 64.0
	valid = valid and snapshot.guard_x >= minf(left, EscapeRun.GUARD_START) and snapshot.guard_x <= level.corridor_width
	for marker: Node2D in level.get_node("DoorRoot").get_children():
		if not snapshot.passed.has(str(marker.get_meta("room_number"))) and x > marker.position.x - ESCAPE_GATE_DISTANCE + 2.0:
			valid = false
			break
	level.free()
	return valid


func _refresh_exit_hint() -> void:
	if floor_number == 5:
		var light := exit_point.get_node_or_null("ExitStatusLight") as ColorRect
		if light == null:
			light = ColorRect.new()
			light.name = "ExitStatusLight"
			light.position = Vector2(-145, -220)
			light.size = Vector2(24, 10)
			light.z_index = 20
			light.mouse_filter = Control.MOUSE_FILTER_IGNORE
			exit_point.add_child(light)
		var form: int = GameManager.escape_view().form
		light.color = Color("62dc8a") if form == 2 else Color("d95151")
		exit_hint.text = tr("EXIT · 按E与Terese一起逃离" if form == 2 else GameManager.get_story_objective())
		exit_hint.visible = GameManager.is_world_input_allowed() and absf(player.global_position.x - exit_point.global_position.x) <= GameManager.STAIR_INTERACTION_RADIUS


func _on_card_stolen(card_id: String) -> void:
	card_acquired.emit(card_id)
	_refresh_staff_captions()
	_emit_notice("获得工作证：%s。已加入收藏，需手动装备。", [CARD_NAMES[card_id]])


func _emit_notice(template: String, arguments: Array[String] = []) -> void:
	# Keep the original notice signal for existing scene and preview consumers.
	notice_requested.emit(template if arguments.is_empty() else template % arguments)
	formatted_notice_requested.emit(template, arguments)


func _refresh_staff_captions() -> void:
	for slot: Node in $StaffRoot.get_children():
		var staff: Node = slot.get_node("Staff")
		var label: Label = slot.get_node("Caption")
		var role_name := tr(CARD_NAMES[staff.card_id])
		label.position.y = -260 if staff.is_task_eligible() and staff.is_reward_available() else -225
		if staff.reward_type == "TASK_ITEM":
			label.position.y = -260
			if staff.get_node("FeedbackLabel").visible:
				label.text = "" # The staff feedback already explains success or cancellation.
			elif not staff.is_reward_available():
				label.text = tr("返回403交付")
			elif staff.is_task_eligible():
				label.text = tr("巡房员工\n背后站定，长按E 0.8秒")
			else:
				label.text = tr("巡房员工\n先在403接任务")
		elif _can_talk_to_manager(staff):
			label.text = "经理 · 按 E 查看去向" if GameManager.has_completed_manager_intro() else "经理 · 按 E 交谈（任意一侧）"
		elif CardManager.has_card(staff.card_id):
			label.text = tr("%s · ID 已取得") % role_name
		elif staff.is_stealing():
			label.text = tr("%s · 偷取中\n请保持不动并按住 E") % role_name
		elif staff.is_player_in_range():
			if not GameManager.is_interaction_allowed(staff.target_id):
				label.text = tr("%s · 先接受对应任务") % role_name
			else:
				label.text = tr("%s · 背后站定\n按住E直到进度完成") % role_name if staff.is_player_behind() else tr("%s · 正面会被发现\n站到背后标记，再按住E") % role_name
		else:
			label.text = tr("%s · 朝%s") % [role_name, tr("右 →") if staff.facing_direction > 0 else tr("左 ←")]


func _add_caption(slot: Node2D, caption: String, top: float) -> void:
	var label := Label.new()
	label.name = "Caption"
	label.z_index = 5
	label.add_theme_color_override("font_outline_color", Color("211c17"))
	label.add_theme_constant_override("outline_size", 4)
	label.position = Vector2(-160, top)
	label.size = Vector2(320, 64)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	label.text = caption
	slot.add_child(label)


func _draw() -> void:
	var wall_colors: Array[Color] = [Color("33464a"), Color("2a3d4d"), Color("3c3549"), Color("30433e"), Color("493c35")]
	draw_rect(Rect2(0, 0, corridor_width, 720), Color("172226"))
	draw_rect(Rect2(0, 180, corridor_width, 380), wall_colors[floor_number - 1])
	for x: int in range(160, int(corridor_width), 160):
		draw_line(Vector2(x, 180), Vector2(x, 560), Color(1, 1, 1, 0.05))
	draw_rect(Rect2(0, 560, corridor_width, 160), Color("111b20"))
	draw_line(Vector2(0, 560), Vector2(corridor_width, 560), Color("b89862"), 3.0)
	for slot: Node2D in $DoorRoot.get_children():
		draw_rect(Rect2(slot.position + Vector2(-65, -150), Vector2(130, 150)), Color("17232b"))
		draw_rect(Rect2(slot.position + Vector2(-65, -150), Vector2(130, 150)), Color("9a927f"), false, 3.0)
	draw_rect(Rect2(exit_point.position + Vector2(-30, -110), Vector2(60, 110)), Color("507e70"))

static var memory_validation_error := ""
static func _memory_validation_reject(reason: String) -> bool:
	memory_validation_error = reason
	push_warning("MEMORY_VALIDATION: " + reason)
	return false

static func _memory_validation_check(valid: bool, reason: String) -> bool:
	return true if valid else _memory_validation_reject(reason)
