extends SceneTree
var errors=[]
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:errors.append(label)
func settle():
 for i in 8:await physics_frame
func _initialize():call_deferred("run")
func run():
 var main=load("res://scenes/main.tscn").instantiate();root.add_child(main)
 await settle()
 main.set_process(false);main.get_node("MenuLayer").show();main.menu.hide();main.get_node("StoryLayer").hide();main.get_node("TaskLayer").show()
 var g=root.get_node("GameManager");var c=root.get_node("CardManager")
 g.start_game();g.complete_manager_intro();g.set_process(false);c.collect_card("CLEANER")
 var overlay=main.get_node("TaskLayer").play_overlay
 for id in g.TUTORIAL_TASKS+[g.TASK_03_ID,g.TASK_04_ID,g.TASK_05_ID]:
  g._completed_task_ids.append(id)
  for flag in g.get_task_definition(id).completion_flags:g._world_flags[flag]=true
 g._world_flags["rescue_309_completed"]=true
 for n in range(1,6):
  g.has_friend=n>=3
  g._load_floor(n,false,true,false);await settle()
  var f=main.get_node("World").get_child(0)
  f.player.set_physics_process(false);f.get_node("StaffRoot").process_mode=Node.PROCESS_MODE_DISABLED
  f._door_scheduler.set_process(false)
  for up in [false,true]:
   if (n==1 and not up) or (n==5 and up):continue
   f.player.position=Vector2(f.get_stair_interaction_center(up),560);await settle()
   pass # Explicit unlocked-route fixture, NPC and physical movement paused.
   var available=g.get_available_floors().duplicate()
   c.equip_card("NONE",0);c.equip_card("NONE",1)
   f.player.position=Vector2(f.get_stair_interaction_center(up),560)
   var e=InputEventAction.new();e.action="interact";e.pressed=true;Input.parse_input_event(e);await settle();e=InputEventAction.new();e.action="interact";e.pressed=false;Input.parse_input_event(e);await settle()
   check(overlay.visible and is_instance_valid(overlay._staff_button),"Real E opens STAFF floor%d up%s"%[n,up])
   overlay._request_service_hub()
   check(overlay._message.text=="身份不符，禁止进入" and overlay._auxiliary.text=="尚未装备员工工作证，请打开背包装备","Exact permission messages")
   check(g.game_state=="PLAYING" and not f.is_in_service_hub(),"Owned-only safe rejection")
   if n==2 and not up:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/tmp/hub_allstairs_20261128/permission_1280x720.png")
   e=InputEventAction.new();e.action="open_bag";e.pressed=true;Input.parse_input_event(e);await settle();e=InputEventAction.new();e.action="open_bag";e.pressed=false;Input.parse_input_event(e);await settle()
   var bag=main.get_node("MenuLayer/Bag")
   check(bag.is_visible_in_tree() and not overlay.visible,"I opens equipment directly")
   bag.close_bag();await settle();c.equip_card("CLEANER",c.active_slot)
   f.player.position=Vector2(f.get_stair_interaction_center(up),560)
   overlay.open_floor_selection();overlay._request_service_hub();await create_timer(0.5).timeout;await settle()
   check(f.is_in_service_hub(),"Equipped enters floor%d up%s"%[n,up])
   check(g.get_available_floors()==available and not g.request_floor_travel(5),"Hub cannot bypass floor gate")
   check(f._hub._primary_target()=="HUB_EXIT","No phantom task highlights")
   check(await f.change_service_area(false),"Return to original staircase")
 print("ALL_STAIRS_UI: ","PASS" if errors.is_empty() else "FAIL",errors)
 quit(0 if errors.is_empty() else 1)
