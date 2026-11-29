extends "res://scenes/levels/floor.gd"
## Shared floor-configured assembly adapter. One player, E dispatcher, task owner and card owner.
const Hub = preload("res://scenes/work/service_hub/service_hub_state.gd")
var _environment: Node2D
var _corridor_visibility: Dictionary={}
var _hub: Node2D
var _inside_hub := false
var _transitioning := false
var _return_position := Vector2.ZERO
var _return_facing := 1
var _curtain: ColorRect
var _entry_hint: Label
var _tools_hint: Label
var _tools_status: Label
const TOOLS_X := 805.0

func _ready() -> void:
	super._ready()
	_hub=preload("res://scenes/work/service_hub/service_hub.tscn").instantiate()
	add_child(_hub)
	_ensure_shared_work_components()
	for work: CleaningSpot in _works:
		if work.target_id in ["STAIN_201", "STAIN_204"]:work.requires_cleaning_tools=true
		if not Hub.TARGET_ANCHORS.has(work.target_id):continue
		_hub.bind_work(work)
		var shape: CollisionShape2D=work.get_node("WorkArea/CollisionShape2D")
		shape.shape=shape.shape.duplicate()
		shape.shape.size=Vector2(50,70)
		# Preserve component, ID, Area and events; use only the frozen shared visual.
		for child in work.get_children():
			if child is CanvasItem:child.hide()
			if child.name=="TaskItemVisual":child.process_mode=Node.PROCESS_MODE_DISABLED
		work.get_node("Hint").position=Vector2(-105,-205)
		work.get_node("Hint").size=Vector2(210,32)
	_environment=get_node(Hub.FLOORS[floor_number].art)
	for path: String in Hub.FLOORS[floor_number].remove:
		var old_asset:=_environment.get_node_or_null(path)
		if old_asset is CanvasItem:old_asset.hide()
	for child in $Interactions.get_children():
		if child is CanvasItem and not child is CleaningSpot:_corridor_visibility[child]=child.visible
	_make_tools_feedback()
	_make_entry()
	_refresh_component_eligibility()
	_apply_task_route()
	player.get_node("Camera2D").limit_left=0
	player.get_node("Camera2D").reset_smoothing()

func _make_tools_feedback() -> void:
	_tools_hint=Label.new()
	_tools_hint.name="CleaningToolsHint"
	_tools_hint.position=Vector2(TOOLS_X-110,355)
	_tools_hint.size=Vector2(220,40)
	_tools_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_tools_hint.add_theme_font_size_override("font_size",16)
	_hub.add_child(_tools_hint)
	_tools_hint.hide()
	var layer:=CanvasLayer.new()
	layer.layer=18
	add_child(layer)
	_tools_status=Label.new()
	_tools_status.name="CleaningToolsStatus"
	_tools_status.position=Vector2(24,654)
	_tools_status.add_theme_font_size_override("font_size",16)
	_tools_status.add_theme_color_override("font_color",Color("efe1b0"))
	layer.add_child(_tools_status)

func can_collect_cleaning_tools() -> bool:
	return _inside_hub and not _transitioning and not player.is_moving and absf(player.global_position.x-_hub.get_station_position("HUB_CLEANING_TOOLS").x)<=38 and CardManager.active_card=="CLEANER"

func _refresh_tools_feedback() -> void:
	if not is_instance_valid(_tools_status):return
	var relevant:=not GameManager.get_cleaning_tools_flag().is_empty() and GameManager.task_status in ["ACTIVE","READY_TO_SUBMIT"]
	_tools_status.visible=relevant and GameManager.game_state=="PLAYING"
	_tools_status.text=tr("清洁工具：已领取") if GameManager.has_cleaning_tools() else tr("清洁工具：未领取 · 前往员工工作间保洁车")
	_tools_hint.visible=false # Shared room owns the single context prompt.
	_tools_hint.text=tr("E 领取清洁工具") if CardManager.active_card=="CLEANER" else tr("请切为保洁身份领取工具")

func _work_interaction_notice(work: CleaningSpot) -> Dictionary:
	if work.requires_cleaning_tools and work.is_task_active() and not GameManager.has_cleaning_tools():
		return {"template":"请先到楼梯选择员工工作间，在保洁车旁按E领取清洁工具。", "arguments":[] as Array[String]}
	return super._work_interaction_notice(work)

