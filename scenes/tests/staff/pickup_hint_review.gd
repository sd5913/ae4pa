extends SceneTree
## Actual main and task owners; prerequisites, position and timer are fixtures.
var main: Node
var g: Node
var c: Node
var errors: Array[String] = []
var evidence := OS.get_environment("AE4PA_PICKUP_HINT_EVIDENCE")
func _initialize() -> void:
	create_timer(120).timeout.connect(func(): printerr("FAIL pickup hint review timeout"); quit(1))
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: errors.append(message); printerr("FAIL: " + message)
func settle() -> void:
	for i in range(5): await process_frame
func floor_node() -> Node: return main.get_node("World").get_child(0)
func tap() -> void:
	for down in [true, false]:
		var event := InputEventAction.new();event.action="interact";event.pressed=down
		Input.parse_input_event(event)
		for i in range(6): await physics_frame
func fixture(task: String, role: String) -> void:
	g.start_game();g.complete_manager_intro();g.set_process(false)
	for id in g.TUTORIAL_TASKS:
		if id==task: break
		g._completed_task_ids.append(id)
		for flag in g.get_task_definition(id).completion_flags: g._world_flags[flag]=true
	g._load_floor(2,false,true,false);await settle()
	check(g.offer_task(task) and g.accept_task(task), "accept " + task)
	# This fixture begins after the monster's task briefing has closed.
	main.get_node("TaskLayer/MonsterDialogue").cancel_dialogue()
	await settle()
	for card in ["CLEANER","SECURITY","MANAGER"]: c.collect_card(card)
	var f := floor_node()
	f.player.position=Vector2(f.get_stair_interaction_center(false),560)
	await settle()
	c.equip_card(role,0);await settle()
	print("FIXTURE ",task," card=",c.active_card," blocked=",c.last_identity_change_block_reason," modals=",g.get_open_modals())
	check(await f.change_service_area(true), "enter shared room")
	await settle()
func shot(name: String) -> void:
	if evidence.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(evidence.path_join(name+".png"))==OK,"capture "+name)
func run() -> void:
	if not evidence.is_empty(): DirAccess.make_dir_recursive_absolute(evidence)
	main=load("res://scenes/main.tscn").instantiate();root.add_child(main);await settle()
	main.set_process(false);main.menu.hide();main.get_node("StoryLayer").hide();main.get_node("TaskLayer").show()
	g=root.get_node("GameManager");c=root.get_node("CardManager")
	for row in [[g.TASK_01_ID,"CLEANER","HUB_CLEANING_TOOLS","tools","按E拿工具"],[g.TASK_02_ID,"SECURITY","PARCEL_CABINET_2F","parcel","按E领取"],[g.TUTORIAL_03_ID,"MANAGER","ROOM_SERVICE_203","approval","按E审批"]]:
		await fixture(row[0],row[1])
		var f:=floor_node();var hub: Node=f._hub
		f.player.position.x=hub.get_station_position(row[2]).x;await settle();hub.refresh_visuals()
		check(hub._pickup_hint.visible and hub._pickup_hint.text==tr(row[4]),"correct near prompt "+row[3])
		var shown:=0
		for item: String in hub._outlines:
			var hint: Node2D=hub._outlines[item]
			if not hint.visible: continue
			shown+=1
			check(hub.z_index+hint.z_index<f.player.z_index,"frame and arrow render behind player")
			var original: Rect2=hint.bounds
			hint.elapsed=0.0;check(is_equal_approx(hint.get_brightness(),0.82),"gentle minimum remains visible")
			hint.elapsed=1.4;check(is_equal_approx(hint.get_brightness(),1.0),"2.8-second breathing maximum")
			check(hint.position==Vector2.ZERO and hint.scale==Vector2.ONE and hint.bounds==original,"fixed geometry and no bouncing")
		check(shown==(3 if row[3]=="tools" else 1),"only current target highlighted")
		check(hub.z_index+hub._pickup_hint.z_index<f.player.z_index,"text never paints over player")
		for locale in ["zh_CN","en"]:
			root.get_node("Localization").set_language(locale)
			for viewport in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
				root.size=viewport
				if DisplayServer.get_name()!="headless": DisplayServer.window_set_size(viewport)
				await settle();hub.refresh_visuals()
				check(hub._pickup_hint.text==tr(row[4]),"translated action prompt")
				await shot("%s_%s_%dx%d"%[row[3],locale,viewport.x,viewport.y])
		# Also expose the whole marker with the player out of its way.
		root.get_node("Localization").set_language("zh_CN");root.size=Vector2i(1280,720)
		if DisplayServer.get_name()!="headless": DisplayServer.window_set_size(root.size)
		f.player.position.x=hub.get_station_position(row[2]).x+95;await settle()
		await shot(row[3]+"_uncovered")
		f.player.position.x=hub.get_station_position(row[2]).x;await settle()
		var right_card: String=row[1]
		c.equip_card("SECURITY" if right_card!="SECURITY" else "CLEANER",0);await settle();hub.refresh_visuals()
		check(not hub._pickup_hint.visible,"no action promise with wrong active identity")
		c.equip_card(right_card,0);await settle()
		g.set_modal_open("HINT_REVIEW",true);hub.refresh_visuals()
		check(not hub._pickup_hint.visible and hub._outlines.values().all(func(h):return not h.visible),"modal hides all hints")
		g.set_modal_open("HINT_REVIEW",false)
		f.player.position.x=hub.get_station_position("HUB_EXIT").x;await settle();hub.refresh_visuals()
		check(not hub._pickup_hint.visible,"out of reach hides E prompt")
		f.player.position.x=hub.get_station_position(row[2]).x;await settle()
		await tap();hub.refresh_visuals()
		check(not hub._pickup_hint.visible and hub._outlines.values().all(func(h):return not h.visible),"real E completion removes target hints")
		check(g.has_cleaning_tools() if row[3]=="tools" else g.task_status=="READY_TO_SUBMIT","original action succeeds "+row[3])
	main.queue_free();await process_frame
	print("PICKUP_HINT_REVIEW: ","PASS" if errors.is_empty() else "FAIL",errors)
	quit(0 if errors.is_empty() else 1)
