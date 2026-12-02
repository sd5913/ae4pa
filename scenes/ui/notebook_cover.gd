extends Control
## The cover and the two halves open independently around the binding.
const Brass = preload("res://scenes/ui/brass_assets.gd")
var left: TextureRect
var right: TextureRect
var cover: TextureRect
var fraction := 1.0
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	if has_node("LeftLeaf"):
		left=$LeftLeaf;right=$RightLeaf;cover=$FrontCover
		set_open_fraction(fraction)
		return
	for side in 2:
		var page := TextureRect.new()
		var half := AtlasTexture.new()
		half.atlas=Brass.art(2)
		half.region=Rect2(side*757,0,757,889)
		page.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		page.texture=half
		page.mouse_filter=Control.MOUSE_FILTER_IGNORE
		page.name="LeftLeaf" if side==0 else "RightLeaf"
		add_child(page)
		page.position=Vector2(side*560,0);page.size=Vector2(560,658)
		page.pivot_offset=Vector2(560 if side==0 else 0,0)
		if side==0: left=page
		else: right=page
	cover=Brass.picture(3);add_child(cover)
	cover.name="FrontCover"
	cover.position=Vector2(329,0);cover.size=Vector2(462,658)
	set_open_fraction(fraction)
func set_open_fraction(value: float) -> void:
	fraction=value
	if not is_instance_valid(left): return
	left.scale.x=maxf(0.001,value);right.scale.x=maxf(0.001,value)
	cover.visible=value<0.99
	cover.scale.x=maxf(0.001,cos(value*PI*0.5))
	cover.position.x=lerpf(329,560,value)
