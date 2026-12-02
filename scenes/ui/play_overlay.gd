extends Control

signal return_to_menu_requested()

const FLOOR_MODAL := "FLOOR_SELECT"
const PAUSE_MODAL := "PAUSE"

var _modal_id := ""
var _title: Label
var _auxiliary: Label
var _message: Label
var _choices: VBoxContainer
var _staff_button: Button
var _close: Button
var _menu: Button
var _memory_buttons: Array[Button] = []
var _memory_row: HBoxContainer
var _content: VBoxContainer




func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://scenes/ui/staff_ui_theme.tres")
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.035, 0.055, 0.84)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 520
	center.add_child(panel)
	var content := VBoxContainer.new()
	_content = content
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)
	content.add_theme_constant_override("separation", 14)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size",26)
	content.add_child(_title)
	_message = Label.new()
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size",16)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_message)
	_auxiliary=Label.new()
	_auxiliary.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_auxiliary.add_theme_font_size_override("font_size",14)
	_auxiliary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_auxiliary)
	_choices = VBoxContainer.new()
	content.add_child(_choices)
	_menu = Button.new()
	_menu.text = "返回菜单"
	_menu.hide()
	content.add_child(_menu)
	_menu.pressed.connect(func() -> void:
		close_page()
		return_to_menu_requested.emit()
	)

	for mode: String in ["save","load","history"]:
		var memory := Button.new()
		memory.text = {"save":"保存记忆","load":"读取记忆","history":"历史回忆"}[mode]
		memory.custom_minimum_size.y = 44
		memory.pressed.connect(func() -> void: preload("res://scenes/ui/memory_ui.gd").open_page(mode))
		content.add_child(memory)
		_memory_buttons.append(memory)
	_close = Button.new()
	_close.theme_type_variation = &"PrimaryButton"
	content.add_child(_close)
	_close.pressed.connect(close_page)
	_close.custom_minimum_size.y=46
	_close.add_theme_font_size_override("font_size",20)
	_memory_row=HBoxContainer.new()
	_memory_row.add_theme_constant_override("separation",12)
	content.add_child(_memory_row)
	for button in [_memory_buttons[0],_memory_buttons[1]]:
		button.reparent(_memory_row)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",18)
	_memory_buttons[2].add_theme_font_size_override("font_size",18)
	_menu.custom_minimum_size.y=40
	_menu.add_theme_font_size_override("font_size",16)
	for state in ["normal","hover","pressed"]: _menu.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hide()


func open_floor_selection() -> void:
	if not GameManager.is_world_input_allowed():
		return
	_show_floors("")


func _show_floors(message: String) -> void:
	_open_page(FLOOR_MODAL, "楼层选择", "关闭")
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_staff_button=null
	for floor_number: int in GameManager.get_stair_destinations():
		var button := Button.new()
		button.text = "%dF" % floor_number
		button.pressed.connect(_request_floor.bind(floor_number))
		_choices.add_child(button)
	var floor_node = GameManager._floor_host.get_child(0)
	if floor_node.has_method("is_at_service_stair") and floor_node.is_at_service_stair():
		var staff_button := Button.new()
		_staff_button=staff_button
		staff_button.text = "员工工作间（STAFF）"
		staff_button.tooltip_text="A/B任意槽装备员工证即可进入；仅收藏不算。"
		staff_button.pressed.connect(_request_service_hub)
		_choices.add_child(staff_button)
	_choices.show()
	_menu.hide()
	if message.is_empty():
		message = "请选择楼层。" if _choices.get_child_count() else "目前没有可前往的楼层。"
	_message.text = message
	_auxiliary.text="尚未装备员工工作证，请打开背包装备" if message=="身份不符，禁止进入" else ""
	_auxiliary.visible=not _auxiliary.text.is_empty()
	if _choices.get_child_count():
		_choices.get_child(0).grab_focus()


func _request_service_hub() -> void:
	if _modal_id != FLOOR_MODAL:return
	var floor_node = GameManager._floor_host.get_child(0)
	if not floor_node.has_equipped_staff_card():
		_show_floors("身份不符，禁止进入")
		if is_instance_valid(_staff_button):_staff_button.grab_focus()
		return
	close_page()
	if not await floor_node.change_service_area(true):
		_show_floors("当前无法进入员工工作间，请先结束对话或核验。")


func _request_floor(floor_number: int) -> void:
	if _modal_id != FLOOR_MODAL:
		return
	close_page()
	if not GameManager.request_floor_travel(floor_number) and GameManager.is_world_input_allowed():
		_show_floors("无法前往该楼层，请使用对应方向的楼梯。")


func toggle_pause() -> void:
	if _modal_id == PAUSE_MODAL:
		close_page()
	elif GameManager.is_world_input_allowed():
		_open_page(PAUSE_MODAL, "游戏暂停", "继续游戏")
		_choices.hide()
		_menu.show()
		_message.text = "倒计时已暂停。"


func _open_page(modal_id: String, title: String, close_text: String) -> void:
	_modal_id = modal_id
	_memory_row.visible=modal_id==PAUSE_MODAL
	if modal_id==PAUSE_MODAL:
		_content.move_child(_close,3)
		_content.move_child(_memory_row,4)
		_content.move_child(_memory_buttons[2],5)
		_content.move_child(_menu,_content.get_child_count()-1)
		var order: Array[Button]=[_close,_memory_buttons[0],_memory_buttons[1],_memory_buttons[2],_menu]
		for i in order.size():
			order[i].focus_next=order[i].get_path_to(order[(i+1)%order.size()])
			order[i].focus_previous=order[i].get_path_to(order[(i+order.size()-1)%order.size()])
	else:
		_content.move_child(_close,_content.get_child_count()-1)
		_close.focus_next=NodePath("");_close.focus_previous=NodePath("")
	_title.text = title
	_close.text = close_text
	for button in _memory_buttons: button.visible = modal_id == PAUSE_MODAL
	GameManager.set_modal_open(modal_id, true)
	show()
	_close.grab_focus()


func close_page() -> void:
	if _modal_id.is_empty():
		return
	var closing_id := _modal_id
	_modal_id = ""
	hide()
	GameManager.set_modal_open(closing_id, false)


func _input(event: InputEvent) -> void:
	if preload("res://scenes/ui/memory_ui.gd").is_open(): return
	if not visible or event.is_echo():
		return
	if _modal_id == FLOOR_MODAL and event.is_action_pressed("open_bag"):
		close_page()
		var bag=get_parent().get_parent().get_node_or_null("MenuLayer/Bag")
		if bag!=null:bag.open_bag()
		get_viewport().set_input_as_handled()
		return
	if _modal_id == FLOOR_MODAL and event.is_action_pressed("interact"):
		var focused := get_viewport().gui_get_focus_owner()
		get_viewport().set_input_as_handled()
		if focused is Button and (_choices.is_ancestor_of(focused) or focused==_close):
			focused.pressed.emit()
		return
	if event.is_action_pressed("pause"):
		close_page()
	elif not (event.is_action_pressed("interact") or event.is_action_pressed("switch_id")):
		return
	get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	close_page()
