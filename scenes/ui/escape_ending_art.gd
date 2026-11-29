extends Control
## Artwork presentation only; the existing ending dialogue owns input and completion.
const FRAMES := {
	"embrace": preload("res://assets/final/cg/escape_ending/ending_01_embrace.png"),
	"take_hand": preload("res://assets/final/cg/escape_ending/ending_02_take_hand.png"),
	"run": preload("res://assets/final/cg/escape_ending/ending_03_run.png"),
}
const DISSOLVE_SECONDS := 0.65
var current_frame := ""
var _previous := ""
var _elapsed := 0.0
var _previous_elapsed := 0.0
var _dissolve := 1.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)
	reset()

func present(frame: String, immediate := false) -> void:
	if not FRAMES.has(frame): return
	if frame == current_frame:
		show()
		return
	_previous = current_frame
	_previous_elapsed = _elapsed
	current_frame = frame
	_elapsed = 0.0
	_dissolve = 1.0 if immediate or _previous.is_empty() else 0.0
	show()
	set_process(true)
	queue_redraw()

func is_transitioning() -> bool:
	return visible and _dissolve < 1.0

func reset() -> void:
	current_frame = ""
	_previous = ""
	_elapsed = 0.0
	_dissolve = 1.0
	hide()
	set_process(false)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or preload("res://scenes/ui/memory_ui.gd").is_open(): return
	_elapsed += delta
	_dissolve = minf(1.0, _dissolve + delta / DISSOLVE_SECONDS)
	queue_redraw()
	if _elapsed >= 12.0 and _dissolve >= 1.0: set_process(false)

func _paint_frame(key: String, elapsed: float, alpha: float) -> void:
	if key.is_empty() or alpha <= 0.0: return
	var texture: Texture2D = FRAMES[key]
	# Cover the viewport at its original aspect, with one slow 2% push per CG.
	var zoom := 1.0 + 0.02 * clampf(elapsed / 12.0, 0.0, 1.0)
	var ratio := maxf(size.x / texture.get_width(), size.y / texture.get_height()) * zoom
	var drawn_size := texture.get_size() * ratio
	draw_texture_rect(texture, Rect2((size - drawn_size) * 0.5, drawn_size), false, Color(1, 1, 1, alpha))

func _draw() -> void:
	if current_frame.is_empty(): return
	if _dissolve < 1.0:
		_paint_frame(_previous, _previous_elapsed + _elapsed, 1.0)
	_paint_frame(current_frame, _elapsed, smoothstep(0.0, 1.0, _dissolve))
