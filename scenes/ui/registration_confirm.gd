extends Control
signal confirmed()
signal canceled()
var title: String=""
var dialog_text: String=""
var _heading:=Label.new()
var _body:=Label.new()
var _yes:=Button.new()
var _no:=Button.new()
var _panel:=Panel.new()
var _previous: Control
var _armed:=false
func _ready() -> void:
 process_mode=Node.PROCESS_MODE_ALWAYS
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 z_index=100
 var shade:=ColorRect.new();shade.color=Color(0.02,0.01,0.01,0.72)
 add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(_panel)
 var paper:=StyleBoxFlat.new();paper.bg_color=Color("f1dfb8");paper.border_color=Color("99743f");paper.set_border_width_all(3);paper.set_corner_radius_all(8)
 paper.content_margin_left=36;paper.content_margin_right=36;paper.content_margin_top=28;paper.content_margin_bottom=28
 _panel.add_theme_stylebox_override("panel",paper)
 var column:=VBoxContainer.new();column.add_theme_constant_override("separation",22);_panel.add_child(column)
 column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 column.offset_left=36;column.offset_right=-36;column.offset_top=28;column.offset_bottom=-28
 for node in [_heading,_body]:
  column.add_child(node);node.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  preload("res://scenes/ui/ui_type.gd").label(node,"title" if node==_heading else "body")
 _heading.add_theme_color_override("font_color",Color("713746"))
 _body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _body.custom_minimum_size=Vector2(0,80)
 _body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var row:=HBoxContainer.new();row.add_theme_constant_override("separation",16);column.add_child(row)
 for button in [_no,_yes]:
  row.add_child(button);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.custom_minimum_size=Vector2(220,48)
 _yes.theme_type_variation=&"PrimaryButton"
 _yes.pressed.connect(func():
  if not _armed:return
  hide();confirmed.emit()
 )
 _no.pressed.connect(_cancel)
 resized.connect(_layout)
 hide()
func _layout() -> void:
 _panel.size=Vector2(minf(600,size.x-40),280)
 _panel.position=(size-_panel.size)*0.5
func popup_centered(_requested: Vector2i=Vector2i.ZERO) -> void:
 _previous=get_viewport().gui_get_focus_owner()
 _heading.text=title;_body.text=dialog_text
 var en:=TranslationServer.get_locale().begins_with("en")
 _yes.text="Start a new journey" if en else "开始新旅程"
 _no.text="Cancel" if en else "取消"
 _armed=false;show();_layout();_no.grab_focus()
 preload("res://scenes/ui/ui_focus_cycle.gd").bind([_no,_yes])
 await get_tree().process_frame
 _armed=true
func _cancel() -> void:
 hide();canceled.emit()
 if is_instance_valid(_previous):_previous.grab_focus()
func _input(event: InputEvent) -> void:
 if visible and event.is_action_pressed("ui_cancel"):
  _cancel();get_viewport().set_input_as_handled()
