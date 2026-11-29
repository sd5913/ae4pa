extends "res://scenes/tests/core/five_monster_main_flow_smoke.gd"
## Extends the real new-game five-monster flow, without prerequisite API fixtures.
## Positions/staff facing/task clock remain explicit deterministic test controls.
## Later ordinary door schedulers stay active; selected work/approach points are safe.

func end() -> void:
	if not failures.is_empty():
		await _finish_chain()
		return
	var music: AudioStreamPlayer = main.get_node("BackgroundMusic")
	_check_music(music, "the_haunted_ballroom_1.mp3")
	await move_to(floor_node().get_node("DoorRoot/Room302").position.x - 116)
	check(main.dialogue.visible, "full run enters real302 intro")
	await drain_story()
	board.get("_accept_button").pressed.emit()
	await settle()
	await equip("MANAGER")
	await work("Register309")
	await drain_story() # Read the new registration result before returning to world input.
	check(g.get_completed_task_ids().has(g.TASK_03_ID), "full run really approves309")
	check(floor_node()._hub._layers.registration_309.visible, "302 approval has explicit success feedback")
	check("309" in main.get_node("TaskLayer/HUD/%Objective").text and "Terese" in main.get_node("TaskLayer/HUD/%Objective").text, "302 completion names309 and the rescue objective")
	await move_to(2850)
	check(c.active_card=="MANAGER","309 rescue keeps manager identity after approval, no redundant switch")
	await move_to(floor_node().get_node("Interactions/RescuePoint").position.x)
	await tap()
	await create_timer(0.8).timeout
	var host: Node = main.get_node("Room309Reunion")
	check(is_instance_valid(host.cg), "full run opens actual309 CG")
	if not is_instance_valid(host.cg):
		await _finish_chain()
		return
	_check_music(music, "the_haunted_ballroom_1.mp3")
	for i in range(60):
		if not is_instance_valid(host.cg): break
		if host.cg.get("_transitioning"): await create_timer(0.5).timeout
		await tap()
	check(g.has_friend and floor_node().has_node("Persica"), "full run actual revised rescue enables follower")
	_check_music(music, "propulsive_tension_2.mp3")
	check(main.dialogue.visible and main.dialogue.get("_dialogue_id") == "LATE_ALARM", "rescue hands off to the alarm without leaking world input")
	check(not g.escape_view().active, "309 and alarm do not start the escape clock")
	await drain_story()
	await travel(4)
	check(g.escape_view().remaining == 150.0 and not g.can_offer_task(g.TASK_04_ID), "first actual 4F entry starts 150 seconds without 403")
	check(not g.get_available_floors().has(5), "5F is locked until all five gates pass")
	var run: RefCounted = g.get("_escape")
	# Pin the reported long-nose case on 5F while the 4F draw stays random.
	run.rooms["501"] = "NOSE"
	var assignments: Dictionary = run.rooms.duplicate()
	var required: Dictionary = run.CARDS
	var room_x: float = floor_node().get_node("DoorRoot/Room401").position.x
	await move_to(room_x - 245)
	check(floor_node().get_node("DoorRoot/Room401/Door").door_state == "OPEN", "resident appears before the gate")
	var wrong: String = "SECURITY" if required[run.rooms["401"]] != "SECURITY" else "MANAGER"
	await equip(wrong)
	await move_to(room_x - 103)
	check(player().position.x < room_x and not g.escape_room_passed("401") and run.remaining == 140.0, "wrong identity blocks and reports once")
	var notice: Label = main.get_node("TaskLayer/HUD/%Notice")
	check(notice.text == "住客：前台吗？这儿有个证件对不上的。" and g.is_world_input_allowed(), "first report shows the full guest line without a modal")
	main._process(1.6)
	check(notice.text == "前台：收到，我让保安抓紧过去。" and g.is_world_input_allowed(), "front desk replies without freezing world input")
	main._process(1.6)
	check(notice.text.contains("−10"), "HUD returns to the deduction notice")
	await settle()
	check(run.remaining == 140.0, "staying in one check does not charge a second report")
	await move_to(room_x - 200)
	var other_wrong: String = "CLEANER" if required[run.rooms["401"]] != "CLEANER" else "MANAGER"
	await equip(other_wrong)
	await move_to(room_x - 103)
	check(run.remaining == 130.0 and notice.text.contains("−10"), "returning with an incorrect credential reports again without replaying the call")
	await _pass_escape_gates(["401"])
	await move_to(room_x + 160)
	await equip(wrong)
	await move_to(room_x + 100)
	check(run.remaining == 120.0 and g.escape_room_passed("401"), "turning back into a cleared gate with the wrong credential is reported")
	check(not floor_node().get_node("DoorRoot/Room401/Door").is_physics_processing(), "bag and modal transitions do not re-enable legacy door rules")
	await _pass_escape_gates(["401", "402", "403", "404", "405"])
	var saved_clock: float = run.remaining
	await move_to(floor_node().get_stair_interaction_center(true))
	await tap()
	check(g.escape_view().remaining == saved_clock and not g.can_offer_task(g.TASK_05_ID), "ordinary 5F entry preserves clock and has no 501 task")
	var point := Marker2D.new()
	point.name = "EscapeApprovalPoint"
	point.position = Vector2(95, 560)
	floor_node().get_node("Interactions").add_child(point)
	await move_to(point.position.x)
	await equip("MANAGER")
	await tap()
	check(g.escape_view().form == 0, "can't approve before pickup")
	await move_to(floor_node().get_node("Interactions/EscapeFormPickup").position.x)
	await tap()
	check(g.escape_view().form == 1, "actual E picks up form")
	await move_to(point.position.x)
	await equip("CLEANER")
	await tap()
	check(g.escape_view().form == 1, "wrong active identity cannot approve")
	await equip("MANAGER")
	await tap()
	check(g.escape_view().form == 2, "manager approves with E")
	check(floor_node().exit_point.get_node("ExitStatusLight").color == Color("62dc8a"), "approval turns the exit light green")
	check(not g.can_escape(), "approval neither teleports Carol nor bypasses gates")
	g._process(1.0)
	check(run.remaining == saved_clock - 1.0, "the shared clock continues after approval")
	run.remaining = 0.0
	await move_to(90)
	await create_timer(0.45).timeout
	check(g.game_state == "FAILED" and floor_node().has_node("EscapeGuard"), "physical guard contact triggers failure")
	var guard_art: Node = floor_node().get_node("EscapeGuard").get_child(0)
	var lobby: Node = load("res://scenes/levels/floor_1.tscn").instantiate()
	var lobby_guard: Node = lobby.get_node("StaffRoot/SecuritySlot/Staff")
	check(guard_art.get_script() == lobby_guard.get_node("Artwork").get_script() and guard_art.character_id == lobby_guard.card_id.to_lower(), "chase uses the actual 1F guard artwork")
	lobby.free()
	var prior_cards: Dictionary = c.export_snapshot()
	main.get_node("TaskLayer")._on_retry_requested()
	await settle()
	check(g.game_state == "PLAYING" and g.current_floor == 4 and g.has_friend and floor_node().has_node("Persica"), "failure UI retries from 4F with Terese")
	check(run.remaining == 150.0 and run.form == 0 and run.reported.is_empty() and run.passed.is_empty() and run.rooms == assignments and c.export_snapshot() == prior_cards, "retry resets the attempt and preserves assignments and cards")
	await _pass_escape_gates(["401", "402", "403", "404", "405"])
	await move_to(floor_node().get_stair_interaction_center(true))
	run.remaining = 0.0
	await move_to(floor_node().get_stair_interaction_center(true))
	await tap()
	check(g.escape_view().chase and g.escape_view().grace > 0 and g.game_state == "PLAYING", "5F inherits active chase with arrival grace")
	check(not floor_node().has_escape_approval_point(), "playtest 5F has no formal staff-room approval point")
	await move_to(floor_node().get_node("Interactions/EscapeFormPickup").position.x)
	await equip("CLEANER")
	await tap()
	check(g.escape_view().form == 2, "actual pickup without a staff room approves immediately as cleaner during chase")
	await _pass_escape_gates(["501", "502", "503"])
	_check_music(music, "propulsive_tension_2.mp3")
	await travel_exit()
	check(g.game_state == "WON" and main.dialogue.get("_dialogue_id") == "LATE_ENDING" and not main.get_node("MenuLayer/Win").visible, "actual EXIT plays the rain ending before showing success")
	var finale := music.stream as AudioStreamMP3
	check(music.playing and finale != null and not finale.loop and finale.resource_path.get_file() == "the_final_word.mp3",
		"the finale chapter card switches to The Final Word once")
	await drain_story()
	check(not music.playing, "the finale score stops when the dialogue ends")
	check(g.game_state == "WON" and main.get_node("MenuLayer/Win").visible, "normal new game through all eight tasks/309 to actualEXIT success")
	main._show_menu()
	check(not music.playing, "returning to the menu stops background music")
	main._start_session()
	_check_music(music, "the_haunted_ballroom_1.mp3")
	main._show_menu()
	await create_timer(0.15).timeout
	await _finish_chain()

