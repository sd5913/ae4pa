extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var sound: Node = main.get_node_or_null("HotelAudio")
	if sound == null:
		printerr("FAIL: hotel audio is missing")
		quit(1)
		return
	main._start_session()
	main.dialogue._finish()
	_check(AudioServer.get_bus_index(&"Music") >= 0 and AudioServer.get_bus_index(&"SFX") >= 0 and AudioServer.get_bus_index(&"Ambience") >= 0, "three separate audio buses")
	var saved: Dictionary = main.capture_memory_document_state()
	var game: Node = root.get_node("GameManager")
	game.escape_gate_passed.emit()
	_check(sound.get_node("Feedback").stream.resource_path.ends_with("gate_passed.wav"), "gate pass has its own cue")
	game.escape_form_picked_up.emit()
	game.escape_form_approved.emit()
	_check(sound.get_node("Feedback").stream.resource_path.ends_with("paper_pickup.wav"), "paper precedes approval")
	await create_timer(0.24).timeout
	_check(sound.get_node("Feedback").stream.resource_path.ends_with("escape_approved.wav"), "approval follows pickup")
	game.escape_reported.emit("401", false)
	_check(sound.get_node("Report").stream.resource_path.ends_with("escape_report.wav"), "reports use the existing dial sound")
	var cards: Node = root.get_node("CardManager")
	cards.collect_card("SECURITY")
	cards.equip_card("SECURITY", 0)
	_check(sound.get_node("Feedback").stream.resource_path.ends_with("credential_changed.wav"), "actual equipment change makes a cue")
	var floor_node: Node = main.get_node("World").get_child(0)
	floor_node.card_acquired.emit("SECURITY")
	_check(sound.get_node("Feedback").stream.resource_path.ends_with("credential_stolen.wav"), "floor card acquisition makes a cue")
	game.task_completed.emit(game.TASK_01_ID)
	_check(sound.get_node("Feedback").stream.resource_path.ends_with("task_delivered.wav"), "task completion makes a cue")
	var rain: AudioStreamPlayer = sound.get_node("Rain")
	_check(not rain.playing and rain.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "rain is quiet indoors and set to loop outdoors")
	_check(main.dialogue.show_story_sequence("AUDIO_TEST", preload("res://scenes/ui/story_revision.gd").beats("ending"), "exterior"), "exterior scene opens")
	await create_timer(0.08).timeout
	_check(rain.playing, "real exterior background starts rain")
	main.dialogue._finish()
	await create_timer(0.55).timeout
	_check(not rain.playing, "rain fades after leaving exterior")
	Input.action_press("move_right")
	await create_timer(0.44).timeout
	Input.action_release("move_right")
	_check(sound.get_node("PlayerStep").stream != null, "actual corridor movement plays player steps")
	var escape: RefCounted = game.get("_escape")
	escape.begin()
	game._load_floor(4)
	floor_node = main.get_node("World").get_child(0)
	floor_node.player.global_position.x = floor_node.get_node("DoorRoot/Room401").global_position.x - 240.0
	await physics_frame
	await process_frame
	await process_frame
	_check(sound.get_node("Door").stream != null, "nearby door state change plays hinge")
	game._process(200.0)
	_check(sound.get_node("Chase").stream.resource_path.ends_with("chase_warning.wav"), "real timer expiry plays the chase warning")
	await create_timer(0.45).timeout
	var guard_step: AudioStreamPlayer = sound.get_node("GuardStep")
	_check(guard_step.stream != null and guard_step.volume_db > -30.0, "approaching guard footsteps are audible")
	game.set_modal_open("PAUSE", true)
	_check(not guard_step.playing and not sound.get_node("PlayerStep").playing, "pause stops both step channels")
	game.set_modal_open("PAUSE", false)
	escape.enter_next_floor()
	game._load_floor(5)
	await process_frame
	_check(not sound.get_node("Chase").playing and not guard_step.playing, "chase transfer does not replay alarm or skip grace")
	game.game_failed.emit("ESCAPE_CAUGHT")
	_check(sound.get_node("Chase").stream.resource_path.ends_with("guard_caught.wav"), "caught cue replaces warning")
	_check(main.restore_memory_document({"state": saved}), "real memory restores")
	_check(not sound.get_node("Report").playing and not sound.get_node("Feedback").playing and not sound.get_node("Chase").playing, "memory restore does not replay cues")
	main._show_menu()
	_check(not sound.get_node("Chase").playing, "menu clears chase cue")
	await create_timer(0.15).timeout
	main.queue_free()
	await process_frame
	for failure in failures: printerr("FAIL: " + failure)
	if failures.is_empty(): print("PASS: audio buses, event cues, pickups, rain, movement, door, chase and pause")
	quit(0 if failures.is_empty() else 1)

func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
