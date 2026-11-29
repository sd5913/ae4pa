extends SceneTree
## Formal main presentation fixture at WON; full_mainline_escape covers actual EXIT.
const Story = preload("res://scenes/ui/story_revision.gd")
const History = preload("res://scenes/ui/memory_history.gd")
var failures: Array[String] = []
var completions := 0
var main: Node
var dialogue: Control
var evidence := OS.get_environment("AE4PA_ENDING_EVIDENCE")

func _initialize() -> void:
	create_timer(100).timeout.connect(func(): printerr("FAIL: ending smoke timeout"); quit(1))
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures.append(label)

func settle() -> void:
	for i in range(3): await process_frame

func tap() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame

func click(point: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame

func shot(name: String) -> void:
	if evidence.is_empty() or DisplayServer.get_name() == "headless": return
	await settle()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(evidence.path_join(name + ".png")) == OK, "capture " + name)

func run() -> void:
	var rows := Story.beats("ending")
	check(rows.size() == 29, "29 approved ending beats")
	for locale: String in ["zh_CN", "en"]:
		root.get_node("Localization").set_language(locale)
		for dimensions: Vector2i in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
			root.size = dimensions
			if DisplayServer.get_name() != "headless": DisplayServer.window_set_size(dimensions)
			main = load("res://scenes/main.tscn").instantiate()
			root.add_child(main)
			await settle()
			main.get_node("MenuLayer/MainMenu").hide()
			dialogue = main.get_node("StoryLayer/Dialogue")
			dialogue.dialogue_finished.connect(func(id: String): if id == "LATE_ENDING": completions += 1)
			History.reset_session()
			# Only the first case waits for the normal chapter-card entrance.
			var chapter_case := locale == "zh_CN" and dimensions.x == 960
			dialogue.set_skip_transitions_for_test(not chapter_case)
			var game: Node = root.get_node("GameManager")
			game._set_state("WON")
			game.game_won.emit()
			await settle()
			var art: Control = dialogue.get_node("EscapeEndingArt")
			var win: Control = main.get_node("MenuLayer/Win")
			if chapter_case:
				check(dialogue._chapter_card.active and not art.visible and not win.visible, "chapter title precedes CG and success")
				await tap()
				check(dialogue._chapter_card.active and dialogue._line_index == 0, "title entrance cannot skip a beat")
				await create_timer(2.9).timeout
				await tap()
				await create_timer(0.95).timeout
			# Exercise real dissolves in every size and language.
			dialogue.set_skip_transitions_for_test(false)
			check(art.current_frame == "embrace" and not win.visible, "real WON opens embrace before success")
			for index in range(rows.size()):
				await settle()
				check(dialogue._line_index == index and art.current_frame == rows[index].cg, "%s/%d beat %d uses its CG" % [locale, dimensions.x, index])
				check(not dialogue.get_node("%Portrait").visible, "CG has no duplicate half-body portrait")
				check(not dialogue._memory_rail.visible, "memory shortcuts do not cover the ending artwork")
				var line: Label = dialogue.get_node("%Line")
				var frame: Control = dialogue.get_node("%DialogueFrame")
				check(frame.get_global_rect().encloses(line.get_global_rect()), "caption remains inside dialogue frame")
				check(line.get_line_count() <= line.get_visible_line_count(), "complete caption fits without clipping")
				if locale == "en": check(line.text == TranslationServer.translate(rows[index].text) and line.text != rows[index].text, "ending English is translated")
				if index in [8,18,26]: await shot("%s_%d_%s" % [locale,dimensions.x,rows[index].cg])
				if index % 2 == 0:
					await click(frame.get_global_rect().get_center())
				else: await tap()
				if art.is_transitioning():
					var locked_index: int = dialogue._line_index
					await tap()
					check(dialogue._line_index == locked_index, "dissolve blocks duplicate input")
					await create_timer(0.7).timeout
			await settle()
			check(not dialogue.visible and win.visible and game.game_state == "WON", "last caption opens original success screen")
			check(History.entries.size() == rows.size(), "all 29 displayed beats recorded exactly once")
			check(art.current_frame.is_empty() and not art.visible and not art.is_processing(), "completion releases CG animation")
			await tap()
			check(not dialogue.visible and win.visible, "extra input does not replay ending")
			# Cancellation/replay must start from embrace, without the prior run frame.
			dialogue.set_skip_transitions_for_test(true)
			dialogue.show_story_sequence("LATE_ENDING", rows, "exterior")
			check(art.current_frame == "embrace", "replay resets the first CG")
			dialogue.cancel_presentation()
			check(not art.visible and art.current_frame.is_empty(), "interruption clears CG")
			main.queue_free()
			await settle()
	check(completions == 6, "each of six endings completes exactly once")
	print("PASS: ending CG, inputs, captions, history and cleanup" if failures.is_empty() else "FAILURES: " + str(failures))
	quit(0 if failures.is_empty() else 1)
