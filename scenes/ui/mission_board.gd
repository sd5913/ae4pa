extends Control

const TaskUiText = preload("res://scenes/ui/task_ui_text.gd")
const MODAL_ID := "mission_board"

signal task_accepted(task_id: String)
signal floor_selected(floor_number: int)
signal retry_requested()

var _task_id := ""
var _accept_button: Button
var _retry_button: Button
var _floor_buttons: Array[Button] = []
var _status: Label
var _hint: Label
var _title: Label
var _panel: PanelContainer
var _close_button: Button
var _steps := VBoxContainer.new()
var _details_mode := false
var _details_signature := 0


func _ready() -> void:
	visibility_changed.connect(_sync_modal_state)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.035, 0.055, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	_panel = panel
	panel.custom_minimum_size = Vector2(_panel_width(), 0)
	panel.theme = preload("res://scenes/ui/staff_ui_theme.tres")
	var safe:=panel.theme.get_stylebox("panel","PanelContainer").duplicate()
	safe.content_margin_left=56;safe.content_margin_right=56;safe.content_margin_top=44;safe.content_margin_bottom=48
	panel.add_theme_stylebox_override("panel",safe)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var title := Label.new()
	_title = title
	title.text = "201  /  本次任务"
	title.add_theme_font_size_override("font_size", 26)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	_status = Label.new()
	_status.text = ""
	_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_status)
	_hint = Label.new()
	_hint.text = "任务状态与可选楼层由 GameManager 提供。"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_hint)
	_hint.hide()
	_steps.add_theme_constant_override("separation",6)
	content.add_child(_steps)
	var floors := HBoxContainer.new()
	floors.add_theme_constant_override("separation", 8)
	content.add_child(floors)
	for floor_number in range(1, 6):
		var button := Button.new()
		button.text = "%dF" % floor_number
		button.disabled = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_floor.bind(floor_number))
		floors.add_child(button)
		_floor_buttons.append(button)
	_accept_button = Button.new()
	_accept_button.text = "接受任务"
	_accept_button.theme_type_variation=&"PrimaryButton"
	_accept_button.custom_minimum_size.y=44
	_accept_button.disabled = true
	content.add_child(_accept_button)
	_accept_button.pressed.connect(_accept_task)
	_retry_button = Button.new()
	_retry_button.text = "重新挑战本任务"
	_retry_button.visible = false
	_retry_button.disabled = true
	_retry_button.tooltip_text = "检查点恢复接口尚未提供"
	content.add_child(_retry_button)
	_retry_button.pressed.connect(_on_retry_pressed)
	var close_button := Button.new()
	_close_button=close_button
	close_button.text = "关闭"
	content.add_child(close_button)
	close_button.pressed.connect(hide)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	if GameManager.has_signal("task_updated"):
		GameManager.connect("task_updated", refresh_from_game_manager)
	if GameManager.has_signal("task_offered"):
		GameManager.connect("task_offered", refresh_from_game_manager.unbind(1))
	if GameManager.has_signal("task_completed"):
		GameManager.connect("task_completed", refresh_from_game_manager.unbind(1))
	if GameManager.has_signal("task_failed"):
		GameManager.connect("task_failed", _on_task_failed)
	if GameManager.has_signal("floor_changed"):
		GameManager.connect("floor_changed", refresh_from_game_manager.unbind(1))
	refresh_from_game_manager()
	_sync_modal_state()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh_from_game_manager()
		if visible:configure_task_details("")


func _sync_modal_state() -> void:
	if GameManager.has_method("set_modal_open"):
		GameManager.call("set_modal_open", MODAL_ID, visible)


func open_board() -> void:
	_details_mode = false
	_steps.hide()
	_hint.show()
	refresh_from_game_manager()
	show()
	_accept_button.grab_focus()


func open_task_details() -> void:
	refresh_from_game_manager()
	configure_task_details("")
	show()
	if not _accept_button.disabled:
		_accept_button.grab_focus()


func configure_task_details(_details: String, _title_text: String = "") -> void:
	_details_mode = true
	var view: Dictionary=GameManager.get_task_view()
	var definition: Dictionary=GameManager.get_task_definition(str(view.get("task_id","")))
	present_task(view,definition)

func present_task(view: Dictionary, definition: Dictionary) -> void:
	_steps.show()
	_hint.hide()
	# Clock updates must not rebuild the same rows or restore the legacy summary.
	var signature := hash([TranslationServer.get_locale(), view.get("status"), view.get("time_limit"), definition])
	_title.text="%s · %s"%[str(definition.get("room_id","")),tr(str(definition.get("name","")))]
	var names: Dictionary={"AVAILABLE":"可接受","ACTIVE":"进行中","READY_TO_SUBMIT":"待交付","COMPLETED":"已完成","FAILED":"失败","NONE":"暂无任务"}
	var cards: Array=[]
	for id in definition.get("required_cards",[]):cards.append(tr(preload("res://scenes/ui/card_display.gd").name_for(id)))
	_status.text=tr("状态：%s\n位置：%s\n所需工作证：%s\n接取后时限：%d 秒")%[tr(names.get(str(view.get("status","NONE")),"暂无任务")),str(definition.get("location",""))," / ".join(cards) if not cards.is_empty() else tr("无需特定身份"),int(view.get("time_limit",0))]
	var instructions:=tr(str(definition.get("instructions","")))
	var steps:=instructions.replace("；","。\n").split("→")
	var lines: PackedStringArray=[]
	for i in steps.size():lines.append("%d. %s"%[i+1,steps[i].strip_edges()])
	_hint.text="\n".join(lines)
	if signature != _details_signature:
		_details_signature = signature
		for child in _steps.get_children():_steps.remove_child(child);child.queue_free()
		for i in steps.size():
			var row:=HBoxContainer.new();row.add_theme_constant_override("separation",8)
			var number:=Label.new();number.text="%d."%(i+1);number.custom_minimum_size.x=22
			var body:=Label.new();body.text=steps[i].strip_edges();body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			row.add_child(number);row.add_child(body);_steps.add_child(row)
	_retry_button.hide()
	for button in _floor_buttons:button.hide()
	_accept_button.disabled=str(view.get("status"))!="AVAILABLE"
	_close_button.text=tr("关闭")
	preload("res://scenes/ui/ui_focus_cycle.gd").bind([_accept_button,_close_button])


