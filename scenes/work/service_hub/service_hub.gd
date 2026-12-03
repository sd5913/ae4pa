extends Node2D
## One layout root owns art, task-item layers and projected floor anchors.
## Existing GameManager/CleaningSpot components remain the only task owners.
const ROOT := "res://assets/final/service_hub_final/"
const GROUND := 560.0
const APPROVALS := ["ROOM_SERVICE_203","TRANSIT_REGISTER_205","REGISTER_309","EXIT_REGISTER_5F"]
const ITEM_FOR := {"PARCEL_CABINET_2F":"parcel_202","PATROL_CABINET_204":"patrol_record_204","TRANSIT_PICKUP_205":"transit_form_205","ROOM_SERVICE_203":"approval_file","TRANSIT_REGISTER_205":"approval_file","REGISTER_309":"approval_file","EXIT_REGISTER_5F":"approval_file","HUB_CLEANING_TOOLS":"tool_handles"}
const LABELS := {"PARCEL_CABINET_2F":"202包裹","PATROL_CABINET_204":"204巡房记录","TRANSIT_PICKUP_205":"205待审通行单","ROOM_SERVICE_203":"203晚茶申请审批","TRANSIT_REGISTER_205":"205通行单审批","REGISTER_309":"309入住登记审批","EXIT_REGISTER_5F":"501离店单审批","HUB_CLEANING_TOOLS":"清洁工具"}
const ROLES := {"CLEANER":"保洁","SECURITY":"保安","MANAGER":"经理"}
var layout_root: Node2D
var _layers: Dictionary={}
var _stations: Dictionary={}
var _outlines: Dictionary={}
var _works: Dictionary={}
var _manifest: Dictionary
var _panel: PanelContainer
var _title: Label
var _detail: Label
var _exit_hint: Label
var _receipt: Label
var _pickup_hint: Label
var _feedback_until := 0
var _feedback_id := ""

func _ready() -> void:
	var shade:=Polygon2D.new()
	shade.polygon=PackedVector2Array([Vector2(0,0),Vector2(1280,0),Vector2(1280,720),Vector2(0,720)])
	shade.color=Color("0d101b")
	add_child(shade)
	_manifest=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	layout_root=Node2D.new();layout_root.name="LayoutRoot"
	layout_root.position=Vector2(_manifest.position_world[0],_manifest.position_world[1])
	layout_root.scale=Vector2.ONE*float(_manifest.uniform_scale)
	add_child(layout_root)
	var fixed_root:=Node2D.new();fixed_root.name="FixedEnvironment";layout_root.add_child(fixed_root)
	for fixed_name: String in _manifest.fixed_layers:
		var fixed:=Sprite2D.new();fixed.name=fixed_name;fixed.centered=false
		fixed.texture=load(ROOT+fixed_name+".png");fixed_root.add_child(fixed)
	var items:=Node2D.new();items.name="TaskItems";layout_root.add_child(items)
	for row: Dictionary in _manifest.layers:
		var sprite:=Sprite2D.new();sprite.name=row.name;sprite.centered=false
		sprite.texture=load(ROOT+row.file)
		sprite.position=Vector2(row.position_px[0],row.position_px[1]);items.add_child(sprite)
		_layers[row.name]=sprite
		var line:=preload("res://scenes/work/service_hub/pickup_hint.gd").new();line.name="CurrentTargetOutline"
		var rect:=Rect2(Vector2.ZERO,sprite.texture.get_size()).grow(4)
		line.setup(rect);line.hide();sprite.add_child(line);_outlines[row.name]=line
	var anchors:=Node2D.new();anchors.name="InteractionAnchors";layout_root.add_child(anchors)
	for id: String in _manifest.station_source_centers:
		var anchor:=Marker2D.new();anchor.name=id
		anchor.position=Vector2(float(_manifest.station_source_centers[id])-float(_manifest.get("source_origin_x",0)),(GROUND-layout_root.position.y)/layout_root.scale.y)
		anchors.add_child(anchor);_stations[id]=anchor
	_receipt=Label.new();_receipt.name="ApprovalReceipt"
	_receipt.text=tr("✓ 已批准");_receipt.add_theme_color_override("font_color",Color("badd99"))
	_receipt.add_theme_font_size_override("font_size",22);_receipt.position=Vector2(_manifest.receipt_position_px[0],_manifest.receipt_position_px[1])
	layout_root.add_child(_receipt)
	_make_feedback()
	refresh_visuals()

