extends Control

const CardDisplay = preload("res://scenes/ui/card_display.gd")
const MODAL_ID := "bag"

var _motion: Tween
var _closing := false
var _bag_open_fraction := 0.0
var _card_drag_active := false
var _previous_focus: Control
var _tutorial_card_id := ""
var _tutorial_slot_index := -1
var _hovered_owned_index := -1
var _owned_art: Array[TextureRect] = []
var _remove_buttons: Array[Button]=[]

@onready var _owned_cards: ItemList = %OwnedCards
@onready var _owned_hit_regions: Array[Panel] = [
	$Case/OwnedHitRegions/First, $Case/OwnedHitRegions/Second, $Case/OwnedHitRegions/Third,
]
@onready var _slot_a: Label = %SlotAValue
@onready var _slot_b: Label = %SlotBValue
@onready var _close_button: Button = %CloseButton
@onready var _equip_slot_a: Button = %EquipSlotA
@onready var _equip_slot_b: Button = %EquipSlotB
@onready var _status: Label = %Status
@onready var _owned_heading: Label = %OwnedHeading
@onready var _equipped_heading: Label = %EquippedHeading
@onready var _empty_owned: Array[Label] = [$Case/EmptyOwned1, $Case/EmptyOwned2, $Case/EmptyOwned3]
@onready var _slot_art: Array[TextureRect] = [%SlotAArt, %SlotBArt]


func _ready() -> void:
	_layout_card_windows()
	# Retain ItemList keyboard/accessibility/selection and A's drag metadata.
	# The actual artwork lives in its well so labels cannot consume its height.
	_owned_cards.self_modulate.a = 0.0
	for region: Panel in _owned_hit_regions:
		var art := TextureRect.new()
		art.name = "CardArtwork"
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		region.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.offset_left = 0
		art.offset_right = 0
		art.offset_top = 0
		art.offset_bottom = 0
		_owned_art.append(art)
	for button: Button in [_equip_slot_a, _equip_slot_b]:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			var style := button.get_theme_stylebox(state).duplicate() as StyleBox
			style.content_margin_left = 6
			style.content_margin_right = 6
			style.content_margin_top = 4
			style.content_margin_bottom = 4
			button.add_theme_stylebox_override(state, style)
	for index in 2:
		var remove:=Button.new()
		remove.name="RemoveSlotA" if index==0 else "RemoveSlotB"
		remove.icon=preload("res://assets/final/ui/memory/icons/close.svg")
		remove.expand_icon=true;remove.add_theme_constant_override("icon_max_width",16)
		for state in ["normal","hover","pressed","focus","disabled"]:remove.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		$Case.add_child(remove);remove.position=Vector2(832 if index==0 else 1003,218);remove.size=Vector2(24,24)
		var focus:=StyleBoxFlat.new();focus.draw_center=false;focus.border_color=Color("e6c480");focus.set_border_width_all(1);focus.set_corner_radius_all(12)
		remove.add_theme_stylebox_override("focus",focus)
		remove.pressed.connect(_remove_card.bind(index));_remove_buttons.append(remove)
	resized.connect(_fit_case)
	_fit_case()
	visibility_changed.connect(_sync_modal_state)
	CardManager.cards_changed.connect(_refresh_cards)
	_owned_cards.item_selected.connect(_on_card_selected)
	_owned_cards.focus_entered.connect(_refresh_owned_highlights)
	_owned_cards.focus_exited.connect(_refresh_owned_highlights)
	_owned_cards.draw.connect(_refresh_owned_highlights)
	for index in _owned_hit_regions.size():
		var region := _owned_hit_regions[index]
		region.gui_input.connect(_on_owned_slot_input.bind(index))
		region.mouse_entered.connect(_set_hovered_owned_slot.bind(index))
		region.mouse_exited.connect(_set_hovered_owned_slot.bind(-1))
	_equip_slot_a.pressed.connect(_equip_selected.bind(0))
	_equip_slot_b.pressed.connect(_equip_selected.bind(1))
	_refresh_cards()
	_sync_modal_state()
	var flow := preload("res://scenes/ui/carol_ui_flow.gd").new()
	flow.name = "CarolUIFlow"
	add_child(flow)


