extends SceneTree
## Prerequisite/card fixtures; real floor E, B work components, owner save/restore and retry.
const Hub=preload("res://scenes/work/service_hub/service_hub_state.gd")
var failures: Array[String]=[]
var host: Node2D
var g: Node
var c: Node
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:failures.append(label);printerr("FAIL ",label)
func floor_node() -> Node:return host.get_child(0)
func player() -> Node2D:return floor_node().get_node("Player")
func settle() -> void:
	for i in 6:await physics_frame
func key(action: String,pressed: bool) -> void:
	var e:=InputEventAction.new();e.action=action;e.pressed=pressed;Input.parse_input_event(e);await settle()
func tap(action: String="interact") -> void:
	await key(action,true);await key(action,false)
func enter() -> void:
	player().global_position=Vector2(Hub.ENTRY_X,560);await settle()
	await tap();await create_timer(0.4).timeout;await settle()
	check(floor_node().is_in_service_hub(),"E enters shared room")
func leave() -> void:
	player().global_position=Vector2(Hub.EXIT_X,560);await settle()
	await tap();await create_timer(0.4).timeout;await settle()
	check(not floor_node().is_in_service_hub(),"E returns to corridor")
	check(absf(player().position.x-Hub.ENTRY_X)<=36,"Return point preserved")
func active(card: String,other: String="NONE") -> void:
	var slot: int=c.active_slot;c.equip_card(card,slot);c.equip_card(other,1-slot);await settle()
func offer(task: String) -> void:
	check(g.offer_task(task),"Existing task offer "+task)
	check(g.accept_task(task),"Existing task acceptance "+task);await settle()
func interact(name: String) -> void:
	var spot: Node2D=floor_node().get_node("Interactions/"+name)
	player().global_position.x=spot.global_position.x;await settle();await tap()
func deliver(room: String) -> void:
	player().global_position.x=floor_node().get_node("DoorRoot/Room"+room).position.x-35;await settle();await tap();await settle()
	check(g.task_status=="COMPLETED","Return-to-room delivery "+room)
