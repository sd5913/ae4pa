extends RefCounted

const CARD_NAMES := {
	"NONE": "未装备",
	"SECURITY": "保安工作证",
	"CLEANER": "保洁工作证",
	"MANAGER": "经理工作证",
}


const CARD_ART := {
	"SECURITY": preload("res://assets/final/ui/security_card.png"),
	"CLEANER": preload("res://assets/final/ui/cleaner_card.png"),
	"MANAGER": preload("res://assets/final/ui/manager_card.png"),
}
static var _fitted_art: Dictionary = {}


## The source PNGs include nearly transparent pixels far outside the actual card.
## Crop the canvas, never the opaque design, then let TextureRect preserve its aspect.
static func fitted_art_for(card_id: String) -> Texture2D:
	var source := art_for(card_id)
	if source == null: return null
	if not _fitted_art.has(card_id):
		var image := source.get_image()
		var low := image.get_size()
		var high := Vector2i.ZERO
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x,y).a >= 0.06:
					low = Vector2i(mini(low.x,x),mini(low.y,y))
					high = Vector2i(maxi(high.x,x),maxi(high.y,y))
		var fitted := AtlasTexture.new()
		fitted.atlas = source
		fitted.region = Rect2(Rect2i(low,high-low+Vector2i.ONE).grow(2).intersection(Rect2i(Vector2i.ZERO,image.get_size())))
		_fitted_art[card_id] = fitted
	return _fitted_art[card_id]


static func art_for(card_id: String) -> Texture2D:
	return CARD_ART.get(card_id)


static func name_for(card_id: String) -> String:
	return CARD_NAMES.get(card_id, "未知工作证")