func _fit_case() -> void:
	var design := Vector2(1128, 578)
	# Reserve a separate 56px lane outside the case for its 40px circular close button.
	var ratio := minf(1.0, minf((size.x - 48.0) / (design.x + 112.0), (size.y - 48.0) / design.y))
	var origin := -design * ratio * 0.5
	$Case.offset_left = origin.x
	$Case.offset_top = origin.y
	$Case.offset_right = origin.x + design.x
	$Case.offset_bottom = origin.y + design.y
	$Case.scale = Vector2.ONE * ratio


func _notification(what: int) -> void:
	if what==NOTIFICATION_DRAG_BEGIN:_card_drag_active=true
	if what==NOTIFICATION_DRAG_END:_clear_drag_flag.call_deferred()
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_cards()


func _sync_modal_state() -> void:
	if GameManager.has_method("set_modal_open"):
		GameManager.set_modal_open(MODAL_ID, visible)


func _unhandled_input(event: InputEvent) -> void:
	if not _mapped_press(event,"open_bag"):
		return
	if visible:
		close_bag()
	else:
		open_bag()
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if visible and not event.is_echo() and _mapped_press(event,"pause"):
		close_bag()
		get_viewport().set_input_as_handled()


func open_bag() -> void:
	if visible:
		if _closing:_animate_bag(true)
		return
	_previous_focus = get_viewport().gui_get_focus_owner()
	_refresh_cards()
	show()
	_animate_bag(true)
	_bind_focus()
	_close_button.grab_focus()


func close_bag() -> void:
	if GameManager.game_state!="PLAYING":
		if is_instance_valid(_motion):_motion.kill()
		hide();_closing=false;_bag_open_fraction=0.0;return
	if not visible or _closing:return
	_animate_bag(false)

func _animate_bag(opening: bool) -> void:
	if is_instance_valid(_motion):_motion.kill()
	_closing=not opening
	_motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	$Case.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for child in $Case.find_children("*","Control",true,false):
		if child is BaseButton or child is ItemList:child.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if child is BaseButton:child.disabled=true
	_motion.tween_method(_bag_fraction,_bag_open_fraction,1.0 if opening else 0.0,0.32).set_trans(Tween.TRANS_SINE)
	_motion.tween_callback(func():
		if opening:
			$Case.mouse_filter=Control.MOUSE_FILTER_STOP
			_refresh_cards()
			for child in $Case.find_children("*","Control",true,false):
				if child is BaseButton:child.mouse_filter=Control.MOUSE_FILTER_STOP
				if child is ItemList:child.mouse_filter=Control.MOUSE_FILTER_IGNORE
				if child is BaseButton:child.disabled=false
			_refresh_cards()
			_bind_focus()
			_close_button.grab_focus()
		else:
			hide();_closing=false
			if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():_previous_focus.grab_focus()
			_previous_focus=null
	)
func _bag_fraction(value: float) -> void:
	_bag_open_fraction=value
	$Case.pivot_offset=Vector2(564,289)
	$Case.self_modulate.a=clampf(value*2,0,1)
	$Case.scale.x=$Case.scale.y*maxf(0.02,value)
	for child in $Case.get_children():
		if child is CanvasItem:child.modulate.a=clampf((value-0.7)/0.3,0,1)


