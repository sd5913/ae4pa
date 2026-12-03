extends SceneTree

const FONT_PATH := "res://assets/final/fonts/hotel_staff_cjk.otf"
const TEXT_ROOTS := ["res://scenes", "res://scripts", "res://cg309_reunion", "res://localization"]
const TEXT_EXTENSIONS := ["gd", "tscn", "tres", "json", "tsv", "po"]


func _initialize() -> void:
	var font := load(FONT_PATH) as FontFile
	if font == null:
		printerr("FAIL: Could not load the bundled Chinese font")
		quit(1)
		return

	var missing := {}
	for root_path: String in TEXT_ROOTS:
		_check_directory(root_path, font, missing)

	if missing.is_empty():
		print("PASS: Bundled font covers Chinese text in game scripts, scenes and localization")
	else:
		for character: String in missing:
			printerr("FAIL: Missing bundled glyph %s in %s" % [character, missing[character]])
	quit(0 if missing.is_empty() else 1)


func _check_directory(path: String, font: FontFile, missing: Dictionary) -> void:
	for directory in DirAccess.get_directories_at(path):
		if directory != "tests":
			_check_directory(path.path_join(directory), font, missing)

	for file in DirAccess.get_files_at(path):
		if file.get_extension() not in TEXT_EXTENSIONS:
			continue
		var file_path := path.path_join(file)
		var content := FileAccess.get_file_as_string(file_path)
		for index in content.length():
			var codepoint := content.unicode_at(index)
			if _is_cjk(codepoint) and not font.has_char(codepoint):
				var character := content[index]
				if not missing.has(character):
					missing[character] = file_path


func _is_cjk(codepoint: int) -> bool:
	return (
		(codepoint >= 0x3000 and codepoint <= 0x303f)
		or (codepoint >= 0x3400 and codepoint <= 0x9fff)
		or (codepoint >= 0xf900 and codepoint <= 0xfaff)
		or (codepoint >= 0xff01 and codepoint <= 0xffef)
	)
