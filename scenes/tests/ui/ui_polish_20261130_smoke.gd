extends SceneTree
## Real main UI; only cards/onboarding completion are disclosed presentation fixtures.
var failures: Array[String] = []
var evidence := OS.get_environment("AE4PA_POLISH_EVIDENCE")
var main: Node
var watchdog: Timer
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok: failures.append(message)
func settle() -> void:
	for i in 5: await process_frame
func motion(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	root.push_input(event, true)
	await process_frame
func click(at: Vector2) -> void:
	await motion(at)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame
func shot(name: String) -> void:
	if evidence.is_empty() or DisplayServer.get_name() == "headless": return
	await settle()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(evidence.path_join(name+".png")) == OK, "capture " + name)
func run() -> void:
	watchdog = Timer.new()
	watchdog.one_shot = true
	watchdog.wait_time = 100
	root.add_child(watchdog)
	watchdog.timeout.connect(func(): printerr("FAIL: UI polish timeout"); quit(1))
	watchdog.start()
	for locale: String in ["zh_CN", "en"]:
		root.get_node("Localization").set_language(locale)
		for dimensions: Vector2i in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
			root.size = dimensions
			if DisplayServer.get_name() != "headless": DisplayServer.window_set_size(dimensions)
			main = load("res://scenes/main.tscn").instantiate()
			root.add_child(main)
			await settle()
			var suffix := "%s_%d" % [locale,dimensions.x]
			var dialogue: Control = main.get_node("StoryLayer/Dialogue")
			main.menu._finish_opening()
			main.menu.get_node("%StartButton").pressed.emit()
			dialogue.set_skip_transitions_for_test(true)
			for i in 3: dialogue._advance()
			await settle()
			var messages := dialogue.get_node("%SMSHistory")
			check(messages.get_child_count() == 4, "first four SMS remain in order " + suffix)
			for row in messages.get_children():
				var body: Label = row.get_node("Bubble/Body")
				check(body.get_theme_font_size("font_size") == 14 and body.get_theme_constant("line_spacing") == 0, "smaller compact SMS text")
				check(body.get_visible_line_count() == body.get_line_count(), "complete SMS text remains visible")
			var long_sms: Label = messages.get_child(3).get_node("Bubble/Body")
			check(long_sms.size.x >= 130.0 and long_sms.get_line_count() <= 4, "long SMS uses the available bubble width without single-letter wrapping")
			await shot("phone_"+suffix)
			dialogue._finish()
			root.get_node("GameManager").complete_manager_intro()
			var bag: Control = main.get_node("MenuLayer/Bag")
			bag.get_node("CarolUIFlow").set("_tutorial_seen", true)
			var cards: Node = root.get_node("CardManager")
			cards.restore_snapshot({"owned_cards":["CLEANER","SECURITY","MANAGER"],"equipped_cards":["CLEANER","SECURITY"],"active_slot":0})
			bag.open_bag()
			await settle()
			check(bag.get_node("%OwnedHeading").text == TranslationServer.translate("收藏") and bag.get_node("%EquippedHeading").text == TranslationServer.translate("装备"), "headings contain titles only, no fractions")
			for id: String in ["%OwnedHeading", "%EquippedHeading", "%Status"]:
				var label: Label = bag.get_node(id)
				check(label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER, "centered label "+id)
			check(not bag.get_node("%SlotAValue").visible and not bag.get_node("%SlotBValue").visible and is_zero_approx(bag.get_node("%OwnedCards").self_modulate.a), "card names/active text removed from below cards")
			for art: TextureRect in bag.get("_owned_art") + bag.get("_slot_art"):
				check(art.texture is AtlasTexture and art.texture.get_width() < 520 and art.texture.get_height() > 680, "visible card canvas excludes transparent side padding")
				check(art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "card aspect ratio preserved")
			for button: Button in [bag.get_node("%EquipSlotA"),bag.get_node("%EquipSlotB")]:
				check(button.size.x <= 124.1 and button.size.y <= 30.1 and button.get_combined_minimum_size().x <= 124.1, "equip button fits inside well in "+locale)
			var frame: Control = bag.get_node("Case")
			var close_button: Control = bag.get_node("%CloseButton")
			check(close_button.get_global_rect().position.x > frame.get_global_rect().end.x, "close circle is outside upper right of case")
			check(bag.get_global_rect().encloses(close_button.get_global_rect()), "outside close circle stays inside viewport")
			await shot("bag_"+suffix)
			# Real well selection and both real equipment buttons still send requests to CardManager.
			await click(bag.get("_owned_hit_regions")[2].get_global_rect().get_center())
			check(bag._selected_card_id() == "MANAGER", "well click selects manager")
			await click(bag.get_node("%EquipSlotA").get_global_rect().get_center())
			check(cards.get_equipped_cards()[0] == "MANAGER" and cards.get_owned_cards().size() == 3, "real equipment button preserves all cards")
			await click(close_button.get_global_rect().get_center())
			check(not bag.visible, "outside close circle closes actual bag")
			var hud: Control = main.get_node("TaskLayer/HUD")
			var button: Button = hud.get_node("%BagButton")
			await motion(Vector2(20,400))
			await motion(button.get_global_rect().get_center())
			await create_timer(0.3).timeout
			check(button.expanded and not bag.visible, "hover expands without activation")
			await click(button.get_global_rect().get_center())
			check(bag.visible, "drawer click opens actual bag")
			await click(close_button.get_global_rect().get_center())
			await motion(Vector2(20,400))
			await create_timer(0.3).timeout
			check(not button.expanded and absf(button.size.x - 52.0) < 0.5 and not button._label.visible, "mouse leaves after click/close: drawer retracts despite retained focus")
			await shot("drawer_retracted_"+suffix)
			# A real Tab key selects keyboard focus mode; pointer exit must no longer pin it.
			var tab := InputEventKey.new()
			tab.physical_keycode = KEY_TAB
			tab.pressed = true
			root.push_input(tab,true)
			tab.pressed = false
			root.push_input(tab,true)
			button.grab_focus()
			await create_timer(0.3).timeout
			check(button.expanded, "keyboard focus still reveals drawer label")
			await motion(Vector2(20,400))
			await create_timer(0.3).timeout
			check(not button.expanded, "switching back to mouse retracts keyboard-focused drawer")
			main.queue_free()
			await settle()
	print("UI_POLISH_20261130: PASS" if failures.is_empty() else "UI_POLISH_20261130: FAIL " + str(failures))
	watchdog.free()
	quit.call_deferred(0 if failures.is_empty() else 1)
