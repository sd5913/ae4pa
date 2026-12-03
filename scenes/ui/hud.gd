extends PanelContainer

signal bag_requested()
signal notebook_requested()
signal pause_requested()
signal task_details_requested()

const CardDisplay = preload("res://scenes/ui/card_display.gd")
const TaskUiText = preload("res://scenes/ui/task_ui_text.gd")
const ACTIVE_SLOT_FRAME := preload("res://assets/final/ui/hotel_interface/card_slot_active.png")
const INACTIVE_SLOT_FRAME := preload("res://assets/final/ui/hotel_interface/card_slot_inactive.png")
const ACTIVE_COLOR := Color(0.97, 0.72, 0.39)

@onready var _floor_value: Label = %FloorValue
@onready var _active_card_value: Label = %ActiveCardValue
@onready var _slot_a_value: Label = %SlotAValue
@onready var _slot_b_value: Label = %SlotBValue
@onready var _slot_art: Array[TextureRect] = [%SlotAArt, %SlotBArt]
@onready var _slot_frames: Array[TextureRect] = [%SlotAFrame, %SlotBFrame]
@onready var _objective: Label = %Objective
@onready var _remaining_time: Label = %RemainingTime
@onready var _task_title: Label = %TaskTitle
@onready var _notice: Label = %Notice
@onready var _notice_key: Label = %NoticeKey
@onready var _active_markers: Array[Label] = [%SlotAActive, %SlotBActive]
var _notice_source: Label
var _last_notice := ""
var _ambient_dialogue := ""
var _refused_message := ""
var _refused_until := 0

var _last_task_display := ""
var _receipt_art: NinePatchRect
var _receipt_feedback: Tween
var _receipt_state := ""
var _clip_picture: Texture2D


func _ready() -> void:
	add_child(preload("res://scenes/ui/stamina_display.gd").new())
	%BagButton.pressed.connect(func() -> void: bag_requested.emit())
	%NotebookButton.pressed.connect(func() -> void: notebook_requested.emit())
	%PauseButton.pressed.connect(func() -> void: pause_requested.emit())
	%TaskButton.pressed.connect(func() -> void: task_details_requested.emit())
	_notice_source = get_node_or_null("../../DeveloperOverlay/Margin/Info/Notice")
	if is_instance_valid(_notice_source):
		_notice_source.hide() # Keep A's source text intact; display it once inside HUD.
	%SwitchHint.text = "%s · %s" % [_action_key("switch_id"), tr("切换工作证")]
	GameManager.state_changed.connect(_refresh_floor.unbind(1))
	# The foundation exposes the floor value before the floor transition signal.
	if GameManager.has_signal(&"floor_changed"):
		GameManager.connect(&"floor_changed", _refresh_floor.unbind(1))
	CardManager.cards_changed.connect(_refresh_cards)
	if GameManager.has_signal("task_updated"):
		GameManager.connect("task_updated", _refresh_task_display)
	if GameManager.has_signal("task_offered"):
		GameManager.connect("task_offered", _refresh_task_display.unbind(1))
	if GameManager.has_signal("task_completed"):
		GameManager.connect("task_completed", _refresh_task_display.unbind(1))
	if GameManager.has_signal("task_failed"):
		GameManager.connect("task_failed", _refresh_task_display.unbind(2))
	visibility_changed.connect(_on_visibility_changed)
	var stack := %NoticeRow.get_parent()
	stack.move_child(stack.get_node("TaskPlate"), 0)
	stack.move_child(%NoticeRow, stack.get_child_count() - 1)
	_arrange_edge_hud()
	GameManager.modal_changed.connect(_sync_story_chrome)
	GameManager.state_changed.connect(_sync_story_chrome.unbind(1))
	_sync_story_chrome()
	_refresh()

