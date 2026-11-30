extends Node2D
## A assembles D dialogue/task UI with real B/C gameplay and checkpoint recovery.

const STORY_MODAL: String = "STORY_DIALOGUE"
const TASK_02_INTRO: String = "TASK_02_INTRO"
const TASK_03_INTRO: String = "TASK_03_INTRO"
const HOTEL_MUSIC := preload("res://assets/music/the_haunted_ballroom_1.mp3")
const ESCAPE_MUSIC := preload("res://assets/music/propulsive_tension_2.mp3")
const FINALE_MUSIC := preload("res://assets/music/the_final_word.mp3")
var _active_dialogue_id: String = ""
var _autosave_pending := false
var _escape_guidance_seen := false
var _hotel_audio := preload("res://scenes/hotel_audio.gd").new()
const ESCAPE_CALL_LINE_SECONDS := 1.5
var _escape_call_remaining := 0.0
var _notice_template := ""
var _notice_arguments: Array = []

@onready var state_label: Label = $DeveloperOverlay/Margin/Info/State
@onready var notice_label: Label = $DeveloperOverlay/Margin/Info/Notice
@onready var dialogue: Control = $StoryLayer/Dialogue
@onready var objective_label: Label = $DeveloperOverlay/Margin/Info/Objective
@onready var menu: Control = $MenuLayer/MainMenu
@onready var notebook: Control = $MenuLayer/Notebook
@onready var bag: Control = $MenuLayer/Bag
@onready var background_music: AudioStreamPlayer = $BackgroundMusic


func _ready() -> void:
	var onboarding := preload("res://scenes/interaction_onboarding.gd").new()
	onboarding.name = "InteractionOnboarding"
	add_child(onboarding)
	var late_mainline := preload("res://scenes/late_mainline.gd").new()
	late_mainline.name = "LateMainline"
	add_child(late_mainline)
	var reunion := preload("res://scenes/room309_reunion.gd").new()
	reunion.name = "Room309Reunion"
	add_child(reunion)
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.friend_rescued.connect(_sync_background_music)
	_hotel_audio.name = "HotelAudio"
	add_child(_hotel_audio)
	_hotel_audio.bind_dialogue(dialogue)
	GameManager.escape_reported.connect(_on_escape_reported)
	GameManager.escape_form_approved.connect(_on_escape_form_approved)
	CardManager.cards_changed.connect(_on_cards_changed)
	GameManager.floor_changed.connect(_on_floor_changed)
	GameManager.game_failed.connect(_on_game_failed)
	GameManager.safe_return_started.connect(_on_safe_return_started)
	GameManager.modal_changed.connect(_sync_story_controls)
	GameManager.task_offered.connect(_on_task_offered)
	GameManager.task_completed.connect(_on_tutorial_completed)
	$TaskLayer/MissionBoard.task_accepted.connect(_on_task_accepted)
	GameManager.task_updated.connect(_refresh_objective)
	CardManager.identity_change_blocked.connect(_on_identity_change_blocked)
	dialogue.dialogue_finished.connect(_on_dialogue_finished)
	$DeveloperOverlay/Margin/Info/NewGame.pressed.connect(_start_session)
	$TaskLayer.menu_requested.connect(_show_menu)
	menu.start_requested.connect(_start_session)
	menu.help_requested.connect(notebook.open_help)
	var hud: Control = $TaskLayer/HUD
	hud.bag_requested.connect(_open_bag_from_toolbar)
	hud.notebook_requested.connect(_open_notebook_from_toolbar)
	hud.pause_requested.connect($TaskLayer.play_overlay.toggle_pause)
	hud.task_details_requested.connect(func() -> void:
		if GameManager.escape_view().active:
			_show_notice(GameManager.get_story_objective())
		else:
			$TaskLayer/MissionBoard.open_task_details())
	notebook.set_process_unhandled_input(false)
	bag.set_process_unhandled_input(false)
	GameManager.set_floor_host($World)
	GameManager.start_game()
	_show_menu()
	_attach_memory_service()
	_bind_monster_visuals.call_deferred()


