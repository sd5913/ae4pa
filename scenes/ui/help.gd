extends Control
const CardDisplay = preload("res://scenes/ui/card_display.gd")
const Roles = preload("res://scenes/ui/dialogue_roles.gd")
const PAGE_COUNT := 10
const MODAL_ID := "help"
const DEFAULT_CODEX_PATH := "user://monster_codex_seen.cfg"
const NotebookContent = preload("res://scenes/ui/notebook_content.gd")
const MONSTER_PAGES := [{"id":"EYE"},{"id":"NOSE"},{"id":"HAT"},{"id":"EAR"},{"id":"CHECKER"}]
const MONSTER_SHEETS := {"EYE":true,"NOSE":true,"HAT":true,"EAR":true,"CHECKER":true}
var _previous_focus: Control
var _page_index := 0
var _seen_in_run: Dictionary = {}
var _codex_path := DEFAULT_CODEX_PATH
var _busy := false
var _closing := false
var _reopen_requested := false
var _turner: Control
var _motion: Tween
var _open_fraction := 1.0
var _ratio := 1.0
var _data: Dictionary
var _body: SystemFont
var _categories: VBoxContainer
var _full_body_cache: Dictionary={}
var _ink: SystemFont
@onready var _book: Control = $Book
@onready var _page_title: Label = %PageTitle
@onready var _work_card_page: GridContainer = %WorkCardPage
@onready var _monster_page: VBoxContainer = %MonsterPage
@onready var _right: VBoxContainer = %RightPage
@onready var _page_indicator: Label = %PageIndicator
@onready var _previous_button: Button = %PreviousButton
@onready var _next_button: Button = %NextButton

func _ready() -> void:
	_data = NotebookContent.DATA.duplicate(true)
	_ink = SystemFont.new()
	_body=preload("res://scenes/ui/ui_type.gd").body() as SystemFont
	_ink.fallbacks = [preload("res://assets/final/fonts/hotel_staff_cjk.otf")]
	var note_theme: Theme = theme.duplicate()
	note_theme.default_font = _body
	theme = note_theme
	_page_title.add_theme_font_override("font",_ink)
	var close: Button = %CloseButton
	close.icon = null
	for state in ["normal","hover","pressed","focus","disabled"]: close.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var glyph := TextureRect.new()
	glyph.texture = preload("res://assets/final/ui/memory/icons/close.svg")
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	close.add_child(glyph)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for button in [_previous_button,_next_button]:
		preload("res://scenes/ui/brass_assets.gd").paper_button(button)
		for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]: button.add_theme_color_override(state,Color("58452f"))
		button.add_theme_color_override("font_disabled_color",Color("9b8b72"))
	_categories=VBoxContainer.new()
	_categories.add_theme_constant_override("separation",8)
	_book.add_child(_categories)
	for index in 3:
		var tab:=Button.new()
		tab.custom_minimum_size=Vector2(80,44)
		tab.toggle_mode=true
		tab.add_theme_font_size_override("font_size",16)
		preload("res://scenes/ui/brass_assets.gd").paper_button(tab)
		tab.pressed.connect(func(): _turn([0,1,5][index]))
		_categories.add_child(tab)
	visibility_changed.connect(_sync_modal_state)
	resized.connect(_layout_book)
	GameManager.monster_encounter_requested.connect(_on_monster_encounter)
	GameManager.modal_changed.connect(_on_world_modal_reset)
	_layout_book()
	_show_page(0)
	_sync_modal_state()

func _layout_book() -> void:
	if not is_node_ready(): return
	_ratio = minf(1.0,minf((size.x-128.0)/1120.0,(size.y-96.0)/658.0))
	_ratio = maxf(0.1,_ratio)
	_book.position = (size-Vector2(1120,658))*0.5
	_book.scale = Vector2.ONE*_ratio
	_book.pivot_offset = Vector2(560,329)
	_categories.position=Vector2(-70,110)
	_categories.size=Vector2(80,160)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready(): _show_page(_page_index)

func _en() -> bool: return TranslationServer.get_locale().begins_with("en")
func _text(pair: Array) -> String: return str(pair[1] if _en() else pair[0])
func _word(zh: String,en: String) -> String: return en if _en() else zh

