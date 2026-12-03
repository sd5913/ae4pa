extends RefCounted
## Read-only rendering filter: task/tool truth remains in the floor and managers.
static var _floor: WeakRef
static var _labels: Array[WeakRef]=[]
static func apply(floor: Node) -> void:
 if floor==null:return
 if _floor==null or _floor.get_ref()!=floor:
  _floor=weakref(floor);_labels.clear()
  for label in floor.find_children("*","Label",true,false):_labels.append(weakref(label))
 var tools: Variant=floor.get("_tools_status")
 if tools is Label:tools.hide()
 for reference in _labels:
  var label: Variant=reference.get_ref()
  if label==null:continue
  if label.text.contains("ID 已取得") or label.text.contains("ID already collected"):
   label.set_meta("d_hidden_collection",true);label.hide()
  elif label.has_meta("d_hidden_collection"):
   label.remove_meta("d_hidden_collection");label.show()
  else:
   var translated: String=TranslationServer.translate(label.text)
   if translated!=label.text:label.text=translated