func _attach_memory_service() -> void:
	var service := preload("res://scripts/memory_service.gd").new()
	service.name = "MemoryService"
	service.configure_host(self)
	add_child(service)
	var memory_ui: Node = get_node_or_null("MenuLayer/MainMenu/MemoryUI")
	if memory_ui != null:
		memory_ui.configure_backend(service)
		menu.refresh_memory_entry()
	GameManager.memory_stable_point.connect(_on_memory_stable_point)


func _on_memory_stable_point(_reason: String) -> void:
	_autosave_pending = true


func _process(delta: float) -> void:
	if _escape_call_remaining > 0.0 and GameManager.is_world_input_allowed():
		_escape_call_remaining = maxf(0.0, _escape_call_remaining - delta)
		_refresh_escape_call()
	if not _autosave_pending or not GameManager.get_open_modals().is_empty() or not can_save_memory().allowed:
		return
	_autosave_pending = false
	_save_automatic_memory_after_draw.call_deferred()

func _save_automatic_memory_after_draw() -> void:
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	if GameManager.get_open_modals().is_empty() and can_save_memory().allowed:
		$MemoryService.save_automatic_memory()
	elif GameManager.game_state == "PLAYING":
		_autosave_pending = true


func can_save_memory() -> Dictionary:
	if GameManager.game_state != "PLAYING":
		return {"allowed": false, "reason": "只有在进行游戏时才能保存"}
	for modal_id: String in GameManager.get_open_modals():
		if modal_id not in ["MEMORY_UI", "PAUSE"]:
			return {"allowed": false, "reason": "这段演出结束后可以保存"}
	var reunion: Node = get_node_or_null("Room309Reunion")
	if is_instance_valid(reunion.cg) or get_tree().get_nodes_in_group("memory_dialogue_surface").any(func(node: Node): return node.is_visible_in_tree()):
		return {"allowed": false, "reason": "这段演出结束后可以保存"}
	if $World.get_child_count() != 1 or not $World.get_child(0).can_capture_memory_state():
		return {"allowed": false, "reason": "请完成当前交互并松开 E 后保存"}
	return {"allowed": true, "reason": ""}


func capture_memory_document_state() -> Dictionary:
	if not can_save_memory().allowed: return {}
	var carol_flow: Node = get_node_or_null("MenuLayer/Bag/CarolUIFlow")
	return {
		"version": 1,
		"game": GameManager.capture_memory_state(),
		"cards": CardManager.export_snapshot(),
		"history": preload("res://scenes/ui/memory_history.gd").export_ui_history(),
		"carol_ui": carol_flow.capture_memory_ui_state() if carol_flow != null else {"version":1,"tutorial_seen":false},
	}


func validate_memory_document_state(value: Dictionary) -> bool:
	memory_validation_error = ""
	GameManager.memory_validation_error = ""
	CardManager.memory_validation_error = ""
	preload("res://scenes/ui/memory_history.gd").memory_validation_error = ""
	preload("res://scenes/ui/carol_ui_flow.gd").memory_validation_error = ""
	preload("res://scenes/levels/floor.gd").memory_validation_error = ""
	preload("res://scenes/doors/door_scheduler.gd").memory_validation_error = ""
	preload("res://scenes/doors/monster_door.gd").memory_validation_error = ""
	preload("res://scenes/player/run_stamina.gd").memory_validation_error = ""
	if value.get("version") != 1 or not value.get("game") is Dictionary or not value.get("cards") is Dictionary: return _memory_validation_reject("scenes/main.gd:validate_memory_document_state:111 if value.get(\"version\") != 1 or not value.get(\"game\") is Dictionary or not value.get(\"cards\") is Dictionary")
	if not GameManager.validate_memory_state(value.game) or not CardManager.validate_snapshot(value.cards): return _memory_validation_reject("scenes/main.gd:validate_memory_document_state:112 if not GameManager.validate_memory_state(value.game) or not CardManager.validate_snapshot(value.cards)")
	var history_script: Script = preload("res://scenes/ui/memory_history.gd")
	if not value.get("history") is Dictionary or not history_script.validate_ui_history(value.history): return _memory_validation_reject("scenes/main.gd:validate_memory_document_state:114 if not value.get(\"history\") is Dictionary or not history_script.validate_ui_history(value.history)")
	var flow_script: Script = preload("res://scenes/ui/carol_ui_flow.gd")
	if not value.get("carol_ui") is Dictionary or not flow_script.validate_memory_ui_state(value.carol_ui): return _memory_validation_reject("scenes/main.gd:validate_memory_document_state:116 if not value.get(\"carol_ui\") is Dictionary or not flow_script.validate_memory_ui_state(value.carol_ui)")
	if value.game.has_friend and not value.game.world_flags.get("rescue_309_completed", false): return _memory_validation_reject("scenes/main.gd:validate_memory_document_state:117 if value.game.has_friend and not value.game.world_flags.get(\"rescue_309_completed\", false)")
	return true