func bind_work(work: Node2D) -> void:
	var anchor: Marker2D=_stations[work.target_id]
	var remote:=RemoteTransform2D.new();remote.name="WorkBinding"
	remote.update_rotation=false;remote.update_scale=false;anchor.add_child(remote)
	remote.remote_path=remote.get_path_to(work)
	work.global_position=anchor.global_position
	_works[work.target_id]=work

func configure_layout(at: Vector2, zoom: float) -> void:
	# Future architectural changes need only this transform. Interaction anchors
	# keep the same floor line; each prop and its source-space anchor move together.
	layout_root.position=at;layout_root.scale=Vector2.ONE*zoom
	for anchor: Marker2D in _stations.values():anchor.position.y=(GROUND-at.y)/zoom

func get_station_position(id: String) -> Vector2:
	return _stations[id].global_position

func get_item(id: String) -> Sprite2D:
	return _layers[id]

func _make_feedback() -> void:
	_panel=PanelContainer.new();_panel.name="TaskPrompt";_panel.position=Vector2(340,582)
	_panel.custom_minimum_size=Vector2(600,60);_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new();style.bg_color=Color(0.075,0.09,0.09,0.94)
	style.border_color=Color("987948");style.set_border_width_all(1);style.set_corner_radius_all(5)
	style.content_margin_left=12;style.content_margin_right=12;style.content_margin_top=6;style.content_margin_bottom=6
	_panel.add_theme_stylebox_override("panel",style);add_child(_panel)
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",2);_panel.add_child(box)
	_title=Label.new();_title.add_theme_font_size_override("font_size",16);_title.add_theme_color_override("font_color",Color("ead4a3"));box.add_child(_title)
	_detail=Label.new();_detail.add_theme_font_size_override("font_size",16);_detail.add_theme_color_override("font_color",Color("eee6d2"));box.add_child(_detail)
	_exit_hint=Label.new();_exit_hint.name="ExitHint";_exit_hint.text=tr("E 返回走廊")
	_exit_hint.add_theme_font_size_override("font_size",16);add_child(_exit_hint)
	_pickup_hint=Label.new();_pickup_hint.name="PickupKeyHint"
	_pickup_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE;_pickup_hint.z_index=2
	_pickup_hint.add_theme_font_size_override("font_size",16)
	_pickup_hint.add_theme_color_override("font_color",Color("fff0bc"))
	_pickup_hint.add_theme_color_override("font_outline_color",Color("291a10"))
	_pickup_hint.add_theme_constant_override("outline_size",3)
	_pickup_hint.hide();add_child(_pickup_hint)

func _process(_delta: float) -> void:
	if visible:refresh_visuals()

func _has_shared_task() -> bool:
	return GameManager.current_task_id in preload("res://scenes/work/service_hub/service_hub_state.gd").TASKS.values() or not GameManager.get_cleaning_tools_flag().is_empty()

func _primary_target() -> String:
	if GameManager.task_status!="ACTIVE" or not _has_shared_task():return "HUB_EXIT"
	if not GameManager.get_parallel_work_target().is_empty():return GameManager.get_parallel_work_target()
	if not GameManager.get_cleaning_tools_flag().is_empty() and not GameManager.has_cleaning_tools():return "HUB_CLEANING_TOOLS"
	var definition:=GameManager.get_task_definition(GameManager.current_task_id)
	var flags:=GameManager.get_world_flags()
	for step: Dictionary in definition.get("work_steps",[]):
		if not flags.get(step.flag,false):return str(step.target_id)
	return str(definition.get("target_id","HUB_EXIT"))