func _refresh_cards() -> void:
	var previously_selected := _selected_card_id()
	_owned_cards.clear()
	var card_ids := CardManager.get_owned_cards()
	for card_id: String in card_ids:
		_owned_cards.add_item(tr(CardDisplay.name_for(card_id)), CardDisplay.art_for(card_id))
		_owned_cards.set_item_metadata(_owned_cards.item_count - 1, card_id)
		if card_id == previously_selected:
			_owned_cards.select(_owned_cards.item_count - 1)
		if card_id == _tutorial_card_id:
			_owned_cards.select(_owned_cards.item_count - 1)
			_owned_cards.ensure_current_is_visible()

	var equipped: Array[String] = CardManager.get_equipped_cards()
	_owned_heading.text = "Collected IDs" if TranslationServer.get_locale().begins_with("en") else "已收藏"
	for index: int in range(_empty_owned.size()):
		_owned_art[index].texture = CardDisplay.fitted_art_for(card_ids[index]) if index < card_ids.size() else null
		_owned_hit_regions[index].tooltip_text = tr(CardDisplay.name_for(card_ids[index])) if index < card_ids.size() else ""
		_empty_owned[index].visible = index >= card_ids.size()
		_owned_hit_regions[index].mouse_filter = Control.MOUSE_FILTER_STOP if index < card_ids.size() else Control.MOUSE_FILTER_IGNORE
	for index: int in range(_slot_art.size()):
		_slot_art[index].texture = CardDisplay.fitted_art_for(equipped[index])
		_slot_art[index].tooltip_text = _slot_text(equipped[index], index)
		if index<_remove_buttons.size():
			_remove_buttons[index].visible=equipped[index]!="NONE"
			_remove_buttons[index].tooltip_text=("Remove this ID" if TranslationServer.get_locale().begins_with("en") else "卸下这张工作证")
	_slot_a.hide()
	_slot_b.hide()
	_status.hide()
	_equipped_heading.text = "Worn IDs" if TranslationServer.get_locale().begins_with("en") else "已佩戴"
	_slot_a.text = _slot_summary(equipped[0],0)
	_slot_b.text = _slot_summary(equipped[1],1)
	if card_ids.is_empty():
		_status.text = "尚未获得工作证"
	elif previously_selected.is_empty():
		_status.text = "选择一张工作证，再选择佩戴槽。"
	_equip_slot_a.disabled = _selected_card_id().is_empty()
	_equip_slot_b.disabled = _selected_card_id().is_empty()
	_apply_tutorial_highlight()
	for i in 2:
		var button: Button=_equip_slot_a if i==0 else _equip_slot_b
		var mark:=StyleBoxFlat.new();mark.draw_center=false
		mark.border_color=Color("ffda78") if CardManager.active_slot==i else Color("8c806b")
		mark.set_border_width_all(3 if equipped[i]!="NONE" and CardManager.active_slot==i else 1)
		button.add_theme_stylebox_override("normal",mark)
	_refresh_owned_highlights()
	if visible:_bind_focus()


func set_tutorial_focus(card_id: String, slot_index: int) -> void:
	if _tutorial_card_id == card_id and _tutorial_slot_index == slot_index:
		return
	_tutorial_card_id = card_id
	_tutorial_slot_index = slot_index
	if not card_id.is_empty() and slot_index in [0,1]:
		_status.text = tr("把新工作证放入装备槽A，就能使用对应的岗位身份。") if slot_index == 0 else tr("把新工作证放入装备槽，就能使用对应的岗位身份。")
	_refresh_cards()


func _apply_tutorial_highlight() -> void:
	_equip_slot_a.modulate = Color("ffe3a1") if _tutorial_slot_index == 0 else Color.WHITE
	_equip_slot_b.modulate = Color("ffe3a1") if _tutorial_slot_index == 1 else Color.WHITE
	_equip_slot_a.tooltip_text = tr("把新工作证装备到这个槽") if _tutorial_slot_index == 0 else ""
	_equip_slot_b.tooltip_text = tr("把新工作证装备到这个槽") if _tutorial_slot_index == 1 else ""


func _on_card_selected(_index: int) -> void:
	_equip_slot_a.disabled = false
	_equip_slot_b.disabled = false
	_status.text = "选择佩戴槽后装备工作证"
	_refresh_owned_highlights()
	_bind_focus()


