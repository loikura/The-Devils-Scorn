extends SceneTree
const Story = preload("res://paper_world.gd")
const Road = preload("res://core/road.gd")
const Fork = preload("res://core/fork_map.gd")
const Chapters = preload("res://core/chapters.gd")
var folder := OS.get_environment("PAPER_PROBE")
var failures := 0

func check(ok:bool, context:String) -> void:
	if ok: return
	failures += 1
	push_error(context)

func _initialize() -> void: call_deferred("verify")

func photograph(chapter:String,mode:String,x:=0.,angle:=0.) -> void:
	var time := Time.get_ticks_msec()
	var test := Story.build(chapter,mode)
	var context := chapter+"/"+mode
	check(test.find_children("*","Camera3D",true,false).is_empty(),context+" must leave camera ownership to the stage")
	check(test.find_children("*","WorldEnvironment",true,false).size()==1,context+" needs one environment")
	check(not test.find_children("*","DirectionalLight3D",true,false).is_empty(),context+" has no key light")
	var sculpted := false
	for part: MeshInstance3D in test.find_children("*","MeshInstance3D",true,false):
		if part.mesh is ArrayMesh and part.mesh.get_surface_count()>0:
			sculpted = true
			break
	check(sculpted,context+" has no 3D scenery")
	var walking := mode in ["road","fork"]
	if walking:
		var stops: Dictionary = Fork.STOPS if mode=="fork" else Road.STOPS
		var net = Road.Trail.for_region(chapter,mode=="fork")
		for id in stops:
			if id=="post" and chapter!="借火驿道": continue
			if id=="court" and chapter!="昨日法庭": continue
			if id=="grave" and chapter!="预葬墓园": continue
			if id=="altar": continue
			var prop := Story.landmark(id,chapter)
			check(prop.get_child_count()>0,context+" has empty landmark "+id)
			prop.position.x = stops[id]*Road.Trail.STEP
			prop.position.z = net.addresses[id].y*Road.Trail.STEP+net.offsets[id]-(5.74 if id in Road.Trail.NEAR else -6.27)
			test.add_child(prop)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = (26.4 if walking else (13.5 if mode=="battle" else 8.5))
	test.add_child(camera)
	var target := Vector3(x,1.66 if walking else 1.59 if mode=="battle" else 1.05,0)
	camera.position = target+Vector3(0,13.88,30.).rotated(Vector3.UP,angle) if walking else Vector3(0,4,12) if mode=="battle" else Vector3(0,2.75,12)
	root.add_child(test)
	camera.look_at(target)
	camera.current = true
	var begin := Time.get_ticks_msec()-time
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		if not folder.is_empty():
			var path := folder.path_join(chapter+mode+str(int(angle*90))+".png")
			check(root.get_texture().get_image().save_png(path)==OK,"Could not write "+path)
	print(chapter," ",mode," ms ",begin," batches ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	root.remove_child(test)
	test.queue_free()
	await process_frame

func verify() -> void:
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
		DisplayServer.window_set_size(Vector2i(1278,540))
		DisplayServer.window_set_position(Vector2i(-8400,-8200))
		await process_frame
	root.msaa_3d = Viewport.MSAA_4X
	await photograph("借火驿道","road",2.5)
	await photograph("借火驿道","road",17.,2.41)
	await photograph("借火驿道","battle")
	await photograph("借火驿道","train")
	if "--all" in OS.get_cmdline_user_args():
		await photograph("借火驿道","fork",17.)
		await photograph("借火驿道","road",20.,PI)
		await photograph("借火驿道","road",36.,PI*.5)
		await photograph("借火驿道","road",84.,PI*1.5)
		for chapter in ["昨日法庭","预葬墓园"]+Chapters.FINALS.keys():
			await photograph(chapter,"battle")
			await photograph(chapter,"road",2.5)
			await photograph(chapter,"encounter")
	quit(1 if failures else 0)
