extends SceneTree
## Visual fixtures. Use ending_input for a natural full journey; here party size is forced to stress the layout.
const Run = preload("res://core/run.gd")
const Gallery = preload("res://gallery.gd")
var failures := 0
var shots := ""
var backgrounds := {}

func verify(ok: bool, what: String) -> bool:
	if not ok:
		failures += 1
		push_error(what)
	return ok

func photograph(id: String) -> void:
	await process_frame
	await process_frame
	if shots.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	verify(frame.save_png(shots.path_join(id+".png"))==OK,id)

func exercise(chapter: String) -> void:
	var g := Run.new(5,"",true)
	g.choose("pick_origin")
	g.choose("origin:sheriff")
	g.begin_chapter(g.chapters.offered.front())
	g.begin_chapter(chapter)
	g.road.progress = 2
	g.road.creatures.toll_clear = true
	g.road.x = g.road.STOPS.boss
	g.members.thief = Run.Characters.make("thief",g.rng,true)
	g.members.scavenger = Run.Characters.make("scavenger",g.rng,true)
	var key := Gallery.region(chapter)
	verify(not backgrounds.has(key),"distinct stage "+key)
	backgrounds[key] = true
	for letter in chapter:
		if letter!="·": verify(Gallery.display_font().has_char(letter.unicode_at(0)),"brush font "+letter)
	var name_: String = g.road.finale
	verify(preload("res://ink_actor.gd").portrait(name_)!=null,"individual actor "+name_)
	if not verify(g.choose("visit:boss") and g.final_gate().get("name","")==name_,"meet "+name_): return
	current_scene.game = g
	current_scene.draw_screen()
	await photograph(chapter+"-初见")
	if not verify(g.choose("battle") and g.choose("line:sheriff,scavenger,thief") and g.choose("begin"),"three-person formation"): return
	var b = g.battle
	verify(b.living(0).size()==3 and b.living(1).size()==3,"full rows for "+chapter)
	current_scene.draw_screen()
	await photograph(chapter+"-战斗")
	var field = current_scene.world.get_child(0).stage
	verify(field.chapter==chapter and field.model.get_child_count()>4 and field.camera.current,"live set "+chapter)
	if DisplayServer.get_name()!="headless":
		for id in ["guard","archer"]:
			verify(field.cast[id].key==b.Finale.ENTOURAGE[name_][0],"themed escort "+id)
			verify(b.units[id].name==b.Finale.follower(name_,id),"matching names on roster")
		verify(field.cast.boss.key==Gallery.FINAL[name_],"actor in play "+name_)
	if DisplayServer.get_name()!="headless":
		var board = current_scene.world.get_child(0)
		var visible := Rect2(Vector2.ZERO,board.size)
		for rect in board.hit_areas.values(): verify(visible.encloses(rect),"target inside scene "+chapter)

func run() -> void:
	root.get_node("Preferences").set_language("zh")
	shots = OS.get_environment("SCORN_CAPTURE_DIR")
	if DisplayServer.get_name()!="headless":
		for arg in OS.get_cmdline_user_args():
			if not arg.begins_with("--test-window="): continue
			var dims := arg.trim_prefix("--test-window=").split("x")
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
			DisplayServer.window_set_size(Vector2i(int(dims[0]),int(dims[1])))
			DisplayServer.window_set_position(Vector2i(-8500,-8500))
			await process_frame
			await process_frame
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	for chapter in Run.Chapters.FINALS: await exercise(chapter)
	print("Six final scenes, 3v3: ",failures," failures.")
	quit(1 if failures else 0)

func _initialize() -> void: call_deferred("run")