func _arrange_edge_hud() -> void:
	_clip_picture=ImageTexture.create_from_image(preload("res://scenes/ui/brass_assets.gd").art(7).get_image())
	# Keep the original unique nodes and signal entry points for A's adapters.
	var right := $Margin/Groups/Right
	right.custom_minimum_size.x = 208
	$Margin/Groups/Left.size_flags_horizontal=Control.SIZE_FILL
	right.size_flags_horizontal=Control.SIZE_FILL
	$Margin/Groups.add_theme_constant_override("separation",12)
	$Margin.add_theme_constant_override("margin_right", 160)
	$Margin/Groups/Right/Readout/FloorColumn.hide()
	var hint: Label = %SwitchHint
	hint.reparent(right)
	var rail := Control.new()
	rail.name = "EdgeActions"
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rail)
	var index := 0
	for id in ["BagButton", "NotebookButton", "PauseButton"]:
		var button: Button = get_node("%" + id)
		var caption := button.text
		button.reparent(rail)
		button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		button.offset_top = 24 + index * 64
		button.offset_bottom = 80 + index * 56
		button.offset_right = -8
		button.set_script(preload("res://scenes/ui/edge_action.gd"))
		button.configure(caption)
		index += 1
	right.get_node("Toolbar").hide()
	%TaskButton.hide()
	_arrange_receipt()
	var feedback:=VBoxContainer.new()
	feedback.name="Feedback"
	feedback.position=Vector2(24,160);feedback.size=Vector2(360,100)
	feedback.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(feedback)
	%NoticeRow.reparent(feedback)
	%InteractionArea.reparent(feedback)
	$Margin/Groups/Right/Readout.add_theme_constant_override("separation",10)
	for slot in [$Margin/Groups/Right/Readout/SlotA, $Margin/Groups/Right/Readout/SlotB]:
		slot.get_node("Letter").hide()
		slot.custom_minimum_size=Vector2(83,112)
		slot.get_node("Image").custom_minimum_size = Vector2(83,112)
		var art: TextureRect = %SlotAArt if slot.name=="SlotA" else %SlotBArt
		art.offset_left=8;art.offset_right=-8;art.offset_top=23;art.offset_bottom=-9
		var frame: TextureRect = %SlotAFrame if slot.name=="SlotA" else %SlotBFrame
		frame.stretch_mode=TextureRect.STRETCH_SCALE
		frame.texture=_clip_picture
		# Material maps straight rail lengths; clip/corners retain their native ratio.
		var material:=ShaderMaterial.new()
		material.shader=preload("res://scenes/ui/credential_frame_fit.gdshader")
		frame.material=material
		slot.get_node("Image").move_child(art,0)
		slot.get_node("Image").move_child(frame,1)
		var marker: Label = %SlotAActive if slot.name=="SlotA" else %SlotBActive
		marker.reparent(slot.get_node("Image"),false)
		marker.text=""
		marker.mouse_filter=Control.MOUSE_FILTER_PASS
		var badge:=TextureRect.new()
		badge.texture=preload("res://scenes/ui/active_credential.svg")
		badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
		marker.add_child(badge)
		badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)



func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _process(_delta: float) -> void:
	if GameManager._floor_host!=null and GameManager._floor_host.get_child_count()>0:
		preload("res://scenes/ui/world_feedback_view.gd").apply(GameManager._floor_host.get_child(0))
	_sync_story_chrome()
	# Read A's authoritative clock for display; this UI does not advance a timer.
	_refresh_task_display()
	if is_instance_valid(_notice_source):
		set_notice(_notice_source.text)
	var interacting := false
	for child in %InteractionArea.get_children():
		interacting = interacting or child.visible
	%InteractionArea.visible = interacting
	%NoticeRow.visible = not interacting and not _notice.text.is_empty()
	%SwitchHint.visible = interacting or _notice_key.text.is_empty()
	var flow:=get_node_or_null("../../MenuLayer/Bag/CarolUIFlow")
	var tutorial_pending: bool=flow!=null and not flow.capture_memory_ui_state().get("tutorial_seen",false)
	%SwitchHint.self_modulate=Color.WHITE if tutorial_pending and CardManager.get_equipped_cards().all(func(id): return id!="NONE") else Color(0.8,0.8,0.8)


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_refresh()


func _refresh() -> void:
	%SwitchHint.text = "%s · %s" % [_action_key("switch_id"), tr("切换工作证")]
	_refresh_floor()
	_refresh_cards()
	_refresh_task_display()


