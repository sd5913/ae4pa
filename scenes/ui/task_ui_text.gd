extends RefCounted
## Presentation-only labels derived from A's task view. Never stores task state.
const TASK_04_ID := "TASK_04_PATROL"
const TASK_05_ID := "TASK_05_EXIT"
static var _step_code := RegEx.create_from_string("^[A-Z][A-Z0-9_]+$")
const STEP_LABELS := {
	"GET_CLEANER":"取得保洁工作证", "GET_SECURITY":"取得保安工作证", "GET_MANAGER":"取得经理工作证",
	"EQUIP_MANAGER":"装备经理工作证", "CLEAN_STAIN":"使用保洁身份清理污渍",
	"PICKUP_PARCEL":"在员工工作间使用保安身份领取包裹",
	"APPROVE_ROOM_SERVICE":"当前经理身份在员工工作间审批台按E批准",
	"AUTHORIZE_309":"在员工工作间使用经理身份批准309登记",
	"CLEAN_STAIN_204":"当前保洁身份长按E清理204独立污渍",
	"PICKUP_PATROL_204":"当前保安身份按E在员工工作间领取204巡房记录",
	"PICKUP_TRANSIT_205":"当前保安身份按E领取待审通行单",
	"APPROVE_TRANSIT_205":"在安全登记台切为当前经理身份后按E批准",
	"STEAL_PATROL_RECORD":"在巡房员工身后站定，长按E偷取巡房记录。",
	"AUTHORIZE_EXIT_FORM":"在任意可用楼梯进入员工工作间，切为当前经理身份，在审批台按E批准。",
}

static func step_for_view(task_view: Dictionary) -> String:
	var task_id := str(task_view.get("task_id", ""))
	var status := str(task_view.get("status", ""))
	var room := "403" if task_id == TASK_04_ID else "501" if task_id == TASK_05_ID else ""
	# Prefer A's current step text, including shared-workroom and tool progress.
	# Older compact views may only provide a task/status, so keep their fallback.
	var actual_step := str(task_view.get("step", ""))
	if STEP_LABELS.has(actual_step):
		return TranslationServer.translate(STEP_LABELS[actual_step])
	if actual_step.begins_with("RETURN_TO_"):
		return TranslationServer.translate("返回%s按E交付") % actual_step.trim_prefix("RETURN_TO_")
	if not actual_step.is_empty() and _step_code.search(actual_step) == null and (room.is_empty() or status == "ACTIVE"):
		return notice_for_display(actual_step)
	if not room.is_empty() and status=="AVAILABLE":
		var limit:=maxi(0,ceili(float(task_view.get("time_limit",0))))
		return ("Accept at Room %s. Time limit: %d seconds." if TranslationServer.get_locale().begins_with("en") else "在 %s 接受任务，限时 %d 秒。")%[room,limit]
	var key := ""
	var format_room := false
	if task_id == TASK_04_ID:
		match status:
			"AVAILABLE":
				key = "在%s接受任务，接受后限时180秒。"
				format_room = true
			"FAILED":
				key = "重新挑战后回%s接受，救援和前序成果保留。"
				format_room = true
			"ACTIVE": key = "在巡房员工身后站定，长按E偷取巡房记录。"
			"READY_TO_SUBMIT":
				key = "返回%s按E交付"
				format_room = true
			"COMPLETED": key = "403已交付；从右端楼梯上5F，在501接离店任务。"
	elif task_id == TASK_05_ID:
		match status:
			"AVAILABLE":
				key = "在%s接受任务，接受后限时180秒。"
				format_room = true
			"FAILED":
				key = "重新挑战后回%s接受，救援和前序成果保留。"
				format_room = true
			"ACTIVE": key = "在任意可用楼梯进入员工工作间，切为当前经理身份，在审批台按E批准。"
			"READY_TO_SUBMIT":
				key = "返回%s按E交付"
				format_room = true
			"COMPLETED": key = "离店单已交付；前往五楼消防出口按E逃离。"
	if key.is_empty():
		return ""
	var localized := TranslationServer.translate(key)
	return localized % room if format_room else localized


static func notice_for_display(message: String) -> String:
	var return_match := RegEx.create_from_string("^返回(\\d{3})按E交付$").search(message)
	if return_match:
		return TranslationServer.translate("返回%s按E交付") % return_match.get_string(1)
	var next_match := RegEx.create_from_string("^前往(\\d{3})继续下一项任务。$").search(message)
	if next_match:
		return TranslationServer.translate("前往%s继续下一项任务。") % next_match.get_string(1)
	return TranslationServer.translate(message)
