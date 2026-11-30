extends SceneTree
var failures: Array[String] = []
var evidence := OS.get_environment("AE4PA_SECURITY_EVIDENCE")
var captures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message); printerr("FAIL: " + message)
func settle(count: int = 5) -> void:
	for i in range(count): await process_frame
func shots(name: String, art: Node) -> void:
	if DisplayServer.get_name() == "headless" or evidence.is_empty(): return
	art.set_process(false) # Pose fixture; movement timing assertions run separately.
	art.set_physics_process(false)
	for locale: String in ["zh_CN", "en"]:
		root.get_node("Localization").set_language(locale)
		for size: Vector2i in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
			root.size = size
			DisplayServer.window_set_size(size)
			await settle()
			RenderingServer.force_draw(false)
			check(root.get_texture().get_image().save_png(evidence.path_join("%s_%s_%dx%d.png" % [name,locale,size.x,size.y])) == OK,"capture")
			captures += 1
	art.set_process(true)
	art.set_physics_process(true)
func run() -> void:
	if not evidence.is_empty(): DirAccess.make_dir_recursive_absolute(evidence)
	var motion = load("res://scenes/security_motion.gd").new()
	motion.face(-1)
	check(motion.facing == -1 and not motion.turning,"initial facing snaps without a false turn")
	motion.advance(0.1,true,false)
	check(motion.pose(200).animation == "walk_left", "left walk uses new left atlas")
	motion.face(1,0.4)
	motion.advance(0.19,false,false)
	check(motion.turning and motion.pose(200).animation == "walk_turn_ltr" and motion.pose(200).frame == 2,"walk turn holds the left three-quarter frame")
	motion.face(-1)
	motion.advance(0.22,false,false)
	check(motion.turning and motion.turn_from == 1,"rapid reversal queues a return turn without flickering")
	motion.advance(1.0,false,false)
	check(not motion.turning and motion.facing == -1,"queued turn settles at most recent direction")
	for from_direction: int in [1,-1]:
		var single = load("res://scenes/security_motion.gd").new()
		single.face(from_direction)
		single.advance(0.05,true,false)
		single.face(-from_direction,0.4)
		for tick in range(7):
			single.advance(0.05,false,false)
			check(single.turning and single.pose(185).frame == 2,"entire walk warning uses one three-quarter frame without front poses")
		check(single.turn_duration == 0.4 and single.facing == from_direction,"walk visual keeps original facing and warning duration")
		single.advance(0.06,true,false)
		check(not single.turning and single.facing == -from_direction and single.pose(185).animation == ("walk_left" if from_direction > 0 else "walk_right"),"one-frame turn goes directly into opposite walk")
	for running: bool in [false,true]:
		motion.advance(0.0,true,running)
		var frames := {}
		for i in range(96): # Slow patrol takes two seconds to cover its eight poses.
			motion.advance(0.025,true,running)
			frames[motion.pose(200).frame] = true
		check(frames.size() == 8,"all eight locomotion frames are reachable")
		check(motion.pose(200).animation.begins_with("run" if running else "walk"),"walk/run selector")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await settle()
	main.get_node("MenuLayer/MainMenu")._finish_opening()
	main._start_session()
	main.dialogue.cancel_presentation()
	main._on_dialogue_finished("V4_INTRO")
	var game := root.get_node("GameManager")
	game.set_process(false) # Explicit visual fixture; do not run the task clock.
	var world: Node = main.get_node("World")
	var floor_node: Node = world.get_child(0)
	var staff: Node = floor_node.get_node("StaffRoot/SecuritySlot/Staff")
	var art: Node = staff.get_node("Artwork")
	floor_node.player.position.x = 550.0
	floor_node.player.set_physics_process(false)
	staff.get_node("BehaviorTimer").stop()
	staff._start_cleaner_walk(true)
	await create_timer(0.15).timeout
	check(not art.security_running and art.get_render_pose().animation == "walk_right","real 1F security uses walking frames while patrolling")
	check(staff.position.x > 0 and art.scale.x == 1.0,"patrol moves with unmirrored render transform")
	await shots("1f_walk",art)
	staff._prepare_cleaner_walk(false)
	check(staff.facing_direction == 1 and art._security.turning,"visual warning starts without changing logical facing early")
	art._security.advance(0.2,false,false)
	check(art.get_render_pose().frame == 2,"real right-to-left walk warning holds a single half-side frame")
	await shots("1f_turn",art)
	await create_timer(0.5).timeout
	check(staff.facing_direction == -1 and not art._security.turning,"original turn timer commits facing and the visual settles")
	await shots("1f_walk_left",art)
	staff._prepare_cleaner_walk(true)
	art._security.advance(0.2,false,false)
	check(art.get_render_pose().animation == "walk_turn_ltr" and art.get_render_pose().frame == 2,"real left-to-right walk warning holds its matching half-side frame")
	await shots("1f_turn_ltr",art)
	await create_timer(0.5).timeout
	check(staff.facing_direction == 1 and not art._security.turning,"left-to-right half-side warning resumes right walking on the original timer")
	for number in [4,5]:
		# The real floor switch disconnects world interaction observers before
		# freeing the floor; preserve that order in this focused visual fixture.
		for node in main.find_children("*", "", true, false):
			if node.has_method("_disconnect_sources"): node._disconnect_sources()
		world.remove_child(floor_node)
		floor_node.queue_free()
		await settle()
		game.current_floor = number
		game._escape.begin()
		game._escape.remaining = 0.0
		floor_node = load("res://scenes/levels/floor_%d.tscn" % number).instantiate()
		world.add_child(floor_node)
		floor_node.set_process(false)
		floor_node.set_physics_process(false)
		floor_node.player.set_physics_process(false)
		floor_node.player.position.x = 900.0
		game._escape.guard_x = 600.0
		floor_node._update_escape_guard()
		art = floor_node._escape_guard.get_node("Artwork")
		for i in range(12):
			game._escape.guard_x += 2.0
			floor_node._update_escape_guard()
			await process_frame
		check(art.security_running and art.get_render_pose().animation == "run_right","real %dF chasing guard uses running frames" % number)
		check(is_equal_approx(floor_node._escape_guard.position.x,game._escape.guard_x),"visual does not move logical guard")
		await shots("%df_run" % number,art)
		floor_node.player.position.x = 300.0
		floor_node._update_escape_guard()
		art._security.advance(0.35,true,true)
		check(art.get_render_pose().animation == "run_turn_rtl","chasing reversal uses the running turn")
		await shots("%df_turn" % number,art)
		art._security.advance(1.0,true,true)
		check(art.get_render_pose().animation == "run_left","chasing turn returns to left run loop")
		await shots("%df_run_left" % number,art)
		var phase: float = art._security.phase
		game.set_modal_open("SECURITY_REVIEW",true)
		await settle()
		check(art._security.phase == phase,"modal freezes security animation")
		game.set_modal_open("SECURITY_REVIEW",false)
	check(load("res://scripts/escape_run.gd").GUARD_SPEED == 175.0 and load("res://scripts/escape_run.gd").CAPTURE_RADIUS == 24.0,"pursuit rules unchanged")
	main.queue_free()
	await create_timer(0.1).timeout
	print("SECURITY_MOTION: %s; %d captures" % ["PASS" if failures.is_empty() else "FAIL",captures])
	quit(0 if failures.is_empty() else 1)