func restore_memory_document(document: Dictionary) -> bool:
	var state: Variant = document.get("state")
	if not state is Dictionary or not validate_memory_document_state(state): return false
	var carol_flow: Node = get_node_or_null("MenuLayer/Bag/CarolUIFlow")
	var reunion: Node = get_node_or_null("Room309Reunion")
	var memory_ui: Node = get_node_or_null("MenuLayer/MainMenu/MemoryUI")
	if memory_ui != null: memory_ui.close_page(false)
	if reunion != null: reunion.cancel()
	var monster: Node = get_node_or_null("TaskLayer/MonsterDialogue")
	if monster != null: monster.cancel_dialogue()
	dialogue.cancel_presentation()
	_active_dialogue_id = ""
	notebook.close_help()
	bag.close_bag()
	$TaskLayer.close_views()
	var legacy_escape: bool = state.game.current_floor >= 4 and not state.game.has("escape")
	_escape_guidance_seen = state.game.current_floor >= 4 and not legacy_escape
	if not GameManager.restore_memory_state(state.game): return false
	if not CardManager.restore_snapshot(state.cards): return false
	var history_script: Script = preload("res://scenes/ui/memory_history.gd")
	if not history_script.restore_ui_history(state.history): return false
	if carol_flow != null and not carol_flow.restore_memory_ui_state(state.carol_ui): return false
	menu.hide()
	$TaskLayer.show()
	if GameManager.game_state != "PLAYING" or GameManager.current_floor != (4 if legacy_escape else state.game.current_floor):
		return false
	_sync_background_music()
	return true


func _bind_monster_visuals() -> void:
	var screen: Control = get_node_or_null("TaskLayer/MonsterDialogue")
	if screen == null:
		_bind_monster_visuals.call_deferred()
		return
	screen.visibility_changed.connect(_sync_monster_visuals)
	_sync_monster_visuals()

func _sync_monster_visuals() -> void:
	if not has_node("World") or $World.get_child_count() == 0: return
	var screen: Control = get_node_or_null("TaskLayer/MonsterDialogue")
	var room := ""
	if screen != null and screen.visible:
		var kind: String = screen.get("_id").get_slice(":", 0)
		var tasks: Dictionary = screen.get_script().TASKS
		if tasks.has(kind): room = GameManager.get_task_definition(tasks[kind])["room_id"]
	$World.get_child(0).set_monster_dialogue_room(room)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_notice()
		_refresh_objective()
		_refresh_state_label(GameManager.game_state)


func _input(event: InputEvent) -> void:
	if preload("res://scenes/ui/memory_ui.gd").is_open() or event.is_echo():
		return
	if event.is_action_pressed("open_help"):
		if notebook.visible:
			notebook.close_help()
		elif menu.visible or GameManager.is_world_input_allowed():
			notebook.open_help()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("open_bag"):
		if bag.visible:
			bag.close_bag()
		else:
			_open_bag_from_toolbar()
		get_viewport().set_input_as_handled()
	elif notebook.visible or bag.visible or menu.visible:
		if event.is_action_pressed("switch_id") or event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
	elif not _active_dialogue_id.is_empty() and event.is_action("switch_id"):
		get_viewport().set_input_as_handled()


