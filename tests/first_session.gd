extends SceneTree
## Input travels through the same viewport and buttons as a mouse. No direct Run.choose calls.
var problems := 0
var expected_pixels := Vector2i.ZERO

func expect(ok: bool, reason: String) -> bool:
	if not ok:
		problems += 1
		push_error(reason)
	return ok

func screenshot(name_: String) -> void:
	var ui = current_scene
	if ui and ui.get("world") is Control and ui.world.visible:
		var view: Rect2 = ui.world.get_global_rect()
		var dock: Rect2 = ui.dock.get_global_rect()
		var screen := root.get_visible_rect().size
		expect(absf(view.size.y/screen.y-.75)<.005 and absf(view.end.y-dock.position.y)<2 and dock.end.y<=screen.y+1,"fixed scene and bottom dock: "+name_)
	var dir := OS.get_environment("SCORN_CAPTURE_DIR")
	if dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if expected_pixels != Vector2i.ZERO: expect(frame.get_size()==expected_pixels,"native render size "+name_)
	expect(frame.save_png(dir.path_join(name_+".png"))==OK,"capture "+name_)

func press(prefix: String) -> bool:
	await process_frame
	var target: Button
	for node in current_scene.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.disabled and node.text.begins_with(prefix):
			target = node
			break
	if not expect(target!=null,"accessible button "+prefix): return false
	var holder := target.get_parent()
	while holder != null:
		if holder is ScrollContainer: holder.ensure_control_visible(target)
		holder = holder.get_parent()
	await process_frame
	var p := target.get_global_rect().get_center()
	if not expect(root.get_visible_rect().has_point(p),"button inside viewport "+prefix): return false
	var mouse := InputEventMouseMotion.new()
	mouse.position = p
	root.push_input(mouse,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.pressed = down
		root.push_input(event,true)
	await process_frame
	return true

func begin() -> bool:
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	root.get_node("Preferences").set_language("zh")
	if not await press("开始游戏"): return false
	if current_scene == null or current_scene.scene_file_path != "res://Main.tscn":
		await scene_changed
	if not await press("扒手"): return false
	await screenshot("00-职业")
	if not await press("以此身份独自出发"): return false
	return true

func walk(wait_for: int, prefix: String) -> bool:
	if not await press(prefix): return false
	for i in 320:
		if current_scene.game.stage == wait_for: return true
		await process_frame
	return expect(false,"click walks and arrives at "+prefix)

func journey() -> void:
	if not await begin(): return
	var ui = current_scene
	await screenshot("01-出发")
	for entry in ["行囊","地图"]:
		if not await press(entry): return
		expect(ui.panels.panel.get_global_rect().position.y >= ui.world.get_global_rect().end.y-1,"drawer below the scene")
		await screenshot("06-"+entry)
		if not await press("返回游戏"): return
	if not await walk(ui.Run.Stage.CABINET,"走向"+str(ui.game.road.stop_name("cabinet"))): return
	await screenshot("02-橱窗")
	if not await press("屠夫的眼球"): return
	if not await walk(ui.Run.Stage.CART,"走向熄火的蒸汽列车"): return
	await screenshot("02-初见")
	if not await press("交易") or not await press("屠夫的眼球"): return
	await screenshot("02-交易")
	expect(ui.game.Road.Goods.BONE in ui.game.road.stock,"player reveals a real sale item")
	if not await press("赌博") or not await press("扒手"): return
	expect(ui.game.stage==ui.Run.Stage.TABLE,"entered wager with chosen person")
	await screenshot("03-选物")
	if not await press("选取 ") or not await press("出牌"): return
	var t = ui.game.table
	var face: String = t.Cards.label(t.playable(0)[0])
	await screenshot("04-出牌")
	if not await press(face) or not await press("接受比较"): return
	expect(ui.game.table==null or t.round_no>1 or t.phase in [t.Phase.APPEAL,t.Phase.DONE] or t.ties>0,"hand compares or settles")
	if not await begin(): return
	ui = current_scene
	if not await press("地图"): return
	await process_frame
	var track: Label
	for label in ui.panels.content.find_children("*","Label",true,false):
		if label.text == "熄火的蒸汽列车": track=label
	if not expect(track!=null and track.is_visible_in_tree(),"railway is on the map"): return
	var at := track.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		root.push_input(event,true)
	for step in 320:
		if ui.game.stage==ui.Run.Stage.CART: break
		await process_frame
	if not expect(ui.game.stage==ui.Run.Stage.CART and not paused,"map closes and party walks to chosen unlocked stop"): return
	if not await press("战斗") or not await press("按此阵容开战"): return
	await screenshot("05-战斗")
	if not await press("攻击"): return
	if DisplayServer.get_name() == "headless":
		if not await press("匕首普攻"): return
	else:
		await RenderingServer.frame_post_draw
		var board
		for node in ui.world.get_children():
			if node.get_script() == ui.Surface: board = node
		if not expect(board!=null and board.hit_areas.has("basic:boss|boss"),"ordinary attack outlines the valid target"): return
		var local: Rect2 = board.hit_areas["basic:boss|boss"]
		var point: Vector2 = board.global_position+local.get_center()
		for down in [true,false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.position = point
			ev.pressed = down
			root.push_input(ev,true)
		await process_frame
	expect(ui.game.battle.units.boss.hp < ui.game.battle.units.boss.max_hp,"human route deals damage")
	print("Mouse journey complete.")

func verify() -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		print("Startup display mode ",DisplayServer.window_get_mode()," · ",DisplayServer.window_get_size())
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--test-window="):
				var dimensions := arg.trim_prefix("--test-window=").split("x")
				expected_pixels = Vector2i(int(dimensions[0]),int(dimensions[1]))
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
				DisplayServer.window_set_size(expected_pixels)
				DisplayServer.window_set_position(Vector2i(-8500,-8500))
				await process_frame
				await process_frame
	await journey()
	print("First session: ",problems," failures.")
	quit(1 if problems else 0)

func _initialize() -> void: call_deferred("verify")
