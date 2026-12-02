extends SceneTree
var failures: Array[String] = []
var evidence := OS.get_environment("AE4PA_SPRINT_EVIDENCE")
var player: Node
var art: Node
var follower: Node
var captures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message); printerr("FAIL: " + message)
func settle() -> void:
	for i in range(5): await process_frame
func shift() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SHIFT
	event.location = KEY_LOCATION_LEFT
	event.pressed = true
	player._input(event)
func proportion_comparison() -> void:
	if evidence.is_empty() or DisplayServer.get_name() == "headless": return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960,400)
	viewport.world_2d = World2D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var background := ColorRect.new()
	background.size = Vector2(960,400)
	background.color = Color("24211e")
	viewport.add_child(background)
	var saved_phase: float = art._sprint.phase
	for index in range(4):
		var pose: Dictionary
		if index == 0:
			pose = art._refreshed.pose(true,0.0,190.0)
		else:
			art._sprint.phase = float([0,3,7][index-1])
			pose = art._sprint.pose(190.0)
		var sprite := Sprite2D.new()
		sprite.texture = pose.texture
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_rect = pose.source
		sprite.region_filter_clip_enabled = true
		sprite.scale = pose.destination.size/pose.source.size*1.4
		sprite.position = Vector2(120+240*index,330)+pose.destination.position*1.4
		viewport.add_child(sprite)
		var label := Label.new()
		label.text = ["WALK REFERENCE","RUN 1","RUN 4","RUN 8"][index]
		label.position = Vector2(240*index,355)
		label.size.x = 240
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",22)
		viewport.add_child(label)
	art._sprint.phase = saved_phase
	await settle()
	RenderingServer.force_draw(false)
	check(viewport.get_texture().get_image().save_png(evidence.path_join("walk_run_comparison.png")) == OK,"walk/run comparison capture")
	captures += 1
	viewport.queue_free()
func shots(name: String) -> void:
	if evidence.is_empty() or DisplayServer.get_name() == "headless": return
	player.set_physics_process(false)
	art.set_process(false)
	follower.set_physics_process(false)
	for locale: String in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		for size: Vector2i in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size = size
			DisplayServer.window_set_size(size)
			await settle()
			RenderingServer.force_draw(false)
			check(root.get_texture().get_image().save_png(evidence.path_join("%s_%s_%dx%d.png" % [name,locale,size.x,size.y])) == OK,"capture")
			captures += 1
	player.set_physics_process(true)
	art.set_process(true)
	follower.set_physics_process(true)