func _on_owned_slot_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:_select_owned_card(index)
		elif not _card_drag_active and not get_viewport().gui_is_dragging():_request_selected_card()


func _select_owned_card(index: int) -> void:
	if index < 0 or index >= _owned_cards.item_count:
		return
	_owned_cards.select(index)
	_owned_cards.grab_focus()
	_on_card_selected(index)


func _set_hovered_owned_slot(index: int) -> void:
	_hovered_owned_index = index
	_refresh_owned_highlights()


func _refresh_owned_highlights() -> void:
	var selected := _owned_cards.get_selected_items()
	var focused_index := -1
	if _owned_cards.has_focus() and _owned_cards.item_count > 0:
		focused_index = 0 if selected.is_empty() else selected[0]
	for index in _owned_hit_regions.size():
		var region := _owned_hit_regions[index]
		var style_name := "empty_slot"
		if index < _owned_cards.item_count:
			if index == focused_index:
				style_name = "focused_slot"
			elif _owned_cards.is_selected(index):
				style_name = "selected_slot"
			elif index == _hovered_owned_index:
				style_name = "hovered_slot"
		var style := region.get_theme_stylebox(style_name)
		if region.get_theme_stylebox("panel") != style:
			region.add_theme_stylebox_override("panel", style)


func _equip_selected(slot_index: int) -> void:
	var card_id := _selected_card_id()
	if card_id.is_empty():
		_status.text = "请先选择已获得的工作证"
		return
	if slot_index < 0 or slot_index > 1:
		_status.text = "无效的佩戴槽"
		return
	if not CardManager.equip_card(card_id, slot_index):
		if CardManager.last_identity_change_block_reason == "NPC_OBSERVATION":
			_status.text = tr("有人正在看着你，不能在这里更换身份。先离开对方视线。")
		elif CardManager.last_identity_change_block_reason == "CHECKER_RESTRICTION":
			_status.text = tr("核验区内不能调整证件。先退到安全工作台，再按I换证。")
		else:
			_status.text = tr("装备失败：该工作证可能已在目标槽或请求无效")
		return
	_status.text = "已装备到槽 A" if slot_index == 0 else "已装备到槽 B"
	_refresh_cards()


func _selected_card_id() -> String:
	var selected := _owned_cards.get_selected_items()
	if selected.is_empty():
		return ""
	return str(_owned_cards.get_item_metadata(selected[0]))


func _slot_text(card_id: String, slot_index: int) -> String:
	var card_name: String = CardDisplay.name_for(card_id)
	if card_id == "NONE":
		return card_name
	if CardManager.active_card == card_id and CardManager.active_slot == slot_index:
		return tr("%s · 生效", "bag slot") % tr(card_name)
	return card_name

func _slot_summary(card_id: String,index: int) -> String:
	var en:=TranslationServer.get_locale().begins_with("en")
	var status: String=("Empty" if en else "空槽") if card_id=="NONE" else ("Worn" if en else "已佩戴")
	if card_id!="NONE" and CardManager.active_slot==index:status+=" · "+("Active" if en else "生效")
	return ("A" if index==0 else "B")+" · "+status

func _remove_card(index: int) -> void:
	if CardManager.equip_card("NONE",index):
		_owned_cards.grab_focus()
		_status.text=("Removed ID from slot %s" if TranslationServer.get_locale().begins_with("en") else "已卸下槽 %s 的工作证")% ("A" if index==0 else "B")
	else:
		_status.text=tr("有人正在看着你，不能在这里更换身份。先离开对方视线。") if CardManager.last_identity_change_block_reason=="NPC_OBSERVATION" else tr("核验区内不能调整证件。先退到安全工作台，再按I换证。") if CardManager.last_identity_change_block_reason=="CHECKER_RESTRICTION" else ("Cannot adjust this ID right now." if TranslationServer.get_locale().begins_with("en") else "当前无法调整这张工作证。")

