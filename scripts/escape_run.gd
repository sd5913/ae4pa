extends RefCounted
## GameManager owns this state. Floors report actions and project its state.
const TIME_LIMIT := 150.0
const REPORT_COST := 10.0
const GUARD_SPEED := 175.0
const ARRIVAL_GRACE := 4.0
const GUARD_START := 32.0
const CAPTURE_RADIUS := 24.0
const ROOMS := {4: ["401", "402", "403", "404", "405"], 5: ["501", "502", "503"]}
const CARDS := {"NOSE": "CLEANER", "EYE": "SECURITY", "HAT": "MANAGER"}

var active := false
var remaining := 0.0
var rooms: Dictionary = {}
var passed: Dictionary = {}
var reported: Dictionary = {}
var checked_room := ""
var report_call_seen := false
var floor_4_complete := false
var form := 0
var guard_x := GUARD_START
var grace := 0.0

func assign_rooms() -> void:
	if not rooms.is_empty(): return
	for floor_number: int in [4, 5]:
		var unseen := CARDS.keys()
		var previous := ""
		var floor_rooms: Array = ROOMS[floor_number]
		for i in range(floor_rooms.size()):
			# On 4F reserve enough slots to show every kind at least once.
			var candidates := unseen.duplicate() if floor_number == 4 and floor_rooms.size() - i == unseen.size() else CARDS.keys()
			candidates.erase(previous)
			var kind: String = candidates.pick_random()
			rooms[floor_rooms[i]] = kind
			unseen.erase(kind)
			previous = kind

func begin() -> void:
	assign_rooms()
	active = true
	remaining = TIME_LIMIT
	passed.clear()
	reported.clear()
	checked_room = ""
	floor_4_complete = false
	form = 0
	guard_x = GUARD_START
	grace = 0.0

func is_chase() -> bool:
	return active and remaining <= 0.0

func tick(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)

func begin_check(room: String) -> bool:
	if not active or room == checked_room: return false
	checked_room = room
	return rooms.has(room)

func report(room: String) -> bool:
	if not active or not rooms.has(room) or remaining <= 0.0: return false
	reported[room] = true
	tick(REPORT_COST)
	return true

func cleared(floor_number: int) -> bool:
	return ROOMS[floor_number].all(func(room: String): return passed.has(room))

func enter_next_floor() -> void:
	floor_4_complete = true
	checked_room = ""
	guard_x = GUARD_START
	grace = ARRIVAL_GRACE if is_chase() else 0.0

func snapshot() -> Dictionary:
	if not active: return {}
	return {"version": 1, "remaining": remaining, "rooms": rooms.duplicate(), "passed": passed.duplicate(),
		"reported": reported.duplicate(), "checked_room": checked_room, "report_call_seen": report_call_seen, "floor_4_complete": floor_4_complete, "form": form,
		"guard_x": guard_x, "grace": grace}

static func valid(data: Dictionary, floor_number: int) -> bool:
	if floor_number < 4: return data.is_empty()
	if data.get("version") != 1 or not data.get("floor_4_complete") is bool: return false
	if data.floor_4_complete != (floor_number == 5) or not data.get("report_call_seen", false) is bool: return false
	var check_room: Variant = data.get("checked_room", "")
	if not check_room is String or (not check_room.is_empty() and not ROOMS[floor_number].has(check_room)): return false
	for field: String in ["rooms", "passed", "reported"]:
		if not data.get(field) is Dictionary: return false
	for field: String in ["remaining", "guard_x", "grace", "form"]:
		if not (data.get(field) is int or data.get(field) is float) or not is_finite(float(data[field])): return false
	if data.remaining < 0 or data.remaining > TIME_LIMIT or data.grace < 0 or data.grace > ARRIVAL_GRACE: return false
	if float(data.form) != floorf(float(data.form)) or int(data.form) not in [0, 1, 2]: return false
	if data.remaining > 0 and (data.grace != 0 or data.guard_x != GUARD_START): return false
	if data.rooms.size() != 8 or (floor_number == 4 and data.form != 0): return false
	var missing := false
	for f: int in [4, 5]:
		missing = false
		for room: String in ROOMS[f]:
			if not CARDS.has(data.rooms.get(room)): return false
			if data.passed.has(room):
				if missing or data.passed[room] != true or (f == 5 and (floor_number != 5 or data.form != 2)): return false
			else:
				missing = true
		if f == 4 and floor_number == 5 and missing: return false
	for room: Variant in data.reported:
		if not data.rooms.has(room) or data.reported[room] != true: return false
		if room.begins_with("5") and (floor_number != 5 or data.form != 2): return false
	for room: Variant in data.passed:
		if not data.rooms.has(room): return false
	return true

func restore(data: Dictionary) -> void:
	if data.is_empty(): return
	active = true
	remaining = data.remaining
	rooms = data.rooms.duplicate()
	passed = data.passed.duplicate()
	reported = data.reported.duplicate()
	report_call_seen = data.get("report_call_seen", not reported.is_empty())
	checked_room = data.get("checked_room", "")
	floor_4_complete = data.floor_4_complete
	form = int(data.form)
	guard_x = data.guard_x
	grace = data.grace