func _make_entry() -> void:
	var annex:=Node2D.new()
	annex.name="ServiceHubEntrance"
	add_child(annex)
	if floor_number==2:_make_stair_preview(annex)
	_entry_hint=Label.new()
	_entry_hint.position=Vector2(Hub.ENTRY_X-90,580)
	_entry_hint.size=Vector2(260,40)
	_entry_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_entry_hint.add_theme_font_size_override("font_size",18)
	_entry_hint.text=tr("E 楼层 / 员工工作间")
	annex.add_child(_entry_hint)
	var layer:=CanvasLayer.new()
	layer.layer=12 # Cover the world while HUD remains stable above it.
	add_child(layer)
	_curtain=ColorRect.new()
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.color=Color(0,0,0,0)
	_curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(_curtain)

func _make_stair_preview(annex: Node2D) -> void:
	var back:=Sprite2D.new()
	back.centered=false
	back.texture=load("res://assets/final/entry_test/architecture.png")
	back.position=Vector2(135,191)
	back.scale=Vector2.ONE/3
	annex.add_child(back)
	var front:=Sprite2D.new()
	front.centered=false
	front.texture=load("res://assets/final/entry_test/front_rail.png")
	front.position=back.position
	front.scale=back.scale
	front.z_index=-1
	front.hide()
	annex.add_child(front)

func is_in_service_hub() -> bool:
	return _inside_hub

func is_work_location_allowed(target_id: String) -> bool:
	return _inside_hub if Hub.TARGET_ANCHORS.has(target_id) else not _inside_hub

func _process(delta: float) -> void:
	if not _inside_hub:
		if not _transitioning:super._process(delta)
		# A single proximity hint replaces overlapping corridor labels.
		return_hint.hide()
		if floor_number<5:exit_hint.hide()
		_entry_hint.visible=not _transitioning and GameManager.is_world_input_allowed() and is_at_service_stair()
		if _entry_hint.visible:
			var up:=super.is_player_at_stair(true)
			_entry_hint.position=Vector2(get_stair_interaction_center(up)-130,580)
		return
	_refresh_component_eligibility()
	if is_instance_valid(_held_work) and (not GameManager.is_world_input_allowed() or player.is_moving or not _held_work.can_interact()):_cancel_held_interaction()

func _physics_process(delta: float) -> void:
	if not _inside_hub and not _transitioning:
		super._physics_process(delta)


func get_escape_gate_at_player() -> String:
	if _inside_hub or _transitioning:
		return ""
	return super.get_escape_gate_at_player()


func _choose_interaction_target() -> Dictionary:
	if _transitioning:return {}
	if not _inside_hub:
		var corridor := super._choose_interaction_target()
		if corridor.is_empty() and floor_number >= 4 and super.is_player_at_stair(false) and can_enter_service_hub():
			return {"id": "HUB_ENTRY", "kind": "HUB_ENTRY"}
		return corridor
	if absf(player.global_position.x-_hub.get_station_position("HUB_CLEANING_TOOLS").x)<=38 and not GameManager.get_cleaning_tools_flag().is_empty() and GameManager.task_status=="ACTIVE" and not GameManager.has_cleaning_tools():
		return {"id":"HUB_CLEANING_TOOLS","kind":"TOOLS"}
	if absf(player.global_position.x-_hub.get_station_position("HUB_EXIT").x)<=38:return {"id":"HUB_RETURN_%dF" % floor_number,"kind":"HUB_EXIT"}
	var best: Dictionary={}
	for work: CleaningSpot in _works:
		if not Hub.TARGET_ANCHORS.has(work.target_id) or not work.visible or work.is_completed():continue
		var distance:=absf(player.global_position.x-work.global_position.x)
		if distance<=_hub.get_interaction_radius(work.target_id) and (best.is_empty() or distance<best.distance):best={"id":work.target_id,"kind":"WORK","node":work,"distance":distance}
	# A blocked nearest point must not fall through to a neighboring active item.
	if not best.is_empty() and not GameManager.is_interaction_allowed(best.id):return {}
	return best

