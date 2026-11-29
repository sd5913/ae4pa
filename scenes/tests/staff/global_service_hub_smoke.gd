extends SceneTree
var g:Node
var c:Node
var host:Node2D
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func f():return host.get_child(0)
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:errors.append(label)
func settle():
 for i in 8:await physics_frame
func at(id:String):f().player.position=Vector2(f()._hub.get_station_position(id).x,560);await settle()
func tap():
 for down in [true,false]:
  var e=InputEventAction.new();e.action="interact";e.pressed=down;Input.parse_input_event(e);await settle()
func equip(a:String,b:String="NONE"):
 c.equip_card(a,c.active_slot);c.equip_card(b,1-c.active_slot);await settle()
func fixture(task:String,floor_no:int):
 g.start_game();g.complete_manager_intro();g.set_process(false)
 for id in g.get_task_definition(task).prerequisites:
  if not g._completed_task_ids.has(id):g._completed_task_ids.append(id)
 # Keep full prior progression for later task prerequisites/save validity.
 for id in g.TUTORIAL_TASKS:
  if id==task:break
  if not g._completed_task_ids.has(id):g._completed_task_ids.append(id)
  for flag in g.get_task_definition(id).completion_flags:g._world_flags[flag]=true
 g._load_floor(g.get_task_definition(task).offer_floor,false,true,false);await settle()
 check(g.offer_task(task) and g.accept_task(task),"Accept existing task "+task)
 g._load_floor(floor_no,false,true,false);await settle()
 for card in ["CLEANER","SECURITY","MANAGER"]:c.collect_card(card)
 await equip("SECURITY","CLEANER")
 f().player.position=Vector2(f().get_stair_interaction_center(floor_no==1),560);await settle()
 check(await f().change_service_area(true),"Enter from floor%d"%floor_no)
 await settle()
func leave():
 await at("HUB_EXIT");await tap();await create_timer(0.4).timeout;await settle()
func run():
 g=root.get_node("GameManager");c=root.get_node("CardManager");host=Node2D.new();root.add_child(host);g.set_floor_host(host)
 await fixture(g.TASK_02_ID,1)
 var before=f()._return_position;var floors=g.get_available_floors().duplicate();var t=g.remaining_time
 check(f()._works.size()>=7 and f()._hub._works.size()==7,"Every entry has the full shared logical inventory")
 check(f()._hub.get_item("parcel_202").visible and f()._hub.get_item("patrol_record_204").visible and f()._hub.get_item("transit_form_205").visible,"Inactive future props remain normally visible")
 check(not g.is_interaction_allowed("PATROL_CABINET_204") and not g.is_interaction_allowed("TRANSIT_PICKUP_205"),"Future props have no task interaction")
 await at("PARCEL_CABINET_2F");await equip("CLEANER","SECURITY");await tap()
 check(not g.get_world_flags().get("parcel_collected",false),"Wrong active identity cannot pick parcel")
 await equip("SECURITY","CLEANER");await tap()
 check(g.task_status=="READY_TO_SUBMIT" and not f()._hub.get_item("parcel_202").visible,"1F hub202 parcel pickup changes original task flag")
 await tap();check(g.task_status=="READY_TO_SUBMIT","No duplicate pickup")
 g._process(1);check(is_equal_approx(g.remaining_time,t-1),"Timer continues in globally shared hub")
 var memory=g.capture_memory_state();check(g.validate_memory_state(memory) and g.restore_memory_state(memory),"Cross-floor parcel memory restores")
 await settle();check(g.current_floor==1 and f().is_in_service_hub() and not f()._hub.get_item("parcel_202").visible,"Restore retains entry floor and collected visibility")
 check(not g.submit_task(g.TASK_02_ID) and not g.request_floor_travel(3),"No room delivery or floor bypass via shared hub")
 await leave();check(g.current_floor==1 and f().player.position==before and g.get_available_floors()==floors,"Exit restores original1F entry without unlocking floors")
 await fixture(g.TUTORIAL_04_ID,1)
 await at("PATROL_CABINET_204");await tap()
 check(g.get_world_flags().get("tutorial_patrol_collected",false),"204 record can be picked first from1F hub")
 await equip("CLEANER","SECURITY");await at("HUB_CLEANING_TOOLS");await tap()
 check(g.has_cleaning_tools() and g.task_status=="ACTIVE","204 tools collected in same visit, corridor cleaning still pending")
 check(not g.record_work_result("STAIN_204"),"204 corridor stain cannot be completed inside another floor hub")
 await leave()
 await fixture(g.TUTORIAL_05_ID,1)
 await equip("MANAGER","SECURITY");await at("TRANSIT_REGISTER_205");await tap()
 check(not g.get_world_flags().get("transit_205_approved",false) and not g.get_world_flags().get("transit_205_collected",false),"205 cannot approve or misfire neighboring pickup before pickup")
 await equip("SECURITY","MANAGER");await at("TRANSIT_PICKUP_205");await tap()
 check(g.get_world_flags().get("transit_205_collected",false),"205 pickup from1F")
 await equip("MANAGER","SECURITY");await at("TRANSIT_REGISTER_205");await tap()
 check(g.task_status=="READY_TO_SUBMIT","205 approval from1F retains dual cards and order")
 await leave();check(g.current_floor==1,"205 exit still returns1F")
 await fixture(g.TASK_03_ID,1)
 await equip("MANAGER");await at("REGISTER_309");await tap()
 check(g.task_status=="COMPLETED" and g.get_world_flags().get("registration_309_approved",false),"302 approval works in1F shared hub,309 rescue remains on3F")
 await leave();check(g.current_floor==1,"302 approval does not teleport or change entry floor")
 print("GLOBAL_SERVICE_HUB: ","PASS" if errors.is_empty() else "FAIL",errors)
 quit(0 if errors.is_empty() else 1)
