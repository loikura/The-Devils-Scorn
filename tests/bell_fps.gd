extends SceneTree
## Offscreen verification. Render at the actual window resolution, time complete
## engine frames, and exclude the synchronous image readbacks from the samples.
const OUTPUT := Vector2i(1920,1080)
const EXPECTED := Vector2i(1920,810)
const SAMPLES := 300
var output := OS.get_environment("BELL_CAPTURE")
var failures := 0

func _initialize() -> void:
	call_deferred("bench")

func check(valid: bool, reason: String) -> bool:
	if not valid:
		push_error(reason)
		failures += 1
	return valid

func sample(label_text: String, viewport: SubViewport) -> void:
	for i in 6: await RenderingServer.frame_post_draw
	var actual := viewport.get_texture().get_image()
	var window := root.get_texture().get_image()
	print(label_text," root=",window.get_size()," viewport=",viewport.size," readback=",actual.get_size())
	check(actual.get_size() == EXPECTED and viewport.size == EXPECTED,label_text+" 3D resolution mismatch")
	check(root.size == OUTPUT and window.get_size() == OUTPUT,label_text+" window resolution mismatch")
	if output != "":
		check(actual.save_png(output.path_join(label_text+"-scene.png"))==OK,"save "+label_text+" scene")
		check(window.save_png(output.path_join(label_text+".png"))==OK,"save "+label_text+" full frame")

func measure(label_text: String, walker=null) -> void:
	for i in 35: await RenderingServer.frame_post_draw
	var intervals := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	var prev := start
	var over := 0
	if walker and not check(walker.go_to(walker.AISLE),"no route to aisle"): return
	while intervals.size()<SAMPLES if not walker else not walker.steps.is_empty():
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var dt := (now-prev)*.001
		intervals.append(dt)
		prev=now
		if dt>1000./60.:
			over+=1
			if over<=8: print("slow frame ", label_text, " ",dt," ms at ",walker.at if walker else Vector2.ZERO, " n=",intervals.size())
		if not check(prev-start<25_000_000,label_text+" timeout"): return
	var n := intervals.size()
	if not check(n>0,label_text+" no frames"):return
	intervals.sort()
	print(label_text,"  %.1f avg FPS, p50 %.2f ms, p95 %.2f ms, p99 %.2f ms, max %.2f ms, >16.67 ms %d/%d" % [
		n*1e6/(prev-start),intervals[n/2],intervals[int(.95*n)],intervals[int(.99*n)],intervals[-1],over,n])

func bench() -> void:
	if DisplayServer.get_name()=="headless":
		print("Skipped. This test requires a rendering device.")
		quit(0)
		return
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.position=Vector2i(-6000,-6000)
	root.size=OUTPUT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	set_meta("play_knock",true)
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	var ui=current_scene
	ui.act("gift_hand")
	var w=ui.chapel_view.walk
	await sample("Courtyard",w.viewport)
	await measure("Courtyard")
	await measure("Walk",w)
	check(w.inside and w.at.distance_to(w.AISLE)<.05,"not in aisle")
	await sample("Nave",w.viewport)
	await measure("Nave")
	if not check(w.go_to(w.SITES.warden,"warden"),"cannot reach keeper"):
		quit(1)
		return
	while not w.steps.is_empty(): await RenderingServer.frame_post_draw
	if not check(ui.game.chapel.topic=="warden","missing keeper"):
		quit(1)
		return
	ui.act("chapel_fight")
	ui.act("line:scavenger")
	ui.act("begin")
	if not check(ui.game.stage==ui.game.Stage.BATTLE and ui.game.battle.phase==ui.game.battle.Phase.ACTIVE,"no battle"):
		quit(1)
		return
	var combat=ui.get_node("LiveStage")
	await sample("Battle",combat)
	await measure("Battle")
	print("Resolution and frame checks: ",failures," failures")
	quit(int(failures!=0))
