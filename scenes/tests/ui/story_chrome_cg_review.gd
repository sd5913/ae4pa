extends "res://scenes/tests/core/memory_cross_process_smoke.gd"
## Run the existing formal-main save/CG fixture with an extra presentation assertion.
func _shot(label: String) -> void:
	if label == "309":
		var hud: Node = _main.get_node("TaskLayer/HUD")
		_check(not hud.get_node("Margin").visible and not hud.get_node("EdgeActions").visible,"actual 309 CG hides HUD controls and their hit targets")
		_check(not _main.dialogue.has_node("MemoryRail"),"actual main has no story memory rail")
	await super._shot(label)