func _refresh_floor() -> void:
	_floor_value.text = "%dF" % GameManager.current_floor


func _refresh_task_display() -> void:
	if not GameManager.has_method("get_task_view"):
		_apply_task_display("任务数据待 A 接口同步", "剩余时间：待 A 接口同步")
		return
	var task_view: Dictionary = GameManager.call("get_task_view")
	var task_name: String = str(task_view.get("name", ""))
	var objective := tr("当前无任务") if task_name.is_empty() else tr("打开任务详情查看目标")
	var late_step := TaskUiText.step_for_view(task_view)
	if not late_step.is_empty():
		objective = late_step
	_apply_task_view(task_view, objective)


func _apply_task_view(view: Dictionary, objective: String) -> void:
	var status := str(view.get("status", "NONE"))
	var title := tr(str(view.get("name", "")))
	if title.is_empty(): title = tr("当前无任务")
	var states := {"NONE":"暂无任务", "AVAILABLE":"待接受", "ACTIVE":"进行中", "READY_TO_SUBMIT":"待交付", "COMPLETED":"已完成", "FAILED":"任务失败"}
	var meta := tr("状态：%s") % tr(states.get(status, status))
	if status in ["ACTIVE", "READY_TO_SUBMIT"]:
		var seconds := maxi(0, ceili(float(view.get("remaining_time", 0))))
		var clock := tr("剩余时间 %02d:%02d") % [seconds / 60, seconds % 60]
		meta = clock if status == "ACTIVE" else meta + " · " + clock
	elif status == "COMPLETED":
		title += " · " + tr("已完成")
		objective = _next_objective(str(view.get("task_id", "")))
	var signature := title+objective+status
	if signature != _receipt_state and is_instance_valid(_receipt_art):
		if is_instance_valid(_receipt_feedback): _receipt_feedback.kill()
		_receipt_art.self_modulate=Color(1.12,1.05,0.84) if status=="COMPLETED" else Color(1.06,1.04,0.96)
		_receipt_feedback=create_tween()
		_receipt_feedback.tween_property(_receipt_art,"self_modulate",Color.WHITE,0.35)
	_receipt_state=signature
	if status=="NONE":
		title=tr("当前目标")
		objective=_idle_objective()
		meta=""
	_remaining_time.visible=status in ["ACTIVE","READY_TO_SUBMIT"]
	if status in ["ACTIVE","READY_TO_SUBMIT"]:
		var seconds:=maxi(0,ceili(float(view.get("remaining_time",0))))
		_remaining_time.tooltip_text=tr("剩余时间 %02d:%02d")%[seconds/60,seconds%60]
		meta=(tr("待交付")+" · " if status=="READY_TO_SUBMIT" else "")+"%02d:%02d"%[seconds/60,seconds%60]
	_task_title.text = title
	_apply_task_display(objective, meta)
	_remaining_time.self_modulate = Color("d7e5cf") if status == "COMPLETED" else Color.WHITE


func _next_objective(completed_id: String) -> String:
	if GameManager.has_friend:
		return tr(GameManager.get_story_objective())
	if completed_id == GameManager.TASK_03_ID: return tr("302授权已完成。直接进入309，寻找Terese。")
	# Read the real catalog and prerequisites. UI never opens or offers a task.
	var catalog: Dictionary = preload("res://scripts/task_definitions.gd").TASKS
	var completed: Array = GameManager.get_completed_task_ids()
	for id: String in catalog:
		var definition: Dictionary = GameManager.get_task_definition(id)
		var prerequisites: Array = definition.get("prerequisites", [])
		if not prerequisites.has(completed_id) or not GameManager.ENABLED_TASKS.has(id) or completed.has(id): continue
		var eligible := true
		for requirement: String in prerequisites:
			if requirement == "HAS_FRIEND": eligible = eligible and GameManager.has_friend
			elif requirement == "MANAGER_INTRO": eligible = eligible and GameManager.has_completed_manager_intro()
			else: eligible = eligible and completed.has(requirement)
		if eligible:
			return tr("下一步：前往 %dF · %s") % [definition["offer_floor"], definition["room_id"]]
	return tr("后续目标待主线接口提供")


