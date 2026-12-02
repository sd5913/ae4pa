extends Control

signal start_requested()
## Kept for the main-scene hookup; the cover no longer has a Help button.
signal help_requested()

const MemoryUI = preload("res://scenes/ui/memory_ui.gd")

var _opening: Tween
var _ready_for_input := false
var _starting := false
var _new_confirm: ConfirmationDialog
var _load_error: Label

@onready var _title: Control = $Center/Content/TitleSlot/Title
@onready var _content: VBoxContainer = $Center/Content
@onready var _actions: VBoxContainer = $Center/Content/Actions
@onready var _blackout: ColorRect = $Blackout
@onready var _lightning: ColorRect = $Lightning
@onready var _bolt: Line2D = $LightningBolt

func _ready() -> void:
	var memory := MemoryUI.new()
	memory.name = "MemoryUI"
	add_child(memory)
	%LoadMemory.pressed.connect(func() -> void: MemoryUI.open_page("load"))
	%ContinueGame.pressed.connect(_continue_latest)
	_new_confirm=ConfirmationDialog.new();add_child(_new_confirm)
	_new_confirm.confirmed.connect(_start_new)
	_load_error=Label.new();_load_error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_load_error.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;_actions.add_child(_load_error);_load_error.hide()
	%LanguageSelector.reparent(self)
	%LanguageSelector.custom_minimum_size=Vector2(156,40)
	%LanguageSelector.add_theme_font_size_override("font_size",16)
	%LanguageSelector.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	%LanguageSelector.offset_left=-180;%LanguageSelector.offset_right=-24
	%LanguageSelector.offset_top=24;%LanguageSelector.offset_bottom=64
	for button in [%ContinueGame,%StartButton,%LoadMemory,%LanguageSelector]:
		for direction in ["left","right","top","bottom"]: button.set("focus_neighbor_"+direction,NodePath(""))
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(_resize_layout)
	_resize_layout()
	if "--ui-smoke" in OS.get_cmdline_user_args():
		_finish_opening()
	else:
		_play_opening()

func _resize_layout() -> void:
	_bolt.scale = size / Vector2(1280, 720)
	_content.custom_minimum_size.x = minf(size.x * 0.76, 700.0)
	$Center/Content/TitleSlot.custom_minimum_size.y = clampf(size.y * 0.27, 100.0, 220.0)

func _set_interactive(enabled: bool) -> void:
	_ready_for_input = enabled
	var latest:=_latest_slot()
	%ContinueGame.visible=latest>=-1 and latest!=-2
	%ContinueGame.text=_word("继续游戏","Continue")
	%ContinueGame.disabled=not enabled or latest==-2
	%StartButton.text=_word("新游戏","New game")
	%StartButton.theme_type_variation=&"Button" if latest!=-2 else &"PrimaryButton"
	for button: Button in [%ContinueGame,%StartButton, %LoadMemory, %LanguageSelector]:
		button.disabled = not enabled or (button in [%ContinueGame,%LoadMemory] and not MemoryUI.active.has_loadable_memory())
		button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE

