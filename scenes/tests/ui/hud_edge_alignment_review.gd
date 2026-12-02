extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
 print(("PASS: " if ok else "FAIL: ")+label)
 if not ok: failures.append(label)
func settle() -> void:
 for i in 8: await process_frame
func shot(name: String) -> void:
 await settle()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("HUD_EVIDENCE").path_join(name+".png"))
func safe(hud: Node, button: Control) -> bool:
 for id in ["SlotAFrame","SlotBFrame","SlotAValue","SlotBValue","SwitchHint"]:
  if button.get_global_rect().intersects(hud.get_node("%"+id).get_global_rect()): return false
 return true
func run() -> void:
 var main: Node = load("res://scenes/main.tscn").instantiate()
 root.add_child(main)
 current_scene = main
 main.get_node("MemoryService").storage_root="user://edge_%d"%Time.get_ticks_usec()
 main.menu.refresh_memory_entry()
 main.menu._finish_opening()
 main.get_node("MenuLayer/MainMenu/%StartButton").pressed.emit()
 main.dialogue.hide()
 main._on_dialogue_finished("V4_INTRO")
 main._show_story_dialogue("V4_MANAGER_TALK")
 main.dialogue._finish()
 root.get_node("CardManager").collect_card("CLEANER")
 root.get_node("CardManager").equip_card("CLEANER",0)
 var hud: Node = main.get_node("TaskLayer/HUD")
 check(not hud.get_node("%TaskButton").is_visible_in_tree(),"task entry moved to receipt")
 for locale in ["zh_CN","en"]:
  root.get_node("Localization").set_language(locale)
  for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
   root.size = dimensions
   DisplayServer.window_set_size(dimensions)
   await settle()
   var suffix: String = locale+"_%d"%dimensions.x
   var plate: Control = hud.get_node("Margin/Groups/Left/Stack/TaskPlate")
   for slot in ["SlotA","SlotB"]:
    var node := hud.get_node("Margin/Groups/Right/Readout/"+slot)
    check(not node.get_node("Letter").visible,"no visible slot letter "+suffix)
    var image: Control = node.get_node("Image")
    check(absf(image.global_position.y-plate.global_position.y)<1,"visible top aligned "+suffix)
   for id in ["BagButton","NotebookButton","PauseButton"]:
    var button: Button = hud.get_node("%"+id)
    button.release_focus()
    button.set_expanded(false,true)
   await shot("collapsed_"+suffix)
   for id in ["BagButton","NotebookButton","PauseButton"]:
    var button: Button = hud.get_node("%"+id)
    check(absf(button.size.x-52)<1,"collapsed width")
    check(button._picture.get_rect().get_center().is_equal_approx(button.size/2),"collapsed icon centered")
    button.set_expanded(true)
    for i in 16:
     await process_frame
     check(safe(hud,button),"drawer transition clear of equipment")
    await create_timer(0.25).timeout
    check(absf(button.size.x-136)<1,"expanded width136")
    check(button._label.get_minimum_size().x<=76,"localized label fits without compression")
    check(absf(button._picture.get_rect().get_center().x-(button.size.x-26))<0.5,"fixed icon lane: %s / %s"%[button._picture.get_rect().get_center().x,button.size.x-26])
   await shot("expanded_"+suffix)
   for id in ["BagButton","NotebookButton","PauseButton"]: hud.get_node("%"+id).set_expanded(false,true)
 var bag_button: Button = hud.get_node("%BagButton")
 # Focus origin matters: pointer clicks retain focus, but must not pin a drawer.
 var keyboard := InputEventKey.new()
 keyboard.physical_keycode = KEY_TAB
 keyboard.pressed = true
 root.push_input(keyboard,true)
 keyboard.pressed = false
 root.push_input(keyboard,true)
 bag_button.grab_focus()
 await create_timer(0.3).timeout
 check(bag_button.expanded and not main.bag.visible,"keyboard focus expands without activation")
 bag_button.release_focus()
 var outside := InputEventMouseMotion.new()
 outside.position = Vector2(10,400)
 root.push_input(outside,true)
 await create_timer(0.3).timeout
 var hover := InputEventMouseMotion.new()
 hover.position = bag_button.get_global_rect().get_center()
 root.push_input(hover,true)
 await create_timer(0.3).timeout
 check(bag_button.expanded and not main.bag.visible,"real hover expands without activation")
 for pressed in [true,false]:
  var click := InputEventMouseButton.new()
  click.position = bag_button.get_global_rect().get_center()
  click.button_index = MOUSE_BUTTON_LEFT
  click.pressed = pressed
  root.push_input(click,true)
  await process_frame
 check(main.bag.visible,"only click opens original inventory")
 main.bag.close_bag()
 print("HUD_EDGE_ALIGNMENT: ","PASS" if failures.is_empty() else "FAIL")
 quit(0 if failures.is_empty() else 1)
