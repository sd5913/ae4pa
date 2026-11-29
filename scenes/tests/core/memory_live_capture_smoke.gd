extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var main: Node = load("res://scenes/main.tscn").instantiate()
 root.add_child(main)
 current_scene = main
 var service: Node = main.get_node("MemoryService")
 service.storage_root = "user://live_capture_probe"
 if "--load" in OS.get_cmdline_user_args():
  var result: Dictionary = service.load_memory(0)
  var state: Dictionary = main.capture_memory_document_state()
  var ok: bool = result.ok and state.game.current_floor==1 and state.game.current_task_id=="NONE" and state.game.manager_intro_finished
  print("LIVE_RESTART_LOAD: ", "PASS" if ok else "FAIL")
  quit(0 if ok else 1)
  return
 main.menu._finish_opening()
 main._start_session()
 var dialogue: Node = main.dialogue
 dialogue.set_skip_transitions_for_test(true)
 for i in 150:
  if not dialogue.visible: break
  dialogue._advance()
  await process_frame
 main._show_story_dialogue("V4_MANAGER_TALK")
 for i in 100:
  if not dialogue.visible: break
  dialogue._advance()
  await process_frame
 await create_timer(0.2).timeout
 print("PERMISSION: ",main.can_save_memory())
 var snapshot: Dictionary = main.capture_memory_document_state()
 var saved: Dictionary = service.save_memory(0)
 print("SAVE: ",saved)
 var scheduler: Node = main.get_node("World").get_child(0).get("_door_scheduler")
 var original: float = scheduler.cooldown
 var files_before: PackedStringArray = service._storage_files()
 var contents_before := {}
 for filename in files_before:
  contents_before[filename] = FileAccess.get_file_as_string(service.storage_root.path_join(filename))
 scheduler.cooldown = -1.0
 var rejected: Dictionary = service.save_memory(0)
 var preserved: bool = files_before == service._storage_files()
 for filename in files_before:
  preserved = preserved and contents_before[filename] == FileAccess.get_file_as_string(service.storage_root.path_join(filename))
 scheduler.cooldown = original
 var reject_ok: bool = not rejected.ok and str(rejected.get("diagnostic", "")).contains("scheduler.cooldown") and preserved
 print("INVALID_CAPTURE_PRESERVES_SAVE: ", "PASS" if reject_ok else "FAIL")
 if not reject_ok:
  quit(1)
  return
 print("LIVE_CAPTURE: ",main.validate_memory_document_state(snapshot))
 var valid: bool = main.validate_memory_document_state(snapshot)
 main._show_story_dialogue("V4_MANAGER_TALK")
 var blocked: Dictionary = main.can_save_memory()
 var blocked_ok: bool = not blocked.allowed and not str(blocked.reason).is_empty() and not service.save_memory(0).ok
 print("STORY_SAVE_BLOCKED_WITH_REASON: ", "PASS" if blocked_ok else "FAIL")
 quit(0 if saved.ok and valid and blocked_ok else 1)
