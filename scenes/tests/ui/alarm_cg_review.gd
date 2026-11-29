extends SceneTree
## Alarm presentation fixture in main.tscn after skipping the prologue; real 309 handoff is covered by full_mainline_escape.
const Story = preload("res://scenes/ui/story_revision.gd")
const Portraits = preload("res://scenes/ui/confirmed_character_portraits.gd")
var failures: Array[String] = []
var evidence := OS.get_environment("AE4PA_ALARM_EVIDENCE")
var captures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		printerr("FAIL: " + message)
func settle() -> void:
	for i in range(4): await process_frame
func advance(surface: Control, mouse: bool = false) -> void:
	if mouse:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = surface.get_node("%DialogueFrame").get_global_rect().get_center() if surface.get_node("%DialogueFrame").visible else surface.get_global_rect().get_center()
		event.pressed = true
		surface._input(event)
		event.pressed = false
		surface._input(event)
	else:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = true
		surface._input(event)
func shot(surface: Control, name: String) -> void:
	for viewport: Vector2i in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.mode = Window.MODE_WINDOWED
		root.size = viewport
		if DisplayServer.get_name() != "headless": DisplayServer.window_set_size(viewport)
		await create_timer(0.2).timeout
		await settle()
		var label: Label = surface.get_node("%StageCue") if surface.get_node("%StageCue").visible else surface.get_node("%Line")
		if label.visible:
			check(label.get_minimum_size().y <= label.size.y + 1, "text fits " + name + str(viewport))
			check(Rect2(Vector2.ZERO, surface.size).encloses(label.get_global_rect()), "text within viewport " + name)
		if not evidence.is_empty() and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var capture := root.get_texture().get_image()
			check(capture.get_size() == viewport, "actual render size")
			check(capture.save_png(evidence.path_join(name + "_%dx%d.png" % [viewport.x, viewport.y])) == OK, "save PNG")
			captures += 1
func run() -> void:
	if not evidence.is_empty(): DirAccess.make_dir_recursive_absolute(evidence)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await settle()
	main.get_node("MenuLayer/Bag/CarolUIFlow")._tutorial_seen = true
	main._start_session()
	main.dialogue._finish()
	var game := root.get_node("GameManager")
	game.complete_manager_intro()
	game.set_process(false)
	var surface: Control = main.dialogue
	var late: Node = main.get_node("LateMainline")
	var finished: Array[String] = []
	surface.dialogue_finished.connect(func(id: String): finished.append(id))
	var rows: Array = Story.beats("alarm")
	check(rows.size() == 11, "eleven replacement beats")
	check(rows[0].text.contains("送餐员跑出房间去向了两人远端的楼梯间。"), "new opening prose")
	check(rows[1].speaker == "" and rows[1].text.begins_with("前台广播响起\n") and rows[1].text.ends_with("打扰到您休息，我们深感抱歉。"), "announcement is background prose including apology")
	check(rows[3].text == "怎么又有这种柑橘味。你们两个，哪一班的？", "revised nose line")
	check(rows[6].text.ends_with("别再把桶搁我门口。") and rows[8].text == "你查楼上，我回 309 看看。", "revised bucket and downstairs lines")
	check(rows[9].text == "Carol 紧握住Terese" and rows[10].text == "这里不能再待了。快！走这边！", "new character CG beats")
	for row: Dictionary in rows:
		check(not row.text.contains("【") and not row.text.contains("】"), "no annotation brackets in runtime text")
	for locale: String in ["zh_CN", "en"]:
		root.get_node("Localization").set_language(locale)
		check(game.is_world_input_allowed(), "world open before alarm fixture")
		late.play_alarm()
		check(surface._dialogue_id == "LATE_ALARM" and not game.is_world_input_allowed() and not main.get_node("TaskLayer").visible, "real adapter opens alarm modal and hides world HUD")
		check(not main.get_node("MemoryService").can_save_memory().allowed, "cannot save mid alarm")
		for i in range(11):
			await settle()
			check(surface._line_index == i, "one beat per input " + str(i))
			var bg: TextureRect = surface.get_node("%Background")
			check(bg.visible and bg.texture.resource_path.ends_with("alarm_corridor.png" if i < 9 else "alarm_escape_together.png"), "requested CG at beat " + str(i))
			check(surface.get_node("Tint").visible == (i < 9), "character CG has no tint; corridor keeps its original tint")
			var portrait: TextureRect = surface.get_node("%Portrait")
			check(portrait.visible == (i in [3,5,6]), "only authored half portraits " + str(i))
			if i in [0,1,2,4,7,9]:
				check(surface.get_node("%StageCue").visible and not surface.get_node("%DialogueFrame").visible and not surface.get_node("%Speaker").visible, "background narration without nameplate")
				check(surface.get_node("%StageCue").text == tr(rows[i].text), "localized background prose")
				if i == 9: check(surface.get_node("%StageCue").anchor_top > 0.8 and surface.get_node("%StageCue").anchor_bottom < 1.0, "grip caption near bottom, below faces and clasped hands")
			else:
				check(surface.get_node("%DialogueFrame").visible and not surface.get_node("%StageCue").visible, "dialogue uses original frame")
				check(surface.get_node("%Line").text == tr(rows[i].text), "localized dialogue")
				check(surface.get_node("%Speaker").text == tr(rows[i].speaker), "speaker label")
				if i == 5: check(portrait.texture == Portraits.portrait("Carol", "平常"), "Carol neutral portrait")
				if i in [3,6]: check(portrait.texture is AtlasTexture and portrait.texture.atlas.resource_path.ends_with("nose_halfbody.png"), "approved long-nose halfbody")
				if i in [8,10]: check(portrait.texture == null and surface.get_node("%Line").position.x < surface.size.x * 0.15, "no portrait and full-width frame")
			await shot(surface,locale + "_alarm_%02d" % i)
			advance(surface,i % 2 == 0)
			if i == 8:
				check(surface._transition_in_progress, "character CG fade begins")
				advance(surface)
				check(surface._line_index == 9, "input during fade cannot skip grip narration")
				await create_timer(1.3).timeout
		check(not surface.visible and game.is_world_input_allowed() and main.get_node("TaskLayer").visible and late._dialogue_id.is_empty(), "completion restores world and HUD")
		var count := finished.size()
		surface._advance()
		check(finished.size() == count, "completion emitted only once")
	# Cancellation during the new CG fade releases modal and can start from the first new narration.
	surface.set_skip_transitions_for_test(true)
	late.play_alarm()
	for i in range(8): surface._advance()
	surface.set_skip_transitions_for_test(false)
	surface._advance()
	late._clear()
	await create_timer(1.3).timeout
	check(not surface.visible and not surface._transition_in_progress and game.is_world_input_allowed() and finished.size() == 2, "cancel during fade is not completion")
	late.play_alarm()
	check(surface._line_index == 0 and surface.get_node("%Background").texture.resource_path.ends_with("alarm_corridor.png"), "reopen starts at new first narration")
	late._clear()
	# Other story surfaces must reset the custom narration placement.
	surface.present_background_narration("布局复位")
	check(is_equal_approx(surface.get_node("%StageCue").anchor_left, 0.2) and is_equal_approx(surface.get_node("%StageCue").anchor_bottom, 0.55), "normal narration restores default anchors")
	surface.hide()
	main.queue_free()
	await process_frame
	print("ALARM_CG: %s; %d captures" % ["PASS" if failures.is_empty() else "FAIL", captures])
	quit(0 if failures.is_empty() else 1)
