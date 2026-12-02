extends RefCounted
## Read-only presentation predicate; does not acquire or release gameplay modals.
static func active(tree: SceneTree) -> bool:
	if tree == null: return false
	var game := tree.root.get_node_or_null("GameManager")
	if game == null: return false
	if game.game_state != "PLAYING": return true
	for id: String in game.get_open_modals():
		if id in ["STORY_DIALOGUE", "MONSTER_DIALOGUE", "LATE_TASK_STORY", "CAROL_UI_DIALOGUE", "ROOM309_REUNION"]: return true
	for surface: Node in tree.get_nodes_in_group("memory_dialogue_surface"):
		if surface is CanvasItem and surface.is_visible_in_tree(): return true
	return false