func _next_step(id: String) -> String:
	if GameManager.current_task_id=="TASK_T04_DUAL_WORK":
		var flags:=GameManager.get_world_flags()
		if not GameManager.has_cleaning_tools():return "切为保洁，在保洁车领取清洁工具。"
		if not flags.get("tutorial_patrol_collected",false):return "切为保安，在墙面资料处领取204巡房记录。"
		return "返回2F的204处清理污渍。" if not flags.get("stain_204_cleaned",false) else "返回2F的204房门按E交付。"
	match id:
		"HUB_CLEANING_TOOLS":return "返回2F走廊，保洁身份长按E清理%s污渍。" % GameManager.get_task_definition(GameManager.current_task_id).get("room_id","")
		"PARCEL_CABINET_2F":return "返回2F的202房门按E交付。"
		"PATROL_CABINET_204":return "返回2F的204房门按E交付。"
		"TRANSIT_PICKUP_205":return "切为经理，在台面文件处按E审批。"
		"ROOM_SERVICE_203":return "返回2F的203房门按E交付。"
		"TRANSIT_REGISTER_205":return "返回2F的205房门按E交付。"
		"REGISTER_309":return "退出工作间，返回3F，直接前往309房门。"
		"EXIT_REGISTER_5F":return "返回5F的501房门按E交付，再前往EXIT。"
	return "从右侧门按E返回走廊，按当前任务继续。"

func show_result(id: String) -> void:
	_feedback_id=id;_feedback_until=Time.get_ticks_msec()+2600
	if id in APPROVALS:
		var stamp: Sprite2D=_layers.stamp
		var origin:=stamp.position
		var tween:=create_tween();tween.tween_property(stamp,"position:y",origin.y+6,0.09)
		tween.tween_property(stamp,"position:y",origin.y,0.14)
	refresh_visuals()

