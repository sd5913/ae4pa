extends SceneTree
## Real main/menu, empty isolated save profile; normal opening animation is enabled.
var failures := 0
var starts := 0

class SlotProbe:
	extends Node
	var scans := 0
	var slots: Array[Dictionary] = [{"slot_id":0, "status":"VALID", "saved_at_unix":1}]
	func list_memory_slots() -> Array[Dictionary]:
		scans += 1
		return slots.duplicate(true)
	func can_save_memory() -> Dictionary: return {"allowed":false}
	func save_memory(_slot: int) -> Dictionary: return {"ok":false}
	func load_memory(_slot: int) -> Dictionary: return {"ok":false}

func _initialize() -> void:
	create_timer(35).timeout.connect(func(): printerr("FAIL: menu reveal timeout"); quit(1))
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var menu: Control = main.get_node("MenuLayer/MainMenu")
	var start: Button = menu.get_node("%StartButton")
	var language: MenuButton = menu.get_node("%LanguageSelector")
	menu.start_requested.connect(func(): starts += 1)
	check(start.disabled and language.disabled, "invisible actions are disabled")
	while start.disabled: await process_frame
	check(main.is_node_ready(), "main scene initialization finishes before enabling actions")
	check(menu._opening != null and start.modulate.a > 0.0, "new game responds during its first visible fade frame")
	check(language.disabled and language.focus_mode == Control.FOCUS_NONE, "unrevealed language action cannot take input")
	menu.refresh_memory_entry()
	check(menu.get_node("%LoadMemory").disabled, "empty profile keeps load disabled during reveal")
	while language.disabled: await process_frame
	language.get_popup().popup(Rect2i(100, 100, 180, 80))
	var focus_before: Control = root.gui_get_focus_owner()
	while menu._opening != null: await process_frame
	check(language.get_popup().visible, "opening completion leaves language popup open")
	check(root.gui_get_focus_owner() == focus_before, "opening completion does not steal current keyboard focus")
	language.get_popup().hide()
	menu._play_opening()
	check(start.disabled and language.disabled and not menu._ready_for_input, "replayed opening clears previously revealed inputs")
	while start.disabled: await process_frame
	check(menu._opening != null, "early click fixture precedes end of opening")
	var click := InputEventMouseButton.new()
	click.position = start.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click = click.duplicate()
	click.pressed = false
	root.push_input(click, true)
	await process_frame
	check(starts == 1 and not menu.visible, "native viewport click starts once before opening finishes")
	check(menu._opening == null and not menu._ready_for_input, "entering game cancels cover animation and input")
	menu._on_start_pressed()
	check(starts == 1, "repeated start cannot launch twice")
	check(main.dialogue.visible, "real prologue opens normally")
	main._show_menu()
	check(start.disabled, "returning to menu does not enable invisible buttons")
	while start.disabled: await process_frame
	check(start.has_focus() and main.is_node_ready(), "first revealed action accepts keyboard after main is ready")
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	root.push_input(key, true)
	key = key.duplicate()
	key.pressed = false
	root.push_input(key, true)
	await process_frame
	check(starts == 2 and not menu.visible and main.dialogue.visible, "native Enter activates revealed action and opens prologue once")
	main._show_menu()
	menu._finish_opening()
	var probe := SlotProbe.new()
	root.add_child(probe)
	var memory: Node = menu.get_node("MemoryUI")
	var original_backend: Node = memory.backend
	memory.configure_backend(probe)
	menu.refresh_memory_entry()
	var prepared_scans := probe.scans
	menu._on_start_pressed()
	check(menu._new_confirm.visible and starts == 2, "existing save still requires new-game confirmation")
	check(probe.scans == prepared_scans, "showing confirmation never revalidates save files")
	menu._new_confirm.hide()
	menu._new_confirm.canceled.emit()
	check(starts == 2 and menu.visible, "canceling confirmation leaves session unchanged")
	menu._on_start_pressed()
	menu._new_confirm.hide()
	menu._new_confirm.confirmed.emit()
	check(starts == 3 and main.dialogue.visible, "confirming new game enters the real prologue once")
	check(probe.scans == prepared_scans, "confirm and button disabling never rescan save files")
	probe.slots.clear()
	menu.refresh_memory_entry()
	check(menu._latest_slot() == -2 and probe.scans == prepared_scans + 1, "explicit refresh replaces stale slot availability")
	memory.backend = original_backend
	probe.queue_free()
	main.queue_free()
	await process_frame
	print("MENU_REVEAL_INPUT_SMOKE: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
