extends SceneTree
## Input travels through the same viewport and buttons as a mouse. No direct Run.choose calls.
var problems := 0

func expect(ok: bool, reason: String) -> bool:
	if not ok:
		problems += 1
		push_error(reason)
	return ok

func screenshot(name_: String) -> void:
	var dir := OS.get_environment("SCORN_CAPTURE_DIR")
	if dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(dir.path_join(name_+".png"))==OK,"capture "+name_)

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
	for i in 10:
		if current_scene and current_scene.scene_file_path == "res://Main.tscn": break
		await process_frame
	if not await press("扒手") or not await press("以此身份独自出发"): return false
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
	if not await walk(ui.Run.Stage.CABINET,"走向"+str(ui.game.road.stop_name("cabinet"))): return
	await screenshot("02-橱窗")
	if not await press("屠夫的眼球"): return
	if not await walk(ui.Run.Stage.CART,"走向熄火的蒸汽列车"): return
	if not await press("交易") or not await press("屠夫的眼球"): return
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
	if not await walk(ui.Run.Stage.CART,"走向熄火的蒸汽列车"): return
	if not await press("战斗") or not await press("按此阵容开战"): return
	await screenshot("05-战斗")
	if not await press("攻击"): return
	if DisplayServer.get_name() == "headless":
		if not await press("匕首普攻"): return
	else:
		await RenderingServer.frame_post_draw
		var board
		for node in ui.box.get_children():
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
	await journey()
	print("First session: ",problems," failures.")
	quit(1 if problems else 0)

func _initialize() -> void: call_deferred("verify")
