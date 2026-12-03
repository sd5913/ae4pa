extends SceneTree
var main: Node
var failed:=false
var evidence:=OS.get_environment("PRECISION_EVIDENCE")
func _initialize():run.call_deferred()
func check(ok: bool,message: String):
 print("PASS: " if ok else "FAIL: ",message)
 if not ok:failed=true
func settle(seconds: float=0.08):await create_timer(seconds).timeout
func shot(name: String):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(evidence.path_join(name+".png"))
func run():
 main=load("res://scenes/main.tscn").instantiate();root.add_child(main);current_scene=main
 var service: Node=main.get_node("MemoryService");service.storage_root="user://precision_"+str(Time.get_ticks_usec())
 var menu: Control=main.menu
 menu._finish_opening()
 main._start_session();main.dialogue._finish();main._show_story_dialogue("V4_MANAGER_TALK");main.dialogue._finish()
 await settle()
 var game:=root.get_node("GameManager");var cards:=root.get_node("CardManager")
 main.bag.get_node("CarolUIFlow").restore_memory_ui_state({"version":1,"tutorial_seen":true})
 cards.collect_card("CLEANER");cards.equip_card("CLEANER",0)
 var book: Control=main.get_node("MenuLayer/Notebook")
 var memory: Node=main.get_node("MenuLayer/MainMenu/MemoryUI")
 for locale in ([] if "--confirm-only" in OS.get_cmdline_user_args() else ["zh_CN","en"]):
  root.get_node("Localization").set_language(locale)
  for dim in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
   root.size=dim;DisplayServer.window_set_size(dim);await settle()
   var suffix: String=locale+str(dim.x)
   await shot("hud_"+suffix)
   var start:=Time.get_ticks_usec()
   main.bag.open_bag();print("bag_dispatch_us=",Time.get_ticks_usec()-start);await settle(0.14);await shot("bag_mid_"+suffix);await settle(0.3)
   print("bag_ready_us=",Time.get_ticks_usec()-start," (includes capture wait)")
   check(not main.bag._closing,"bag reaches stable open state")
   await shot("bag_"+suffix)
   main.bag.close_bag();await settle(0.4)
   check(not main.bag.visible,"bag closes and releases modal")
   book.open_help();await settle(0.6)
   book._show_page(5);await settle();await shot("unknown_"+suffix)
   var portrait: TextureRect=book.get_node("%MonsterPage").get_child(0)
   check(portrait.material!=null and portrait.texture is AtlasTexture,"unknown uses real full-body alpha material")
   await shot("notebook_"+suffix)
   if dim.x==1280 and locale=="zh_CN":
    for page in range(5,10):
     book._show_page(page);await settle();await shot("silhouette_"+str(page))
   book.close_help();await settle(0.4)
   memory.open("save");await settle();await shot("memory_"+suffix)
   check(memory._grid.get_child_count()==2,"two whole slots per page")
   check(memory._scroll.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED,"save grid cannot fragment by scrolling")
   memory._page=2;memory._render_slots();await settle();await shot("last_slots_"+suffix)
   memory.close_page();await settle()
 memory.open("save");await settle();memory._execute_action();await settle();check(memory._status.text==memory.tr("记忆已保存"),"real save through existing service")
 await shot("saved_photo");memory.close_page();main._show_menu();menu._finish_opening()
 for locale in ["zh_CN","en"]:
  root.get_node("Localization").set_language(locale)
  for dim in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
   root.size=dim;DisplayServer.window_set_size(dim);await settle()
   menu._on_start_pressed();await settle()
   var panel: Rect2=menu._new_confirm._panel.get_global_rect()
   check(root.get_visible_rect().encloses(panel),"registration safe area "+locale+str(dim.x))
   await shot("confirm_"+locale+str(dim.x))
   var escape:=InputEventAction.new();escape.action="ui_cancel";escape.pressed=true
   root.push_input(escape,true);await settle()
   check(not menu._new_confirm.visible,"Esc cancels actual registration")
 menu._on_start_pressed();await settle();await shot("confirmation")
 check(menu._new_confirm.visible,"registration confirmation opens")
 check(menu._new_confirm._panel.get_global_rect().size.y<400,"confirmation panel remains within screen")
 check(menu._new_confirm._no.has_focus(),"cancel has safe initial focus")
 menu._new_confirm._cancel();check(not menu._new_confirm.visible,"cancel closes registration")
 menu._on_start_pressed()
 menu._new_confirm._yes.pressed.emit()
 check(menu.visible,"triggering input cannot confirm during arming frame")
 await settle()
 menu._new_confirm._yes.pressed.emit()
 check(not menu.visible and main.dialogue.visible,"confirmed new journey uses existing start flow")
 print("UI_PRECISION: ","FAIL" if failed else "PASS")
 main.queue_free();await settle();quit(1 if failed else 0)
