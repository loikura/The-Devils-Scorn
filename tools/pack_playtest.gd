extends SceneTree
## Run with the desktop engine; the archive contains only the playable project.
const Gallery := preload("res://gallery.gd")
const Fixtures := preload("res://review_fixtures.gd")

func add_runtime_files(folder:String, files:PackedStringArray, nested:bool) -> void:
	if not DirAccess.dir_exists_absolute(folder): return
	for filename in DirAccess.get_files_at(folder):
		if filename.ends_with("_check.gd") or filename=="ink_puppet.gdshader":continue
		var ext := filename.get_extension().to_lower()
		if ext in ["gd","gdshader","gdshaderinc","tscn","tres"] or (nested and ext in ["png","jpg","webp","svg","wav","ogg","glb","ttf","otf","json"]):
			files.append(folder.path_join(filename).trim_prefix("res://"))
	if nested:
		for child in DirAccess.get_directories_at(folder):
			if not child.begins_with("."): add_runtime_files(folder.path_join(child),files,true)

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
	# Review uses the chapter paintings even when exploration uses live geometry.
	var files := PackedStringArray(["project.godot","assets/title/vespers.png","assets/title/title-brush.ttf","assets/title/OFL.txt"])
	for key in preload("res://night_score.gd").TRACK.values():
		files.append("assets/sound/"+key+".wav")
	var small_art: Array = Gallery.GOODS.values()
	for chapter in Fixtures.chapters(): small_art.append(Gallery.region(chapter))
	small_art.append_array(["bell_keeper","rose_window","glass_stag","page_boy","slate","hood","swift","marshal","hd_pacifist","hd_judge","hd_patient","hd_swindler","hd_plague"])
	small_art.append_array(["cache","tapestry","entourage"])
	for cast in Gallery.CAST.values(): small_art.append_array(cast)
	for key in small_art:
		var path := "assets/night/"+str(key)+".png"
		if not files.has(path): files.append(path)
	for name_ in DirAccess.get_files_at("res://assets/night"):
		if name_=="lettering.ttf" or (name_.get_extension()=="png" and name_.begins_with("ui_")):
			files.append("assets/night/"+name_)
	for name_ in DirAccess.get_files_at("res://assets/soft"):
		if name_.get_extension()=="png" and name_.begins_with("origin_"):
			files.append("assets/soft/"+name_)
	for folder in ["res://","res://core/"]: add_runtime_files(folder,files,false)
	for folder in ["res://future/","res://assets/future/"]: add_runtime_files(folder,files,true)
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
