extends Control
## Code-native cover contour plus the original interior paper texture only.
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var texture := AtlasTexture.new()
	texture.atlas=preload("res://assets/final/ui/handbook_spread.png")
	texture.region=Rect2(210,360,430,430)
	for x in [32,562]:
		var paper := TextureRect.new()
		paper.texture=texture
		paper.position=Vector2(x,24)
		paper.size=Vector2(526,526)
		paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(paper)
	var gradient := Gradient.new()
	gradient.set_color(0,Color(0.38,0.26,0.13,0.1));gradient.set_color(1,Color(0.38,0.26,0.13,0.1));gradient.add_point(0.5,Color(0.3,0.2,0.1,0.35))
	var tex := GradientTexture2D.new();tex.gradient=gradient
	var shade := TextureRect.new();shade.texture=tex;shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;shade.position=Vector2(552,24);shade.size=Vector2(16,526);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(shade)
func _draw() -> void:
	var cover := StyleBoxFlat.new()
	cover.bg_color=Color("432e2d");cover.border_color=Color("b7955c");cover.set_border_width_all(3);cover.set_corner_radius_all(18)
	cover.shadow_color=Color(0,0,0,0.5);cover.shadow_size=14;cover.shadow_offset=Vector2(0,8)
	draw_style_box(cover,Rect2(12,6,1096,562))
	for inset in [12,17,22]:
		draw_line(Vector2(38,550+inset/4.0),Vector2(548,550+inset/4.0),Color("a58e68"),1)
		draw_line(Vector2(572,550+inset/4.0),Vector2(1080,550+inset/4.0),Color("a58e68"),1)