func run() -> void:
	g=root.get_node("GameManager");c=root.get_node("CardManager")
	host=Node2D.new();root.add_child(host);g.set_floor_host(host);g.start_game();g.complete_manager_intro();g.set_process(false)
	# Fixture only: the pre-existing201 task was delivered. It is covered separately.
	g._completed_task_ids.assign([g.TASK_01_ID]);g._world_flags={"stain_201_cleaned":true,"passage_201_unlocked":true}
	player().position.x=floor_node().get_stair_interaction_center(true);check(g.request_floor_travel(2),"Validated travel to2F");await settle()
	for card in ["CLEANER","SECURITY","MANAGER"]:c.collect_card(card)
	await active("CLEANER","SECURITY")
	player().position.x=Hub.ENTRY_X;await settle()
	g._pending_monster_encounter={"reason":"SWITCHED_NEAR_CHECKER"}
	check(not floor_node().can_enter_service_hub(),"Unresolved checker event cannot be bypassed via entry")
	g._pending_monster_encounter={}
	await key("interact",true);await create_timer(0.4).timeout
	check(floor_node().is_in_service_hub(),"Held E enters once")
	await key("interact",true);await create_timer(0.4).timeout
	check(floor_node().is_in_service_hub(),"Held/repeated E cannot bounce back through exit")
	await key("interact",false);await leave()
	await offer(g.TASK_02_ID)
	check(not g.is_interaction_allowed("PARCEL_CABINET_2F"),"Indoor parcel cannot execute in corridor")
	await enter()
	check(player().get_node("Camera2D").zoom==Vector2.ONE,"Unchanged camera zoom")
	check(player().position.y==560,"Ground baseline unchanged")
	check(not floor_node().is_player_at_stair(false),"Corridor stair input isolated inside room")
	check(not floor_node().get_node("DoorRoot/Room201/Door").can_process(),"Corridor monster checks suspended inside")
	var before: float=g.remaining_time;g._process(1.25);check(is_equal_approx(g.remaining_time,before-1.25),"Room timer continues")
	g.set_modal_open("HUB_TEST",true);before=g.remaining_time;g._process(1);check(g.remaining_time==before,"Existing modal pauses timer");g.set_modal_open("HUB_TEST",false)
	await interact("ParcelCabinet2F");check(not g.get_world_flags().get("parcel_collected",false),"Wrong active card rejected")
	check(c.switch_active(),"Q business action allowed safely inside");await settle()
	await interact("ParcelCabinet2F");check(g.task_status=="READY_TO_SUBMIT","Real parcel sets ready only")
	check(not g.submit_task(g.TASK_02_ID),"Cannot deliver from inside room")
	var snapshot: Dictionary=c.export_snapshot();var memory: Dictionary=g.capture_memory_state()
	check(g.validate_memory_state(memory),"Indoor memory validates")
	var bad: Dictionary=memory.duplicate(true);bad.floor.area_context.return_position=[900,560];check(not g.validate_memory_state(bad),"Forged corridor return rejected")
	bad=memory.duplicate(true);bad.floor.floor_number={};check(not g.validate_memory_state(bad),"Malformed indoor floor rejected without mutating live state")
	var file:=FileAccess.open("/tmp/service-hub-memory.json",FileAccess.WRITE);file.store_string(JSON.stringify(memory));file.close()
	var saved: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("/tmp/service-hub-memory.json"))
	check(g.validate_memory_state(saved),"JSON indoor memory validates")
	await leave();check(g.restore_memory_state(saved),"Serialized indoor memory restores");await settle()
	check(floor_node().is_in_service_hub(),"Restore returns inside same room")
	check(c.export_snapshot()==snapshot,"Room save/load does not mutate card slots")
	check(floor_node().get_node("Interactions/ParcelCabinet2F").is_completed(),"Restored parcel stays claimed")
	await leave();await deliver("202")
	await offer(g.TUTORIAL_03_ID);await enter();await active("MANAGER")
	await interact("RoomService203");check(g.task_status=="READY_TO_SUBMIT","203 approval keeps delivery step")
	await leave();await deliver("203")
	await offer(g.TUTORIAL_04_ID);await enter();await active("SECURITY","CLEANER")
	await interact("PatrolCabinet204");check(not g.get_world_flags().get("tutorial_patrol_collected",false),"204 record blocked before cleaning")
	await leave();await active("CLEANER")
	check(not g.is_interaction_allowed("STAIN_204"),"204 requires both equipped cards")
	await active("CLEANER","SECURITY")
	player().position.x=floor_node().get_node("Interactions/Stain204").position.x;await settle()
	await key("interact",true);await create_timer(1.6).timeout;await key("interact",false)
	check(g.get_world_flags().get("stain_204_cleaned",false),"204 real hold cleans original corridor stain")
	await enter();await active("SECURITY","CLEANER");await interact("PatrolCabinet204")
	check(g.task_status=="READY_TO_SUBMIT","204 record follows original order")
	await leave();await deliver("204")
	await offer(g.TUTORIAL_05_ID);await enter();await active("MANAGER","SECURITY")
	await interact("TransitRegister205");check(not g.get_world_flags().get("transit_205_approved",false),"205 cannot approve before pickup")
	await active("SECURITY","MANAGER");await interact("TransitPickup205");check(g.get_world_flags().get("transit_205_collected",false),"205 pickup under security")
	check(g.task_status=="ACTIVE","205 pickup is not completion")
	await active("MANAGER","SECURITY");await interact("TransitRegister205");check(g.task_status=="READY_TO_SUBMIT","205 approval after pickup")
	g.remaining_time=0.01;g._process(0.02);check(g.game_state=="FAILED" and g.fail_reason=="TASK_TIMEOUT","Indoor timeout uses existing failure")
	check(g.retry_current_task(),"Existing checkpoint retry works from indoor failure");await settle()
	check(not floor_node().is_in_service_hub() and g.task_status=="AVAILABLE","Retry returns to preacceptance corridor checkpoint")
	check(g.get_world_flags().get("tutorial_patrol_collected",false) and not g.get_world_flags().get("transit_205_collected",false),"Prior results retained; current task rolled back")
	check(g.accept_task(g.TUTORIAL_05_ID),"Retried task accepts normally")
	await enter();await active("SECURITY","MANAGER");await interact("TransitPickup205");await active("MANAGER","SECURITY");await interact("TransitRegister205")
	await leave();await deliver("205")
	check(g.get_completed_task_ids().has(g.TUTORIAL_05_ID),"2F task chain complete")
	print("SERVICE_HUB_2F: ","PASS" if failures.is_empty() else "FAIL", " ",failures)
	host.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
