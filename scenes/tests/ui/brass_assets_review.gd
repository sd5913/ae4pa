extends SceneTree
const Brass = preload("res://scenes/ui/brass_assets.gd")
var failures: Array[String]=[]
var folder := OS.get_environment("BRASS_EVIDENCE")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures.append(label)
func settle() -> void:
	for i in 6: await process_frame
func shot(name: String) -> void:
	await settle()
	await RenderingServer.frame_post_draw
	if not folder.is_empty(): root.get_texture().get_image().save_png(folder.path_join(name+".png"))
func click(point: Vector2) -> void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT;event.position=point;event.pressed=down
		root.push_input(event,true)
		await process_frame
func run() -> void:
	for i in range(1,10): check(Brass.art(i) is AtlasTexture,"asset %d uses manifest crop"%i)
	check(Brass.art(5).get_image().get_pixel(700,400).a<0.05,"photo aperture is actually transparent")
	check(Brass.art(7).get_image().get_pixel(420,700).a<0.05,"credential aperture is actually transparent")
	var main: Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);current_scene=main
	main.menu._finish_opening();main._start_session();main.dialogue._finish()
	main._show_story_dialogue("V4_MANAGER_TALK");main.dialogue._finish()
	await settle()
	var game:=root.get_node("GameManager")
	game.set_process(false) # QA clock only, no production rule change.
	var hud: Control=main.get_node("TaskLayer/HUD")
	var pause: Control=main.get_node("TaskLayer").play_overlay
	var memory: Node=main.get_node("MenuLayer/MainMenu/MemoryUI")
	var book: Control=main.notebook
	var service: Node=main.get_node("MemoryService")
	service.storage_root="user://brass_assets_review"
	var saved: Dictionary=service.save_memory(0)
	check(saved.get("ok",false),"real exploration saves through MemoryService")
	await settle()
	var snapshot: Dictionary=game.get_task_view().duplicate(true)
	var hit: Button=hud.get_node("Margin/Groups/Left/Stack/TaskPlate").find_child("ReceiptDetails",true,false)
	await click(hit.get_global_rect().get_center())
	check(main.get_node("TaskLayer/MissionBoard").visible,"receipt click opens existing task details")
	check(game.get_task_view()==snapshot,"receipt click does not accept or complete a task")
	main.get_node("TaskLayer/MissionBoard").hide();await settle()
	for locale in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=dimensions;DisplayServer.window_set_size(dimensions);await settle()
			var suffix: String=locale+"_%d"%dimensions.x
			pause.toggle_pause();await settle()
			check(pause.visible,"pause opens: "+suffix)
			check(Rect2(26,247,216,348).grow(2).encloses(pause._content.get_rect()),"pause content inside hanger safe area: "+suffix)
			for button in [pause._close,pause._menu,pause._memory_buttons[0],pause._memory_buttons[1],pause._memory_buttons[2]]:
				check(button.get_minimum_size().x<=button.size.x,"pause label fits: "+suffix)
			await shot("pause_"+suffix)
			pause.close_page()
			memory.open("load");await settle()
			for slot in memory._grid.get_children():
				var frame: TextureRect=slot.get_node("PhotoFrame")
				check(absf(frame.size.x/frame.size.y-1439.0/904.0)<0.01,"photo frame keeps aspect: "+suffix)
				check(slot.get_rect().size.x>=slot.get_node("Preview").size.x,"preview fits its slot")
			await shot("memory_"+suffix)
			memory.close_page()
	root.size=Vector2i(1280,720);DisplayServer.window_set_size(root.size);await settle()
	book.open_help();await create_timer(0.12).timeout
	check(book.get_node("Book/Art").cover.visible,"opening uses the actual front cover")
	await shot("opening_cover")
	await create_timer(0.55).timeout
	check(not book.get_node("Book/Art").cover.visible,"opening finishes on the double-page asset")
	book.next_page();await create_timer(0.18).timeout
	check(book.get_node("Book/PageTurn").front.material.shader!=null,"turning leaf uses paper mask shader")
	await shot("turning_paper")
	book.close_help();await create_timer(0.15).timeout;await shot("closing_cover")
	await create_timer(0.35).timeout
	check(not book.visible and not game.get_open_modals().has("help"),"close during paper turn releases notebook modal")
	book.open_help();await create_timer(0.6).timeout
	check(book.visible and not book._busy,"reopening resets cover and leaf")
	book.close_help();await create_timer(0.4).timeout
	main.queue_free();await create_timer(0.3).timeout
	print("BRASS_ASSETS: ","PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
