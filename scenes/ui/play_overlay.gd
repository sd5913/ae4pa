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
var _pause_surface: Control
var _floor_panel: PanelContainer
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
	_floor_panel=panel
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
	_pause_surface=Control.new()
	add_child(_pause_surface)
	_pause_surface.size=Vector2(268,701.2)
	var hanger := preload("res://scenes/ui/brass_assets.gd").picture(1)
	_pause_surface.add_child(hanger)
	hanger.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout_pause)
	_layout_pause()
	hide()

func _layout_pause() -> void:
	if not is_instance_valid(_pause_surface): return
	var ratio := minf(1.0,(size.y-24)/701.2)
	_pause_surface.scale=Vector2.ONE*ratio
	_pause_surface.position=(size-Vector2(268,701.2)*ratio)*0.5
	if _content.get_parent()==_pause_surface:
		_content.position=Vector2(26,247)
		_content.size=Vector2(216,348)

func open_floor_selection() -> void:
	if not GameManager.is_world_input_allowed():
		return
	_show_floors("")


func _show_floors(message: String) -> void:
	_open_page(FLOOR_MODAL, _word("前往哪里？","Where to?"), _word("取消","Cancel"))
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_staff_button=null
	for floor_number: int in GameManager.get_stair_destinations():
		var button := Button.new()
		button.text = _word("前往 %d 楼","Go to floor %d") % floor_number
		button.set_meta("destination_floor",floor_number)
		button.pressed.connect(_request_floor.bind(floor_number))
		_choices.add_child(button)
	var floor_node = GameManager._floor_host.get_child(0)
	if floor_node.has_method("is_at_service_stair") and floor_node.is_at_service_stair():
		var staff_button := Button.new()
		_staff_button=staff_button
		staff_button.text = _word("员工工作间","Staff workroom")
		staff_button.disabled=not floor_node.has_equipped_staff_card()
		if staff_button.disabled:staff_button.text+=_word(" · 需佩戴工作证"," · ID required")
		staff_button.tooltip_text=_word("需要佩戴工作证。收藏在背包里还不够。","Wear a staff ID to enter. Keeping it in the bag is not enough.")
		staff_button.pressed.connect(_request_service_hub)
		_choices.add_child(staff_button)
	_choices.show()
	_menu.hide()
	if message.is_empty():
		message = (_word("当前位置：%d 楼","You are on floor %d") % GameManager.current_floor)+"\n"+(_word("请选择目的地。","Choose a destination.") if _choices.get_child_count() else _word("目前没有可前往的区域。","No destinations are available here."))
	_message.text = message
	_auxiliary.text="尚未装备员工工作证，请打开背包装备" if message=="身份不符，禁止进入" else ""
	_auxiliary.visible=not _auxiliary.text.is_empty()
	preload("res://scenes/ui/ui_focus_cycle.gd").bind(_choices.get_children()+[_close])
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
	var is_pause := modal_id==PAUSE_MODAL
	_floor_panel.visible=not is_pause
	_pause_surface.visible=is_pause
	if is_pause:
		_close.theme_type_variation=&"PrimaryButton"
		for state in ["normal","hover","pressed","focus","disabled"]: _close.remove_theme_stylebox_override(state)
		_content.reparent(_pause_surface)
		_content.position=Vector2(26,247)
		_content.size=Vector2(216,348)
		_content.add_theme_constant_override("separation",8)
		_title.add_theme_font_size_override("font_size",22)
		_message.add_theme_font_size_override("font_size",14)
		for label in [_title,_message]:
			label.add_theme_color_override("font_color",Color("493b2b"))
			label.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: _menu.add_theme_color_override(state,Color("493b2b"))
		for button in [_close,_menu,_memory_buttons[0],_memory_buttons[1],_memory_buttons[2]]:
			button.add_theme_font_size_override("font_size",16)
			button.custom_minimum_size.y=38
			button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			for state in ["normal","hover","pressed","focus","disabled"]:
				var style: StyleBox=button.get_theme_stylebox(state).duplicate()
				style.content_margin_left=8;style.content_margin_right=8
				style.content_margin_top=5;style.content_margin_bottom=5
				button.add_theme_stylebox_override(state,style)
		_close.custom_minimum_size.y=40
		_menu.custom_minimum_size.y=32
		for button in [_memory_buttons[0],_memory_buttons[1]]: button.custom_minimum_size.y=48
	else:
		_content.reparent(_floor_panel)
		_content.add_theme_constant_override("separation",14)
		_title.add_theme_font_size_override("font_size",26)
		_message.add_theme_font_size_override("font_size",16)
		for label in [_title,_message]: label.remove_theme_color_override("font_color")
	_layout_pause()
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
		_close.theme_type_variation=&"Button"
		for state in ["normal","hover","pressed"]: _close.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	_layout_pause.call_deferred()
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

func _word(zh: String,en: String) -> String:
	return en if TranslationServer.get_locale().begins_with("en") else zh
