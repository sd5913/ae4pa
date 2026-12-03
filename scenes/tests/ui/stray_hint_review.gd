extends "res://scenes/tests/core/five_monster_main_flow_smoke.gd"
## Formal new game + real 201 theft/work and 202 theft. Position/facing/clock fixtures only.
var evidence := OS.get_environment("STRAY_HINT_EVIDENCE")
var before := "--before" in OS.get_cmdline_user_args()
var hud: Control
var onboarding: Node

func shot(name: String) -> void:
	if evidence.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(evidence.path_join(name+".png"))==OK,"write "+name)

func hidden_hints(label: String) -> void:
	if before:return
	check(not hud.get_node("%NoticeRow").is_visible_in_tree(),label+": legacy notice has no visible output")
	check(not main.notice_label.is_visible_in_tree(),label+": developer notice remains data only")
	check(not onboarding._panel.is_inside_tree(),label+": equipment bubble, background and children are absent")
	check(hud.get_node("%TaskTitle").is_visible_in_tree() and hud.get_node("%RemainingTime").is_visible_in_tree(),label+": task and clock remain visible")
	check(hud._slot_frames.all(func(frame):return frame.is_visible_in_tree()),label+": both credential frames remain visible")
	check(hud.get_node("%NoticeRow").mouse_filter==Control.MOUSE_FILTER_IGNORE,label+": retired notice cannot intercept clicks")
	if not hud.get_node("%InteractionArea").visible:check(not hud.get_node("FeedbackLayer/Feedback").visible,label+": no empty feedback placeholder")
	var focus: Control=root.gui_get_focus_owner()
	check(focus==null or (not onboarding._panel.is_ancestor_of(focus) and not hud.get_node("%NoticeRow").is_ancestor_of(focus)),label+": no focus in removed presentation")
	for child in hud.get_children():
		if child.get_script()!=null and child.get_script().resource_path=="res://scenes/ui/stamina_display.gd":
			check(child.box.is_visible_in_tree() and is_equal_approx(child.bar.value,player().stamina.value),label+": real stamina display remains visible")

func safe_point() -> void:
	for x in range(64,int(floor_node().corridor_width)-64,64):
		await move_to(x)
		if floor_node().get_identity_change_block_reason(false).is_empty():return
	check(false,"find actual unobserved position")

func matrix(prefix: String) -> void:
	for locale in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		for dim in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=dim;DisplayServer.window_set_size(dim);await settle()
			hidden_hints(prefix+locale+str(dim.x))
			await shot(prefix+"_"+locale+str(dim.x))

