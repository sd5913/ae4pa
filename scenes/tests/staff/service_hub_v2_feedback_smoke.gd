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
func at(x: float):p().position=Vector2(clampf(x,336,943),560);await settle()
func tap():await key("interact",true);await key("interact",false)
func enter():
 p().position=Vector2(f().get_stair_interaction_center(false),560);await settle()
 check(await f().change_service_area(true),"Shared room enters")
 await settle()
func leave():
 await at(f()._hub.get_station_position("HUB_EXIT").x);await tap();await create_timer(0.4).timeout;await settle()
func equip(a: String,b: String="NONE"):
 c.equip_card(a,c.active_slot);c.equip_card(b,1-c.active_slot);await settle()
func accept(id: String):check(g.offer_task(id) and g.accept_task(id),"Accept "+id);await settle()
func done(id: String):
 if not g._completed_task_ids.has(id):g._completed_task_ids.append(id)
 for flag in g.get_task_definition(id).completion_flags:g._world_flags[flag]=true
func run():
 g=root.get_node("GameManager");c=root.get_node("CardManager")
 host=Node2D.new();root.add_child(host);g.set_floor_host(host);g.start_game();g.complete_manager_intro();g.set_process(false)
 for card in ["CLEANER","SECURITY","MANAGER"]:c.collect_card(card)
 done(g.TASK_01_ID);g._world_flags["stain_201_cleaned"]=true
 g._load_floor(2,false,true,false);await settle();await equip("SECURITY")
 await accept(g.TASK_02_ID);await enter()
 var hub=f()._hub
 check(hub.layout_root.name=="LayoutRoot" and hub._layers.size()==hub.get_layout_config().layers.size() and hub._layers.size()==10,"New layered room has one shared layout root")
 check(p()._left_bound==336 and p()._right_bound==943 and p().get_node("Camera2D").zoom==Vector2.ONE,"Original bounds and camera retained")
 var parcel=f().get_node("Interactions/ParcelCabinet2F")
 check(parcel.global_position.is_equal_approx(hub.get_station_position(parcel.target_id)),"Parcel anchor aligned to visible parcel")
 var before=parcel.global_position;hub.layout_root.position.x+=10;await settle()
 check(parcel.global_position.is_equal_approx(before+Vector2(10,0)),"Moving art parent also moves logical interaction")
 hub.layout_root.position.x-=10;await settle()
 check(hub.get_item("parcel_202").visible and hub._outlines.parcel_202.visible,"Current parcel visible and highlighted")
 check(not hub.get_item("registration_309").visible,"No preapproved309 displayed early")
 await at(parcel.position.x);await tap()
 check(g.task_status=="READY_TO_SUBMIT" and not hub.get_item("parcel_202").visible,"Pickup hides actual parcel")
 check("已领取" in hub._title.text and "202" in hub._detail.text,"Pickup feedback names next delivery")
 await leave();done(g.TASK_02_ID);g.task_status="COMPLETED"
 await accept(g.TUTORIAL_03_ID);await equip("MANAGER");await enter()
 hub=f()._hub
 check(hub.get_item("approval_file").visible,"Pending approval paper independent")
 await at(hub.get_station_position("ROOM_SERVICE_203").x);await tap()
 check(g.task_status=="READY_TO_SUBMIT" and not hub.get_item("approval_file").visible and hub._receipt.visible,"Approval replaces pending file with result")
 check("已批准" in hub._title.text and "203" in hub._detail.text,"Approval feedback names original room")
 await leave();done(g.TUTORIAL_03_ID);done(g.TUTORIAL_04_ID);g.task_status="COMPLETED"
 await accept(g.TUTORIAL_05_ID);await equip("SECURITY","MANAGER");await enter();hub=f()._hub
 check(hub._outlines.transit_form_205.visible and not hub._outlines.approval_file.visible,"205 highlights pickup before approval")
 await at(hub.get_station_position("TRANSIT_REGISTER_205").x);await tap()
 check(not g.get_world_flags().get("transit_205_collected",false) and not g.get_world_flags().get("transit_205_approved",false),"205 E at blocked approval cannot grab neighboring pass")
 await at(hub.get_station_position("TRANSIT_PICKUP_205").x);await tap();await settle()
 check(g.get_world_flags().get("transit_205_collected",false) and not hub.get_item("transit_form_205").visible,"205 actual pass disappears after pickup")
 check(hub._outlines.approval_file.visible,"205 next document gets highlight")
 # Wait out receipt, then inspect the current-identity instruction.
 hub._feedback_until=0;hub.refresh_visuals()
 check("经理" in hub._title.text and "Q" in hub._detail.text,"205 tells player to switch active identity")
 await equip("MANAGER","SECURITY");await at(hub.get_station_position("TRANSIT_REGISTER_205").x);await tap()
 check(g.task_status=="READY_TO_SUBMIT","205 original dual-card approval succeeds")
 var art=p().get_node("Visual/Artwork");art.set_cleaning_visual(true)
 var rect: Rect2=art.get_render_pose().destination
 art._phase=0.0;var face0=art.cleaning_vertex(Vector2(0.4,0.2),rect);var mop0=art.cleaning_vertex(Vector2(0.85,0.94),rect);var feet0=art.cleaning_vertex(Vector2(0.25,0.94),rect)
 art._phase=0.125
 check(art.cleaning_vertex(Vector2(0.4,0.2),rect)==face0 and art.cleaning_vertex(Vector2(0.25,0.94),rect)==feet0,"Cleaning leaves original face and feet unchanged")
 check(absf(art.cleaning_vertex(Vector2(0.85,0.94),rect).x-mop0.x)>4.0,"Original mop visibly scrubs with animation")
 art.set_cleaning_visual(false);check(not art.cleaning_active and art.rotation==0,"Cancel restores original idle presentation")
 print("HUB_V2_FEEDBACK: ","PASS" if failures.is_empty() else "FAIL",failures)
 quit(0 if failures.is_empty() else 1)
