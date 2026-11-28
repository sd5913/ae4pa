extends SceneTree
var errors:Array[String]=[]
var main:Node
var g:Node
var c:Node
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:errors.append(label)
func settle():
 for i in 8:await physics_frame
func run():
 main=load("res://scenes/main.tscn").instantiate();root.add_child(main);await settle()
 main.set_process(false);main.menu.hide();main.get_node("StoryLayer").hide();main.get_node("TaskLayer").show()
 g=root.get_node("GameManager");c=root.get_node("CardManager");g.start_game();g.complete_manager_intro();g.set_process(false)
 for id in g.TUTORIAL_TASKS+[g.TASK_03_ID]:
  g._completed_task_ids.append(id)
  for flag in g.get_task_definition(id).completion_flags:g._world_flags[flag]=true
 g.has_friend=true;g._world_flags["rescue_309_completed"]=true;g._world_flags["registration_309_approved"]=true
 for card in ["CLEANER","SECURITY","MANAGER"]:c.collect_card(card)
 g._load_floor(3,false,true,false);await settle()
 var f=main.get_node("World").get_child(0)
 c.equip_card("MANAGER",c.active_slot);await settle()
 f.player.position=Vector2(f.get_stair_interaction_center(false),560);await settle()
 check(f.has_node("Persica"),"Actual rescued companion exists before entering")
 var before=f.player.position
 check(await f.change_service_area(true),"3F real shared adapter enters")
 await settle()
 var h=f._hub
 check(h.get_layout_config().version==3 and h._layers.size()==10,"Final source and ten dynamic partitions loaded")
 check(h.layout_root.get_node("FixedEnvironment").get_child_count()==3,"Architecture furniture and exterior remain independent")
 check(is_equal_approx(h.layout_root.position.y+218*h.layout_root.scale.y,190.625),"Original2F architectural top retained")
 check(is_equal_approx(h.layout_root.position.y+775*h.layout_root.scale.y,560),"Original floor baseline retained")
 check(f.player.get_node("Camera2D").zoom==Vector2.ONE and f.player.get_node("Visual/Artwork").visible_height==190,"Original camera and Carol scale retained")
 check(f.get_node("Persica").waiting_for_staff and not f.get_node("Persica").visible and not f.get_node("Persica").is_physics_processing(),"Companion waits hidden from interior with follow paused")
 var wait_at=f.get_node("Persica").global_position
 check(wait_at.is_equal_approx(f.get_staff_companion_wait_position()),"Waiting location belongs to original corridor entry")
 for station in h.get_layout_config().station_source_centers:
  check(h.get_station_position(station).x>=336 and h.get_station_position(station).x<=943,"Active anchor within original bounds "+station)
 f.player.position=Vector2(336,560);await create_timer(0.4).timeout
 check(f.get_node("Persica").global_position==wait_at,"Indoor player movement cannot transport waiting companion")
 var memory=g.capture_memory_state()
 check(g.validate_memory_state(memory) and g.restore_memory_state(memory),"Indoor memory with companion restores")
 await settle();f=main.get_node("World").get_child(0)
 check(f.is_in_service_hub() and f.has_node("Persica") and f.get_node("Persica").waiting_for_staff and not f.get_node("Persica").visible and f.get_node("Persica").global_position.is_equal_approx(wait_at),"Restored indoor save rebuilds one waiting companion at original entry")
 check(await f.change_service_area(false),"Return with companion")
 await settle()
 check(f.player.position.is_equal_approx(before) and absf(f.get_node("Persica").position.x-before.x)<=73,"Original corridor return and companion restored together")
 check(g.has_friend and f.get_node("Persica").visible and not f.get_node("Persica").waiting_for_staff and f.get_node("Persica").is_physics_processing(),"Exit automatically resumes original companion following")
 for cycle in 3:
  check(await f.change_service_area(true),"Repeat entry%d"%cycle);await settle()
  check(f.get_node("Persica").waiting_for_staff and not f.get_node("Persica").visible,"Repeat entry waits without duplicates")
  check(await f.change_service_area(false),"Repeat exit%d"%cycle);await settle()
  check(f.get_children().filter(func(node):return str(node.name).begins_with("Persica")).size()==1 and f.get_node("Persica").visible,"Exactly one follower resumes")
 # Actual501 timeout/retry with a rescued companion, from an indoor state.
 g._completed_task_ids.append(g.TASK_04_ID)
 for flag in g.get_task_definition(g.TASK_04_ID).completion_flags:g._world_flags[flag]=true
 g._load_floor(5,false,true,false);await settle();f=main.get_node("World").get_child(0)
 check(g.offer_task(g.TASK_05_ID) and g.accept_task(g.TASK_05_ID),"501 retry fixture accepted")
 f.player.position=Vector2(f.get_stair_interaction_center(false),560);await settle()
 check(await f.change_service_area(true),"501 indoor wait starts");await settle()
 g.remaining_time=0.01;g._process(0.02)
 check(g.game_state=="FAILED" and g.retry_current_task(),"Indoor failure retries with original rescue state")
 await settle();f=main.get_node("World").get_child(0)
 check(g.has_friend and not f.is_in_service_hub() and f.has_node("Persica") and f.get_node("Persica").visible and not f.get_node("Persica").waiting_for_staff,"Retry restores corridor follower without disappearance")
 check(f.get_children().filter(func(node):return str(node.name).begins_with("Persica")).size()==1,"Retry does not duplicate Terese")
 print("FINAL_HUB: ","PASS" if errors.is_empty() else "FAIL",errors)
 quit(0 if errors.is_empty() else 1)
