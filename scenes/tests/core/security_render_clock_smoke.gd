extends SceneTree
## Explicit physics/render scheduling fixture: four render ticks per movement tick.
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message); printerr("FAIL: " + message)
func run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in range(5): await process_frame
	main.get_node("MenuLayer/MainMenu")._finish_opening()
	main._start_session()
	main.dialogue._finish()
	root.get_node("GameManager").complete_manager_intro()
	# Intro/modal blocks the visual clock while the Staff timer can finish.
	var staff = main.get_node("World").get_child(0).get_node("StaffRoot/SecuritySlot/Staff")
	var patrol_art = staff.get_node("Artwork")
	staff.get_node("BehaviorTimer").stop()
	staff.position.x += 50.0 # Start mid-patrol so returning home really moves.
	patrol_art._previous_x = staff.global_position.x
	staff._prepare_cleaner_walk(false)
	check(patrol_art._security.turning,"patrol turn begins before intro lock")
	root.get_node("GameManager").set_modal_open("GUARD_STARTUP_TEST",true)
	patrol_art._physics_process(0.5)
	check(patrol_art._security.turning,"intro lock freezes the visual turn clock")
	staff._on_behavior_timer_timeout()
	check(not patrol_art._security.turning and patrol_art._security.facing == -1,"owner walk start commits facing even if visual clock was frozen")
	root.get_node("GameManager").set_modal_open("GUARD_STARTUP_TEST",false)
	staff._process(1.0/60.0)
	patrol_art._physics_process(1.0/60.0)
	check(patrol_art.get_render_pose().animation == "walk_left","first moving tick after intro is locomotion, never a sliding turn pose")
	var owner := Node2D.new()
	main.add_child(owner)
	var art = load("res://scenes/character_visual.gd").new()
	art.character_id = "security"
	art.security_running = true
	owner.add_child(art)
	art.set_process(false)
	art.set_physics_process(false)
	art._previous_x = owner.global_position.x
	for tick in range(12):
		owner.position.x += 175.0/60.0
		if art.has_method("_physics_process"): art._physics_process(1.0/60.0)
		art._process(1.0/60.0)
		check(art._security.moving and art.get_render_pose().animation == "run_right","pursuit stays in run after movement tick")
		var phase: float = art._security.phase
		for render in range(4):
			art._process(1.0/240.0)
			check(art._security.moving and art.get_render_pose().animation == "run_right","intermediate render never inserts a standing pose")
			check(is_equal_approx(art._security.phase,phase),"render refresh does not advance/reset locomotion clock")
	# A real stopped physics tick must still produce neutral stance.
	if art.has_method("_physics_process"): art._physics_process(1.0/60.0)
	art._process(1.0/60.0)
	check(not art._security.moving,"stopped movement still returns to neutral")
	check(art.get_child_count() == 0,"guard artwork has no additional standing sprite child")
	main.queue_free()
	await process_frame
	print("SECURITY_RENDER_CLOCK: %s (%d failures)" % ["PASS" if failures.is_empty() else "FAIL",failures.size()])
	quit(0 if failures.is_empty() else 1)
