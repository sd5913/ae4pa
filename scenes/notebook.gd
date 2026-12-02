extends "res://scenes/ui/help.gd"
## Read-only annotation from the manager, inside the left paper safe area.
const MONSTER_IDS: Array[String] = ["EYE","NOSE","HAT","EAR","CHECKER"]
func _ready() -> void:
	GameManager.notebook_changed.connect(_refresh_notebook)
	CardManager.cards_changed.connect(_refresh_notebook)
	super._ready()
func _show_page(page_index: int) -> void:
	super._show_page(page_index)
	_refresh_notebook()
func _refresh_notebook() -> void:
	if not is_node_ready() or _page_index<5 or _page_index>=10: return
	var monster_id := MONSTER_IDS[_page_index-5]
	if not _is_seen(monster_id): return
	var entry: Dictionary = {}
	for candidate: Dictionary in GameManager.get_notebook_view().get("entries",[]):
		if str(candidate.get("id",""))==monster_id: entry=candidate; break
	var clue := _monster_page.get_node_or_null("InvestigationStatus") as Label
	if clue==null:
		clue=_label("")
		clue.name="InvestigationStatus"
		clue.add_theme_font_size_override("font_size",16)
		clue.add_theme_color_override("font_color",Color("705a40"))
		_monster_page.add_child(clue)
	var status: String = str(entry.get("status","UNKNOWN"))
	var status_label: String = {"UNKNOWN":"待观察","HINT":"线索","KNOWN":"已确认"}.get(status,"待观察")
	clue.hide() # Profile fields already carry observed information; avoid contradictory legacy annotations.
