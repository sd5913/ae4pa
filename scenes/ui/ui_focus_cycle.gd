extends RefCounted
## One visible modal owns keyboard navigation until it closes.
static func bind(items: Array) -> void:
	var controls: Array[Control]=[]
	for item in items:
		if item is Control and item.is_visible_in_tree() and item.focus_mode==Control.FOCUS_ALL:
			if item is BaseButton and item.disabled:continue
			controls.append(item)
	for i in controls.size():
		controls[i].focus_next=controls[i].get_path_to(controls[(i+1)%controls.size()])
		controls[i].focus_previous=controls[i].get_path_to(controls[(i+controls.size()-1)%controls.size()])