func _mapped_press(event: InputEvent, action: StringName) -> bool:
	if not event.is_pressed() or event.is_echo(): return false
	if event.is_action_pressed(action): return true
	if event is InputEventKey:
		for binding in InputMap.action_get_events(action):
			if binding is InputEventKey:
				var configured: int = binding.physical_keycode if binding.physical_keycode != 0 else binding.keycode
				var actual: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
				if actual == configured and event.ctrl_pressed == binding.ctrl_pressed and event.alt_pressed == binding.alt_pressed and event.shift_pressed == binding.shift_pressed: return true
	return false

func _input(event: InputEvent) -> void:
	if visible and not _busy and event.is_pressed() and not event.is_echo():
		if event.is_action_pressed("ui_right") or event is InputEventKey and event.physical_keycode==KEY_PAGEDOWN:
			next_page();get_viewport().set_input_as_handled();return
		if event.is_action_pressed("ui_left") or event is InputEventKey and event.physical_keycode==KEY_PAGEUP:
			previous_page();get_viewport().set_input_as_handled();return
	var help_pressed := _mapped_press(event,&"open_help")
	if visible and (_mapped_press(event,&"pause") or help_pressed):
		close_help()
		get_viewport().set_input_as_handled()
	elif not visible and help_pressed and (GameManager.game_state == "MENU" or GameManager.is_world_input_allowed()):
		open_help()
		get_viewport().set_input_as_handled()

func _sync_modal_state() -> void:
	GameManager.set_modal_open(MODAL_ID,visible)
	if not visible and is_instance_valid(_motion):
		_motion.kill()
		_busy = false
		_closing = false
		_reopen_requested = false