func _input(event: InputEvent) -> void:
	if _transitioning and event.is_pressed() and (event.is_action("interact") or event.is_action("switch_id") or event.is_action("open_bag")):
		get_viewport().set_input_as_handled()
		return
	super._input(event)

func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		if event.is_action("interact"):get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not event.is_echo() and not _needs_e_release and GameManager.is_world_input_allowed():
		var target:=_choose_interaction_target()
		if target.get("kind", "") == "HUB_ENTRY":
			get_viewport().set_input_as_handled()
			_needs_e_release = true
			change_service_area(true)
			return
		if target.get("kind","")=="TOOLS":
			get_viewport().set_input_as_handled()
			_needs_e_release=true
			if GameManager.collect_cleaning_tools():
				_hub.show_result("HUB_CLEANING_TOOLS")
				_emit_notice("已领取清洁工具。"+_hub._next_step("HUB_CLEANING_TOOLS"))
			else:
				_emit_notice("请先停下，切为当前保洁身份后领取清洁工具。")
			return
		if target.get("kind","")=="HUB_EXIT":
			get_viewport().set_input_as_handled()
			_needs_e_release=true
			change_service_area(false)
			return
	super._unhandled_input(event)

func has_equipped_staff_card() -> bool:
	for card in CardManager.get_equipped_cards():
		if card in ["CLEANER","SECURITY","MANAGER"]:return true
	return false

func is_at_service_stair() -> bool:
	return not _inside_hub and (super.is_player_at_stair(false) or super.is_player_at_stair(true))

func can_enter_service_hub() -> bool:
	return has_equipped_staff_card() and is_at_service_stair() and not _transitioning and GameManager.is_world_input_allowed() and GameManager.get_pending_monster_encounter().is_empty()

func change_service_area(enter: bool) -> bool:
	if _transitioning or enter==_inside_hub or (enter and not can_enter_service_hub()) or not GameManager.is_world_input_allowed():return false
	_transitioning=true
	_cancel_held_interaction()
	player.set_movement_locked(true)
	var tween:=create_tween()
	tween.tween_property(_curtain,"color:a",1.0,0.16)
	await tween.finished
	if not is_inside_tree():return false
	if GameManager.game_state!="PLAYING":
		_curtain.color.a=0
		_transitioning=false
		return false
	if enter:
		_return_position=player.global_position
		_return_facing=player.facing_direction
	_set_service_area(enter)
	player.global_position=Hub.SPAWN if enter else _return_position
	player.facing_direction=-1 if enter else _return_facing
	player.visual.scale.x=player.facing_direction
	player.get_node("Camera2D").reset_smoothing()
	_sync_service_companion()
	for door: Node in _doors:door._last_managed_x=player.global_position.x
	tween=create_tween()
	tween.tween_property(_curtain,"color:a",0.0,0.16)
	await tween.finished
	_transitioning=false
	_needs_e_release=Input.is_action_pressed("interact")
	player.set_movement_locked(not GameManager.is_world_input_allowed())
	GameManager.memory_stable_point.emit("SERVICE_AREA_CHANGED")
	return true

func _set_service_area(inside: bool) -> void:
	_inside_hub=inside
	_environment.visible=not inside
	$StaffRoot.visible=not inside
	$StaffRoot.process_mode=Node.PROCESS_MODE_DISABLED if inside else Node.PROCESS_MODE_INHERIT
	for child: CanvasItem in _corridor_visibility:
		child.visible=false if inside else _corridor_visibility[child]
	$DoorRoot.visible=not inside
	if is_instance_valid(_escape_guard): _escape_guard.visible = not inside
	$ServiceHubEntrance.visible=not inside
	$DoorRoot.process_mode=Node.PROCESS_MODE_DISABLED if inside else Node.PROCESS_MODE_INHERIT
	_door_scheduler.process_mode=Node.PROCESS_MODE_DISABLED if inside else Node.PROCESS_MODE_INHERIT
	_hub.visible=inside
	player.z_index=10 if inside else 1
	call_deferred("_sync_service_companion")
	var camera: Camera2D=player.get_node("Camera2D")
	camera.limit_left=0
	camera.limit_right=1280 if inside else int(corridor_width)
	_apply_task_route()
	_refresh_component_eligibility()
	for door: Node in _doors:
		if inside and CardManager.identity_changed.is_connected(door._on_identity_changed):CardManager.identity_changed.disconnect(door._on_identity_changed)
		elif not inside:door._connect_identity_signal()
		door._last_managed_x=player.global_position.x

