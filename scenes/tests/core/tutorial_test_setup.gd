extends RefCounted
## API-only prerequisite fixture for legacy309/known-door tests. Not full tutorial evidence.
## five_monster_main_flow_smoke instead obtains cards/works/deliveries in the actual world.
static func complete_remaining(game: Node, cards: Node, main: Node = null, restore_cards: bool = true) -> bool:
	var original: Dictionary = cards.export_snapshot()
	var screen: Control = main.get_node("TaskLayer/MonsterDialogue") if main != null else null
	for id: String in ["TASK_T03_ROOM_SERVICE", "TASK_T04_DUAL_WORK", "TASK_T05_TRANSIT"]:
		if not game.offer_task(id): return false
		_drain(screen)
		if not game.accept_task(id): return false
		var definition: Dictionary = game.get_task_definition(id)
		for card: String in definition["required_cards"]:
			if not cards.has_card(card): cards.collect_card(card)
		for i: int in range(definition["required_cards"].size()): cards.equip_card(definition["required_cards"][i], i)
		for work: Dictionary in definition["work_steps"]:
			if cards.active_card != work["required_card"]: cards.switch_active()
			var host: Node = game.get("_floor_host")
			var floor_node: Node = host.get_child(0) if is_instance_valid(host) and host.get_child_count() == 1 else null
			if is_instance_valid(floor_node) and floor_node.has_method("change_service_area"):
				# Legacy API prerequisite fixture still honors the real room/tool gates.
				var shared: bool = floor_node.is_shared_work_target(work["target_id"])
				if shared or work["target_id"] == "STAIN_204":
					floor_node.player.position.x = floor_node.get_stair_interaction_center(false)
					if not await floor_node.change_service_area(true): return false
					if work["target_id"] == "STAIN_204":
						floor_node.player.global_position = floor_node._hub.get_station_position("HUB_CLEANING_TOOLS")
						if not game.collect_cleaning_tools(): return false
						if not await floor_node.change_service_area(false): return false
				if not game.record_work_result(work["target_id"]): return false
				if floor_node.is_in_service_hub() and not await floor_node.change_service_area(false): return false
			elif not game.record_work_result(work["target_id"]): return false
		if not game.submit_task(id): return false
		_drain(screen)
	for kind in ["NOSE", "EYE", "HAT", "EAR", "CHECKER"]: game.get("_seen_monsters")[kind] = true
	# Deliberate missing-manager fixture keeps legacy309 theft/identity/retry edge coverage.
	if restore_cards: cards.restore_snapshot(original)
	return true
static func _drain(screen: Control) -> void:
	if screen == null: return
	for i in range(80):
		if not screen.visible: return
		screen.advance()
