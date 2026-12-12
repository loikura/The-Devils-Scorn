extends SceneTree
## Preview all eight characters in both languages, through real pointer events.
const Picker = preload("res://origin_select.gd")
var problems := 0
var directory := OS.get_environment("SCORN_TITLE_CAPTURE")

func check(ok: bool, label_: String) -> void:
	if not ok:
		problems += 1
		push_error(label_)

func click(target: Button) -> void:
	var point := target.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event,true)

func capture(id: String) -> void:
	if directory.is_empty() or DisplayServer.get_name()=="headless": return
	await create_timer(.33).timeout
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(directory.path_join(id+".png")) == OK,"screenshot "+id)

func check_walk(theatre, id: String) -> void:
	var actor = theatre.pawn
	check(theatre.current == id and actor.get_meta("key","") == id and actor.get_meta("walking",false),"same playable walking rig for "+id)
	check(theatre.view.own_world_3d and theatre.view.transparent_bg and theatre.view.msaa_3d == Viewport.MSAA_4X,"isolated transparent MSAA preview")
	var angle: float = actor.rotation.y
	var before := PackedByteArray()
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		before = theatre.view.get_texture().get_image().get_data()
	await create_timer(.13).timeout
	check(not is_equal_approx(angle,actor.rotation.y),"subtle pose movement for "+id)
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var pose: Image = theatre.view.get_texture().get_image()
	check(before != pose.get_data(),"different rendered walk poses for "+id)
	var used := pose.get_used_rect()
	check(used.position.x>0 and used.position.y>0 and used.end.x<pose.get_width() and used.end.y<pose.get_height(),"uncropped live miniature "+id)
	check(used.size.y>pose.get_height()*.62,"visible silhouette for "+id)
	if id=="thief" and not directory.is_empty():
		check(root.get_texture().get_image().save_png(directory.path_join("walk-A.png"))==OK,"save first stride")
		await create_timer(.25).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(directory.path_join("walk-B.png"))==OK,"save opposite stride")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var prefs = root.get_node("Preferences")
	prefs.set_language("zh")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--test-window=") and DisplayServer.get_name() != "headless":
			var dims := arg.trim_prefix("--test-window=").split("x")
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
			DisplayServer.window_set_size(Vector2i(int(dims[0]),int(dims[1])))
			DisplayServer.window_set_position(Vector2i(-8500,-8500))
			await process_frame
			await process_frame
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	await process_frame
	await capture("title")
	prefs.set_language("en")
	await capture("title-en")
	prefs.set_language("zh")
	await process_frame
	click(current_scene.get_node("Menu/StartGame"))
	await scene_changed
	var ui = current_scene
	for i in 240:
		await process_frame
		if not prefs.album.is_processing(): break
	check(prefs.album.pictures.size() == 8,"all eight full-sized portraits loaded")
	var before: Dictionary = ui.game.replay_record()
	for locale in ["zh","en"]:
		prefs.set_language(locale)
		for i in 3: await process_frame
		var menu = ui.box.get_child(0)
		check(menu is Picker,"origin gallery active")
		var visible := root.get_visible_rect()
		check(visible.is_equal_approx(menu.get_global_rect()),"image reaches every edge of the screen")
		for id in menu.rows:
			var button: Button = menu.rows[id]
			check(visible.encloses(button.get_global_rect()),"visible choice "+id)
			click(button)
			await process_frame
			check(menu.current == id and menu.art == prefs.album.pictures.get(id),"correct scene chosen for "+id)
			check(prefs.ink.visible,"blood mark responds to portrait press")
			check(menu.description.get_global_rect().end.y <= menu.edge.y+252*menu.k,"text fits above attributes for "+id)
			check(menu.description.get_visible_line_count() == menu.description.get_line_count(),"unclipped "+locale+" introduction for "+id)
			check(visible.encloses(menu.commit.get_global_rect()) and visible.encloses(menu.back.get_global_rect()),"buttons fit on screen")
			check(visible.encloses(menu.miniature.frame) and menu.miniature.frame.position.x>menu.commit.get_global_rect().end.x,"stage inside screen and clear of the cast menu")
			if locale == "zh" or id in ["sheriff","pacifist"]: await capture(locale+"-"+id)
			if locale == "zh": await check_walk(menu.miniature,id)
		check(ui.game.replay_record() == before,"previews have no effects on the run")
	click(ui.box.get_child(0).commit)
	await process_frame
	check(ui.game.members.keys() == ["plague"],"commit the eighth and final choice")
	check(prefs.album.pictures.is_empty(),"release large images on departure")
	if DisplayServer.get_name() != "headless": await create_timer(.6).timeout
	print("Portrait input and layout: ",problems," failures.")
	quit(1 if problems else 0)
