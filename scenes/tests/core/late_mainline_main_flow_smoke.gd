extends SceneTree
## Formal main scene/B components/E/UI. Earlier tutorial/309 facts, positions,
## staff facing, ordinary door phases and task clock are explicit fixtures.
var failures: Array[String] = []
var game: Node
var cards: Node
var main: Node
var won_count := 0
var prior_cards: Dictionary

func _initialize() -> void:
	create_timer(90).timeout.connect(func() -> void: print("FAIL: late main flow exceeded90 seconds"); quit(1))
	call_deferred("_run")
func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _floor() -> Node: return main.get_node("World").get_child(0)
func _player() -> Node2D: return _floor().get_node("Player")
func _settle() -> void:
	for i in range(5): await physics_frame
	await process_frame
func _key(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	await _settle()
func _tap(action: String = "interact") -> void:
	await _key(action, true)
	await _key(action, false)
func _quiet_doors() -> void:
	_floor().get("_door_scheduler").set_process(false)
	for door: Node in _floor().get("_doors"): door.set_managed_state("CLOSED")
func _read_story() -> void:
	for i in range(40):
		if not main.dialogue.visible: return
		await _tap()
	_expect(false, "Story closes with actual input")
func _accept() -> void:
	var board: Control = main.get_node("TaskLayer/MissionBoard")
	_expect(board.visible, "Real task board opens")
	board.get("_accept_button").pressed.emit()
	await _settle()
	_expect(game.get("_open_modals").is_empty(), "Accepting does not auto-open a second reminder dialogue")
func _retry() -> void:
	# Timeout dialogue deliberately precedes the original retry menu.
	var presentation: Node = main.get_node("MenuLayer/Bag/CarolUIFlow")
	for i in range(40):
		if presentation.get("_mode") == "": break
		await _tap()
	_expect(presentation.get("_mode") == "" and main.get_node("TaskLayer/Failure").visible, "Failure dialogue finishes before clicking the visible retry menu")
	main.get_node("TaskLayer/Failure/%RetryButton").pressed.emit()
	await _settle()
	_quiet_doors()
func _patrol() -> Node:
	var staff: Node = _floor().get_node("StaffRoot/PatrolSlot/Staff")
	staff.set_cleaner_behavior_enabled(false) # Freeze the patrol before positioning the theft fixture.
	staff.facing_direction = 1
	for name in ["TurnTimer", "TurnWarningTimer", "BehaviorTimer", "SuspicionTimer"]: staff.get_node(name).stop()
	return staff
func _travel(destination: int) -> void:
	_player().position.x = _floor().get_stair_interaction_center(destination > game.current_floor)
	await _settle()
	_expect(game.request_floor_travel(destination), "Legal stair travel to %dF" % destination)
	await _settle()
	_quiet_doors()
func _enter_staff() -> void:
	_player().position.x = _floor().get_stair_interaction_center(false)
	await _settle()
	_expect(await _floor().change_service_area(true), "501 approval uses the shared STAFF room")
	await _settle()

func _leave_staff() -> void:
	_expect(await _floor().change_service_area(false), "Approval returns to the original 501 corridor")
	await _settle()

func _capture(name: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args(): return
	await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("AE4PA_DELIVERY_EVIDENCE")
	if path.is_empty(): path = "res://docs/qa_evidence/a_late_mainline_20261121/screenshots"
	DirAccess.make_dir_recursive_absolute(path)
	root.get_texture().get_image().save_png(path + "/" + name + ".png")

func _run() -> void:
	var english := "--english" in OS.get_cmdline_user_args()
	if english:
		root.size = Vector2i(960, 540)
	root.get_node("Localization").set_language("en" if english else "zh_CN")
	game = root.get_node("GameManager")
	cards = root.get_node("CardManager")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _settle()
	var menu: Control = main.get_node("MenuLayer/MainMenu")
	menu.call("_finish_opening") # This flow smoke starts at gameplay; cover motion has a separate test.
	menu.get_node("%StartButton").pressed.emit()
	main.dialogue._finish()
	game.complete_manager_intro()
	game.set_process(false)
	# Earlier six completions are a disclosed fixture; regression suites cover them.
	game.get("_completed_task_ids").assign(game.TUTORIAL_TASKS + [game.TASK_03_ID])
	game.get("_world_flags").merge({"registration_309_approved": true, "passage_201_unlocked": true, "passage_202_unlocked": true, "passage_203_unlocked": true, "passage_204_unlocked": true, "passage_205_unlocked": true})
	game.current_task_id = game.TASK_03_ID
	game.task_status = "COMPLETED"
	for kind in ["NOSE", "EYE", "HAT", "EAR", "CHECKER"]: game.get("_seen_monsters")[kind] = true
	for card in ["CLEANER", "SECURITY", "MANAGER"]: cards.collect_card(card)
	game._load_floor(3)
	await _settle()
	# Acquisition is collection-only; equip the fixture explicitly at the arrival point.
	_expect(cards.equip_card("CLEANER", 0) and cards.equip_card("SECURITY", 1), "Fixture manually equips the two tutorial slots")
	await _settle()
	# Read it through the normal input path before attempting stair travel.
	var equipment_dialogue: Node = main.get_node("MenuLayer/Bag/CarolUIFlow")
	for i in range(40):
		if equipment_dialogue.get("_mode") != "equipment": break
		await _tap()
	_expect(equipment_dialogue.get("_mode") == "" and equipment_dialogue.get("_tutorial_seen"), "Fixture reads the real two-slot tutorial before stair travel")
	_quiet_doors()
	_expect(not game.get_available_floors().has(4), "Registration alone cannot reach4F")
	_expect(game.rescue_friend(), "Explicit completed-rescue callback fixture")
	_expect("4F" in main._task_03_objective(), "Rescue objective points to 4F")
	await _travel(4)
	_expect(game.current_floor == 4 and game.escape_view().active and game.escape_view().remaining == 150.0, "4F starts the shared clock")
	_expect(not game.can_offer_task(game.TASK_04_ID) and not game.get_available_floors().has(5), "old 403 is retired and gates control the next floor")
	game.set_modal_open("TEST_MODAL", true)
	game._process(15.0)
	_expect(game.escape_view().remaining == 150.0, "open modals freeze the escape clock")
	game.set_modal_open("TEST_MODAL", false)
	game._process(15.0)
	_expect(game.escape_view().remaining == 135.0, "world input resumes the escape clock")
	var landing: Node2D = _floor()
	landing.player.global_position.x = landing.get_stair_interaction_center(false)
	await _tap()
	await create_timer(0.4).timeout
	_expect(landing.is_in_service_hub(), "4F left stair still opens the shared workroom")
	game._process(1.0)
	_expect(game.escape_view().remaining == 134.0, "shared workroom stays on the escape timer")
	landing.player.global_position.x = landing._hub.get_station_position("HUB_EXIT").x
	await _tap()
	await create_timer(0.4).timeout
	_expect(not landing.is_in_service_hub(), "shared workroom returns to the same 4F stair")
	landing.player.global_position.x = 420.0
	game._process(134.0)
	await _settle()
	var guard := landing.get_node_or_null("EscapeGuard") as Node2D
	_expect(guard != null and guard.visible, "guard appears in the corridor after time expires")
	landing.player.global_position.x = landing.get_stair_interaction_center(false)
	await _tap()
	await create_timer(0.4).timeout
	_expect(landing.is_in_service_hub() and guard != null and not guard.visible, "corridor guard stays out of the shared workroom")
	await _finish()

func _finish() -> void:
	if failures.is_empty(): print("PASS: late_mainline_main_flow")
	for message in failures: print("FAIL: ", message)
	main.queue_free()
	await create_timer(0.15).timeout
	quit(0 if failures.is_empty() else 1)
