extends Button
## Geometry stays inside a reserved 136px edge lane throughout the tween.
const COLLAPSED := 52.0
const EXPANDED := 136.0
var caption := ""
var expanded := false
var _motion: Tween
var _label: Label
var _picture: TextureRect
var _keyboard_focus := true
func configure(value: String) -> void:
 caption = value
 # HUD installs this script after the Button has already entered the tree.
 set_process_input(true)
 custom_minimum_size = Vector2(COLLAPSED,56)
 size_flags_horizontal = Control.SIZE_SHRINK_END
 var artwork := icon
 icon = null
 text = ""
 _picture = TextureRect.new()
 var visible_icon := AtlasTexture.new()
 visible_icon.atlas = artwork
 visible_icon.region = Rect2(artwork.get_image().get_used_rect())
 _picture.texture = visible_icon
 _picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 _picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 _picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(_picture)
 _picture.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 _picture.offset_left = -38
 _picture.offset_right = -10
 _picture.offset_top = 14
 _picture.offset_bottom = 42
 _label = Label.new()
 _label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 _label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 _label.add_theme_font_size_override("font_size",16)
 add_child(_label)
 _label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _label.offset_left = 8
 _label.offset_right = -52
 preload("res://scenes/ui/brass_assets.gd").tab_button(self)
 mouse_entered.connect(func() -> void: set_expanded(true))
 mouse_exited.connect(func() -> void: set_expanded(_keyboard_focus and has_focus()))
 focus_entered.connect(_sync_expansion)
 focus_exited.connect(func() -> void: set_expanded(get_global_rect().has_point(get_global_mouse_position())))
 visibility_changed.connect(func() -> void:
  if not is_visible_in_tree():
   _keyboard_focus = false
   set_expanded(false,true)
 )
 GameManager.modal_changed.connect(func() -> void:
  if not GameManager.get_open_modals().is_empty():
   _keyboard_focus = false
   set_expanded(false,true)
 )
 set_expanded(false,true)
func _input(event: InputEvent) -> void:
 if not is_visible_in_tree() or disabled: return
 if event is InputEventKey and event.pressed and not event.echo:
  if not (event.physical_keycode in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_SPACE] or event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev") or event.is_action_pressed("ui_accept")): return
  _keyboard_focus = true
 elif event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
  _keyboard_focus = false
 else: return
 _sync_expansion()
func _sync_expansion() -> void:
 var requested := get_global_rect().has_point(get_global_mouse_position()) or (_keyboard_focus and has_focus())
 if requested != expanded: set_expanded(requested)
func set_expanded(value: bool, instant: bool = false) -> void:
 expanded = value
 if is_instance_valid(_motion): _motion.kill()
 _label.text = tr(caption)
 _label.visible = value
 # Reveal the full label only when its final content region fits, never clip text.
 _label.modulate.a = 1.0 if instant and value else 0.0
 tooltip_text = tr(caption)
 var width := EXPANDED if value else COLLAPSED
 if instant: offset_left = -width-8
 else:
  _motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
  _motion.tween_property(self,"offset_left",-width-8,0.14)
  if value: _motion.tween_property(_label,"modulate:a",1.0,0.06)
func _notification(what: int) -> void:
 if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(_label):
  _label.text = tr(caption)
  tooltip_text = tr(caption)

func _process(_delta: float) -> void:
 if is_instance_valid(_label) and GameManager.get_open_modals().is_empty(): _sync_expansion()