func _bind_focus() -> void:
	if _remove_buttons.size()<2:return
	preload("res://scenes/ui/ui_focus_cycle.gd").bind([_owned_cards,_equip_slot_a,_remove_buttons[0],_equip_slot_b,_remove_buttons[1],_close_button])

func _mapped_press(event: InputEvent, action: StringName) -> bool:
	if not event.is_pressed() or event.is_echo():return false
	if event.is_action_pressed(action):return true
	if event is InputEventKey:
		for binding in InputMap.action_get_events(action):
			if binding is InputEventKey:
				var expected: int=binding.physical_keycode if binding.physical_keycode!=0 else binding.keycode
				var actual: int=event.physical_keycode if event.physical_keycode!=0 else event.keycode
				if actual==expected and event.ctrl_pressed==binding.ctrl_pressed and event.alt_pressed==binding.alt_pressed and event.shift_pressed==binding.shift_pressed:return true
	return false

func _layout_card_windows() -> void:
	$Case.texture=preload("res://assets/final/ui/hotel_interface/inventory_case_3_plus_2.png")
	$Case.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for heading in [_owned_heading,_equipped_heading]:
		heading.add_theme_color_override("font_color",Color("493b2b"))
		heading.add_theme_font_size_override("font_size",24)
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_owned_heading.position=Vector2(80,105);_owned_heading.size=Vector2(535,68)
	_equipped_heading.position=Vector2(695,105);_equipped_heading.size=Vector2(350,68)
	# Adapt the original well's straight centre rails. The original case and all five
	# decorative rims remain; only their inner width matches the unchanged ID ratio.
	var source:=AtlasTexture.new()
	source.atlas=$Case.texture;source.region=Rect2(153,296,243,406)
	var well_image:=source.get_image();well_image.resize(157,262,Image.INTERPOLATE_LANCZOS)
	var well_texture:=ImageTexture.create_from_image(well_image)
	var centres: Array[float]=[176,354,530,786,960]
	for centre in centres:
		var well:=NinePatchRect.new();well.name="FittedWell"+str(int(centre))
		well.texture=well_texture;well.mouse_filter=Control.MOUSE_FILTER_IGNORE
		well.patch_margin_left=72;well.patch_margin_right=72
		well.patch_margin_top=26;well.patch_margin_bottom=28
		well.position=Vector2(centre-87.5,190);well.size=Vector2(175,262)
		$Case.add_child(well);$Case.move_child(well,0)
	for i in 3:
		_owned_hit_regions[i].position=Vector2(centres[i]-77.5,214)
		_owned_hit_regions[i].size=Vector2(155,214)
	for i in 2:
		var origin:=Vector2(centres[3+i]-77.5,214)
		_slot_art[i].position=origin;_slot_art[i].size=Vector2(155,214)
		var button: Button=_equip_slot_a if i==0 else _equip_slot_b
		button.text="";button.position=origin;button.size=Vector2(155,214)
		button.custom_minimum_size=Vector2.ZERO
		button.tooltip_text=tr("选择此槽佩戴或替换工作证")
		for state in ["normal","hover","pressed","focus","disabled"]:
			var outline:=StyleBoxFlat.new();outline.draw_center=false;outline.border_color=Color("e6c382")
			outline.set_border_width_all(2 if state in ["hover","focus"] else 0)
			button.add_theme_stylebox_override(state,outline)
	_owned_cards.item_activated.connect(func(_i):_request_selected_card())
func _request_selected_card() -> void:
	var selected:=_selected_card_id()
	if selected.is_empty() or CardManager.get_equipped_cards().has(selected):return
	var empty:=CardManager.get_equipped_cards().find("NONE")
	if empty>=0:_equip_selected(empty)
	else:_equip_slot_a.grab_focus() # Explicit slot choice; never silently replaces.

func _clear_drag_flag() -> void:
	_card_drag_active=false