func open_help() -> void:
	if visible:
		if _closing: _reopen_requested = true
		return
	_previous_focus = get_viewport().gui_get_focus_owner()
	_refresh_encounter_records()
	%PageContents.scale = Vector2.ONE
	_right.scale = Vector2.ONE
	for item in [_work_card_page,_monster_page,_page_title]: item.modulate.a = 1.0
	_show_page(0)
	show()
	for node in [%PageIndicator,%PreviousButton,%NextButton]: node.show()
	_layout_book()
	_busy = true
	_binding_progress(0.0)
	_motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_motion.tween_method(_binding_progress,0.0,1.0,0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.chain().tween_callback(func():
		_busy = false
		_layout_book()
		_bind_focus()
		%CloseButton.grab_focus()
	)

func close_help() -> void:
	if not visible or _closing: return
	if is_instance_valid(_motion): _motion.kill()
	if is_instance_valid(_turner): _turner.cancel()
	_busy = true
	_closing = true
	_motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_motion.tween_method(_binding_progress,_open_fraction,0.0,0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.chain().tween_callback(func():
		var reopen := _reopen_requested
		_reopen_requested = false
		hide()
		_busy = false
		_closing = false
		if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree(): _previous_focus.grab_focus()
		_previous_focus = null
		if reopen:
			open_help()
	)

func _turn(index: int) -> void:
	if _busy or index == _page_index: return
	_busy=true
	for node in [%PageIndicator,%PreviousButton,%NextButton]: node.hide()
	_turner=preload("res://scenes/ui/notebook_turn.gd").new()
	_book.add_child(_turner)
	_turner.start(_book,index>_page_index,_show_page.bind(index),func():
		_busy=false
		for node in [%PageIndicator,%PreviousButton,%NextButton]: node.show()
		_bind_focus()
	)

func set_codex_path_for_test(path: String) -> void:
	_codex_path = path
	_seen_in_run.clear()


func reset_codex_file_for_test() -> void:
	if FileAccess.file_exists(_codex_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_codex_path))


func next_page() -> void:
	_turn(mini(_page_index + 1, PAGE_COUNT - 1))

func previous_page() -> void:
	_turn(maxi(_page_index - 1, 0))

func _on_monster_encounter(context: Dictionary) -> void:
	var monster_id := str(context.get("monster_type", ""))
	if MONSTER_SHEETS.has(monster_id):
		_record_seen(monster_id)
	if visible:
		_show_page(_page_index)


func _refresh_encounter_records() -> void:
	var config := ConfigFile.new()
	_seen_in_run.clear()
	if config.load(_codex_path) == OK:
		for entry: Dictionary in MONSTER_PAGES:
			var monster_id: String = entry.id
			if bool(config.get_value("seen", monster_id, false)):
				_seen_in_run[monster_id] = true
	for entry: Dictionary in MONSTER_PAGES:
		var monster_id: String = entry.id
		if GameManager.has_met_monster(monster_id):
			_record_seen(monster_id)


func _record_seen(monster_id: String) -> void:
	_seen_in_run[monster_id] = true
	var config := ConfigFile.new()
	if config.load(_codex_path) != OK:
		config = ConfigFile.new()
	for seen_id: String in _seen_in_run:
		config.set_value("seen", seen_id, true)
	var absolute_path := ProjectSettings.globalize_path(_codex_path)
	DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	var save_error := config.save(absolute_path)
	if save_error != OK:
		push_error("Could not save encountered monster record: " + error_string(save_error))


func _is_seen(monster_id: String) -> bool:
	return GameManager.has_met_monster(monster_id) # Current save owns disclosure; legacy journal cache is not authority.



func _label(text_value: String, heading: bool = false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.size_flags_vertical = Control.SIZE_FILL
	label.add_theme_font_override("font",_ink if heading else _body)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size",24 if heading else 20)
	label.add_theme_color_override("font_color",Color("62451f") if heading else Color("3c362b"))
	label.add_theme_constant_override("line_spacing",5)
	return label

func _clear(container: Control) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _show_page(index: int) -> void:
	if _data.is_empty(): return
	_ink.font_names = PackedStringArray(["Segoe Print","Comic Sans MS"] if _en() else ["KaiTi","STKaiti"])
	_page_index = clampi(index,0,PAGE_COUNT-1)
	%PaperNote.visible = _page_index<5
	_clear(_work_card_page)
	_clear(_monster_page)
	_clear(_right)
	_work_card_page.visible = _page_index<5
	_monster_page.visible = _page_index>=5
	_work_card_page.columns = 1
	for category_index in 3:
		_categories.get_child(category_index).text=[_word("操作","Controls"),_word("证件","IDs"),_word("怪物","Guests")][category_index]
		_categories.get_child(category_index).button_pressed=category_index==(0 if _page_index==0 else 1 if _page_index<5 else 2)
	if _page_index==0:
		_show_controls()
	elif _page_index==4:
		var page: Dictionary = _data.controls if _page_index==0 else _data.equipment
		_page_title.text = _text(page.title)
		for i in page.left.size(): _work_card_page.add_child(_label(_text(page.left[i]),i==0))
		for i in page.right.size(): _right.add_child(_label(_text(page.right[i]),i==0))
		if _page_index==0:
			var keys := _label(_word("随手记：", "Quick keys: ")+_key("interact")+_word(" 互动 · "," interact · ")+_key("switch_id")+_word(" 换身份", " switch ID"))
			_right.add_child(keys)
	elif _page_index<4:
		var card: Dictionary = _data.cards[_page_index-1]
		_page_title.text = _text(card.title)
		_work_card_page.add_child(_art(CardDisplay.art_for(card.id),Vector2(250,260)))
		_work_card_page.add_child(_label(_word("夹在这里，别弄丢。","Keep this one safe.")))
		_right.add_child(_label(_word("Carol 的备忘","Carol’s reminder"),true))
		_right.add_child(_label(_text(card.note)))
		_right.add_child(_label(_text(card.job)))
	else:
		_show_monster_page(_data.monsters[_page_index-5])
	_page_indicator.text = "%d / %d"%[_page_index+1,PAGE_COUNT]
	%LeftNumber.hide()
	%RightNumber.hide()
	_previous_button.text = _word("‹ 上一页","‹ Back")
	_next_button.text = _word("下一页 ›","Next ›")
	_previous_button.disabled = _page_index==0
	_next_button.disabled = _page_index==PAGE_COUNT-1
	_bind_focus()

func _key(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey: return OS.get_keycode_string(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	return _word("未绑定","Unbound")

func _art(texture: Texture2D, minimum: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.custom_minimum_size = minimum
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art

func _show_monster_page(monster: Dictionary) -> void:
	var seen := _is_seen(monster.id)
	_page_title.text = _word("观察札记","Field notes")
	var portrait:=_art(_full_body(monster.id),Vector2(260,340))
	if not seen:
		var ink:=ShaderMaterial.new()
		ink.shader=preload("res://scenes/ui/silhouette.gdshader")
		portrait.material=ink
	_monster_page.add_child(portrait)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",9)
	_right.add_child(grid)
	var fields := [_word("姓名：","Name:"),_word("种族：","Species:"),_word("性格：","Temperament:"),_word("爱好：","Likes:"),_word("观察记录：","Observation:"),_word("应对提示：","Approach:")]
	var values := [Roles.display_name(monster.id),_word("待观察","To observe"),_text(monster.personality),_word("待观察","To observe"),_text(monster.observation),_text(monster.tip)]
	for i in fields.size():
		var field := _label(fields[i])
		field.size_flags_horizontal = Control.SIZE_FILL
		field.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		field.autowrap_mode = TextServer.AUTOWRAP_OFF
		field.custom_minimum_size.x = _body.get_string_size(fields[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		field.add_theme_font_size_override("font_size",18)
		var value := _label(str(values[i]) if seen else "？？？")
		value.custom_minimum_size.x = 0
		value.add_theme_font_size_override("font_size",18)
		grid.add_child(field)
		grid.add_child(value)

func _on_world_modal_reset() -> void:
	# Loading/retrying can clear all world modals while the closing tween is active.
	if visible and _closing and not GameManager.get_open_modals().has(MODAL_ID):
		hide()
		_previous_focus = null

func _exit_tree() -> void:
	if is_instance_valid(_motion): _motion.kill()
	if is_instance_valid(GameManager): GameManager.set_modal_open(MODAL_ID,false)

func _full_body(id: String) -> Texture2D:
	if _full_body_cache.has(id):return _full_body_cache[id]
	var sheet: Texture2D=load("res://assets/final/monster_idle/%s_idle_sheet.png"%id.to_lower())
	var frame:=AtlasTexture.new();frame.atlas=sheet;frame.region=Rect2(0,0,sheet.get_width()/4.0,sheet.get_height()/2.0)
	_full_body_cache[id]=frame
	return frame

func _binding_progress(value: float) -> void:
	_open_fraction=value
	_categories.visible=value>0.99
	$Book/Art.set_open_fraction(value)
	for node in [%PageTitle,%PageContents,%PaperNote,%PageIndicator,%PreviousButton,%NextButton]:
		node.modulate.a=clampf((value-0.65)/0.35,0.0,1.0)

func _show_controls() -> void:
	_page_title.text=_word("夜班操作","Night-shift controls")
	var rows: Array=[[_key("move_left")+" / "+_key("move_right"),_word("移动","Move")],[_key("toggle_run"),_word("切换跑步","Toggle running")],[_key("interact"),_word("互动","Interact")],[_word("长按 ","Hold ")+_key("interact"),_word("持续工作","Complete a timed job")],[_key("switch_id"),_word("切换生效身份","Switch active identity")]]
	for row in rows:
		var line:=HBoxContainer.new()
		line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_theme_constant_override("separation",12)
		var key:=_label(row[0]);key.custom_minimum_size.x=114;key.size_flags_horizontal=Control.SIZE_FILL
		line.add_child(key);line.add_child(_label(row[1]));_work_card_page.add_child(line)
	_right.add_child(_label(_word("随身工具","At hand"),true))
	_right.add_child(_label(_word("移动也可使用左右方向键。","The Left and Right arrows also move.")))
	for pair in [["open_bag",_word("背包与装备","Bag and equipment")],["open_help",_word("打开或合上笔记","Open or close notes")],["pause",_word("暂停／返回","Pause / go back")]]:
		_right.add_child(_label(_key(pair[0])+"  ·  "+pair[1]))
	_right.add_child(_label(_word("佩戴最多两张证，亮着的才是当前身份。工作做完后，记得回去交付。","Wear up to two IDs. The highlighted one is active. Finish the work, then return to hand it in.")))

func _bind_focus() -> void:
	if not is_instance_valid(_categories):return
	preload("res://scenes/ui/ui_focus_cycle.gd").bind(_categories.get_children()+[%PreviousButton,%NextButton,%CloseButton])