func refresh_visuals() -> void:
	if _layers.is_empty():return
	_pickup_hint.hide()
	var flags:=GameManager.get_world_flags()
	_layers.parcel_202.visible=not flags.get("parcel_collected",false)
	_layers.patrol_record_204.visible=not flags.get("tutorial_patrol_collected",false)
	_layers.transit_form_205.visible=not flags.get("transit_205_collected",false)
	_layers.registration_309.visible=flags.get("registration_309_approved",false)
	_layers.registration_309.modulate=Color.WHITE if flags.get("registration_309_approved",false) else Color(0.85,0.85,0.85)
	var approval_flag: String={"TASK_T03_ROOM_SERVICE":"room_service_203_approved","TASK_T05_TRANSIT":"transit_205_approved","TASK_03_AUTHORIZE":"registration_309_approved","TASK_05_EXIT":"exit_form_approved"}.get(GameManager.current_task_id,"")
	var approved: bool=not approval_flag.is_empty() and flags.get(approval_flag,false)
	_layers.approval_file.visible=not approved
	_receipt.visible=_has_shared_task() and approved
	_layers.tool_handles.visible=not GameManager.has_cleaning_tools()
	_layers.tool_bottle.visible=not GameManager.has_cleaning_tools()
	_layers.tool_mop_handle.visible=not GameManager.has_cleaning_tools()
	_layers.exit_indicator.visible=visible
	_layers.exit_indicator.modulate.a=0.65 if GameManager.is_world_input_allowed() else 0.35
	if not visible:
		_panel.hide();_exit_hint.hide();return
	var primary:=_primary_target()
	for id: String in _outlines:
		_outlines[id].visible=visible and GameManager.is_world_input_allowed() and (ITEM_FOR.get(primary,"")==id or (primary=="HUB_CLEANING_TOOLS" and id in ["tool_mop_handle","tool_bottle"])) and _layers[id].visible
	_panel.visible=visible and GameManager.is_world_input_allowed()
	_exit_hint.position=get_station_position("HUB_EXIT")-global_position+Vector2(-48,-235)
	var player=get_parent().get_node_or_null("Player")
	_exit_hint.visible=visible and is_instance_valid(player) and absf(player.global_position.x-get_station_position("HUB_EXIT").x)<=38
	if _has_shared_task() and Time.get_ticks_msec()<_feedback_until:
		_title.text=tr("已批准：" if _feedback_id in APPROVALS else "已领取：")+tr(LABELS.get(_feedback_id,"清洁工具"))
		_title.modulate=Color("bbdf9f");_detail.text=tr("下一步：")+tr(_next_step(_feedback_id));return
	_title.modulate=Color.WHITE
	if primary in ITEM_FOR and (primary=="HUB_CLEANING_TOOLS" or _works.has(primary)):
		var role: String="CLEANER" if primary=="HUB_CLEANING_TOOLS" else _works[primary].required_card
		_title.text=tr(LABELS[primary])+tr(" · 需要当前%s身份") % tr(ROLES[role])
		if not CardManager.has_card(role):_detail.text=tr("先去1F取得对应工作证，再按I装备。")
		elif not GameManager.has_required_equipment(GameManager.current_task_id):
			var names: Array[String]=[]
			for card: String in GameManager.get_task_definition(GameManager.current_task_id).get("required_cards",[]):names.append(tr(ROLES.get(card,card)))
			_detail.text=tr("按I装备：")+"＋".join(names)
		elif CardManager.active_card!=role:_detail.text=tr("按Q切换当前身份；未装备时按I调整。")
		else:
			var radius:=38.0 if primary=="HUB_CLEANING_TOOLS" else 25.0
			var near: bool=is_instance_valid(player) and absf(player.global_position.x-get_station_position(primary).x)<=radius
			if near:
				_pickup_hint.text=tr("按E拿工具" if primary=="HUB_CLEANING_TOOLS" else "按E审批" if primary in APPROVALS else "按E领取")
				var rect:=Rect2()
				var first:=true
				for item: String in _outlines:
					if not _outlines[item].visible:continue
					var sprite: Sprite2D=_layers[item]
					var item_rect:=Rect2(to_local(sprite.to_global(Vector2.ZERO)),sprite.texture.get_size()*layout_root.scale)
					rect=item_rect if first else rect.merge(item_rect);first=false
				if not first:
					# Tool guidance stays beside the trolley, below the existing ID tutorial.
					_pickup_hint.position=Vector2(rect.end.x+12,rect.end.y+10 if primary=="HUB_CLEANING_TOOLS" else rect.get_center().y-12)
					_pickup_hint.show()
			_detail.text=tr("按E批准。" if primary in APPROVALS else "按E领取。")+tr(_next_step(primary)) if near else tr("靠近金色标记的物品，再按E操作。")
	else:
		_title.text=tr("本次工作已完成" if GameManager.task_status in ["READY_TO_SUBMIT","COMPLETED"] else "员工工作间")
		if not _has_shared_task():_detail.text=tr("当前没有待处理的工作间任务；右侧门按E返回原入口。")
		elif primary in ["STAIN_201","STAIN_204"]:_detail.text=tr("工具已领取，返回走廊，用保洁身份长按E清理污渍。")
		elif GameManager.task_status=="READY_TO_SUBMIT":_detail.text=tr("从右侧门按E返回走廊，再到%s交付。") % GameManager.get_task_definition(GameManager.current_task_id).get("room_id","")
		elif GameManager.current_task_id=="TASK_03_AUTHORIZE" and approved:_detail.text=tr("309已批准，返回走廊，直接前往309。")
		else:_detail.text=tr("按当前任务继续；右侧门按E返回走廊。")


func get_layout_config() -> Dictionary:
	return _manifest.duplicate(true)

func get_interaction_radius(id: String) -> float:
	return 38.0 if id in ["HUB_EXIT","HUB_CLEANING_TOOLS"] else 25.0
