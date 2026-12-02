extends RefCounted
## Rendering state only; player stamina and companion movement own actual speed.
const Art = preload("res://scenes/ui/character_art_v2.gd")
const ROOT := "res://assets/final/characters/sprint/"
const FILES := {
	"an":["carol_run_right_8frames_v7.png"],
	"terese":["terese_jog_right_8frames_v2.png", "terese_jog_stop_turn_r2l_8frames_v1.png"],
}
const CAROL_RUN_FPS := 12.5 # Approved GIF: eight frames, 80 ms each.
static var cache: Dictionary = {}
var data: Dictionary
var active := false
var state := "idle"
var facing := 1
var target := 1
var turn_from := 1
var phase := 0.0
var elapsed := 0.0
var initialized := false
var mirror_only := false

func setup(id: String) -> void:
	mirror_only = id == "an"
	if not cache.has(id):
		var clips := {}
		var max_height := 0.0
		for i in range(FILES[id].size()):
			var texture: Texture2D = load(ROOT + FILES[id][i])
			var image := texture.get_image()
			var cell := Vector2i(image.get_width()/4, image.get_height()/2)
			var regions: Array[Rect2i] = []
			var bounds: Array[Rect2i] = []
			var heads: Array[Rect2i] = []
			var ground := 0.0
			var clip_height := 0.0
			for frame in range(8):
				var origin := Vector2i(frame%4,frame/4)*cell
				regions.append(Rect2i(origin,cell))
				var frame_image := image.get_region(regions[frame])
				var rect := Art.solid_bounds(frame_image)
				bounds.append(rect)
				# Headwear must follow the head, not expand with outstretched boots.
				var head_window := Rect2i(rect.position,Vector2i(rect.size.x,int(ceil(rect.size.y*0.44))))
				var head := Art.solid_bounds(frame_image.get_region(head_window))
				head.position += head_window.position
				heads.append(head)
				ground = maxf(ground,rect.end.y)
				max_height = maxf(max_height,rect.size.y)
				clip_height = maxf(clip_height,rect.size.y)
			clips["run" if i == 0 else "turn"] = {"texture":texture,"cell":cell,"regions":regions,"bounds":bounds,"heads":heads,"ground":ground,"height":clip_height}
		clips.height = max_height
		if id == "an":
			# A bent leg makes the run silhouette shorter, not a larger character.
			# Keep the approved walk's pixel scale across walk/run/stop/turn.
			var walk: Texture2D = load(Art.ROOT + "source/carol_walk_right_8frames_v1.png")
			var walk_image := walk.get_image()
			var walk_cell := Vector2i(walk_image.get_width()/4,walk_image.get_height()/2)
			var walk_height := 0.0
			for frame in range(8):
				var bounds := Art.solid_bounds(walk_image.get_region(Rect2i(Vector2i(frame%4,frame/4)*walk_cell,walk_cell)))
				walk_height = maxf(walk_height,bounds.size.y)
			clips["reference_height"] = walk_height
			var head_center := 0.0
			for head: Rect2i in clips.run.heads:
				head_center += head.get_center().x / 8.0
			clips["pivot_x"] = head_center
		cache[id] = clips
	data = cache[id]

func reset(direction: int) -> void:
	facing = direction
	target = direction
	active = false
	state = "idle"
	phase = 0.0
	elapsed = 0.0
	initialized = true

func advance(delta: float, running: bool, moving: bool, direction: int) -> void:
	if not initialized: reset(direction)
	target = direction
	if mirror_only:
		if not running:
			reset(direction)
			return
		active = true
		state = "run"
		facing = direction
		phase = fmod(phase + delta*CAROL_RUN_FPS,8.0)
		return
	if not running:
		if moving or not active:
			reset(direction)
			return
		if state != "stop":
			state = "stop"
			elapsed = 0.0
			turn_from = facing
		elapsed += delta
		if elapsed >= 0.18: reset(direction)
		return
	active = true
	if state == "turn":
		elapsed += delta
		if elapsed < 0.56: return
		facing = -turn_from
		phase = 0.0
		state = "run"
	if direction != facing:
		turn_from = facing
		state = "turn"
		elapsed = 0.0
		return
	state = "run"
	phase = fmod(phase + delta*14.0,8.0)

func pose(height: float) -> Dictionary:
	var clip: Dictionary = data.run if mirror_only or state == "run" else data.turn
	var frame := int(phase) % 8 if state == "run" else mini(7,int(elapsed/0.56*8.0)) if state == "turn" else mini(1,int(elapsed/0.09))
	var bounds: Rect2 = clip.bounds[frame]
	var ratio: float = height/data.get("reference_height",clip.height)
	var head := Rect2(clip.heads[frame])
	var coat := Rect2(bounds.position+Vector2(bounds.size.x*0.10,bounds.size.y*0.44),Vector2(bounds.size.x*0.76,bounds.size.y*0.40))
	# A fixed clip pivot preserves the authored head/torso movement.
	var pivot_x: float = data.pivot_x if mirror_only else clip.cell.x*0.5
	return {"frame":frame,"animation":"sprint_"+state,"texture":clip.texture,"source":Rect2(clip.regions[frame]),"destination":Rect2(-Vector2(pivot_x,clip.ground)*ratio,Vector2(clip.cell)*ratio),"axis":facing if state=="run" else turn_from,"new_art":true,"head_source":head,"coat_source":coat}