func _pass_escape_gates(rooms: Array[String]) -> void:
	for id: String in rooms:
		var room_x: float = floor_node().get_node("DoorRoot/Room" + id).position.x
		await move_to(room_x - 200)
		var kind: String = g.get_room_monster(id)
		var card: String = preload("res://scripts/escape_run.gd").CARDS[kind]
		await equip(card)
		await move_to(room_x - 104)
		check(g.escape_room_passed(id), "matching current card passes gate " + id)


func _check_music(player: AudioStreamPlayer, filename: String) -> void:
	var track := player.stream as AudioStreamMP3
	check(player.playing and track != null and track.loop and track.resource_path.get_file() == filename,
		"looping background music plays " + filename)

func travel_exit() -> void:
	await move_to(floor_node().exit_point.global_position.x)
	var companion: Node2D = floor_node().get_node("Persica")
	companion.global_position.x = player().global_position.x - 300.0
	check(not g.request_escape(), "EXIT waits for Terese to arrive")
	companion.snap_to_player() # Position fixture mirrors the follower catching up normally.
	await tap()
	await capture("full_escape")

func _finish_chain() -> void:
	if failures.is_empty(): print("PASS: full_mainline_escape from normal new game, real 309 CG, escape gates, chase, retry, approval fixture and real EXIT")
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