func _show_menu() -> void:
	_active_dialogue_id = ""
	dialogue.hide()
	notebook.close_help()
	bag.close_bag()
	$TaskLayer.close_views()
	GameManager.return_to_menu()
	$DeveloperOverlay.hide()
	$TaskLayer.hide()
	menu.show()
	if not menu.get_node("%StartButton").disabled:
		menu.get_node("%StartButton").grab_focus()


func _start_session() -> void:
	_escape_guidance_seen = false
	preload("res://scenes/ui/memory_history.gd").reset_session()
	# Every new-session entry, including Win/retry menus, clears D's session caches.
	GameManager.return_to_menu()
	menu.hide()
	notebook.close_help()
	bag.close_bag()
	_active_dialogue_id = ""
	dialogue.hide()
	$TaskLayer.close_views()
	GameManager.start_game()
	_sync_background_music()
	_show_story_dialogue("V4_INTRO")


func _sync_background_music() -> void:
	_play_background_music(ESCAPE_MUSIC if GameManager.has_friend else HOTEL_MUSIC)


func play_finale_music() -> void:
	_play_background_music(FINALE_MUSIC)


func _play_background_music(track: AudioStream) -> void:
	if background_music.playing and background_music.stream == track:
		return
	background_music.stream = track
	background_music.play()


func _show_story_dialogue(dialogue_id: String) -> void:
	if not _active_dialogue_id.is_empty() or not GameManager.is_world_input_allowed():
		return
	_active_dialogue_id = dialogue_id
	$DeveloperOverlay.hide()
	$TaskLayer.hide()
	GameManager.set_modal_open(STORY_MODAL, true)
	if dialogue_id == TASK_02_INTRO:
		# Same A completion callback and offer contract; only the display is D-owned.
		$TaskLayer.show()
		$TaskLayer/HUD.hide()
		if not $TaskLayer/MonsterDialogue.show_dialogue("EYE:INTRO"):
			_active_dialogue_id = ""
			GameManager.set_modal_open(STORY_MODAL, false)
	elif dialogue_id == TASK_03_INTRO:
		if not dialogue.show_story_sequence(dialogue_id, preload("res://scenes/ui/story_revision.gd").beats("302_intro")):
			_active_dialogue_id = ""
			GameManager.set_modal_open(STORY_MODAL, false)
			$TaskLayer.show()
	else:
		dialogue.show_dialogue(dialogue_id)


func _on_dialogue_finished(dialogue_id: String) -> void:
	if dialogue_id == "LATE_ENDING" and background_music.stream == FINALE_MUSIC:
		background_music.stop()
	if dialogue_id != _active_dialogue_id:
		return
	_active_dialogue_id = ""
	$DeveloperOverlay.visible = "--developer-ui" in OS.get_cmdline_user_args()
	$TaskLayer.show()
	if dialogue_id == "V4_MANAGER_TALK":
		GameManager.complete_manager_intro()
	GameManager.set_modal_open(STORY_MODAL, false)
	if dialogue_id in [TASK_02_INTRO, TASK_03_INTRO]:
		GameManager.offer_task(GameManager.TASK_02_ID if dialogue_id == TASK_02_INTRO else GameManager.TASK_03_ID)
		_refresh_objective()
		return
	_show_notice("经理交谈完成 · 从右端楼梯上 2F，向右找到 201 房门接任务" if dialogue_id == "V4_MANAGER_TALK" else "到前台找经理，靠近后按 E 交谈")
	_refresh_objective()


func _sync_story_controls() -> void:
	if $World.get_child_count() > 0:
		$World.get_child(0).get_node("Player").set_movement_locked(not GameManager.is_world_input_allowed())