func _play_opening() -> void:
	if _opening != null and _opening.is_valid():
		_opening.kill()
	_starting = false
	_set_interactive(false)
	_title.modulate.a = 0.0
	_title.offset_top = 72
	_title.offset_bottom = 72
	for button: Button in [%ContinueGame,%StartButton, %LoadMemory, %LanguageSelector]:
		button.modulate.a = 0.0
		button.scale = Vector2.ONE
	_blackout.color.a = 1.0
	_lightning.color.a = 0.0
	_bolt.modulate.a = 0.0
	_opening = create_tween()
	_opening.tween_property(_blackout, "color:a", 0.0, 0.35)
	_opening.tween_interval(0.18)
	_opening.tween_callback(_show_lightning)
	_opening.tween_property(_lightning, "color:a", 0.0, 0.22).from(0.4)
	_opening.parallel().tween_property(_bolt, "modulate:a", 0.0, 0.22)
	for pause: float in [0.09, 0.12]:
		_opening.tween_property(_blackout, "color:a", 0.92, 0.065)
		_opening.tween_interval(pause)
		_opening.tween_property(_blackout, "color:a", 0.0, 0.13)
		_opening.tween_interval(0.12)
	_opening.tween_property(_title, "offset_top", 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_opening.parallel().tween_property(_title, "offset_bottom", 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_opening.parallel().tween_property(_title, "modulate:a", 1.0, 0.6)
	_opening.tween_property(%ContinueGame,"modulate:a",1.0,0.2)
	_opening.tween_property(%StartButton, "modulate:a", 1.0, 0.25)
	_opening.tween_property(%LoadMemory, "modulate:a", 1.0, 0.2)
	_opening.tween_property(%LanguageSelector, "modulate:a", 1.0, 0.2)
	_opening.finished.connect(_finish_opening, CONNECT_ONE_SHOT)

func _show_lightning() -> void:
	_bolt.modulate.a = 0.85

func _finish_opening() -> void:
	if _opening != null and _opening.is_valid():
		_opening.kill()
	_opening = null
	_blackout.color.a = 0.0
	_lightning.color.a = 0.0
	_bolt.modulate.a = 0.0
	_title.offset_top = 0.0
	_title.offset_bottom = 0.0
	_title.modulate.a = 1.0
	for button: Button in [%ContinueGame,%StartButton, %LoadMemory, %LanguageSelector]:
		button.modulate.a = 1.0
	_set_interactive(true)
	if visible:
		if %ContinueGame.visible and not %ContinueGame.disabled: %ContinueGame.grab_focus()
		else: %StartButton.grab_focus()

func _on_visibility_changed() -> void:
	if not is_node_ready():
		return
	if visible:
		if "--ui-smoke" in OS.get_cmdline_user_args():
			_starting = false
			_finish_opening()
		else:
			_play_opening()
	else:
		if _opening != null and _opening.is_valid():
			_opening.kill()
		_opening = null
		_set_interactive(false)

func _on_start_pressed() -> void:
	if not _ready_for_input or _starting:
		return
	if _latest_slot()!=-2:
		_new_confirm.title=_word("开始新游戏？","Start a new game?")
		_new_confirm.dialog_text=_word("将开始新的旅程，尚未保存的进度将被放弃。请确认重要进度已保存。","Start a new journey? Unsaved progress will be left behind. Make sure important progress has been saved.")
		_new_confirm.popup_centered(Vector2i(480,180))
	else: _start_new()

func _start_new() -> void:
	if _starting:return
	_starting=true;_set_interactive(false);start_requested.emit()
func refresh_memory_entry() -> void:
	if is_instance_valid(MemoryUI.active):
		_set_interactive(_ready_for_input)
		%LoadMemory.disabled = not _ready_for_input or not MemoryUI.active.has_loadable_memory()
		%LoadMemory.tooltip_text = tr("尚未留下记忆") if %LoadMemory.disabled else ""

func _word(zh: String,en: String) -> String:
	return en if TranslationServer.get_locale().begins_with("en") else zh

func _latest_slot() -> int:
	if not is_instance_valid(MemoryUI.active) or not is_instance_valid(MemoryUI.active.backend): return -2
	var latest: Dictionary={}
	for slot: Dictionary in MemoryUI.active.backend.list_memory_slots():
		if slot.get("status")!="VALID":continue
		if latest.is_empty() or int(slot.get("saved_at_unix",0))>int(latest.get("saved_at_unix",0)):latest=slot
	return int(latest.get("slot_id",-2))

func _continue_latest() -> void:
	if not _ready_for_input:return
	var slot:=_latest_slot()
	if slot==-2:return
	var result: Dictionary=MemoryUI.active.backend.load_memory(slot)
	if not result.get("ok",false):
		_load_error.text=tr(str(result.get("error","记忆暂时无法读取")));_load_error.show()

func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready(): _set_interactive(_ready_for_input)
