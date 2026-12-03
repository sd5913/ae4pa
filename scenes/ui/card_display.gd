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
		# Measured alpha >= 0.06 bounds; no pixel scan on an interactive click.
		var bounds := {"SECURITY":Rect2(113,17,501,691),"CLEANER":Rect2(113,16,501,692),"MANAGER":Rect2(114,16,500,692)}
		var fitted := AtlasTexture.new()
		fitted.atlas = source
		fitted.region = bounds[card_id]
		_fitted_art[card_id] = fitted
	return _fitted_art[card_id]


static func art_for(card_id: String) -> Texture2D:
	return CARD_ART.get(card_id)


static func name_for(card_id: String) -> String:
	return CARD_NAMES.get(card_id, "未知工作证")
