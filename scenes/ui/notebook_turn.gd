extends Control
var front: TextureRect
var back: TextureRect
var stationary: TextureRect
var shadow: ColorRect
var motion: Tween
var direction := 1
var fraction := 0.0
var render_view: SubViewport
func render_leaf(book: Control, left: bool) -> Texture2D:
	if DisplayServer.get_name()=="headless": return preload("res://scenes/ui/brass_assets.gd").leaf()
	render_view=SubViewport.new()
	render_view.size=Vector2i(520,616);render_view.transparent_bg=true;render_view.disable_3d=true
	var page:=Control.new()
	page.theme=book.get_parent().theme
	page.size=Vector2(520,616)
	var paper:=preload("res://scenes/ui/brass_assets.gd").picture(4)
	page.add_child(paper);paper.size=Vector2(520,616);paper.flip_h=left
	var nodes: Array[Control]=[]
	if left:
		nodes.append(book.get_node("PageTitle"))
		for path in ["PageContents/WorkCardPage","PageContents/MonsterPage"]:
			if book.get_node(path).visible: nodes.append(book.get_node(path))
	else: nodes.append(book.get_node("PageContents/RightPage"))
	for source in nodes:
		var copy:=source.duplicate() as Control
		page.add_child(copy)
		copy.position=book.get_global_transform().affine_inverse()*source.global_position-Vector2(40 if left else 560,16)
		copy.size=source.size;copy.scale=Vector2.ONE;copy.modulate=Color.WHITE
	render_view.add_child(page);add_child(render_view)
	render_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or is_queued_for_deletion(): return null
	var result:=ImageTexture.create_from_image(render_view.get_texture().get_image())
	render_view.queue_free()
	return result
func face(texture: Texture2D, left: bool) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.texture=texture
	var ink := ShaderMaterial.new()
	ink.shader=preload("res://scenes/ui/notebook_page.gdshader")
	ink.set_shader_parameter("left_leaf",left)
	ink.set_shader_parameter("paper",preload("res://scenes/ui/brass_assets.gd").leaf())
	node.material=ink
	add_child(node)
	node.position=Vector2(40 if left else 560,16)
	node.size=Vector2(520,616)
	node.pivot_offset=Vector2(520 if left else 0,0)
	return node
func start(book: Control, forward: bool, change: Callable, done: Callable) -> void:
	name="PageTurn";mouse_filter=Control.MOUSE_FILTER_IGNORE;z_index=30
	direction=1 if forward else -1
	# Capture after the navigation has actually disappeared from the rendered page.
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		if not is_inside_tree() or is_queued_for_deletion(): return
	var old_front: Texture2D = await render_leaf(book,not forward)
	if not is_inside_tree() or is_queued_for_deletion(): return
	var old_stationary: Texture2D = await render_leaf(book,forward)
	if not is_inside_tree() or is_queued_for_deletion(): return
	stationary=face(old_stationary,forward)
	shadow=ColorRect.new();shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(shadow)
	front=face(old_front,not forward)
	change.call()
	var new_face: Texture2D=await render_leaf(book,forward)
	if not is_inside_tree() or is_queued_for_deletion(): return
	back=face(new_face,forward);back.hide()
	motion=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.tween_method(progress,0.0,1.0,0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_callback(func():done.call();queue_free())
func progress(amount: float) -> void:
	fraction=amount
	var width := absf(cos(amount*PI))
	front.visible=amount<0.5;back.visible=amount>=0.5
	front.scale.x=width;back.scale.x=width
	front.material.set_shader_parameter("fold",amount)
	back.material.set_shader_parameter("fold",amount)
	var light := 1.0-0.25*sin(amount*PI)
	front.modulate=Color(light,light,light,1);back.modulate=Color(light,light,light,1)
	var extent := 12.0+28.0*sin(amount*PI)
	shadow.position=Vector2(560-extent if direction==1 else 560,16);shadow.size=Vector2(extent,616)
	shadow.color=Color(0.15,0.10,0.06,0.3*sin(amount*PI))
func cancel() -> void:
	if is_instance_valid(motion): motion.kill()
	queue_free()
