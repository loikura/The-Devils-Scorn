extends SceneTree
const N=205
var samples:=PackedFloat64Array()
var output:=OS.get_environment("ATLAS_PROOF")
var fails:=0

func _initialize()->void:
	probe.call_deferred()

func check(ok:bool,msg:String)->void:
	if ok:return
	push_error(msg)
	fails+=1

func capture(label:String)->void:
	if output.is_empty():return
	for n in 3:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.save_png(output.path_join(label+".png"))==OK,"image "+label)

func probe()->void:
	if DisplayServer.get_name()=="headless":
		quit(0)
		return
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.size=Vector2i(1920,1080)
	root.position=Vector2i(-5000,-5000)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var host=preload("res://future/survey.gd").new()
	root.add_child(host)
	host.change_party(3)
	for place in ["明日总装厂","预葬墓园","第零行","失页书库","借火驿道","岔路","无针钟楼"]:
		var entered:=Time.get_ticks_usec()
		host.visit(place)
		var walker=host.view
		walker.set_process(false)
		await RenderingServer.frame_post_draw
		var first:=Time.get_ticks_usec()-entered
		check(walker.port.size==Vector2i(1920,1080),"native size "+place)
		var start:Vector2=walker.at
		for j in 20:await RenderingServer.frame_post_draw
		samples.clear()
		var tick:=Time.get_ticks_usec()
		var misses:=0
		for j in N:
			if j%70==0:
				walker.path=walker.paths.route(walker.at,[Vector2(-5,2),Vector2(-.75,-2.),Vector2(5,-4.)][j/70])
			walker.move(Vector2.ZERO,1./60.,true)
			await RenderingServer.frame_post_draw
			var stamp:=Time.get_ticks_usec()
			var dt:float=(stamp-tick)/1000.
			samples.append(dt)
			tick=stamp
			if dt>16.667:misses+=1
		check(walker.at.distance_squared_to(start)>1.,"walk "+place)
		samples.sort()
		print(place," enter %.1f ms p50 %.2f p95 %.2f p99 %.2f max %.2f >16.67 ms %d/%d" % [first/1000.,samples[N/2],samples[int(N*.95)],samples[int(N*.99)],samples[-1],misses,N])
		await capture("moving-"+place)
	host.queue_free()
	await process_frame
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	current_scene.get_node("Menu/StartGame").pressed.emit()
	await scene_changed
	current_scene.preview_role("swindler")
	for i in 20:await process_frame
	await capture("picker")
	var actor=current_scene.find_child("Walker",true,false)
	check(actor!=null and actor.texture.get_width()==256,"256-px character picker")
	if actor:
		var tex=actor.texture
		for i in 24:
			await create_timer(.015).timeout
			if tex!=actor.texture:break
		check(tex!=actor.texture,"animated preview")
	print("GPU verification failures ",fails)
	quit(1 if fails else 0)
