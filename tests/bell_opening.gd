extends SceneTree
var output:=OS.get_environment("BELL_SHOTS")
var fail:=0
var ui
var notes:={}
func _initialize(): call_deferred("start")
func check(ok:bool,description:String):
	if ok: return
	push_error(description)
	fail+=1
func snap(id:String):
	for k in 5: await process_frame
	if output!="" and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output.path_join(id+".png"))
	for child in [ui.scroll,ui.notes]:
		if child.get_v_scroll_bar().visible: print("SCROLL ",id," ",child.name)
func press(words:String):
	for k in 3: await process_frame
	for node in ui.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.disabled and node.text==words:
			var rect:Rect2=node.get_global_rect()
			var pos:Vector2=rect.get_center()
			check(root.get_visible_rect().has_point(pos),"offscreen "+words)
			for down in [true,false]:
				var event:=InputEventMouseButton.new()
				event.button_index=MOUSE_BUTTON_LEFT
				event.position=pos
				event.pressed=down
				root.push_input(event,true)
			await process_frame
			return true
	check(false,"missing: "+words)
	return false
func arrive(max_time:=510):
	var walk=ui.chapel_view.walk
	for i in max_time:
		if walk.steps.is_empty():break
		walk.walk(.042)
		walk.render(.042)
		if i%3==0:await process_frame
	check(walk.steps.is_empty(),"walk timeout")
	await process_frame
func start():
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.borderless=true
		root.size=Vector2i(1920,1080)
		root.position=Vector2i(-6000,-6000)
		for i in 3: await process_frame
		print("Opening viewport ",root.size)
	set_meta("play_knock",true)
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	ui=current_scene
	var game=ui.game
	check(game.stage==game.Stage.CHAPEL,"Opening missed")
	await snap("start")
	var keep=ui.chapel_view.walk
	await press("牵它的手")
	check(game.chapel.invitation=="gift_hand" and game.chapel.known_name and game.chapel.heard.has(1),"hand clue")
	check(keep==ui.chapel_view.walk,"lost the scene")
	await snap("hand")
	await press("进礼拜堂")
	for i in 45:
		keep.walk(.042)
		keep.render(.042)
		if i%4==0: await process_frame
	await snap("fork")
	await arrive()
	for i in 35:keep.render(.033)
	await snap("hall")
	await press("兔纹棺")
	await arrive()
	check(game.chapel.topic=="coffin_2","coffin 2")
	await snap("rabbit")
	await press("继续探索")
	await press("鹿纹棺")
	await arrive()
	await press("继续探索")
	await press("找守夜人")
	await arrive()
	await snap("meet")
	for key in ["交流","说出死者的名字","禾生","鸦","兔","鹿"]:
		await press(key)
	check(game.chapel.route=="talk","failed dialogue")
	await snap("open")
	await press("走开")
	await press("去地下室")
	await arrive()
	await press("沿梯下去")
	check(game.chapel.stock.is_empty(),"missed reward")
	await snap("cellar")
	await press("继续探索")
	await press("回到墓园主路")
	check(game.stage==game.Stage.ROAD,"leave")
	await press("守夜礼拜堂")
	check(game.stage==game.Stage.CHAPEL and game.chapel.stock.is_empty(),"reenter")
	await snap("return")
	print("PLAYABLE ",fail," failures")
	quit(fail)
