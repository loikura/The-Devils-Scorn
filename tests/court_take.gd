extends SceneTree
## Optional footage capture from the actual game. Run with --fixed-fps 60
## --script ... -- --rehearse and VIGIL_PROOF pointing at a scratch folder.
var destination:=OS.get_environment("VIGIL_PROOF")
var ui
var stream:FileAccess
var seen:=0
var failures:=0

func _initialize()->void:
	call_deferred("shoot")

func collect(count:int)->void:
	for i in count:
		await RenderingServer.frame_post_draw
		if i%3==0 and stream:
			var image:=root.get_texture().get_image()
			image.resize(832,468,Image.INTERPOLATE_BILINEAR)
			image.convert(Image.FORMAT_RGB8)
			stream.store_buffer(image.get_data())
			seen+=1

func apply_action(name_:String)->void:
	if not ui.game.can_choose(name_):
		failures+=1
		push_error("unavailable "+name_+" : "+str(ui.game.options()))
		return
	ui.act(name_)

func shoot()->void:
	if DisplayServer.get_name()=="headless" or destination.is_empty():
		quit(1)
		return
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.position=Vector2i(-5000,-5000)
	root.size=Vector2i(1664,936)
	stream=FileAccess.open(destination.path_join("reel.rgb"),FileAccess.WRITE)
	if not stream:
		quit(2)
		return
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	await scene_changed
	ui=current_scene
	await collect(57)
	apply_action("basic:boss")
	await collect(54)
	apply_action("defend")
	await collect(45)
	apply_action("end_turn")
	await collect(117)
	apply_action("skill0:boss")
	await collect(63)
	stream.close()
	print("COURT ",seen," frames, failures ",failures)
	quit(1 if failures else 0)