func _exit_tree() -> void:
	background_music.stop()
	background_music.stream = null
	notebook.close_help()
	bag.close_bag()
	GameManager.set_modal_open(STORY_MODAL, false)


func _on_state_changed(new_state: String) -> void:
	if new_state == "MENU":
		background_music.stop()
	elif new_state == "PLAYING" and background_music.playing:
		_sync_background_music()
	if new_state != "PLAYING":
		_autosave_pending = false
		if _escape_call_remaining > 0.0:
			_escape_call_remaining = 0.0
			_refresh_escape_call()
	if new_state in ["FAILED", "RESTORING", "LOADING", "MENU", "WON"]:
		notebook.close_help()
		bag.close_bag()
	_refresh_state_label(new_state)


func _refresh_state_label(state: String) -> void:
	state_label.text = tr("状态：%s · %dF · 已获：%d/3 · 双槽：%s · 当前：%s") % [
		state, GameManager.current_floor, CardManager.get_owned_cards().size(),
		CardManager.get_equipped_cards(), CardManager.active_card
	]


func _on_cards_changed() -> void:
	_on_state_changed(GameManager.game_state)
	_refresh_objective()


func _on_floor_changed(_number: int) -> void:
	var floor_node: Node = $World.get_child(0)
	_hotel_audio.bind_floor(floor_node)
	floor_node.get_node("EntranceLabel").visible = "--developer-ui" in OS.get_cmdline_user_args()
	floor_node.formatted_notice_requested.connect(_show_notice)
	floor_node.manager_talk_requested.connect(_on_manager_talk_requested)
	floor_node.task_offer_requested.connect($TaskLayer.open_offer)
	floor_node.task_reminder_requested.connect(_on_task_reminder_requested)
	floor_node.task_dialogue_requested.connect(_on_task_dialogue_requested)
	floor_node.floor_selection_requested.connect($TaskLayer.open_floor_selection)
	$TaskLayer.bind_interaction_floor(floor_node)
	_sync_monster_visuals()
	if _number < 4:
		_show_notice("E 交谈／楼梯／交付；工作处长按 E，Q 切换当前身份。")
	elif _number == 4 and not _escape_guidance_seen:
		_escape_guidance_seen = true
		_show_notice("先看清门里的住客，在安全处换好工作证。证件对不上，住客就会打给前台。")
	else:
		_show_notice("")
	_on_state_changed(GameManager.game_state)
	_refresh_objective()


func _on_task_offered(task_id: String) -> void:
	if GameManager.get_task_definition(task_id).has("instructions"):
		_show_notice(GameManager.get_task_definition(task_id)["instructions"])
	elif task_id == GameManager.TASK_01_ID:
		_show_notice("201 的客人提出清洁任务；请在面板中确认接受，接受后开始 210 秒计时。")
	elif task_id == GameManager.TASK_03_ID:
		_show_notice("302管理授权任务待接受：沿用经理证，装备并切为当前身份，到员工工作间批准。")
	elif task_id == GameManager.TASK_02_ID:
		_show_notice("202包裹任务待接受：一楼保安取证 → Q切保安 → 员工工作间领取 → 回202交付。")
	_refresh_objective()


func _on_tutorial_completed(task_id: String) -> void:
	if GameManager.get_task_definition(task_id).has("work_steps"):
		_show_notice(GameManager.get_task_view()["step"])


func _on_task_accepted(task_id: String) -> void:
	if GameManager.get_task_definition(task_id).has("instructions"):
		_show_notice(GameManager.get_task_definition(task_id)["instructions"])
		return
	if task_id == GameManager.current_task_id and GameManager.task_status == "ACTIVE":
		if task_id == GameManager.TASK_03_ID:
			_show_notice("沿用经理证，I装备／Q切当前经理 → 任意楼梯选择员工工作间，在审批台按E批准309。")
			return
		_show_notice("任务已接受：回一楼在保安身后取证，Q切保安身份，进入员工工作间领取包裹，再回202交付。" if task_id == GameManager.TASK_02_ID else "任务已接受：回 1F 取得保洁工作证，进入员工工作间领取清洁工具，返回201污渍处清理，最后交付。")