func _refresh_component_eligibility() -> void:
	super._refresh_component_eligibility()
	for work: CleaningSpot in _works:
		if Hub.TARGET_ANCHORS.has(work.target_id):
			work.visible=_inside_hub and Hub.TASKS[work.target_id]==GameManager.current_task_id
			if not _inside_hub:work.set_task_active(false)
			var area: Area2D=work.get_node("WorkArea")
			var enabled:=_inside_hub and work.visible and GameManager.is_interaction_allowed(work.target_id) and not work.is_completed()
			if area.monitoring!=enabled:area.set_deferred("monitoring",enabled)
			for child in work.get_children():
				if child is CanvasItem:child.hide()
		else:
			if _inside_hub:
				work.hide()
				work.set_task_active(false)
	if is_instance_valid(_hub):_hub.refresh_visuals()
	_refresh_tools_feedback()

func _apply_task_route() -> void:
	var before: Vector2=player.global_position
	super._apply_task_route()
	if _inside_hub:
		player.set_walk_bounds(Hub.LEFT,Hub.RIGHT)
		player.global_position=before
	else:
		player.set_walk_bounds(Hub.CORRIDOR_LEFT,player._right_bound)
		if before.x<64:player.global_position=before

func _resolve_known_card_encounter() -> void:
	if not _inside_hub:super._resolve_known_card_encounter()

func get_identity_restriction_room() -> String:
	return "" if _inside_hub else super.get_identity_restriction_room()

func get_identity_change_block_reason(apply_checker_penalty: bool = true) -> String:
	return "" if _inside_hub else super.get_identity_change_block_reason(apply_checker_penalty)

func is_player_at_stair(upstairs: bool) -> bool:
	return not _inside_hub and not _transitioning and super.is_player_at_stair(upstairs)

func can_capture_memory_state() -> bool:
	return not _transitioning and super.can_capture_memory_state()

func capture_memory_state() -> Dictionary:
	var value:=super.capture_memory_state()
	if _inside_hub:
		value["version"]=2
		value["area_context"]={"zone":"SERVICE_HUB","return_position":[_return_position.x,_return_position.y],"return_facing":_return_facing}
	return value

func restore_memory_state(value: Dictionary) -> bool:
	if not super.restore_memory_state(value):return false
	if value.has("area_context"):
		_return_position=Vector2(value.area_context.return_position[0],value.area_context.return_position[1])
		_return_facing=value.area_context.return_facing
		_set_service_area(true)
	return true

func _notification(what: int) -> void:
	super._notification(what)
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(_entry_hint):_entry_hint.text=tr("E 楼层 / 员工工作间")

func _on_work_requested(target_id: String, source: CleaningSpot) -> void:
	super._on_work_requested(target_id,source)
	if is_instance_valid(_hub) and source.is_completed() and GameManager.get_world_flags().get(GameManager.get_work_flag(target_id),false):
		_hub.show_result(target_id)


func get_staff_companion_wait_position() -> Vector2:
	return Vector2(clampf(_return_position.x-72.0,64.0,corridor_width-64.0),560.0)

func _sync_service_companion() -> void:
	var companion:=get_node_or_null("Persica")
	if companion is Node2D and companion.has_method("set_waiting_for_staff"):
		companion.set_waiting_for_staff(_inside_hub,get_staff_companion_wait_position())


func is_shared_work_target(target_id: String) -> bool:
	return Hub.WORK_SCENES.has(target_id)

func _ensure_shared_work_components() -> void:
	# Reuse original components/paths where present; create missing logical points only.
	for target_id: String in Hub.WORK_SCENES:
		var found:=false
		for work: CleaningSpot in _works:
			if work.target_id==target_id:found=true;break
		if found:continue
		var work: CleaningSpot=load("res://scenes/work/"+Hub.WORK_SCENES[target_id]+".tscn").instantiate()
		$Interactions.add_child(work)
		_works.append(work)
		work.setup(player)
		work.work_requested.connect(_on_work_requested.bind(work))
