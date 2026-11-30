extends SceneTree
## Formal main; teaching completion and caught-event are explicit UI fixtures.
var failures: Array[String] = []
var main: Node
var game: Node
var memory: Node
var service: Node
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures.append(label)
func settle() -> void:
	for i in 8: await process_frame
func click(point: Vector2) -> void:
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
		await process_frame
func tap() -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_E
		event.physical_keycode = KEY_E
		event.pressed = down
		root.push_input(event,true)
		await process_frame
func shot(name: String) -> void:
	await settle()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_environment("AE4PA_THUMB_EVIDENCE").path_join(name+".png")) == OK,"capture "+name)
func run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await settle()
	game = root.get_node("GameManager")
	service = main.get_node("MemoryService")
	memory = main.get_node("MenuLayer/MainMenu/MemoryUI")
	service.storage_root = OS.get_environment("AE4PA_THUMB_ROOT")
	main.menu._finish_opening()
	if "--load-only" in OS.get_cmdline_user_args():
		memory.open("load")
		await settle()
		var slot: Dictionary = memory._slot(0)
		check(slot.status == "VALID" and FileAccess.file_exists(str(slot.get("preview_path",""))),"fresh process reads screenshot from disk")
		check(memory._grid.get_child(0).get_node("Preview").texture != null,"fresh process displays screenshot")
		check(service.load_memory(0).ok and game.game_state == "PLAYING","actual state restores")
		await shot("restarted")
	else:
		main._start_session()
		main.dialogue.set_skip_transitions_for_test(true)
		main.dialogue._finish()
		game.complete_manager_intro()
		game.set_process(false)
		main._autosave_pending = false
		var number := 0
		for locale: String in ["zh_CN","en"]:
			root.get_node("Localization").set_language(locale)
			for size: Vector2i in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
				root.size = size
				DisplayServer.window_set_size(size)
				await settle()
				var pause: Control = main.get_node("TaskLayer").play_overlay
				if number == 1: pause.toggle_pause()
				memory.open("save")
				await settle()
				check(memory._root.visible and not memory._opening,"page opens after capture")
				check(memory._grid.columns == 3,"three columns at every resolution")
				for index in 3:
					var top: Rect2 = memory._grid.get_child(index).get_global_rect()
					var bottom: Rect2 = memory._grid.get_child(index+3).get_global_rect()
					check(top.size.is_equal_approx(bottom.size) and absf(top.position.x-bottom.position.x)<0.5,"rows align")
				check(absf(memory._grid.get_child(0).get_global_rect().position.x-memory._tabs.save.get_global_rect().position.x)<0.5 and absf(memory._grid.get_child(5).get_global_rect().end.x-memory._tabs.history.get_global_rect().end.x)<0.5,"tabs and slots share outer edges")
				await click(memory._grid.get_child(number).get_global_rect().get_center())
				await click(memory._action.get_global_rect().get_center())
				await settle()
				var slot: Dictionary = memory._slot(number)
				var image := Image.new()
				check(slot.status == "VALID" and image.load(str(slot.get("preview_path",""))) == OK,"Save Here persists PNG")
				if not image.is_empty():
					var expected: Image = service._manual_preview.duplicate()
					var ratio := minf(480.0/expected.get_width(),270.0/expected.get_height())
					expected.resize(roundi(expected.get_width()*ratio),roundi(expected.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
					expected.convert(Image.FORMAT_RGBA8)
					image.convert(Image.FORMAT_RGBA8)
					check(image.get_data() == expected.get_data(),"PNG equals original gameplay pixels")
				var cell: Control = memory._grid.get_child(number)
				check(cell.get_node("Preview").texture != null and cell.get_node("Caption").get_global_rect().end.y<cell.get_global_rect().end.y-1,"thumbnail visible and caption within border")
				await shot("save_%s_%d"%[locale,size.x])
				memory.close_page()
				if number == 1:
					check(pause.visible and pause._modal_id == "PAUSE","pause restored after capture")
					pause.close_page()
				await settle()
				number += 1
		await main._save_automatic_memory_after_draw()
		var auto: Dictionary = service.list_memory_slots().filter(func(slot): return slot.slot_id == -1)[0]
		check(auto.status == "VALID" and FileAccess.file_exists(str(auto.get("preview_path",""))),"automatic screenshot persisted")
		game.has_friend = true
		game.get("_escape").begin()
		game.fail("ESCAPE_CAUGHT")
		await create_timer(1.15).timeout
		var failure: Control = main.get_node("TaskLayer/Failure")
		check(failure._theft_role == "ESCAPE_CAUGHT" and not failure.get_node("Center").visible,"actual failure shows three-person CG")
		check(not failure.play_escape_caught(),"duplicate CG blocked")
		for i in 4:
			await tap()
			check(failure._theft_line_index == i,"one input advances one line")
			if i == 2:
				check(failure.get_node("%TheftLine").text == "...We were so close.","caught dialogue uses active English locale")
				await shot("caught")
		await tap()
		await create_timer(0.35).timeout
		check(failure.get_node("Center").visible,"CG returns to retry menu")
		await click(failure.get_node("%RetryButton").get_global_rect().get_center())
		await settle()
		check(game.game_state == "PLAYING" and game.current_floor == 4 and game.has_friend,"retry restores 4F with Terese")
		var win: Control = main.get_node("MenuLayer/Win")
		check("Carol" in win.get_node("%Ending").text and "Terese" in win.get_node("%Ending").text,"ending names both characters")
	main.queue_free()
	await settle()
	print("MEMORY_THUMBNAIL_REVIEW: PASS" if failures.is_empty() else "MEMORY_THUMBNAIL_REVIEW: FAIL")
	quit.call_deferred(0 if failures.is_empty() else 1)
