extends SceneTree

func _initialize() -> void:
	var script := load("res://scripts/escape_run.gd")
	if script == null:
		quit(1)
		return
	var run: RefCounted = script.new()
	run.begin()
	var assignments: Dictionary = run.rooms.duplicate()
	var ok: bool = run.remaining == 150.0 and assignments.size() == 8
	var layouts := {}
	for i in range(32):
		var sample: RefCounted = script.new()
		sample.begin()
		var spread := {}
		var ordered: Array[String] = []
		for room: String in sample.ROOMS[4]:
			var kind: String = sample.rooms[room]
			spread[kind] = true
			ordered.append(kind)
		for floor_number: int in [4, 5]:
			var previous := ""
			for room: String in sample.ROOMS[floor_number]:
				var kind: String = sample.rooms[room]
				ok = ok and kind != previous
				previous = kind
		ok = ok and spread.size() == 3
		layouts[str(ordered)] = true
	ok = ok and layouts.size() > 1
	ok = ok and run.begin_check("401") and run.report("401") and not run.begin_check("401") and run.remaining == 140.0
	run.report_call_seen = true
	var resumed: RefCounted = script.new()
	resumed.restore(run.snapshot())
	ok = ok and resumed.report_call_seen and not resumed.begin_check("401")
	resumed.begin_check("")
	ok = ok and resumed.begin_check("401") and resumed.report("401") and resumed.remaining == 130.0
	run.tick(200.0)
	ok = ok and run.is_chase() and run.remaining == 0.0
	run.begin()
	ok = ok and run.rooms == assignments and run.reported.is_empty() and run.report_call_seen and run.remaining == 150.0
	if ok: print("PASS: 4F/5F non-matching neighbors, escape clock, repeated checks, chase and retry")
	else: printerr("FAIL: escape state")
	quit(0 if ok else 1)
