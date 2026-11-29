extends SceneTree
var g: Node
var c: Node
var host: Node2D
var failures: Array[String]=[]
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures.append(label)
func f():return host.get_child(0)
func p():return f().get_node("Player")
func settle():
 for i in 7:await physics_frame
func key(a: String,b: bool):
 var e=InputEventAction.new();e.action=a;e.pressed=b;Input.parse_input_event(e);await settle()
func tap():await key("interact",true);await key("interact",false)
func equip(a: String,b: String="NONE"):
 c.equip_card(a,c.active_slot);c.equip_card(b,1-c.active_slot);await settle()
func at(x: float):
 p().position=Vector2(x,560);await settle()
func enter():
 await at(f().get_stair_interaction_center(false))
 check(await f().change_service_area(true),"Enter shared room")
 await settle()
func leave():
 await at(f()._hub.get_station_position("HUB_EXIT").x);await tap();await create_timer(0.4).timeout;await settle()
 check(not f().is_in_service_hub(),"Return corridor")
func collect():
 await at(f()._hub.get_station_position("HUB_CLEANING_TOOLS").x);await tap()
func stain(name: String):
 await at(f().get_node("Interactions/"+name).global_position.x)
func clean():
 await key("interact",true);await create_timer(1.6).timeout;await key("interact",false)
func deliver(room: String):
 await at(f().get_node("DoorRoot/Room"+room).position.x-35);await tap()
 check(g.task_status=="COMPLETED","Return to "+room+" delivery")
func run():
 g=root.get_node("GameManager");c=root.get_node("CardManager")
 host=Node2D.new();root.add_child(host);g.set_floor_host(host);g.start_game();g.complete_manager_intro();g.set_process(false)
 g._load_floor(2,false,true,false);await settle()
 for card in ["CLEANER","SECURITY","MANAGER"]:c.collect_card(card)
 await equip("CLEANER","SECURITY")
 await enter();await collect();check(not g.has_cleaning_tools(),"Cannot collect before acceptance");await leave()
 check(g.offer_task(g.TASK_01_ID) and g.accept_task(g.TASK_01_ID),"201 accepted")
 await stain("Stain201Slot/CleaningSpot")
 var spot=f().get_node("Interactions/Stain201Slot/CleaningSpot")
 check(spot.requires_cleaning_tools,"201 tool gate enabled")
 await clean();check(not spot.is_completed() and not g.record_work_result("STAIN_201"),"201 cannot clean or bypass owner without tools")
 check(not f().get_node("Floor2Art/InteractiveProps/MopBucket").visible,"Corridor cleaning props removed")
 await enter()
 var cards=c.export_snapshot();var t=g.remaining_time
 await equip("SECURITY","CLEANER");await collect()
 check(not g.has_cleaning_tools(),"Active security cannot collect tools even with cleaner in other slot")
 await equip("CLEANER","SECURITY")
 await collect();check(g.has_cleaning_tools(),"201 collects at cart with real E")
 check(c.export_snapshot()==cards,"Pickup leaves A/B cards unchanged")
 g._process(1.0);check(is_equal_approx(g.remaining_time,t-1),"Room timer continues")
 await collect();check(g.has_cleaning_tools(),"Repeated pickup cannot consume/duplicate inventory")
 await leave();await stain("Stain201Slot/CleaningSpot")
 await key("interact",true);await create_timer(0.25).timeout
 check(spot.is_interacting() and p().get_node("Visual/Artwork").cleaning_active,"Hold starts Carol cleaning action")
 var art=p().get_node("Visual/Artwork");check(art.get_render_pose().frame==8,"Approved Carol mop artwork used")
 await key("move_left",true);await key("move_left",false);await key("interact",false)
 check(not spot.is_interacting() and not art.cleaning_active and not spot.is_completed(),"Movement cancels pose and progress")
 await stain("Stain201Slot/CleaningSpot");await key("interact",true);await create_timer(0.25).timeout
 c.switch_active();await settle();await key("interact",false)
 check(not spot.is_completed() and not art.cleaning_active,"Identity switch cancels cleaning")
 await equip("CLEANER","SECURITY");await stain("Stain201Slot/CleaningSpot");await clean()
 check(g.task_status=="READY_TO_SUBMIT" and g.get_world_flags().get("stain_201_cleaned",false),"201 full hold completes only work")
 check(not art.cleaning_active,"Completion clears action")
 await deliver("201")
 #204 prerequisite fixture: existing202/203 delivered, no unrelated full replay.
 for id in [g.TASK_02_ID,g.TUTORIAL_03_ID]:
  g._completed_task_ids.append(id)
  for flag in g.get_task_definition(id).completion_flags:g._world_flags[flag]=true
 g._world_flags["parcel_collected"]=true;g._world_flags["room_service_203_approved"]=true
 check(g.offer_task(g.TUTORIAL_04_ID) and g.accept_task(g.TUTORIAL_04_ID),"204 accepted with original prerequisites")
 check(not g.has_cleaning_tools(),"201 tools do not silently fulfill204 pickup")
 await enter();await collect();check(g.has_cleaning_tools(),"204 own tools collected")
 await at(f().get_node("Interactions/PatrolCabinet204").global_position.x);await equip("SECURITY","CLEANER");await tap()
 check(g.get_world_flags().get("tutorial_patrol_collected",false),"204 tools and record collected in one visit before cleaning")
 await leave();await equip("CLEANER");await stain("Stain204");await clean()
 check(not g.get_world_flags().get("stain_204_cleaned",false),"204 single card rejected")
 await equip("SECURITY","CLEANER");await clean()
 check(not g.get_world_flags().get("stain_204_cleaned",false),"204 wrong active card rejected despite two slots")
 await equip("CLEANER","SECURITY")
 await key("interact",true);await create_timer(0.25).timeout;await key("interact",false)
 check(not g.get_world_flags().get("stain_204_cleaned",false),"Early release does not complete204")
 await settle()
 var memory=g.capture_memory_state();check(not memory.is_empty() and g.validate_memory_state(memory),"Tool world flags saved in valid memory")
 g._world_flags.erase("cleaning_tools_204")
 check(g.restore_memory_state(memory),"Restore memory");await settle()
 check(g.has_cleaning_tools(),"Tools restored independently of A/B slots")
 await stain("Stain204");await clean()
 check(g.get_world_flags().get("stain_204_cleaned",false) and g.task_status=="READY_TO_SUBMIT","204 all independent conditions ready for delivery")
 await enter();await equip("SECURITY","CLEANER");await at(f().get_node("Interactions/PatrolCabinet204").global_position.x);await tap()
 check(g.task_status=="READY_TO_SUBMIT","204 record after cleaning succeeds")
 await leave();await at(f().get_stair_interaction_center(false));await equip("CLEANER","SECURITY");await deliver("204")
 check(c.active_card=="CLEANER","204 delivers as cleaner without switching to security")
 # Retry fixture rewinds204 acceptance, removing its tools but keeping earlier201 history.
 g.task_status="ACTIVE";g.remaining_time=0.01;g._process(0.02)
 check(g.game_state=="FAILED" and g.retry_current_task(),"Original failure retry works")
 await settle();check(not g.has_cleaning_tools() and g.get_world_flags().get("cleaning_tools_201",false),"Retry rolls back204 tools, retains201 history")
 print("CLEANING_PHASE2: ","PASS" if failures.is_empty() else "FAIL",failures)
 quit(0 if failures.is_empty() else 1)
