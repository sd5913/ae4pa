extends SceneTree
var failures: Array[String]=[]
func _initialize() -> void: run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures.append(label)
func run() -> void:
	var main: Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);current_scene=main
	main.menu._finish_opening();main._start_session();main.dialogue._finish()
	main._show_story_dialogue("V4_MANAGER_TALK");main.dialogue._finish()
	await process_frame
	var pause: Control=main.get_node("TaskLayer").play_overlay
	var memory: Node=main.get_node("MenuLayer/MainMenu/MemoryUI")
	pause.toggle_pause()
	check(pause.visible and not root.get_node("GameManager").is_world_input_allowed(),"pause registers timer/input lock")
	for i in 3:
		pause._memory_buttons[i].pressed.emit()
		await process_frame
		check(memory._root.visible and memory._mode==["save","load","history"][i],"pause opens real memory route "+str(i))
		memory.close_page()
		check(pause.visible and root.get_node("GameManager").get_open_modals().has("PAUSE"),"memory close preserves pause lock")
	pause._close.pressed.emit()
	check(not pause.visible and root.get_node("GameManager").is_world_input_allowed(),"primary resume restores controls")
	pause.toggle_pause()
	var event:=InputEventAction.new();event.action="pause";event.pressed=true
	root.push_input(event,true);await process_frame
	check(not pause.visible,"Escape closes pause")
	pause.toggle_pause();pause._menu.pressed.emit();await process_frame
	check(main.menu.visible,"return menu keeps the existing request path")
	main.queue_free();await create_timer(0.15).timeout
	print("PAUSE_ROUTES: ","PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