func run() -> void:
	if not evidence.is_empty(): DirAccess.make_dir_recursive_absolute(evidence)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await settle()
	main.get_node("MenuLayer/MainMenu")._finish_opening()
	main._start_session()
	main.dialogue._finish()
	# Card snapshots below exercise outfit geometry, not the separately tested
	# first-time two-slot tutorial that would correctly lock world movement.
	main.get_node("MenuLayer/Bag/CarolUIFlow")._tutorial_seen = true
	var game := root.get_node("GameManager")
	game.complete_manager_intro()
	var floor_node: Node = main.get_node("World").get_child(0)
	player = floor_node.player
	player.set_process_input(false) # This fixture sends exact Shift events itself.
	player.position.x = 1900.0
	player.restore_stamina_state({})
	art = player.get_node("Visual/Artwork")
	follower = load("res://scenes/persica_follower.gd").new()
	floor_node.add_child(follower)
	follower.setup(player) # Visual follower fixture, not a claimed rescue playthrough.
	await shots("idle")
	Input.action_press("move_right")
	await create_timer(0.15).timeout
	check(not player.is_running() and not art._sprint.active,"normal movement retains Carol walk")
	check(not follower._running and not follower._sprint.active,"normal following retains Terese walk")
	await shots("walking")
	shift()
	await create_timer(0.15).timeout
	check(player.is_running() and art.get_render_pose().animation == "sprint_run","real Shift enables Carol run sheet")
	check(follower._running and follower.get_render_pose().animation == "sprint_run","Terese uses jog while following accelerated player")
	var walk_pose: Dictionary = art._refreshed.pose(true,0.0,190.0)
	var run_pose: Dictionary = art.get_render_pose()
	check(is_equal_approx(run_pose.destination.size.x/run_pose.source.size.x,walk_pose.destination.size.x/walk_pose.source.size.x),"Carol run preserves approved walk pixel scale instead of inflating bent-leg frames")
	var reference_texture: Texture2D = load("res://assets/final/characters/refresh_v2/source/carol_walk_right_8frames_v1.png")
	var reference_image := reference_texture.get_image()
	var bounds_helper = load("res://scenes/ui/character_art_v2.gd")
	# Lock every running phase to the same canonical walking model, rather
	# than changing the target with the separate walking animation phases.
	var reference_frame := reference_image.get_region(Rect2i(0,0,384,512))
	var reference_bounds: Rect2i = bounds_helper.solid_bounds(reference_frame)
	var reference_window := Rect2i(reference_bounds.position,Vector2i(reference_bounds.size.x,int(ceil(reference_bounds.size.y*0.44))))
	var reference_head: Rect2i = bounds_helper.solid_bounds(reference_frame.get_region(reference_window))
	var world_ratio: float = walk_pose.destination.size.x/walk_pose.source.size.x
	for frame in range(8):
		var run_head: Rect2i = art._sprint.data.run.heads[frame]
		check(absf(float(run_head.size.x)/float(reference_head.size.x)-1.0) <= 0.05,"Carol run head width stays within five percent of the walking reference, frame %d" % frame)
		var reference_top: float = (reference_bounds.position.y-reference_bounds.end.y)*world_ratio
		var running_top: float = (run_head.position.y-art._sprint.data.run.ground)*world_ratio
		check(absf(running_top-reference_top) <= 16.0,"authored run head excursion stays within walking-model scale, frame %d" % frame)
		print("CAROL_HEAD_REFERENCE: frame=%d walk_width=%d run_width=%d head_top_delta=%.2f" % [frame,reference_head.size.x,run_head.size.x,running_top-reference_top])
	var saved_gait_phase: float = art._sprint.phase
	var head_tops: Array[float] = []
	var fixed_pivot := INF
	var fixed_ground := INF
	for gait in range(8):
		art._sprint.phase = float(gait)
		var gait_pose: Dictionary = art._sprint.pose(190.0)
		var head_top: float = gait_pose.destination.position.y + gait_pose.head_source.position.y*world_ratio
		head_tops.append(head_top)
		if gait == 0:
			fixed_pivot = gait_pose.destination.position.x
			fixed_ground = gait_pose.destination.position.y
		check(is_equal_approx(gait_pose.destination.position.y,fixed_ground),"approved GIF frames receive no added vertical lift or foot re-alignment")
		check(is_equal_approx(gait_pose.destination.position.x,fixed_pivot),"Carol uses one clip pivot instead of cancelling each head movement")
		check(is_equal_approx(gait_pose.destination.size.x/gait_pose.source.size.x,world_ratio),"gait lift preserves head/body scale")
	for gait in range(8):
		var source_delta: float = (art._sprint.data.run.heads[gait].position.y-art._sprint.data.run.heads[0].position.y)*world_ratio
		check(is_equal_approx(head_tops[gait]-head_tops[0],source_delta),"rendered head follows approved source trajectory without cancellation or added bounce")
	var timing = load("res://scenes/sprint_motion.gd").new()
	timing.setup("an")
	timing.reset(1)
	for tick in range(8):
		timing.advance(0.08,true,true,1)
		check(timing.pose(190.0).frame == (tick+1)%8,"Carol advances exactly one approved frame every 80ms")
	art._sprint.phase = saved_gait_phase
	check(run_pose.texture.resource_path.ends_with("carol_run_right_8frames_v7.png") and run_pose.source.size == Vector2(384,512),"Carol uses the approved v7 GIF source atlas and its regular 4x2 frame grid")
	for bounds: Rect2i in art._sprint.data.run.bounds:
		check(bounds.position.x > 1 and bounds.end.x < 383,"each Carol slice contains one complete figure and no neighbouring head")
	check(absf(player.position.x-follower.position.x) >= 84.0 and absf(player.position.x-follower.position.x) <= 104.0,"running companion remains close while leaving face space")
	var seen := {}
	for i in range(32):
		seen[art.get_render_pose().frame] = true
		await create_timer(0.018).timeout
	check(seen.size() == 8,"all eight Carol run frames play")
	await shots("running_right")
	await proportion_comparison()
	var cards := root.get_node("CardManager")
	cards.restore_snapshot({"owned_cards":["CLEANER","SECURITY","MANAGER"],"equipped_cards":["SECURITY","MANAGER"],"active_slot":0})
	await settle()
	var outfit: Node = art.get_node("IdentityOutfit")
	check(art.get_render_pose().new_art and outfit.get_outfit_view().headwear_rect.size.x > 0,"run pose supplies outfit head geometry")
	var hat_min := INF
	var hat_max := 0.0
	var saved_phase: float = art._sprint.phase
	for frame in range(8):
		art._sprint.phase = float(frame)
		outfit._sync()
		var hat_width: float = outfit.get_outfit_view().headwear_rect.size.x
		hat_min = minf(hat_min,hat_width)
		hat_max = maxf(hat_max,hat_width)
	check(hat_min > 0.0 and hat_max/hat_min < 1.12,"run headwear stays attached to head size across wide leg poses")
	art._sprint.phase = saved_phase
	outfit._sync()
	await shots("running_security_hat")
	cards.restore_snapshot({"owned_cards":[],"equipped_cards":["NONE","NONE"],"active_slot":0})
	player.restore_stamina_state({})
	player.stamina.running = true
	Input.action_release("move_right")
	Input.action_press("move_left")
	player.position.x = follower.position.x - 104.0 # Close left-follow fixture; still triggers both turns.
	await create_timer(0.08).timeout
	check(art.get_render_pose().animation == "sprint_run" and art.get_render_pose().axis == -1,"Carol reversal mirrors the same run clip immediately")
	check(follower.get_render_pose().animation == "sprint_turn","Terese retains her supplied turn sequence")
	check(art.scale.x * player.visual.scale.x < 0,"Carol reversal mirrors once without front-facing detour")
	var turn_pose: Dictionary = art.get_render_pose()
	check(is_equal_approx(turn_pose.destination.size.x/turn_pose.source.size.x,walk_pose.destination.size.x/walk_pose.source.size.x) and turn_pose.texture == run_pose.texture,"Carol opposite direction shares walk scale and the exact right-run texture")
	await shots("turning")
	await create_timer(0.65).timeout
	check(player.facing_direction == -1 and art.get_render_pose().animation == "sprint_run","Carol turns into left run")
	check(follower.get_render_pose().animation == "sprint_run" and follower.get_render_pose().axis == -1,"Terese turns into left jog")
	check(art.scale.x * player.visual.scale.x < 0,"completed left run mirrors once")
	check(absf(player.position.x-follower.position.x) >= 84.0 and absf(player.position.x-follower.position.x) <= 104.0,"left run also stays close without hiding the face")
	await shots("running_left")
	# Preserve all original stamina rules, including exhaustion with input held.
	player.restore_stamina_state({"value":0.05})
	player.stamina.running = true
	await create_timer(0.15).timeout
	check(player.stamina.exhausted and not player.is_running() and player.is_moving,"exhaustion returns to walking without stopping movement")
	check(not art._sprint.active and not follower._sprint.active,"both actors leave run animation after exhaustion")
	await shots("exhausted_walk")
	Input.action_release("move_left")
	player.restore_stamina_state({})
	shift()
	Input.action_press("move_right")
	await create_timer(0.2).timeout
	Input.action_release("move_right")
	await create_timer(0.04).timeout
	check(not art._sprint.active,"Carol stop returns to her approved standing art without turn frames")
	await create_timer(0.3).timeout
	check(not art._sprint.active,"braking returns to original idle")
	game.set_modal_open("SPRINT_REVIEW",true)
	var phase: float = art._sprint.phase
	var stamina_value: float = player.stamina.value
	await create_timer(0.15).timeout
	check(art._sprint.phase == phase and player.stamina.value == stamina_value and not player.is_running(),"modal freezes animation and stamina")
	game.set_modal_open("SPRINT_REVIEW",false)
	follower.set_waiting_for_staff(true,player.position)
	check(not follower.visible and not follower._sprint.active,"service hub wait clears hidden companion run")
	main.queue_free()
	await create_timer(0.1).timeout
	print("SPRINT_ANIMATION: %s; %d captures" % ["PASS" if failures.is_empty() else "FAIL",captures])
	quit(0 if failures.is_empty() else 1)