func set_ambient_dialogue(message: String) -> void:
	if message == _ambient_dialogue: return
	_ambient_dialogue = message
	_last_notice = ""
	set_notice(_notice_source.text if is_instance_valid(_notice_source) else "")


func set_notice(message: String) -> void:
	if not _ambient_dialogue.is_empty():
		_notice.text = _ambient_dialogue
		_notice.tooltip_text = _ambient_dialogue
		_notice_key.text = ""
		_notice.custom_minimum_size.x = 0.0
		return
	var raw:=message
	for definition_id in GameManager.ENABLED_TASKS:
		if raw==str(GameManager.get_task_definition(definition_id).get("instructions","")):message=""
	message = TaskUiText.notice_for_display(message)
	if message.contains("Someone is watching") or raw.contains("有人正在看着你"):
		if _refused_message!=raw:
			_refused_message=raw;_refused_until=Time.get_ticks_msec()+1500
		_notice.tooltip_text=message
		_notice.text="!" if Time.get_ticks_msec()<_refused_until else "";_notice_key.text="";return
	_refused_message=""
	if message==tr("E 交谈／楼梯／交付；工作处长按 E，Q 切换当前身份。"):message=""
	var view: Dictionary = GameManager.get_task_view()
	var cache_key := message + str(view.get("status")) + str(view.get("step")) + CardManager.active_card
	if cache_key == _last_notice: return
	_last_notice = cache_key
	# Preserve errors and interaction feedback; suppress task broadcasts already in the plate.
	if message.begins_with("到前台找经理") or message.contains("任务进行中") or message.contains("经理交谈完成") or message.begins_with("Task in progress"):
		message = ""
	for broadcast: String in ["到前台找经理，靠近后按 E 交谈", "202任务进行中：取得保安证，切为当前身份，再去保管柜领取包裹。", "当前任务进行中，请完成清理后返回", "任务已接受：回一楼在保安身后取证，Q切保安身份，返回二楼保管柜领取，再回202交付。", "任务已接受：回 1F 取得保洁工作证，再到 2F 扫帚旁清理，最后回 201 交付。"]:
		if message == tr(broadcast): message = ""
	# Preserve A's source, suppress only the duplicate story/target display.
	if message == tr(GameManager.get_story_objective()) or message == _objective.text or message in [tr("到前台找经理"), tr("前往前台与经理交谈")]:
		message = ""
	if str(view.get("status"))=="NONE" and (message.begins_with("Go up the stairs") or message.begins_with("从右端楼梯") or message==tr("经理交谈完成 · 从右端楼梯上 2F，向右找到 201 房门接任务")): message=""
	_notice.tooltip_text = message
	_notice_key.text = ""
	var normal_identity := RegEx.new()
	normal_identity.compile("^(\\d{3})需要当前(保安|保洁|经理)身份[；;]")
	var match_result := normal_identity.search(message)
	if match_result:
		_notice.text = "%s：需要%s身份" % [match_result.get_string(1), match_result.get_string(2)]
		_notice_key.text = "[ %s ] %s" % [_action_key("switch_id"), tr("切换工作证")]
		var definition: Dictionary = GameManager.get_task_definition(str(view.get("task_id", "")))
		if str(view.get("status")) in ["AVAILABLE", "ACTIVE", "READY_TO_SUBMIT"] and str(definition.get("room_id", "")) == match_result.get_string(1):
			_notice.text = _objective.text # A task barrier requires actual work/delivery.
			_notice_key.text = ""
		elif CardManager.active_card == {"保安":"SECURITY", "保洁":"CLEANER", "经理":"MANAGER"}.get(match_result.get_string(2)):
			_notice.text = "" # This exact identity requirement is already satisfied.
			_notice_key.text = ""
	else:
		# Keep full details on hover; preserve the first actual reason/action.
		_notice.text = message.split("；")[0].split(" · ")[0].split("，")[0]
	var text_width: float = _notice.get_theme_font("font").get_string_size(_notice.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _notice.get_theme_font_size("font_size")).x
	_notice.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_notice.custom_minimum_size.x = 0
	_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART


