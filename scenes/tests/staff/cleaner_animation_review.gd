extends SceneTree
## Actual 1F patrol plus a documented state/position fixture for visual inspection.
const Frames = preload("res://scenes/staff/cleaner_frames.gd")
var failures: Array[String] = []
var evidence := OS.get_environment("AE4PA_CLEANER_EVIDENCE")
var captures := 0
var main: Node
var staff: Node2D
var art: Node2D

func _initialize() -> void:
	# Patrol plus 50 GPU readbacks at three sizes can exceed 70 seconds on a busy desktop.
	create_timer(120).timeout.connect(func(): printerr("FAIL: cleaner review timed out"); quit(1))
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message); printerr("FAIL: " + message)

func settle() -> void:
	for i in range(5): await process_frame

func shot(name: String) -> void:
	if evidence.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(evidence.path_join(name + ".png")) == OK, "save " + name)
	captures += 1

func run() -> void:
	if not evidence.is_empty(): DirAccess.make_dir_recursive_absolute(evidence)
	root.size = Vector2i(1280,720)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await settle()
	main._start_session()
	main.dialogue._finish()
	await settle()
	if main.dialogue.visible: main.dialogue._finish()
	var game := root.get_node("GameManager")
	game.complete_manager_intro()
	game.set_process(false) # No task clock is under review here.
	main.get_node("MenuLayer/Bag/CarolUIFlow")._tutorial_seen = true
	var cards := root.get_node("CardManager")
	cards.collect_card("CLEANER")
	cards.equip_card("CLEANER",0)
	var floor_node: Node = main.get_node("World").get_child(0)
	staff = floor_node.get_node("StaffRoot/CleanerSlot/Staff")
	art = staff.get_node("Artwork")
	floor_node.player.global_position.x = 2640.0
	await settle()
	check(art.visible_height == 190.0, "same in-world visible height")
	var home_x: float = staff.global_position.x
	var end_x: float = home_x + staff.cleaner_walk_distance
	check(is_equal_approx(home_x,2765.0) and is_equal_approx(end_x,3015.0), "both endpoints brought inside utility bay")
	var left_column: Sprite2D = floor_node.get_node("Floor1Art/Foreground/lounge_utility_column")
	var right_column: Sprite2D = floor_node.get_node("Floor1Art/Foreground/utility_stairs_column")
	var clear_left: float = left_column.global_position.x + left_column.region_rect.size.x * left_column.global_scale.x
	var clear_right: float = right_column.global_position.x
	for sheet: String in Frames.DATA:
		var texture: Texture2D = art._cleaner_art.TEXTURES[sheet]
		for index in range(Frames.DATA[sheet].frames.size()):
			var frame: Dictionary = Frames.DATA[sheet].frames[index]
			var r: Array = frame.rect
			check(Rect2(Vector2.ZERO,texture.get_size()).encloses(Rect2(r[0],r[1],r[2],r[3])), "atlas cell within " + sheet)
			var bounds: Rect2 = art._cleaner_art._pose(sheet,index,190.0,"bounds").destination
			check(home_x + bounds.position.x >= clear_left + 4.0, "whole cell clears left column: " + sheet + str(index))
			check(end_x + bounds.end.x <= clear_right - 4.0, "whole cell clears right column: " + sheet + str(index))
	staff.set_cleaner_behavior_enabled(true)
	staff.get_node("BehaviorTimer").start(0.8)
	var seen: Dictionary = {}
	var expected := ["walk:1","walk:-1","turn:1","turn:-1","cloth_hold:1","mop:1","mop:-1"]
	var elapsed := 0.0
	var previous_x: float = staff.global_position.x
	while elapsed < 30.0:
		await process_frame
		elapsed += main.get_process_delta_time()
		var pose: Dictionary = art.get_render_pose()
		var key := "%s:%d" % [pose.animation,staff.facing_direction]
		check(pose.texture.resource_path.begins_with("res://assets/final/characters/cleaner_20261129/"), "new sheet throughout real patrol")
		check(staff.global_position.x >= home_x-0.1 and staff.global_position.x <= end_x+0.1, "new patrol endpoints")
		if pose.animation == "walk":
			check((staff.global_position.x-previous_x)*staff.facing_direction >= -0.01, "walk cels follow actual movement direction")
		if absf(staff.global_position.x - previous_x) > 0.01 and staff.get_cleaner_behavior_state().begins_with("WALK"):
			check(pose.animation == "walk", "moving cleaner always uses walking cels, never a standing transition")
		if pose.animation == "turn":
			check(pose.sheet == "alert" and pose.frame % 8 == 2, "turn holds exactly one half-side cel")
		previous_x = staff.global_position.x
		if not seen.has(key):
			seen[key] = true
			await shot("patrol_" + key.replace(":","_"))
		var all_seen := true
		for required: String in expected:
			if not seen.has(required): all_seen = false
		if all_seen: break
	for key: String in expected: check(seen.has(key), "actual patrol reached " + key)
	print("PATROL_SEEN: ", seen.keys())
	# Display-only fixture: hold four authored states in both directions/sizes/locales.
	staff.set_process(false)
	staff.global_position.x = 2860.0 # Display fixture clears the original foreground pillars.
	for timer: String in ["BehaviorTimer","TurnTimer","TurnWarningTimer","SuspicionTimer"]: staff.get_node(timer).stop()
	art.set_process(false)
	for locale: String in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		for size: Vector2i in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size = size
			await settle()
			for state: String in ["CLEANING","ORGANIZING","ALERT"]:
				for direction in [-1,1]:
					staff.facing_direction = direction
					staff._update_facing_visual()
					staff._is_suspicious = state == "ALERT"
					staff._is_alerted = false
					staff._set_cleaner_state("IDLE")
					art._process(0.0)
					staff._set_cleaner_state(state if state != "ALERT" else "CLEANING")
					art._process(0.0)
					art._process(0.9)
					var pose: Dictionary = art.get_render_pose()
					check(pose.sheet == {"CLEANING":"mop","ORGANIZING":"cloth","ALERT":"alert"}[state], "state maps to intended action")
					check((pose.frame >= 8) == (direction < 0), "left cels selected explicitly")
					if state == "ALERT": check(pose.frame % 8 == 3, "alert holds the surprised three-quarter pose")
					check(is_equal_approx(art.scale.x * float(direction), 1.0), "legacy facing agrees with mirrored-draw compensation")
					await shot("%s_%dx%d_%s_%d" % [locale,size.x,size.y,state,direction])
					if state == "ALERT":
						staff._is_suspicious = false
						art._process(0.0)
						check(art.get_render_pose().sheet == "mop", "alert ends directly in the resumed work pose")
	# Walking recovery fixture: no stationary start or reverse-turn cels during translation.
	for direction in [-1,1]:
		staff.facing_direction = direction
		staff._set_cleaner_state("WALK_TO_CART" if direction > 0 else "WALK_TO_CLEAN")
		staff._is_suspicious = true
		art._process(0.0)
		check(art.get_render_pose().frame == (3 if direction > 0 else 11), "alert shows the surprised cel immediately")
		staff._is_suspicious = false
		art._process(0.0)
		check(art.get_render_pose().animation == "walk", "alert ends directly in the resumed walking cycle")
	# Caught pose is held immediately, including after gameplay stops.
	staff._is_suspicious = false
	staff.show_caught_alert()
	game.fail("STAFF_CAUGHT")
	art._process(0.0)
	art._process(0.8)
	check(art.get_render_pose().sheet == "alert" and art.get_render_pose().frame % 8 == 3, "caught alert holds the three-quarter pose in FAILED")
	await shot("caught")
	staff.reset_caught_alert()
	main._start_session()
	main.dialogue._finish()
	await settle()
	var next_floor: Node = main.get_node("World").get_child(0)
	var next_staff: Node = next_floor.get_node("StaffRoot/CleanerSlot/Staff")
	var next_art: Node = next_staff.get_node("Artwork")
	check(not next_staff.is_alerted() and next_art.get_render_pose().sheet == "mop", "new session clears caught artwork")
	main._show_menu()
	main.queue_free()
	await settle()
	print("CLEANER_ANIMATION_REVIEW: ", "PASS" if failures.is_empty() else "FAIL", "; ", captures, " captures")
	quit(0 if failures.is_empty() else 1)
