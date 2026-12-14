extends SceneTree

var failures := 0

func check(ok: bool, label_: String) -> void:
	if not ok:
		failures += 1
		push_error(label_)

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		root.push_input(e, true)

func photograph(label_: String) -> void:
	var directory := OS.get_environment("SCORN_TITLE_CAPTURE")
	if directory.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(directory.path_join(label_ + ".png")) == OK, "save title frame")

func _initialize() -> void:
	call_deferred("verify")

func try_lesson(guide, tab: int, steps: Array) -> void:
	guide.tabs[tab].pressed.emit()
	await process_frame
	for slot in steps:
		if slot >= guide.actions.get_child_count():
			check(false,"missing practice action in lesson %d" % tab)
			return
		var button: Button = guide.actions.get_child(slot)
		check(button.is_visible_in_tree(),"practice action visible")
		button.grab_focus()
		key(KEY_ENTER)
		await process_frame
		for tick in 600:
			if guide.waiting.is_empty(): break
			await process_frame
	check(guide.completed.has(tab),"complete lesson %d" % tab)

func verify() -> void:
	var prefs = root.get_node("Preferences")
	prefs.set_language("zh")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--test-window=") and DisplayServer.get_name() != "headless":
			var dims := arg.trim_prefix("--test-window=").split("x")
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_size(Vector2i(int(dims[0]), int(dims[1])))
			DisplayServer.window_set_position(Vector2i(-8500,-8500))
			await process_frame
			await process_frame
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	for i in 3: await process_frame
	var home = current_scene
	var art: TextureRect = home.get_node("Zack")
	var guide: Button = home.get_node("Menu/Tutorial")
	var start: Button = home.get_node("Menu/StartGame")
	var brush := guide.get_theme_font("font")
	check(art.texture != null and art.texture.get_width() >= 1600, "original portrait available in the playable build")
	for glyph in "恶魔的唾弃开始游戏新手引导设置退出":
		check(brush.has_char(glyph.unicode_at(0)), "bundled brush glyph " + glyph)
	check(guide.text == "新手引导" and guide.get_index() == start.get_index()+1, "tutorial immediately below start")
	check(start.has_focus() and guide.get_theme_stylebox("focus") is StyleBoxEmpty, "accessible borderless choices")
	var screen := root.get_visible_rect()
	for b in home.get_node("Menu").get_children():
		check(screen.encloses(b.get_global_rect()), "title choice on screen")
	var title_box: Rect2 = home.get_node("Menu/Title").get_global_rect()
	check(title_box.position.y >= art.size.y * 0.42, "text clears demon chin")
	check(float(art.material.get_shader_parameter("lightning")) < 0.1, "mouth starts in shadow")
	await photograph("01-暗处")
	await create_timer(1.34).timeout
	check(float(art.material.get_shader_parameter("lightning")) > 0.7, "window and smile illuminated")
	await photograph("02-窗外闪电")
	await create_timer(1.8).timeout
	check(float(art.material.get_shader_parameter("lightning")) < 0.05, "mouth fades after lightning")
	start.grab_focus()
	key(KEY_DOWN)
	check(guide.has_focus(), "arrow key selects tutorial")
	key(KEY_ENTER)
	start.pressed.emit()
	check(home.choosing and home.panels.page.is_empty(), "confirmation draws before opening; second choice ignored")
	await create_timer(0.16).timeout
	var pct: float = guide.get_node("InkMark").progress
	check(pct > 0 and pct < 1.0, "red ink travels across selected text")
	await photograph("03-确认划线")
	await create_timer(0.26).timeout
	check(paused and home.panels.page == "tutorial", "tutorial opens without starting a run")
	await process_frame
	await photograph("04-新手引导")
	var tutorials = home.panels.content.get_children().filter(func(n): return n.get_script() == preload("res://tutorial.gd"))
	check(tutorials.size() == 1,"interactive tutorial loaded")
	if tutorials.size() == 1:
		var lesson = tutorials[0]
		await try_lesson(lesson,0,[0,0,0,0,0,1,0,0,0,0,0])
		await try_lesson(lesson,1,[2,1,0,0,0,0,0,1])
		await try_lesson(lesson,2,[3,0,0,0,5,1,0,0,1,1,0,0])
		check(lesson.duel.won,"a stamped diamond wins the practice wager")
		await try_lesson(lesson,3,[0,0,0,0,1,0,0,0,0,0,0,0,0,0,0])
		check(lesson.completed.size() == 4 and home.panels.journey == null,"all practice stays separate from a run")
	key(KEY_ESCAPE)
	check(not paused and guide.has_focus(), "closing guide restores keyboard focus")
	prefs.set_language("en")
	await process_frame
	check(guide.text == "Tutorial" and home.get_node("Menu/Title").text == "The Devil’s Scorn", "English title and choices")
	print("Title art and navigation: ", failures, " failures.")
	quit(1 if failures else 0)