func show_notice(message: String) -> void:
	# Preserve PR51's single, prioritized notice instead of the old fading duplicate.
	set_notice(message)


func _action_key(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	return tr("未绑定")


func _apply_task_display(objective: String, remaining_time: String) -> void:
	var display := objective + "\n" + remaining_time
	if display == _last_task_display:
		return
	_last_task_display = display
	_objective.text = objective
	_remaining_time.text = remaining_time


func _refresh_cards() -> void:
	var active_card: String = CardManager.active_card
	var active_slot: int = CardManager.active_slot
	var equipped: Array[String] = CardManager.get_equipped_cards()
	_active_card_value.text = CardDisplay.name_for(active_card)
	for index: int in range(_slot_art.size()):
		var icon := _slot_art[index]
		icon.texture = CardDisplay.fitted_art_for(equipped[index])
		if icon.texture==null: icon.texture=preload("res://scenes/ui/empty_credential.svg")
		icon.visible = true
		icon.self_modulate=Color(0.65,0.64,0.56,0.65) if equipped[index]=="NONE" else Color.WHITE
		_slot_frames[index].visible=true
		_slot_frames[index].texture = _clip_picture
		_slot_frames[index].self_modulate=Color(1.1,1.05,0.85) if active_card != "NONE" and active_slot==index else Color(0.72,0.72,0.72)
	_slot_a_value.hide()
	_slot_b_value.hide()

	for index in range(2):
		_active_markers[index].tooltip_text=tr("生效")
		_active_markers[index].visible = active_card != "NONE" and active_slot == index


func _set_slot(label: Label, card_id: String, is_active: bool) -> void:
	var names := {"CLEANER":"保洁", "SECURITY":"保安", "MANAGER":"经理", "NONE":"空槽"}
	label.text = ("Empty slot" if TranslationServer.get_locale().begins_with("en") else "空槽") if card_id=="NONE" else tr(names.get(card_id, CardDisplay.name_for(card_id)))
	label.self_modulate = ACTIVE_COLOR if is_active else Color.WHITE

# Remove transparent canvas padding; KEEP_ASPECT_CENTERED still preserves the visible frame.
var _frame_crops: Dictionary = {}
func _trim_frame(source: Texture2D) -> Texture2D:
	if not _frame_crops.has(source):
		var cropped := AtlasTexture.new()
		cropped.atlas = source
		var image := source.get_image()
		var low := image.get_size()
		var high := Vector2i.ZERO
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x,y).a >= 0.2:
					low = Vector2i(mini(low.x,x),mini(low.y,y))
					high = Vector2i(maxi(high.x,x),maxi(high.y,y))
		cropped.region = Rect2(Rect2i(low,high-low+Vector2i.ONE).grow(1).intersection(Rect2i(Vector2i.ZERO,image.get_size())))
		_frame_crops[source] = cropped
	return _frame_crops[source]

func _sync_story_chrome() -> void:
	if not is_inside_tree(): return
	var story := preload("res://scenes/ui/story_chrome_guard.gd").active(get_tree())
	for path: String in ["Margin", "EdgeActions", "Feedback"]:
		var chrome := get_node_or_null(path) as Control
		if chrome == null: continue
		if story:
			var focused := get_viewport().gui_get_focus_owner()
			if focused != null and (focused == chrome or chrome.is_ancestor_of(focused)): focused.release_focus()
		chrome.visible = not story

