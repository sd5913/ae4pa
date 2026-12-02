extends RefCounted
## Manifest coordinates are source pixels, never layout dimensions.
const ROOT := "res://assets/final/ui/brass_v1/"
static var _textures: Dictionary = {}
static var _strip: Texture2D
static var _tab: Texture2D
static var _leaf: Texture2D

static func leaf() -> Texture2D:
	if _leaf == null: _leaf=ImageTexture.create_from_image(art(4).get_image())
	return _leaf

static func art(number: int) -> Texture2D:
	if not _textures.has(number):
		var entry: Dictionary = preload("res://scenes/ui/brass_manifest.gd").ITEMS[number-1]
		var texture := AtlasTexture.new()
		texture.atlas = entry.texture
		texture.region = entry.region
		_textures[number] = texture
	return _textures[number]

static func picture(number: int) -> TextureRect:
	var node := TextureRect.new()
	node.texture = art(number)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func paper_button(button: Button) -> void:
	if _strip == null:
		var image := art(9).get_image()
		image.resize(240,41,Image.INTERPOLATE_LANCZOS)
		_strip = ImageTexture.create_from_image(image)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxTexture.new()
		style.texture = _strip
		style.texture_margin_left=24;style.texture_margin_right=24
		style.texture_margin_top=8;style.texture_margin_bottom=8
		style.content_margin_left=12;style.content_margin_right=12
		style.content_margin_top=5;style.content_margin_bottom=5
		style.modulate_color = {"normal":Color.WHITE,"hover":Color(1.08,1.06,1),"pressed":Color(0.85,0.80,0.70),"disabled":Color(0.65,0.65,0.65,0.7),"focus":Color(1.1,0.95,0.65)}[state]
		button.add_theme_stylebox_override(state,style)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state,Color("493b2b"))
	button.add_theme_color_override("font_disabled_color",Color("827765"))

static func tab_button(button: Button) -> void:
	if _tab == null:
		var image := art(8).get_image()
		image.resize(128,56,Image.INTERPOLATE_LANCZOS)
		_tab=ImageTexture.create_from_image(image)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxTexture.new()
		style.texture=_tab
		style.texture_margin_left=28;style.texture_margin_right=5
		style.texture_margin_top=12;style.texture_margin_bottom=12
		style.content_margin_left=0;style.content_margin_right=0
		style.content_margin_top=0;style.content_margin_bottom=0
		style.modulate_color=Color(1.15,1.12,1.05) if state in ["hover","focus"] else Color(0.85,0.85,0.85) if state=="pressed" else Color(0.5,0.5,0.5,0.7) if state=="disabled" else Color.WHITE
		button.add_theme_stylebox_override(state,style)
