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
	# Exploration uses the small paper actors. The combat stage also needs
	# the full-size cast and six followers, but not the old backdrop paintings.
	var files := PackedStringArray(["project.godot","assets/title/vespers.png","assets/night/watchman.png","assets/title/title-brush.ttf","assets/title/OFL.txt"])
	for key in preload("res://night_score.gd").TRACK.values():
		files.append("assets/sound/"+key+".wav")
	var small_art: Array = preload("res://gallery.gd").GOODS.values()
	small_art.append_array(["cache","tapestry","entourage"])
	for cast in preload("res://gallery.gd").CAST.values(): small_art.append_array(cast)
	for name_ in DirAccess.get_files_at("res://assets/night"):
		if name_=="lettering.ttf" or (name_.get_extension()=="png" and (name_.begins_with("ui_") or name_.get_basename() in small_art)):
			files.append("assets/night/"+name_)
	for name_ in DirAccess.get_files_at("res://assets/soft"):
		if name_.get_extension()=="png" and name_!="zack.png":
			files.append("assets/soft/"+name_)
	for folder in ["res://","res://core/"]:
		for name_ in DirAccess.get_files_at(folder):
			if name_.get_extension() in ["gd","tscn","tres","gdshader"]:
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
	license_file.store_line("\nTitle lettering — Ma Shan Zheng (subset)\n")
	license_file.store_line(FileAccess.get_file_as_string("res://assets/title/OFL.txt"))
	license_file.close()
	print("Packed ",files.size()," runtime project files.")
	quit(0)
