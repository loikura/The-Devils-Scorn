extends SceneTree
## Exercise actual backing-texture dimensions at each window size. This also
## catches accidental double multiplication by a HiDPI display scale.
const SIZES := [Vector2i(1280,720),Vector2i(1600,900),Vector2i(2560,1080),Vector2i(1920,1080)]
var failures:=0

func _initialize() -> void:
	call_deferred("verify")

func check(ok:bool,message:String) -> void:
	if not ok:
		push_error(message)
		failures+=1

func check_size(label_text:String, viewport:SubViewport, expected:Vector2i)->void:
	var frame:=viewport.get_texture().get_image()
	print(label_text," at ",root.size," rendered ",frame.get_size()," expected ",expected)
	check(frame.get_size()==expected,label_text+" render target")
	check(viewport.size==expected,label_text+" allocation")

func resize_to(wh:Vector2i)->void:
	root.size=wh
	for i in 6: await RenderingServer.frame_post_draw
	check(root.size==wh and root.get_texture().get_image().get_size()==wh,"window capture size")

func sweep(text:String, vp:SubViewport)->void:
	for wh in SIZES:
		await resize_to(wh)
		check_size(text,vp,Vector2i(wh.x,wh.y*3/4))

func verify()->void:
	if DisplayServer.get_name()=="headless":
		print("Skipped. This test requires a rendering device.")
		quit()
		return
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.position=Vector2i(-6000,-6000)
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	var ui=current_scene
	var theatre=ui.box.get_child(0).miniature
	for wh in SIZES:
		await resize_to(wh)
		var density:float=float(wh.y)/root.get_visible_rect().size.y
		var length:=332*clampi(roundi(theatre.frame.size.y*density/332.),1,3)
		check_size("Selection",theatre.view,Vector2i.ONE*length)
	set_meta("play_knock",true)
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	ui=current_scene
	var w=ui.chapel_view.walk
	await sweep("Exploration",w.viewport)
	ui.act("see:warden")
	ui.act("chapel_fight")
	ui.act("line:scavenger")
	ui.act("begin")
	await sweep("Battle",ui.get_node("LiveStage"))
	# Simulate the preview catalog and other hosts that resize a control.
	ui.world.scale=Vector2(.75,.75)
	await resize_to(Vector2i(1600,900))
	check_size("Scaled battle",ui.get_node("LiveStage"),Vector2i(1200,506))
	print("High DPI checks: ",failures," failures")
	quit(int(failures!=0))