func _refresh_objective() -> void:
	if GameManager.current_floor >= 4 and GameManager.escape_view().active:
		objective_label.text = tr(GameManager.get_story_objective())
		return
	if GameManager.current_task_id in [GameManager.TUTORIAL_03_ID, GameManager.TUTORIAL_04_ID, GameManager.TUTORIAL_05_ID] or GameManager.LATE_TASKS.has(GameManager.current_task_id):
		var view := GameManager.get_task_view()
		objective_label.text = "%s · %s" % [view["name"], view["step"]]
		return
	if GameManager.current_task_id == GameManager.TASK_03_ID:
		objective_label.text = tr("当前目标：%s") % tr(_task_03_objective())
		return
	if GameManager.current_task_id == GameManager.TASK_02_ID:
		objective_label.text = tr("当前目标：%s") % tr(_task_02_objective())
		return
	if not GameManager.has_completed_manager_intro():
		objective_label.text = "当前目标：到 1F 前台找经理，靠近后按 E 交谈。"
		return
	match GameManager.task_status:
		"NONE":
			objective_label.text = "当前目标：向右找到本层的 201 房门。" if GameManager.current_floor == 2 else "当前目标：从右端楼梯上 2F，向右找到 201 房门。"
		"AVAILABLE":
			objective_label.text = "当前目标：在面板中接受 201 清洁任务；关闭后可在门前按 E 重开。"
		"ACTIVE":
			objective_label.text = "当前目标：回 1F，在保洁身后长按 E 取得工作证。" if not CardManager.has_card("CLEANER") else "当前目标：Q 切到保洁身份，回 2F 污渍处按住 E 1.5 秒清理。"
		"READY_TO_SUBMIT":
			objective_label.text = "当前目标：回 201 房门按 E 交付。"
		"COMPLETED":
			objective_label.text = "201已交付；向右到202接包裹任务。"
		"FAILED":
			objective_label.text = "任务失败；点击“重新挑战本任务”，回 201 重新接受。"


func _task_02_objective() -> String:
	match GameManager.task_status:
		"AVAILABLE": return "在202面板接受包裹任务，接受后开始180秒计时。"
		"ACTIVE":
			if not CardManager.has_card("SECURITY"):
				return "返回一楼，在保安身后长按E取得工作证。"
			return "到保管柜按E领取包裹。" if CardManager.active_card == "SECURITY" else "Q切到保安身份，再到保管柜按E领取包裹。"
		"READY_TO_SUBMIT": return "带包裹回202按E交付。"
		"COMPLETED": return "202已交付；继续到203完成房务申请教学。"
		"FAILED": return "重新挑战本任务，回202重新接受；201成果保留。"
	return "前往202。"


func _task_03_objective() -> String:
	match GameManager.task_status:
		"AVAILABLE": return "在302接受240秒授权任务。"
		"ACTIVE":
			if not CardManager.has_card("MANAGER"): return "回1F经理身后长按E取得工作证。"
			if not CardManager.get_equipped_cards().has("MANAGER"): return "I将经理证放入佩戴槽。"
			return "进入员工工作间，在审批台按E批准309。" if CardManager.active_card == "MANAGER" else "进入员工工作间，Q切为经理后审批。"
		"COMPLETED": return GameManager.get_story_objective() if GameManager.has_friend else "309登记已批准；直接进入309，寻找Terese。"
		"FAILED": return "回302重新接受；201／202成果保留。"
	return "前往3F的302。"


func _on_task_dialogue_requested(task_id: String) -> void:
	if GameManager.LATE_TASKS.has(task_id):
		$LateMainline.open_task_intro(task_id)
	elif task_id == GameManager.TASK_02_ID:
		_show_story_dialogue(TASK_02_INTRO)
	elif task_id == GameManager.TASK_03_ID:
		_show_story_dialogue(TASK_03_INTRO)