func _arrange_receipt() -> void:
	var plate: PanelContainer=$Margin/Groups/Left/Stack/TaskPlate
	var style:=StyleBoxEmpty.new()
	style.content_margin_left=16;style.content_margin_right=16
	style.content_margin_top=32;style.content_margin_bottom=14
	plate.add_theme_stylebox_override("panel",style)
	plate.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	_receipt_art=NinePatchRect.new()
	_receipt_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var compact:=AtlasTexture.new()
	compact.atlas=preload("res://scenes/ui/brass_assets.gd").art(6)
	compact.region=Rect2(0,0,2083,668)
	var paper:=compact.get_image()
	paper.resize(380,122,Image.INTERPOLATE_LANCZOS)
	_receipt_art.texture=ImageTexture.create_from_image(paper)
	_receipt_art.patch_margin_left=16;_receipt_art.patch_margin_right=16
	# Preserve the clip AND paper top edge; stretching through that edge moves it
	# down into the fixed title padding when a long objective increases height.
	_receipt_art.patch_margin_top=32;_receipt_art.patch_margin_bottom=16
	_receipt_art.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var art_layer:=Node2D.new()
	art_layer.show_behind_parent=true
	plate.add_child(art_layer)
	art_layer.add_child(_receipt_art)
	_remaining_time.reparent(plate.get_node("TaskReadout/Header"))
	_remaining_time.size_flags_horizontal=Control.SIZE_SHRINK_END
	plate.get_node("TaskReadout").add_theme_constant_override("separation",4)
	_remaining_time.add_theme_font_size_override("font_size",14)
	for label in [_task_title,_objective,_remaining_time]:
		label.add_theme_color_override("font_color",Color("443828"))
		label.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	var click:=Button.new()
	click.name="ReceiptDetails"
	click.tooltip_text=tr("任务详情")
	for state in ["normal","hover","pressed","disabled"]: click.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var hit_layer:=Node2D.new()
	plate.add_child(hit_layer)
	hit_layer.add_child(click)
	var fit_children:=func():
		_receipt_art.size=plate.size
		var h:=plate.size.y
		for i in 2:
			var frame: TextureRect=_slot_frames[i]
			var art: TextureRect=_slot_art[i]
			# Alpha-measured body edges, excluding the protruding brass clips.
			var paper_top:=122.0*100.0/668.0
			var body_h:=h-paper_top
			var card_ratio:=501.0/692.0
			var outer_w:=body_h*card_ratio/(690.0/853.0+245.0/853.0*card_ratio)
			var ratio:=outer_w/853.0
			var image: Control=frame.get_parent()
			image.custom_minimum_size=Vector2(outer_w,h)
			image.get_parent().custom_minimum_size=Vector2(outer_w,h)
			frame.offset_top=paper_top-130.0*ratio;frame.offset_bottom=0
			if frame.material!=null:frame.material.set_shader_parameter("target_height",h-frame.offset_top)
			if frame.material!=null:frame.material.set_shader_parameter("target_width",outer_w)
			art.offset_left=82.0*ratio;art.offset_right=-81.0*ratio
			art.offset_top=paper_top+129.0*ratio;art.offset_bottom=-116.0*ratio
			_active_markers[i].position=Vector2(outer_w-19,paper_top+5)
			_active_markers[i].size=Vector2(14,14)
		click.size=plate.size
	plate.resized.connect(fit_children)
	fit_children.call_deferred()
	click.pressed.connect(func(): task_details_requested.emit())
	var fit := func():
		var width:=minf(360,get_viewport_rect().size.x-400)
		plate.custom_minimum_size=Vector2(width,maxf(112,width*668.0/2083.0))
	fit.call()
	get_viewport().size_changed.connect(fit)

func _idle_objective() -> String:
	if not GameManager.has_completed_manager_intro():return tr("与前台经理交谈")
	var completed: Array=GameManager.get_completed_task_ids()
	if GameManager.has_friend:return tr(GameManager.get_story_objective())
	if completed.has(GameManager.TASK_03_ID):return tr("进入 309 寻找 Terese")
	for id: String in GameManager.ENABLED_TASKS:
		if completed.has(id):continue
		var definition: Dictionary=GameManager.get_task_definition(id)
		var eligible:=true
		for prerequisite: String in definition.get("prerequisites",[]):
			if prerequisite=="HAS_FRIEND":eligible=eligible and GameManager.has_friend
			elif prerequisite=="MANAGER_INTRO":eligible=eligible and GameManager.has_completed_manager_intro()
			else:eligible=eligible and completed.has(prerequisite)
		if eligible:return tr("前往 %d 楼 %s 房间接任务") % [definition.offer_floor,definition.room_id]
	return tr("查看任务详情，确认下一步")
