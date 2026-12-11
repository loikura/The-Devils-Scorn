extends SceneTree
## Run with the desktop engine; the archive contains only the playable project.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(2)
		return
	var output: String = args[0]
	var pack := PCKPacker.new()
	if pack.pck_start(output.path_join("Story.pck")) != OK:
		quit(1)
		return
	var files := PackedStringArray(["project.godot"])
	for folder in ["res://","res://core/"]:
		for name_ in DirAccess.get_files_at(folder):
			if name_.get_extension() in ["gd","tscn"]:
				files.append(folder.path_join(name_).trim_prefix("res://"))
	for file in files:
		if pack.add_file("res://"+file,ProjectSettings.globalize_path("res://"+file)) != OK:
			push_error("Packing "+file)
			quit(1)
			return
	if pack.flush() != OK:
		quit(1)
		return
	var license_file := FileAccess.open(output.path_join("Godot-Licenses.txt"),FileAccess.WRITE)
	if not license_file:
		quit(1)
		return
	license_file.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		license_file.store_line(str(component.name))
		for part in component.parts:
			for holder in part.copyright: license_file.store_line(str(holder))
			license_file.store_line(str(part.license))
	var licenses := Engine.get_license_info()
	for title in licenses:
		license_file.store_line(title)
		license_file.store_line(licenses[title])
	license_file.close()
	print("Packed ",files.size()," runtime project files.")
	quit(0)