func refresh_from_game_manager(_unused: Variant = null) -> void:
	if not GameManager.has_method("get_task_view") or not GameManager.has_method("get_available_floors"):
		_task_id = ""
		_status.text = "任务／楼层接口待 A 同步"
		_accept_button.disabled = true
		for button: Button in _floor_buttons:
			button.disabled = true
			button.text = button.text.left(2)
		return
	var task_view: Dictionary = GameManager.call("get_task_view")
	_task_id = str(task_view.get("task_id", ""))
	if _details_mode:
		present_task(task_view, GameManager.get_task_definition(_task_id))
		return
	var available_floors: Array = GameManager.call("get_available_floors")
	var task_status: String = str(task_view.get("status", ""))
	var task_name: String = str(task_view.get("name", ""))
	var location: String = str(task_view.get("location", ""))
	_status.text = _format_task_view(task_status, task_name, location)
	_accept_button.disabled = task_status != "AVAILABLE" or _task_id.is_empty()
	for index in _floor_buttons.size():
		var floor_number := index + 1
		var button := _floor_buttons[index]
		button.disabled = not available_floors.has(floor_number)
		button.text = "%dF%s" % [floor_number, tr(" · 可前往") if not button.disabled else ""]
	var remaining: float = float(task_view.get("remaining_time", 0.0))
	var target_id: String = str(task_view.get("target_id", ""))
	var step: String = TaskUiText.step_for_view(task_view)
	if step.is_empty():
		step = tr(str(task_view.get("step", "")))
	_hint.text = tr("目标：%s · 步骤：%s · 剩余：%s") % [tr(target_id), step, _format_time(remaining)] if not target_id.is_empty() else tr("任务目标与剩余时间由 GameManager 提供。")


func _panel_width() -> float:
	return maxf(280.0, minf(760.0, get_viewport_rect().size.x - 48.0))


func _on_viewport_size_changed() -> void:
	if is_instance_valid(_panel):
		_panel.custom_minimum_size.x = _panel_width()


func show_warning(message: String) -> void:
	_retry_button.visible = false
	_retry_button.disabled = true
	_status.text = tr("普通警告 · %s") % tr(message)
	_status.self_modulate = Color("f0c86e")
	show()


func show_task_failure(reason: String) -> void:
	_status.text = tr("任务失败 · %s") % tr(reason)
	_status.self_modulate = Color("f08a72")
	_retry_button.visible = true
	_retry_button.disabled = true
	_retry_button.text = "重试功能待 A 接入"
	_retry_button.tooltip_text = "GameManager 尚未提供检查点恢复接口"
	show()


func _accept_task() -> void:
	if _accept_button.disabled or _task_id.is_empty() or not GameManager.has_method("accept_task"):
		return
	if bool(GameManager.call("accept_task", _task_id)):
		task_accepted.emit(_task_id)
		refresh_from_game_manager()
	else:
		_status.text = "GameManager 未接受此任务"


func _select_floor(floor_number: int) -> void:
	if floor_number < 1 or floor_number > _floor_buttons.size():
		return
	if not _floor_buttons[floor_number - 1].disabled and GameManager.has_method("request_floor_travel"):
		# Floor travel rejects world input while this modal is registered. Close it
		# synchronously around A's request, then restore it if the request is denied.
		hide()
		if bool(GameManager.call("request_floor_travel", floor_number)):
			floor_selected.emit(floor_number)
			return
		show()
		_status.text = "无法前往该楼层，请到对应楼梯旁操作"
		return
	if not GameManager.has_method("request_floor_travel"):
		_status.text = "楼层请求接口待 A 接入"


func _on_task_failed(task_id: String, reason: String) -> void:
	refresh_from_game_manager()
	show_task_failure("%s：%s" % [task_id, tr(reason)])


func _on_retry_pressed() -> void:
	if _retry_button.disabled:
		return
	retry_requested.emit()


func _format_task_view(task_status: String, task_name: String, location: String) -> String:
	var status_names := {
		"NONE": "暂无任务",
		"AVAILABLE": "可接受",
		"ACTIVE": "进行中",
		"READY_TO_SUBMIT": "待交付",
		"COMPLETED": "已完成",
		"FAILED": "失败",
	}
	var status_text := tr(status_names.get(task_status, task_status))
	if task_name.is_empty():
		return status_text
	return "%s · %s · %s" % [status_text, tr(task_name), tr(location)]


func _format_time(seconds: float) -> String:
	var total_seconds := maxi(0, ceili(seconds))
	return "%d:%02d" % [total_seconds / 60, total_seconds % 60]


func _exit_tree() -> void:
	if GameManager.has_method("set_modal_open"):
		GameManager.call("set_modal_open", MODAL_ID, false)
