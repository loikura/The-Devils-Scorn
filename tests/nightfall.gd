extends SceneTree
## Test actual chapter setup. The fixture moves no saves and rolls no gameplay RNG.
const Run := preload("res://core/run.gd")
const Weather := preload("res://night_weather.gd")
var errors := 0

func verify(ok: bool, label_: String) -> void:
	if not ok:
		errors += 1
		push_error(label_)

func snapshot(key: String) -> void:
	for i in 4: await process_frame
	var path := OS.get_environment("SCORN_NIGHT_VISIT")
	if DisplayServer.get_name()=="headless" or path.is_empty(): return
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(path.path_join(key+".png"))==OK,key)

func check_chapter(place: String) -> void:
	var run := Run.new(4064,"",true)
	for seed_value in range(4064,4180):
		run = Run.new(seed_value,"",true)
		run.choose("pick_origin")
		run.choose("origin:sheriff")
		if place in Run.Chapters.FINALS:
			run.begin_chapter(run.chapters.offered.front())
			run.begin_chapter(place)
		if run.road.chapter == place:
			print("Test seed ",seed_value," ",place)
			break
	verify(run.road.chapter==place, "ordinary chapter start")
	current_scene.game = run
	var rng: int = run.rng.state
	current_scene.draw_screen()
	await process_frame
	var voice = current_scene.score.voice
	verify(voice.stream.loop_end==voice.stream.mix_rate*24 and voice.bus=="Music","scene-specific loop")
	var road = current_scene.world.get_child(0)
	var air = road.stage.model.get_node("Air")
	verify(air.material_override.get_shader_parameter("weather")==Weather.PLAN[place][1],place)
	verify(road.stage.model.has_node("LittleMourner")==(place=="预葬墓园"),"mourner belongs only to the cemetery")
	if place=="预葬墓园":
		var ghost = road.stage.model.get_node("LittleMourner")
		verify(not ghost.sprite.visible,"quiet on entry")
		for i in 105:
			if ghost.age>=.67: break
			await process_frame
		verify(ghost.sprite.visible and ghost.sprite.texture!=null,"the little mourner emerges")
		await snapshot(place)
		for i in 152:
			if not ghost.sprite.visible: break
			await process_frame
		verify(not ghost.sprite.visible,"the ghost vanishes")
		await snapshot(place+"-散去")
	else:
		await snapshot(place)
	road.road.set_point(road.road.site("cart"))
	road.orbit(.59)
	await snapshot(place+"-回望")
	verify(run.rng.state==rng and run.stage==Run.Stage.ROAD,"no gameplay changes")
	current_scene.draw_screen()
	await process_frame
	verify(current_scene.world.get_child(0).stage.model.get_node("Air")==air,"HUD refresh keeps the atmosphere")
	verify(voice==current_scene.score.voice, "HUD refresh keeps the score")

func tour() -> void:
	root.get_node("Preferences").set_language("zh")
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
		DisplayServer.window_set_size(Vector2i(1280,720))
		DisplayServer.window_set_position(Vector2i(-8500,-8500))
		await process_frame
		await process_frame
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	for place in Run.Chapters.LEGACY_REGIONS+Run.Chapters.FINALS.keys():
		await check_chapter(place)
	print("Nine live chapter sets, cemetery timing and RNG: ",errors," failures")
	quit(1 if errors else 0)

func _initialize() -> void: call_deferred("tour")
