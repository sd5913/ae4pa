extends SceneTree
var main: Node
var bad:=false
var folder:=OS.get_environment("TASK_CARD_EVIDENCE")
func _initialize():run.call_deferred()
func check(ok: bool,label: String):
 print("PASS: " if ok else "FAIL: ",label)
 if not ok:bad=true
func settle(t: float=0.06):await create_timer(t).timeout
func shot(name: String):
 await RenderingServer.frame_post_draw
 var capture:=root.get_texture().get_image()
 capture.save_png(folder.path_join(name+".png"))
 if name.begins_with("bag_"):
  var rect: Rect2=main.bag._slot_art[0].get_global_rect()
  var crop:=capture.get_region(Rect2i(rect.grow(4)))
  crop.resize(crop.get_width()*3,crop.get_height()*3,Image.INTERPOLATE_NEAREST)
  crop.save_png(folder.path_join("detail_"+name+".png"))
func run():
 main=load("res://scenes/main.tscn").instantiate();root.add_child(main);current_scene=main
 main.get_node("MemoryService").storage_root="user://task_card_review_"+str(Time.get_ticks_usec())
 main.menu._finish_opening();main._start_session();main.dialogue._finish();main._show_story_dialogue("V4_MANAGER_TALK");main.dialogue._finish()
 await settle()
 var game:=root.get_node("GameManager");var cards:=root.get_node("CardManager")
 main.bag.get_node("CarolUIFlow").restore_memory_ui_state({"version":1,"tutorial_seen":true})
 var hud: Node=main.get_node("TaskLayer/HUD")
 var board: Node=main.get_node("TaskLayer/MissionBoard")
 var cn:=RegEx.create_from_string("[一-龥]")
 for locale in ["zh_CN","en"]:
  root.get_node("Localization").set_language(locale)
  for dim in ([Vector2i(1280,720) if locale=="zh_CN" else Vector2i(960,540)] if "--proof-only" in OS.get_cmdline_user_args() else [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]):
   root.size=dim;DisplayServer.window_set_size(dim);await settle()
   for count in 3:
    cards.restore_snapshot({"owned_cards":["CLEANER","SECURITY","MANAGER"],"equipped_cards":["CLEANER" if count>0 else "NONE","SECURITY" if count>1 else "NONE"],"active_slot":0})
    main.bag.get_node("CarolUIFlow").restore_memory_ui_state({"version":1,"tutorial_seen":true})
    await settle()
    var plate: Control=hud.get_node("Margin/Groups/Left/Stack/TaskPlate")
    var slot: Control=hud._slot_frames[0]
    var outer_gap: float=slot.get_global_rect().position.x-plate.get_global_rect().end.x
    check(outer_gap>=11.0 and outer_gap<=16.0,"HUD frame gap remains compact "+locale+str(dim.x)+str(count))
    check(not hud.get_node("%SlotAValue").visible,"no duplicate slot name")
    for frame in hud._slot_frames:check(frame.visible and frame.texture!=null,"brass slot frame remains in every equipment state")
    var frame: Control=hud._slot_frames[0]
    var ratio: float=frame.size.x/853.0
    check(absf(frame.get_global_rect().position.y+130.0*ratio-(plate.get_global_rect().position.y+122.0*100.0/668.0))<1.0,"frame body top aligns with paper body, excluding clips")
    check(absf(frame.get_global_rect().end.y-plate.get_global_rect().end.y)<1.0,"frame body bottom aligns with paper body")
    var marker: Control=hud._active_markers[0]
    check(marker.visible==(count>0),"active badge follows real active slot")
    if count>0:check(frame.get_global_rect().encloses(marker.get_global_rect()),"active badge stays on card frame instead of occupying a footer")
    await shot("hud_"+locale+str(dim.x)+"_"+str(count))
   main.bag.open_bag();await settle(0.4)
   check(main.bag.get_node("Case").texture.resource_path.ends_with("inventory_case_3_plus_2.png"),"original leather case is retained")
   check(main.bag.get_node("Case").find_children("FittedWell*","NinePatchRect",false,false).size()==5,"all five original decorative wells retained")
   check(board._panel.get_theme_stylebox("panel") is StyleBoxTexture,"task panel retains original decorative texture")
   check(main.bag.get_node("%EquipSlotA").text.is_empty(),"equipment targets have no text or action footer")
   for art in main.bag._slot_art:
    check(absf(art.size.x/art.size.y-501.0/692.0)<0.01,"equipment window follows card aspect")
   await shot("bag_"+locale+str(dim.x))
   main.bag.close_bag();await settle(0.4)
   for id in ([game.TASK_01_ID] if "--proof-only" in OS.get_cmdline_user_args() else game.ENABLED_TASKS):
    var def: Dictionary=game.get_task_definition(id)
    for status in ["AVAILABLE","ACTIVE","READY_TO_SUBMIT","FAILED"]:
     board.present_task({"status":status,"time_limit":def.time_limit},def);board.show();await settle()
     check(root.get_visible_rect().encloses(board._panel.get_global_rect()),"task panel fits "+locale+str(dim.x)+id+status)
     if locale=="en":
      check(cn.search(board._hint.text)==null,"English instructions have no Chinese "+id)
      check(cn.search(board._status.text)==null,"English fields have no Chinese "+id)
     if status=="AVAILABLE":await shot("offer_"+locale+str(dim.x)+"_"+def.room_id)
     if status=="ACTIVE":
      board.hide()
      hud.set_process(false)
      var phase_steps: Dictionary={"201":"楼梯按E选择员工工作间，在保洁车旁按E领取本次清洁工具。","202":"GET_SECURITY","203":"回1F经理身后长按E取得工作证。","204":"工作间切为保安领取巡房记录；工具与记录可一次领齐。","205":"打开I，装备本任务指定工作证，再Q切当前工作身份。","302":"GET_MANAGER","403":"在巡房员工身后站定，长按E偷取巡房记录。","501":"在任意可用楼梯进入员工工作间，切为当前经理身份，在审批台按E批准。"}
      var step_text: String=phase_steps[str(def.room_id)]
      var display: Dictionary={"task_id":id,"name":def.name,"status":"ACTIVE","remaining_time":90.0,"step":step_text}
      var objective: String=preload("res://scenes/ui/task_ui_text.gd").step_for_view(display)
      hud._apply_task_view(display,objective)
      await settle()
      var plate: Control=hud.get_node("Margin/Groups/Left/Stack/TaskPlate")
      var safe:=Rect2(plate.get_global_rect().position+Vector2(14,31),plate.size-Vector2(28,43))
      for label in [hud._task_title,hud._remaining_time,hud._objective]:check(safe.encloses(label.get_global_rect()),"active receipt text stays in safe paper area "+locale+str(dim.x)+str(def.room_id))
      if locale=="en":check(cn.search(objective)==null,"dynamic HUD step is fully English "+str(def.room_id))
      check(not objective.is_empty(),"HUD displays the real supplied step instead of losing tool progress")
      await shot("hud_task_"+locale+str(dim.x)+"_"+str(def.room_id))
      hud.set_process(true)
    board.hide()
 cards.restore_snapshot({"owned_cards":[],"equipped_cards":["NONE","NONE"],"active_slot":0})
 main.bag.open_bag();await settle(0.4);await shot("bag_empty_restored");main.bag.close_bag();await settle(0.4)
 # Real UI interaction: card choice never drops an existing owned ID.
 cards.restore_snapshot({"owned_cards":["CLEANER","SECURITY","MANAGER"],"equipped_cards":["NONE","NONE"],"active_slot":0})
 main.bag.open_bag();await settle(0.4)
 main.bag._select_owned_card(0);main.bag._request_selected_card()
 check(cards.get_equipped_cards()[0]=="CLEANER","click selection equips first empty slot through manager")
 main.bag._select_owned_card(1);main.bag._request_selected_card()
 check(cards.get_equipped_cards()[1]=="SECURITY","second card uses second empty slot")
 main.bag._select_owned_card(2);main.bag._request_selected_card()
 check(cards.get_equipped_cards()==["CLEANER","SECURITY"],"full slots require explicit replacement target")
 main.bag._equip_selected(1)
 check(cards.get_equipped_cards()==["CLEANER","MANAGER"] and cards.has_card("SECURITY"),"explicit target replaces without losing collection")
 main.bag._remove_card(1);check(cards.get_equipped_cards()[1]=="NONE","existing remove request works")
 main.bag.close_bag();await settle(0.4)
 # The actual open detail must retain structured rows on manager refresh and locale changes.
 game.offer_task(game.TASK_01_ID)
 board.open_task_details();await settle()
 var first_row: Node=board._steps.get_child(0)
 board.refresh_from_game_manager();await settle()
 check(board._steps.get_child(0)==first_row and not board._hint.visible,"unchanged manager refresh keeps structured rows without rebuilding")
 root.get_node("Localization").set_language("en");await settle()
 check(cn.search(board._status.text)==null and cn.search(board._hint.text)==null,"open details refresh completely when switching language")
 board.hide()
 print("TASK_CARD_REVIEW: ","FAIL" if bad else "PASS")
 main.queue_free();await settle();quit(1 if bad else 0)
