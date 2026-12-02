extends SceneTree
## Real main-scene fixture: no task completion or changes to patrol rules.
var failures := 0
var evidence := OS.get_environment("AE4PA_MANAGER_EVIDENCE")

func _initialize() -> void:
	create_timer(55).timeout.connect(func(): printerr("Manager review timed out"); quit(1))
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(1280, 720)
	for i in range(5): await process_frame
	main._start_session()
	main.dialogue._finish()
	for i in range(5): await process_frame
	if main.dialogue.visible: main.dialogue._finish()
	var game := root.get_node("GameManager")
	game.complete_manager_intro()
	game.set_process(false)
	var floor_node: Node = main.get_node("World").get_child(0)
	var staff: Node2D = floor_node.get_node("StaffRoot/ManagerSlot/Staff")
	var art: Node2D = staff.get_node("Artwork")
	floor_node.player.global_position.x = staff.global_position.x - 180
	# Exercise both endpoints and every stationary state without cycling the two cels.
	staff.set_process(false)
	staff.set_physics_process(false)
	for timer in ["TurnTimer", "TurnWarningTimer", "BehaviorTimer", "SuspicionTimer"]:
		staff.get_node(timer).stop()
	for direction in [-1, 1]:
		staff.position.x = staff._cleaner_home_position.x + (0.0 if direction < 0 else staff.cleaner_walk_distance)
		staff.facing_direction = direction
		staff._update_facing_visual()
		for state in ["CLEANING", "TURN_TO_CART", "ORGANIZING", "TURN_TO_CLEAN", "SUSPICIOUS", "CAUGHT"]:
			staff.set("_is_suspicious", state == "SUSPICIOUS")
			staff.set("_is_alerted", state == "CAUGHT")
			staff._set_cleaner_state(state)
			art.set_walking(false)
			var pose: Dictionary = art.get_render_pose()
			check(pose.texture.resource_path.ends_with("manager_walk_stop_turn_r2l_8frames_v1.png"), "new stationary sheet: " + state)
			var index := 4 if direction < 0 else 2
			check(pose.source.position == Vector2(index % 4, index / 4) * pose.source.size, "approved cel: " + state)
			var bounds: Rect2 = art._refreshed._data.standing_bounds[index]
			var ratio: float = pose.destination.size.y / pose.source.size.y
			check(absf(pose.destination.position.y + bounds.end.y * ratio) < 0.01, "feet planted: " + state)
			check(absf(bounds.size.y * ratio - 190.0) < 0.01, "190px height: " + state)
			if not evidence.is_empty() and DisplayServer.get_name() != "headless":
				DirAccess.make_dir_recursive_absolute(evidence)
				for i in range(3): await process_frame
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png(evidence.path_join("manager_%s_%d.png" % [state.to_lower(), direction])) == OK, "save screenshot")
	staff.set("_is_suspicious", false)
	staff.set("_is_alerted", false)
	staff.position = staff._cleaner_home_position
	# Resume actual patrol and sample every rendered frame, including stop/turn boundaries.
	staff.set_process(true)
	staff.set_physics_process(true)
	staff._set_cleaner_state("CLEANING")
	staff.get_node("BehaviorTimer").start(0.1)
	var seen := {}
	var elapsed := 0.0
	while elapsed < 18.0:
		await process_frame
		elapsed += main.get_process_delta_time()
		var pose: Dictionary = art.get_render_pose()
		check(pose.get("new_art", false), "no legacy frame during actual patrol")
		if not art._walking:
			var left_stop: bool = staff.position.x < staff._cleaner_home_position.x + staff.cleaner_walk_distance * 0.5
			var index := 4 if left_stop else 2
			check(pose.source.position == Vector2(index % 4, index / 4) * pose.source.size, "one fixed cel per actual endpoint")
		seen[staff.get_cleaner_behavior_state()] = true
	for state in ["CLEANING", "TURN_TO_CART", "WALK_TO_CART", "ORGANIZING", "TURN_TO_CLEAN", "WALK_TO_CLEAN"]:
		check(seen.has(state), "actual patrol visits " + state)
	print("MANAGER_STANDING_REVIEW: ", "PASS" if failures == 0 else "FAIL", " states=", seen.keys())
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
