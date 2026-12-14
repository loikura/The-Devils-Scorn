extends SceneTree
const Run=preload("res://core/run.gd")
var out:=OS.get_environment("VIGIL_PROOF")
var ui
var g
var errors:=0
var trips:=0
func check(ok:bool,what:String)->bool:
	if not ok:
		errors+=1
		push_error(what)
	return ok

func capture(title:String)->void:
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	for i in 10:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(title+".png"))==OK,"PNG "+title)

func walk(id:String)->bool:
	var w=ui.atlas_view
	if not check(is_instance_valid(w) and w.targets.has(id),"Missing "+id):return false
	var target:Vector2=w.targets[id]
	var old:int=g.history.size()
	w.walk_to(id)
	for tick in 450:
		if w.path.is_empty():break
		w.move(Vector2.ZERO,.07,false)
	await process_frame
	await process_frame
	trips+=1
	if not check(g.history.size()>old,"Cannot reach "+id+" "+str(target)):return false
	return true

func press(action:String)->bool:
	if not check(g.can_choose(action),"Action "+action+" unavailable "+str(g.options())):return false
	ui.act(action)
	await process_frame
	return true

func play()->void:
	if not out.is_empty() and DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.borderless=true
		root.position=Vector2i(-5000,-5000)
		root.size=Vector2i(1920,1080)
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	await scene_changed
	ui=current_scene
	g=ui.game
	ui.preview_role("thief")
	await capture("00-picker")
	ui.box.get_child(0).commit.pressed.emit()
	await process_frame
	await process_frame
	if not check(g.yard!=null and is_instance_valid(ui.atlas_view),"grave boot"):return
	var w=ui.atlas_view
	print("Origin ",g.leader," seed ",ui.run_seed," occupants ",g.yard.people.size()," targets ",w.targets.size())
	print("Anchors: ",w.targets)
	for id in w.targets:
		check(w.paths.route(w.at,w.targets[id]).size()>0,"route "+id)
	await capture("01-gate")
	if not out.is_empty():
		var times:Array[float]=[]
		for j in 210:
			var start:=Time.get_ticks_usec()
			if j<85:w.move(Vector2.UP,1./60.,false)
			elif j<170:w.move(Vector2.DOWN,1./60.,false)
			await RenderingServer.frame_post_draw
			if j>=30:times.append((Time.get_ticks_usec()-start)/1000.)
		times.sort()
		print("GPU gate sample: ",times.size()," mean ms ",times.reduce(func(a,b):return a+b)/times.size()," p95 ms ",times[floori(times.size()*.95)]," >16.67ms ",times.filter(func(ms):return ms>16.67).size())
	w.panorama=true
	for i in 16:w.move(Vector2.ZERO,.06,false)
	await capture("02-bird")
	w.panorama=false
	for i in 16:w.move(Vector2.ZERO,.06,false)
	if not await walk("box_0"):return
	if not await walk("flat"):return
	await capture("03-interior")
	if not await walk("diary"):return
	if not await walk("bride"):return
	if not await press("inquire"):return
	for j in 14:ui.atlas_view.move(Vector2.ZERO,.045,false)
	await capture("04-talk")
	if not await press("return_book"):return
	check(g.yard.unlocked and "纸新郎" in g.members[g.leader].items,"key in 3")
	if not await walk("bride"):return
	if not await press("yard_bet"):return
	if not await press("thief"):return
	if not await press("take_0"):return
	await capture("11-draft")
	if not await press("take_2"):return
	for i in 50:
		if g.stage!=Run.Stage.TABLE:break
		var menu:Dictionary=g.options()
		var action:String=menu.keys()[0]
		for k:String in menu:
			if k in ["take_1","take_0","cards","compare","accept"] or k.begins_with("play_"):
				action=k
				break
		if not await press(action):return
	check(g.stage==Run.Stage.ROAD,"bet closed")
	if not await walk("door"):return
	if not await walk("gate_out"):return
	check(g.stage==Run.Stage.FORK,"peaceful passage")
	if not await walk("fork_out"):return
	if not await press("return_chapter"):return
	check("box_0" not in ui.atlas_view.targets and g.yard.unlocked,"return state")
	if not await walk("lodge"):return
	if not await walk("stele"):return
	await capture("05-stele")
	if not await press("unearth"):return
	for i in 24:ui.atlas_view.move(Vector2.ZERO,.05,false)
	await capture("06-grave")
	if not await press("duel_yard"):return
	await capture("07-preview")
	if not await press("begin"):return
	await capture("08-duel")
	for n in 50:
		if g.stage!=Run.Stage.BATTLE:break
		if not await press("basic:boss" if g.can_choose("basic:boss") else "end_turn"):return
	if not check(g.stage==Run.Stage.VERDICT,"combat victory "+str(g.stage)):return
	if not await press("mercy"):return
	check(g.yard.taken.has("digger"),"boss closed")
	ui.panels.open_page("map")
	await capture("10-map")
	ui.panels.close_page()
	ui.atlas_view.path=ui.atlas_view.paths.route(ui.atlas_view.at,Vector2(0,-7))
	for i in 104:ui.atlas_view.move(Vector2.ZERO,.06,false)
	await capture("12-rosace")
	if not await walk("enter_chapel"):return
	check(g.stage==Run.Stage.CHAPEL,"chapel entrance")
	await capture("09-chapel")
func run_tests()->void:
	await play()
	check(trips==11,"all walks completed")
	print("VIGIL tests ",trips," walks; failures ",errors)
	quit(1 if errors else 0)
func _initialize()->void:
	run_tests.call_deferred()
