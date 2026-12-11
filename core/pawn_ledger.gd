extends RefCounted
const Characters = preload("res://core/characters.gd")

static func read_item(path: String) -> String:
	if not FileAccess.file_exists(path): return ""
	var file := ConfigFile.new()
	if file.load(path) != OK: return ""
	var item = file.get_value("pawn","item","")
	return item if item is String and Characters.slot(item) == "accessory" else ""

static func replace_item(path: String, expected: String, next: String) -> bool:
	if next != "" and Characters.slot(next) != "accessory": return false
	if read_item(path) != expected: return false
	var file := ConfigFile.new()
	file.set_value("pawn","item",next)
	var temp := path + ".%d.tmp" % OS.get_process_id()
	if file.save(temp) != OK: return false
	return DirAccess.rename_absolute(temp,path) == OK