func _on_task_reminder_requested(task_id: String) -> void:
	if GameManager.LATE_TASKS.has(task_id): $LateMainline.show_reminder(task_id)
	else: $TaskLayer/TaskMonsterDialogue.show_task_reminder(task_id)


func _on_manager_talk_requested() -> void:
	if not GameManager.has_completed_manager_intro():
		_show_story_dialogue("V4_MANAGER_TALK")


func _show_notice(message: String, arguments: Array = []) -> void:
	_notice_template = message
	_notice_arguments = arguments
	_refresh_notice()


func _refresh_notice() -> void:
	if _notice_template.is_empty():
		return
	if _notice_arguments.is_empty():
		notice_label.text = tr(_notice_template)
		$TaskLayer/HUD.show_notice(notice_label.text)
		return
	var arguments := _notice_arguments.map(func(argument: String) -> String: return tr(argument))
	notice_label.text = tr(_notice_template) % arguments
	$TaskLayer/HUD.show_notice(notice_label.text)


func _on_game_failed(reason: String) -> void:
	if reason == "STAFF_CAUGHT":
		_show_notice("偷窃被发现 · 可重新挑战本任务")
	else:
		_show_notice("失败：%s", [reason])


func _on_escape_reported(room_id: String, first_call: bool) -> void:
	_show_notice("%s 已向前台举报。剩余时间 −10 秒。", [room_id])
	if first_call:
		_escape_call_remaining = ESCAPE_CALL_LINE_SECONDS * 2.0
		_refresh_escape_call()


func _refresh_escape_call() -> void:
	var line := ""
	if _escape_call_remaining > ESCAPE_CALL_LINE_SECONDS:
		line = tr("住客：前台吗？这儿有个证件对不上的。")
	elif _escape_call_remaining > 0.0:
		line = tr("前台：收到，我让保安抓紧过去。")
	$TaskLayer/HUD.set_ambient_dialogue(line)


func _on_escape_form_approved() -> void:
	_show_notice("离店单已批准。消防出口已解锁。")


func _on_identity_change_blocked(reason: String) -> void:
	if reason == "ESCAPE_GATE_ZONE":
		_show_notice("退回核验区外，再换好工作证。")
		return
	match reason:
		"NPC_OBSERVATION": _show_notice("有人正在看着你，不能在这里更换身份。先离开对方视线。")
		"CHECKER_RESTRICTION": _show_notice("核验区内不能调整证件。先退到安全工作台，再按I换证。")


func _on_safe_return_started(reason: String) -> void:
	_show_notice("普通门警告：%s · 已退回本层左侧楼梯，请观察后重试", [reason])

func _open_bag_from_toolbar() -> void:
	if not GameManager.is_world_input_allowed(): return
	var restricted: String = $World.get_child(0).get_identity_restriction_room() if $World.get_child_count()>0 else ""
	if restricted.is_empty():
		bag.open_bag()
	else:
		_show_notice("核验区内不能调整证件。先退到安全工作台，再按I换证。")


func _open_notebook_from_toolbar() -> void:
	if GameManager.is_world_input_allowed():
		notebook.open_help()

static var memory_validation_error := ""
static func _memory_validation_reject(reason: String) -> bool:
	memory_validation_error = reason
	push_warning("MEMORY_VALIDATION: " + reason)
	return false

func get_memory_validation_diagnostic() -> String:
	var reasons: Array[String] = [memory_validation_error, GameManager.memory_validation_error, CardManager.memory_validation_error]
	for owner: Script in [preload("res://scenes/ui/memory_history.gd"), preload("res://scenes/ui/carol_ui_flow.gd"), preload("res://scenes/levels/floor.gd"), preload("res://scenes/doors/door_scheduler.gd"), preload("res://scenes/doors/monster_door.gd"), preload("res://scenes/player/run_stamina.gd")]:
		if not owner.memory_validation_error.is_empty(): reasons.append(owner.memory_validation_error)
	return " | ".join(reasons.filter(func(reason: String): return not reason.is_empty()))
