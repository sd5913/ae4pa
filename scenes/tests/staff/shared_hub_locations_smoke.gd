extends SceneTree
var g: Node
var c: Node
var host: Node2D
var failures: Array[String]=[]
func _initialize():call_deferred("run")
func f():return host.get_child(0)
func p():return f().get_node("Player")
func check(ok: bool,label: String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures.append(label)
func settle():
 for i in 7:await physics_frame
func at(x: float):p().position=Vector2(x,560);await settle()
func key(a: String,b: bool):
 var e=InputEventAction.new();e.action=a;e.pressed=b;Input.parse_input_event(e);await settle()
func tap():await key("interact",true);await key("interact",false)
func enter():
 await at(f().get_stair_interaction_center(g.current_floor==1))
 check(await f().change_service_area(true),"Enter floor%d hub" % g.current_floor)
 await settle()
func leave():
 await at(f()._hub.get_station_position("HUB_EXIT").x);await tap();await create_timer(0.4).timeout;await settle()
 check(not f().is_in_service_hub(),"Exit restores corridor")
func run():
 g=root.get_node("GameManager");c=root.get_node("CardManager")
 host=Node2D.new();root.add_child(host);g.set_floor_host(host);g.start_game();g.complete_manager_intro();g.set_process(false)
 for card in ["CLEANER","SECURITY","MANAGER"]:c.collect_card(card)
 for n in [1,2,3,4,5]:
  g._load_floor(n,false,true,false);await settle()
  await at(f().get_stair_interaction_center(g.current_floor==1))
  c.equip_card("NONE",0);c.equip_card("NONE",1)
  check(not f().can_enter_service_hub() and g.game_state=="PLAYING","Owned-only cards reject without failure on floor%d"%n)
  for card in ["CLEANER","SECURITY","MANAGER"]:
   c.equip_card(card,1-c.active_slot)
   check(f().can_enter_service_hub(),"Any equipped slot permits "+card+" on floor%d"%n)
  c.equip_card("MANAGER",c.active_slot)
  var before=p().position
  await enter()
  check(not f().is_player_at_stair(false) and not f().is_player_at_stair(true),"Inside cannot teleport floors")
  check(not g.request_floor_travel(1),"Owner rejects room stair bypass")
  for target in f()._works:
   if target.target_id in f().Hub.TARGET_ANCHORS:
    check(target.global_position.is_equal_approx(f()._hub.get_station_position(target.target_id)),"Shared anchor "+target.target_id)
  var memory=g.capture_memory_state()
  check(not memory.is_empty() and g.validate_memory_state(memory),"Floor%d indoor memory validates"%n)
  await leave()
  check(p().position==before and p().get_node("Camera2D").limit_left==0,"Return point and camera restored")
  for target in f()._works:
   if target.target_id in f().Hub.TARGET_ANCHORS:
    check(not target.visible and not target.get_node("WorkArea").monitoring,"Old corridor interaction disabled "+target.target_id)
  for path in f().Hub.FLOORS[n].remove:
   check(not f()._environment.get_node(path).visible,"Old asset removed "+path)
  check(g.restore_memory_state(memory),"Restore floor%d room memory"%n);await settle()
  check(f().is_in_service_hub() and not f().get_node("DoorRoot").can_process(),"Restore room isolates corridor checks")
  await leave()
 # Mainline prerequisite fixture, then use actual manager approvals and failure recovery.
 g._completed_task_ids.assign(g.TUTORIAL_TASKS)
 for id in g.TUTORIAL_TASKS:
  for flag in g.get_task_definition(id).completion_flags:g._world_flags[flag]=true
 g._load_floor(3,false,true,false);await settle();c.equip_card("MANAGER",c.active_slot)
 check(g.offer_task(g.TASK_03_ID) and g.accept_task(g.TASK_03_ID),"302 original acceptance")
 check(not g.record_work_result("REGISTER_309"),"302 cannot approve in corridor")
 await enter();await at(f()._hub.get_station_position("REGISTER_309" if g.current_floor==3 else "EXIT_REGISTER_5F").x);await tap()
 check(g.task_status=="COMPLETED" and g.get_world_flags().get("registration_309_approved",false),"302 room approval keeps immediate completion")
 await leave()
 check(f().has_node("Interactions/RescuePoint") and f().get_node("Interactions/RescuePoint").visible,"309 rescue remains corridor interaction")
 # Rescue/403 completion fixture; actual501 acceptance, timeout, retry and approval.
 g.has_friend=true;g._world_flags["rescue_309_completed"]=true
 g._completed_task_ids.append(g.TASK_04_ID);g._world_flags["passage_403_unlocked"]=true;g._world_flags["patrol_delivered"]=true
 g._load_floor(5,false,true,false);await settle();c.equip_card("MANAGER",c.active_slot)
 check(g.offer_task(g.TASK_05_ID) and g.accept_task(g.TASK_05_ID),"501 original acceptance")
 check(not g.record_work_result("EXIT_REGISTER_5F"),"501 old corridor work rejected")
 await enter();g.remaining_time=0.01;g._process(0.02)
 check(g.game_state=="FAILED" and g.retry_current_task(),"501 indoor timeout retries")
 await settle();check(not f().is_in_service_hub() and g.task_status=="AVAILABLE" and g.has_friend,"501 retry restores corridor, friend and acceptance checkpoint")
 check(g.accept_task(g.TASK_05_ID),"501 reaccepts")
 await enter();await at(f()._hub.get_station_position("REGISTER_309" if g.current_floor==3 else "EXIT_REGISTER_5F").x);await tap()
 check(g.task_status=="READY_TO_SUBMIT","501 approval still requires original room delivery")
 check(not g.submit_task(g.TASK_05_ID),"Cannot deliver501 from hub")
 await leave();await at(f().get_node("DoorRoot/Room501").position.x-35);await tap()
 check(g.get_completed_task_ids().has(g.TASK_05_ID),"501 actual room delivery")
 print("SHARED_HUB_LOCATIONS: ","PASS" if failures.is_empty() else "FAIL",failures)
 quit(0 if failures.is_empty() else 1)
