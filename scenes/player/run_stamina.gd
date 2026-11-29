extends RefCounted
const MAXIMUM := 100.0
const MULTIPLIER := 1.35
const DRAIN := 100.0 / 3.0
const RECOVERY := 100.0 / 6.0
const DELAY := 1.0
const RESTART := 30.0
var value := MAXIMUM
var running := false
var exhausted := false
var rest := 0.0
func toggle() -> void:
	if running: running = false
	elif not exhausted: running = true
func tick(delta: float, moved: bool) -> void:
	if running and moved:
		value = maxf(0.0, value-DRAIN*delta)
		rest = 0.0
		if value <= 0.00001:
			value = 0.0
			running = false
			exhausted = true
	else:
		var before := rest
		rest += delta
		value = minf(MAXIMUM,value+RECOVERY*(maxf(0.0,rest-DELAY)-maxf(0.0,before-DELAY)))
	if value >= RESTART: exhausted = false
func capture() -> Dictionary:
	return {"value":value,"rest":rest,"exhausted":exhausted}
func restore(data: Dictionary) -> void:
	value = clampf(float(data.get("value",MAXIMUM)),0,MAXIMUM)
	rest = maxf(0,float(data.get("rest",0)))
	exhausted = bool(data.get("exhausted",value<RESTART)) and value<RESTART
	running = false


static func validate_snapshot(data: Dictionary) -> bool:
	var amount: Variant = data.get("value")
	var recovery_time: Variant = data.get("rest")
	var was_exhausted: Variant = data.get("exhausted")
	if not (amount is float or amount is int) or not (recovery_time is float or recovery_time is int) or not was_exhausted is bool:
		return _memory_validation_reject("scenes/player/run_stamina.gd: if not (amount is float or amount is int) or not (recovery_time is float or recovery_time is int) or not was_exhausted is bool:")
	if not is_finite(float(amount)) or amount < 0.0 or amount > MAXIMUM:
		return _memory_validation_reject("player.stamina.value: expected finite value in 0..100; actual=" + str(amount))
	if not is_finite(float(recovery_time)) or recovery_time < 0.0:
		return _memory_validation_reject("player.stamina.rest: expected finite nonnegative value; actual=" + str(recovery_time))
	if was_exhausted and amount >= RESTART:
		return _memory_validation_reject("player.stamina.exhausted: must clear at recovery threshold; value=" + str(amount))
	return true

static var memory_validation_error := ""
static func _memory_validation_reject(reason: String) -> bool:
	memory_validation_error = reason
	push_warning("MEMORY_VALIDATION: " + reason)
	return false