func run() -> void:
	create_timer(300).timeout.connect(func():printerr("FAIL: stray hint review timeout");quit(1))
	if not evidence.is_empty():capture_dir=evidence
	g=root.get_node("GameManager");c=root.get_node("CardManager")
	root.get_node("Localization").set_language("zh_CN")
	root.size=Vector2i(1280,720)
	main=load("res://scenes/main.tscn").instantiate()
	main.get_node("StoryLayer/Dialogue").set_progress_file_path_for_test("user://stray_hint_intro_"+str(OS.get_process_id())+".cfg")
	root.add_child(main);current_scene=main
	main.get_node("MemoryService").storage_root="user://stray_hint_review_"+str(OS.get_process_id())
	await settle()
	main.dialogue.set_skip_transitions_for_test(true)
	screen=main.get_node("TaskLayer/MonsterDialogue");board=main.get_node("TaskLayer/MissionBoard")
	hud=main.get_node("TaskLayer/HUD");onboarding=main.get_node("InteractionOnboarding")
	main.menu._finish_opening();main.menu.get_node("%StartButton").pressed.emit()
	await drain_story();await settle()
	await move_to(floor_node().get_node("StaffRoot/ManagerSlot").position.x+30)
	await tap();await drain_story();await settle()
	check(g.has_completed_manager_intro(),"real manager conversation")
	g.set_process(false) # Deterministic task time; no task or card rewards are fabricated.
	await travel(2)
	if not await offer("201",g.TASK_01_ID):end();return
	await travel(1)
	var staff: Node=floor_node().get_node("StaffRoot/CleanerSlot/Staff")
	staff.facing_direction=1;staff.patrol_enabled=false
	for n in ["TurnTimer","TurnWarningTimer","BehaviorTimer","SuspicionTimer"]:staff.get_node(n).stop()
	await move_to(staff.global_position.x-35)
	staff.set("_is_suspicious",false);staff.set("_cleaner_state","CLEANING");staff.facing_direction=1
	staff.get_node("SuspicionTimer").stop()
	await key("interact",true);await create_timer(1.0).timeout;await key("interact",false)
	check(c.has_card("CLEANER") and c.active_card=="NONE","real theft adds collection without auto-equipping")
	print("SOURCE_NOTICE: ",main.notice_label.text)
	print("HUD_NOTICE_RECT: ",hud.get_node("%Notice").get_global_rect()," row=",hud.get_node("%NoticeRow").get_global_rect())
	await safe_point();await create_timer(3.2).timeout;await settle()
	check(onboarding._first_disguise_step=="READY_FOR_BAG","real theft and safety advance teaching state")
	print("STAGE: real first theft -> safe READY_FOR_BAG")
	print("READY_HINT: ",onboarding.get_identity_hint())
	await matrix("before" if before else "safe_after_theft")
	if before:
		print("BASELINE_REPRODUCED");main.queue_free();await process_frame;quit(0);return
	var task_before: Dictionary=g.get_task_view()
	var card_before: Dictionary=c.export_snapshot()
	for locale in ["zh_CN","en","zh_CN"]:
		root.get_node("Localization").set_language(locale);await settle();hidden_hints("language switch")
	check(c.export_snapshot()==card_before and g.get_task_view()==task_before,"language changes preserve cards, task and clock")
	await equip("CLEANER")
	check(onboarding._first_disguise_step in ["SUCCESS","RULES","DONE"],"equipment still advances first-disguise progress")
	await travel(2);await enter_workroom();await leave_workroom()
	hidden_hints("leave and return")
	await work("Stain201Slot/CleaningSpot",true)
	check(g.task_status=="READY_TO_SUBMIT","real tools and hold-work advance task normally")
	await deliver("201",g.TASK_01_ID)
	print("STAGE: real tools/work/201 hand-in complete")
	if not await offer("202",g.TASK_02_ID):end();return
	await steal("SecuritySlot","SECURITY");await safe_point()
	check(c.has_card("SECURITY") and not c.get_equipped_cards().has("SECURITY"),"new second ID remains collected until player equips")
	await matrix("second_id")
	# Use the real two equipment slots; Carol's standard four-beat lesson remains.
	var flow: Node=main.bag.get_node("CarolUIFlow")
	await tap("open_bag")
	while main.bag._bag_open_fraction<1.0:await process_frame
	var list: ItemList=main.bag.get_node("%OwnedCards")
	for i in list.item_count:
		if list.get_item_metadata(i)=="SECURITY":list.select(i);list.item_selected.emit(i)
	main.bag.get_node("%EquipSlotB").pressed.emit()
	await tap("open_bag")
	while main.bag.visible:await process_frame
	await create_timer(0.2).timeout;await settle()
	check(c.get_equipped_cards()==["CLEANER","SECURITY"],"real two-slot equipment remains correct")
	check(flow._mode=="equipment" and flow._surface.visible,"Carol standard dialogue still presents two-slot lesson")
	await shot("carol_equipment_preserved")
	await read_carol()
	check(flow.capture_memory_ui_state().get("tutorial_seen",false),"Carol teaching progress remains recorded")
	print("STAGE: real second ID and Carol equipment lesson complete")
	var service: Node=main.get_node("MemoryService")
	var saved_cards: Dictionary=c.export_snapshot()
	var saved_view: Dictionary=g.get_task_view()
	var saved: Dictionary=service.save_memory(4)
	check(saved.get("ok",false),"real memory service saves test progress: "+str(saved))
	if saved.get("ok",false):
		var loaded: Dictionary=service.load_memory(4)
		check(loaded.get("ok",false),"real memory service reloads saved progress")
		await settle();g.set_process(false)
		check(c.export_snapshot()==saved_cards and g.current_task_id==saved_view.task_id and g.task_status==saved_view.status,"load preserves real cards and task progress")
		await matrix("loaded")
		print("STAGE: real disk save/load preserves task, cards and clean presentation")
	# Explicit legacy display entry points remain callable, with no screen output.
	for locale in ["zh_CN","en"]:
		root.get_node("Localization").set_language(locale)
		main._show_notice("获得工作证：%s。已加入收藏，需手动装备。",["保洁"])
		await settle();hidden_hints("formatted source "+locale)
		main._show_notice("不同来源的普通提示 / another notice")
		await settle();hidden_hints("other same-source notice "+locale)
	# Timed story dialogue is a separate explicit channel and must still render.
	hud.set_ambient_dialogue(tr("住客：前台吗？这儿有个证件对不上的。"));await settle()
	check(hud.get_node("%NoticeRow").is_visible_in_tree() and hud.get_node("%Notice").size.x>=300,"explicit story line remains readable")
	g.set_modal_open("STORY_DIALOGUE",true);await settle()
	check(not hud.get_node("FeedbackLayer/Feedback").is_visible_in_tree(),"feedback layer respects the existing story modal guard")
	g.set_modal_open("STORY_DIALOGUE",false);await settle()
	check(hud.get_node("%NoticeRow").is_visible_in_tree(),"explicit ambient line returns after the story modal closes")
	hud.set_ambient_dialogue("");await settle();hidden_hints("story line ends")
	# The distinct, already learned monster-review panel is outside this removal.
	var door: Node=floor_node().get_node("DoorRoot/Room202/Door")
	await move_to(door.global_position.x-150)
	onboarding._monster_door=door;onboarding._monster_kind=door.monster_type
	onboarding._portrait.configure(door.monster_type,0.15);onboarding._review_left=2.0
	await settle()
	check(onboarding._panel.is_visible_in_tree(),"separate learned-monster review presentation is preserved")
	onboarding._review_left=0.0;await settle();hidden_hints("monster review ends")
	print("STRAY_HINT_REVIEW: ","PASS" if failures.is_empty() else "FAIL")
	main.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
