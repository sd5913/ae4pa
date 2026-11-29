extends RefCounted
## Region constants and save validation; no autoload or rendering dependency.
const ENTRY_X := 195.0
const CORRIDOR_LEFT := 64.0
const LEFT := 336.0
const RIGHT := 943.0
const SPAWN := Vector2(900,560)
const EXIT_X := 918.0
const TARGET_ANCHORS := {
	"PARCEL_CABINET_2F":390.0, "ROOM_SERVICE_203":670.0,
	"PATROL_CABINET_204":548.0, "TRANSIT_PICKUP_205":548.0, "TRANSIT_REGISTER_205":670.0, "REGISTER_309":670.0, "EXIT_REGISTER_5F":670.0,
}
const TASKS := {"PARCEL_CABINET_2F":"TASK_02_PARCEL", "ROOM_SERVICE_203":"TASK_T03_ROOM_SERVICE", "PATROL_CABINET_204":"TASK_T04_DUAL_WORK", "TRANSIT_PICKUP_205":"TASK_T05_TRANSIT", "TRANSIT_REGISTER_205":"TASK_T05_TRANSIT", "REGISTER_309":"TASK_03_AUTHORIZE", "EXIT_REGISTER_5F":"TASK_05_EXIT"}
const FLOORS := {
	1: {"art":"Floor1Art", "remove":[]},
	4: {"art":"Floor4Art", "remove":[]},
	2: {"art":"Floor2Art", "remove":["InteractiveProps/PackageCabinet","InteractiveProps/MopBucket"]},
	3: {"art":"Floor3Art", "remove":["Furniture/registration_desk_10","Lighting/desk_contact_shadow"]},
	5: {"art":"Floor5Art", "remove":["Furniture/checkout_desk","Lighting/departure_desk_contact_shadow"]},
}
static func valid_area_context(value: Variant, floor_number: int) -> bool:
	if value==null:return true # Backwards-compatible corridor memories.
	if not value is Dictionary or not FLOORS.has(floor_number) or value.get("zone")!="SERVICE_HUB":return false
	var p: Variant=value.get("return_position")
	if not p is Array or p.size()!=2:return false
	for x: Variant in p:
		if not (x is int or x is float) or not is_finite(float(x)):return false
	return float(p[0])>=64.0 and float(p[0])<=3536.0 and is_equal_approx(float(p[1]),560.0) and (value.get("return_facing") is int or value.get("return_facing") is float) and absf(float(value.return_facing))==1.0

static func valid_player_location(position: Array, floor_data: Dictionary) -> bool:
	if position.size()!=2:return false
	for coordinate: Variant in position:
		if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)):return false
	var floor_number: Variant=floor_data.get("floor_number")
	if not (floor_number is int or floor_number is float) or not is_finite(float(floor_number)) or float(floor_number)!=floorf(float(floor_number)) or floor_number<1 or floor_number>5:return false
	if floor_data.has("area_context"):
		return valid_area_context(floor_data.area_context,int(floor_data.floor_number)) and float(position[0])>=LEFT and float(position[0])<=RIGHT and is_equal_approx(float(position[1]),560.0)
	var left := CORRIDOR_LEFT if floor_data.get("floor_number")==2 else 64.0
	return float(position[0])>=left and float(position[0])<=3536.0 and is_equal_approx(float(position[1]),560.0)

# Shared logical work components are available from every entry floor.
const WORK_SCENES := {
	"PARCEL_CABINET_2F":"parcel_cabinet_2f", "ROOM_SERVICE_203":"room_service_203",
	"PATROL_CABINET_204":"patrol_cabinet_204", "TRANSIT_PICKUP_205":"transit_pickup_205",
	"TRANSIT_REGISTER_205":"transit_register_205", "REGISTER_309":"register_309", "EXIT_REGISTER_5F":"exit_register_5f",
}
