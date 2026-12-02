extends Control
var front: TextureRect
var back: TextureRect
var stationary: TextureRect
var shadow: ColorRect
var motion: Tween
var direction := 1
var fraction := 0.0
var render_view: SubViewport
func capture(book: Control, rect: Rect2) -> Texture2D:
	if DisplayServer.get_name()=="headless": return preload("res://assets/final/ui/chapter_cards/paper_grain.png")
	var region := book.get_viewport().get_final_transform()*book.get_global_transform_with_canvas()*rect
	var source := book.get_viewport().get_texture().get_image()
	return ImageTexture.create_from_image(source.get_region(Rect2i(region).intersection(Rect2i(Vector2i.ZERO,source.get_size()))))
func face(texture: Texture2D, left: bool) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.texture=texture
	add_child(node)
	node.position=Vector2(40 if left else 560,32)
	node.size=Vector2(520,454)
	node.pivot_offset=Vector2(520 if left else 0,0)
	return node
func start(book: Control, forward: bool, change: Callable, done: Callable) -> void:
	name="PageTurn";mouse_filter=Control.MOUSE_FILTER_IGNORE;z_index=30
	direction=1 if forward else -1
	var source_rect := Rect2(560 if forward else 40,32,520,454)
	var target_rect := Rect2(40 if forward else 560,32,520,454)
	var old_front := capture(book,source_rect)
	var old_stationary := capture(book,target_rect)
	stationary=face(old_stationary,forward)
	shadow=ColorRect.new();shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(shadow)
	front=face(old_front,not forward)
	change.call()
	var new_face: Texture2D=old_stationary
	if DisplayServer.get_name()!="headless":
		render_view=SubViewport.new();render_view.size=Vector2i(1120,574);render_view.transparent_bg=true;render_view.disable_3d=true
		var copy := book.duplicate() as Control
		var copied_turn := copy.get_node_or_null("PageTurn")
		if copied_turn!=null: copy.remove_child(copied_turn);copied_turn.free()
		copy.position=Vector2.ZERO;copy.scale=Vector2.ONE;copy.pivot_offset=Vector2.ZERO
		render_view.add_child(copy);add_child(render_view)
		render_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree() or is_queued_for_deletion(): return
		new_face=ImageTexture.create_from_image(render_view.get_texture().get_image().get_region(Rect2i(target_rect)))
		render_view.queue_free()
	back=face(new_face,forward);back.hide()
	motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.tween_method(progress,0.0,1.0,0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_callback(func():done.call();queue_free())
func progress(amount: float) -> void:
	fraction=amount
	var width := absf(cos(amount*PI))
	front.visible=amount<0.5;back.visible=amount>=0.5
	front.scale.x=width;back.scale.x=width
	var light := 1.0-0.25*sin(amount*PI)
	front.modulate=Color(light,light,light,1);back.modulate=Color(light,light,light,1)
	var extent := 12.0+28.0*sin(amount*PI)
	shadow.position=Vector2(560-extent if direction==1 else 560,32);shadow.size=Vector2(extent,454)
	shadow.color=Color(0.15,0.10,0.06,0.3*sin(amount*PI))
func cancel() -> void:
	if is_instance_valid(motion): motion.kill()
	queue_free()
