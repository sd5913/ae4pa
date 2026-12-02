extends SceneTree
var main: Node
var failures: Array[String]=[]
var folder:=OS.get_environment("JOURNEY_EVIDENCE")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:failures.append(label)
func settle() -> void:
	for i in 8:await process_frame
func shot(label: String) -> void:
	await settle();await RenderingServer.frame_post_draw
	if not folder.is_empty():root.get_texture().get_image().save_png(folder.path_join(label+".png"))
func run() -> void:
	main=load("res://scenes/main.tscn").instantiate();root.add_child(main);current_scene=main
	var service: Node=main.get_node("MemoryService")
	service.storage_root="user://journey_review_%d"%Time.get_ticks_usec()
	var menu: Control=main.menu
	menu._finish_opening();menu.refresh_memory_entry()
	check(not menu.get_node("%ContinueGame").visible,"cover without saves has no false continue")
	menu.get_node("%StartButton").pressed.emit();main.dialogue._finish()
	main._show_story_dialogue("V4_MANAGER_TALK");main.dialogue._finish();await settle()
	var game:=root.get_node("GameManager")
	var hud: Control=main.get_node("TaskLayer/HUD")
	check(not hud.get_node("%RemainingTime").visible,"objective has no empty-task status")
	check(not hud.get_node("%TaskTitle").text.contains("无任务"),"objective title is distinct from a task")
	main.bag.get_node("CarolUIFlow").restore_memory_ui_state({"version":1,"tutorial_seen":true})
	var cards:=root.get_node("CardManager")
	cards.collect_card("CLEANER");check(cards.equip_card("CLEANER",0),"existing equipment API")
	main.bag.open_bag();main.bag.get_node("Case/RemoveSlotA").pressed.emit()
	check(cards.get_equipped_cards()[0]=="NONE" and cards.has_card("CLEANER"),"remove uses existing API and retains collection")
	main.bag.close_bag();check(cards.equip_card("CLEANER",0),"re-equip after removal")
	var memory: Node=main.get_node("MenuLayer/MainMenu/MemoryUI")
	memory.open("save");await settle()
	memory._request_action();await settle()
	check(memory._status.text==memory.tr("记忆已保存"),"actual save action succeeds")
	check(memory._grid.columns==2,"manual saves use two large-photo columns")
	check(memory._auto.text.contains("自动") or memory._auto.text.contains("autosave"),"autosave entry says what it opens")
	memory.close_page();await settle()
	for locale in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=dimensions;DisplayServer.window_set_size(dimensions);await settle()
			var suffix: String=locale+"_%d"%dimensions.x
			var plate: Control=hud.get_node("Margin/Groups/Left/Stack/TaskPlate")
			check(plate.size.x<=380.1 and plate.size.y<=140,"compact objective remains readable: "+suffix)
			await shot("hud_"+suffix)
			memory.open("load");await settle()
			check(memory._grid.get_child(0).get_node("Preview").texture!=null,"saved screenshot is loaded from disk")
			for slot in memory._grid.get_children():
				var caption: Label=slot.get_node("Caption")
				check(caption.get_minimum_size().x<=caption.size.x,"metadata fits: "+suffix)
			await shot("memory_"+suffix);memory.close_page()
			main.bag.open_bag();await shot("bag_"+suffix)
			for repeat in 8:
				var tab:=InputEventKey.new();tab.physical_keycode=KEY_TAB;tab.keycode=KEY_TAB;tab.pressed=true
				root.push_input(tab,true);await process_frame
				check(main.bag.is_ancestor_of(root.gui_get_focus_owner()),"bag traps keyboard focus: "+suffix)
			main.bag.close_bag()
			var pause: Control=main.get_node("TaskLayer").play_overlay
			pause.toggle_pause();await shot("pause_"+suffix);pause.close_page()
			await settle()
			main._show_menu();menu._finish_opening();menu.refresh_memory_entry()
			await shot("cover_"+suffix)
			menu._continue_latest();await settle()
			check(game.is_world_input_allowed(),"cover continue restores controls: "+suffix)
	check(game.request_monster_encounter("201","NOSE","FIRST_ENCOUNTER"),"encounter after the earlier save is accepted")
	main.get_node("TaskLayer/MonsterDialogue").cancel_dialogue();game.resolve_monster_encounter("201")
	var discovered: Dictionary=service.save_memory(1)
	check(discovered.get("ok",false),"newer save captures the actual discovery")
	main._show_menu();menu._finish_opening();menu.refresh_memory_entry()
	check(menu.get_node("%ContinueGame").visible and not menu.get_node("%ContinueGame").disabled,"cover offers continue for a valid save")
	check(not menu.get_node("Center/Content/Actions").is_ancestor_of(menu.get_node("%LanguageSelector")),"language is a separate corner control")
	await shot("cover_with_save")
	menu.get_node("%StartButton").pressed.emit();await settle()
	check(menu._new_confirm.visible,"new game asks before abandoning existing progress")
	menu._new_confirm.canceled.emit();menu._new_confirm.hide()
	check(service.list_memory_slots().any(func(slot):return slot.status=="VALID"),"cancel leaves the real save intact")
	menu.get_node("%ContinueGame").pressed.emit();await settle()
	check(game.game_state=="PLAYING" and cards.get_equipped_cards()[0]=="CLEANER","continue restores through the existing service")
	var book: Control=main.notebook
	check(game.has_met_monster("NOSE"),"continue chooses the newer save with the discovery")
	book.open_help();await create_timer(0.6).timeout;book._show_page(6)
	check(book.get_node("%RightPage").get_child(0).get_child(1).text!="？？？","newer restored save reveals its actual discovery")
	book.close_help();await create_timer(0.4).timeout
	var older: Dictionary=service.load_memory(0)
	check(older.get("ok",false),"existing service restores the older save")
	book.open_help();await create_timer(0.6).timeout
	book._categories.get_child(2).pressed.emit();await create_timer(0.9).timeout
	check(book._page_index==5,"guest category jumps to generic archive without a spoiler")
	book._show_page(6)
	check(book.get_node("%RightPage").get_child(0).get_child(1).text=="？？？","loading the older save hides later discoveries despite legacy cache")
	book._categories.get_child(0).pressed.emit();await create_timer(0.9).timeout
	check(book._page_index==0,"controls category returns to key groups")
	var right:=InputEventKey.new();right.physical_keycode=KEY_RIGHT;right.keycode=KEY_RIGHT;right.pressed=true
	root.push_input(right,true);await create_timer(0.9).timeout
	check(book._page_index==1,"keyboard turns exactly one paper")
	right.echo=true;root.push_input(right,true);await create_timer(0.1).timeout
	check(book._page_index==1,"keyboard echo does not turn another paper")
	book.close_help();await create_timer(0.4).timeout
	check(game.is_world_input_allowed(),"closing notes returns to exploration")
	var pause: Control=main.get_node("TaskLayer").play_overlay
	var floor: Node=main.get_node("World").get_child(0)
	floor.player.position.x=floor.get_stair_interaction_center(true)
	for i in 4:await physics_frame
	pause.open_floor_selection();await settle()
	check(pause._title.text in ["前往哪里？","Where to?"],"destination has a player-facing title")
	check(pause._close.theme_type_variation!=&"PrimaryButton","cancel is secondary to destinations")
	await shot("destinations")
	pause.close_page();check(game.is_world_input_allowed(),"destination cancel restores input")
	pause.open_floor_selection();await settle()
	check(pause._choices.get_child_count()>0,"stair offers real available destinations")
	pause._choices.get_child(0).pressed.emit();await settle()
	check(game.current_floor==2,"destination uses existing floor-travel request")
	floor=main.get_node("World").get_child(0)
	floor.player.position.x=floor.get_stair_interaction_center(false)
	for i in 4:await physics_frame
	pause.open_floor_selection();await settle()
	check(pause._staff_button!=null and not pause._staff_button.disabled,"worn ID enables existing workroom route")
	pause._staff_button.pressed.emit();await create_timer(0.7).timeout
	check(floor.is_in_service_hub(),"destination enters real staff workroom")
	check(await floor.change_service_area(false),"existing workroom return remains functional")
	main.queue_free();await create_timer(0.4).timeout
	print("UI_JOURNEY: ","PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
