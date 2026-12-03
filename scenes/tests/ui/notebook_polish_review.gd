extends SceneTree
var failures: Array[String] = []
var main: Node
var book: Control
var evidence := OS.get_environment("NOTEBOOK_EVIDENCE")
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures.append(label)
func settle() -> void:
	for i in 5: await process_frame
func shot(name: String) -> void:
	if evidence.is_empty() or DisplayServer.get_name()=="headless": return
	await settle()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(evidence.path_join(name+".png"))
func fit_labels(page: int) -> void:
	for side in [book.get_node("%WorkCardPage"),book.get_node("%MonsterPage"),book.get_node("%RightPage")]:
		if not side.visible: continue
		for label in side.find_children("*","Label",true,false):
			var area: Rect2 = book.get_node("Book").get_global_transform() * (Rect2(616,72,400,476) if side == book.get_node("%RightPage") else Rect2(104,128,408,420))
			area = area.grow(2)
			check(area.encloses(label.get_global_rect()),"page %d label stays on its paper: %s"%[page,label.text.left(26)])
func run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	main.menu._finish_opening()
	main._start_session()
	await settle()
	check(not main.get_node("TaskLayer/HUD/Margin").visible,"intro hides game chrome")
	check(main.dialogue.get("_memory_rail")==null,"story has no memory rail or focus targets")
	main.dialogue._finish()
	main._show_story_dialogue("V4_MANAGER_TALK")
	main.dialogue._finish()
	await settle()
	check(main.get_node("TaskLayer/HUD/Margin").visible,"normal exploration restores HUD")
	main._show_story_dialogue("V4_MANAGER_TALK")
	await settle()
	check(not main.dialogue.get_node("%SkipButton").visible,"read non-prologue dialogue does not offer the prologue skip")
	check(not main.get_node("TaskLayer/HUD/EdgeActions").visible,"world dialogue hides toolbar")
	await shot("world_dialogue")
	main.dialogue._finish()
	await settle()
	book = main.notebook
	book.set_codex_path_for_test("user://notebook_polish_seen.cfg")
	book.reset_codex_file_for_test()
	book.open_help()
	await create_timer(0.6).timeout
	check(not book._busy and not root.get_node("GameManager").is_world_input_allowed(),"opening finishes while keeping modal")
	if "--turn-only" in OS.get_cmdline_user_args():
		root.size=Vector2i(1280,720);DisplayServer.window_set_size(root.size)
		book._show_page(0);await settle()
		for forward in [true,false]:
			await shot("turn_start" if forward else "reverse_start")
			var binding: Transform2D=book.get_node("Book").get_global_transform()
			if forward: book.next_page()
			else: book.previous_page()
			while book.get_node("Book/PageTurn").fraction<0.24: await process_frame
			check(book.get_node("Book").get_global_transform()==binding and book.get_node("Book/Art").fraction==1.0,"binding remains fixed while the leaf moves")
			check(book.get_node("Book/PageTurn").front.texture.get_size()==Vector2(520,616),"only a single paper and its contents are rendered")
			await shot("turn_front" if forward else "reverse_front")
			while book.get_node("Book/PageTurn").fraction<0.73: await process_frame
			await shot("turn_back" if forward else "reverse_back")
			while book._busy: await process_frame
			await settle()
			await shot("turn_end" if forward else "reverse_end")
		book.close_help();await create_timer(0.4).timeout
		print("PAPER_TURN_FRAMES: ","PASS" if failures.is_empty() else "FAIL")
		quit(0 if failures.is_empty() else 1);return

	book._show_page(5)
	await settle()
	var grid := book.get_node("%RightPage").get_child(0)
	check(grid.get_children().filter(func(node): return node.text=="？？？").size()==6,"unknown archive hides all six values")
	await shot("unknown_zh")
	for locale in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size = dimensions
			DisplayServer.window_set_size(dimensions)
			await settle()
			for page in 10:
				book._show_page(page)
				await settle()
				fit_labels(page)
				if page in [0,1,4,5,9]: await shot("%s_%d_page_%d"%[locale,dimensions.x,page])
			book._show_page(0)
			book.next_page()
			book.next_page()
			var deadline := Time.get_ticks_msec()+2500
			while book._busy and Time.get_ticks_msec()<deadline: await process_frame
			check(book._page_index==1 and not book._busy,"rapid next clicks turn just one spread")
	book._show_page(0)
	book.next_page()
	while book.get_node("Book/PageTurn").fraction<0.24: await process_frame
	check(book.get_node("Book/PageTurn").front.scale.x>0.0 and book.get_node("Book/PageTurn").front.scale.x<1.0,"paper front folds toward spine")
	await shot("turn_front")
	while book.get_node("Book/PageTurn").fraction<0.73: await process_frame
	await shot("turn_back")
	await create_timer(0.4).timeout
	book.previous_page()
	await create_timer(0.18).timeout
	await shot("reverse_front")
	while book.get_node("Book/PageTurn").fraction<0.73: await process_frame
	await shot("reverse_back")
	await create_timer(0.4).timeout
	book.close_help()
	book.open_help()
	await create_timer(0.95).timeout
	check(book.visible and not book._busy,"reopen during closing is queued safely")
	for i in 10:
		book.close_help()
		await create_timer(0.4).timeout
		check(not book.visible and not root.get_node("GameManager").get_open_modals().has("help"),"close releases only notebook modal")
		book.open_help()
		await create_timer(0.55).timeout
	check(book.visible and not book._busy,"ten complete notebook cycles")
	book.close_help()
	await create_timer(0.4).timeout
	var toolbar: Button = main.get_node("TaskLayer/HUD/%NotebookButton")
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.position=toolbar.get_global_rect().get_center()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=pressed
		root.push_input(click,true)
		await process_frame
	await create_timer(0.6).timeout
	check(book.visible,"HUD notebook click opens the production notebook")
	var escape := InputEventAction.new()
	escape.action="pause"
	escape.pressed=true
	root.push_input(escape,true)
	await create_timer(0.4).timeout
	check(not book.visible,"Escape closes notebook and releases its modal")
	var shortcut := InputEventAction.new()
	shortcut.action="open_help"
	shortcut.pressed=true
	root.push_input(shortcut,true)
	await create_timer(0.6).timeout
	check(book.visible,"notebook shortcut opens it")
	root.push_input(shortcut,true)
	await create_timer(0.4).timeout
	check(not book.visible,"notebook shortcut closes it")
	var game := root.get_node("GameManager")
	for pair in [["201","NOSE"],["202","EYE"],["203","HAT"],["204","EAR"],["205","CHECKER"]]:
		game.request_monster_encounter(pair[0],pair[1],"FIRST_ENCOUNTER")
		main.get_node("TaskLayer/MonsterDialogue").cancel_dialogue()
		game.resolve_monster_encounter(pair[0])
	book.open_help()
	await create_timer(0.6).timeout
	for locale in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		root.size = Vector2i(1280,720) if locale=="zh_CN" else Vector2i(960,540)
		DisplayServer.window_set_size(root.size)
		for page in range(5,10):
			book._show_page(page)
			await settle()
			check(book.get_node("%RightPage").get_child(0).get_child(1).text != "？？？","real encounters unlock archive %d"%page)
			fit_labels(page)
			await shot("unlocked_%s_%d"%[locale,page])
	book.close_help()
	await create_timer(0.4).timeout
	check(not book.get_node("Book").has_node("PageTurn"),"page leaf cleans up after closing")
	var bag: Control = main.bag
	var cards := root.get_node("CardManager")
	for id in ["CLEANER","SECURITY","MANAGER"]: cards.collect_card(id)
	cards.equip_card("CLEANER",0)
	cards.equip_card("SECURITY",1)
	bag.open_bag()
	for locale in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=dimensions
			DisplayServer.window_set_size(dimensions)
			await settle()
			for id in ["EquipSlotA","EquipSlotB"]:
				var button: Button = bag.get_node("%"+id)
				check(button.position.y==377 and button.size.x<=97,"equipment button raised and narrowed")
				check(button.get_minimum_size().x<=button.size.x,"equipment label fits its button")
			await shot("bag_%s_%d"%[locale,dimensions.x])
	bag.close_bag()
	while bag.visible: await process_frame
	await settle()
	main.get_node("MenuLayer/Bag/CarolUIFlow")._close(false)
	main.get_node("MenuLayer/Bag/CarolUIFlow").restore_memory_ui_state({"version":1,"tutorial_seen":true})
	for locale in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=dimensions;DisplayServer.window_set_size(dimensions)
			var pause: Control=main.get_node("TaskLayer").play_overlay
			pause.toggle_pause()
			await settle()
			check(pause.visible,"pause opens")
			await shot("pause_%s_%d"%[locale,dimensions.x])
			pause.close_page()

	print("NOTEBOOK_POLISH: ","PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
