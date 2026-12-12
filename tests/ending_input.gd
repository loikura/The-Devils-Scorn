extends SceneTree
## Restore only the approach. The two decisions and the first combat round
## pass through Main.tscn's visible controls, including scroll/clipping and hit tests.
const Replay = preload("res://core/replay.gd")
const Run = preload("res://core/run.gd")
const Spread = preload("res://chapter_spread.gd")
const APPROACH := {
	"version":16, "seed":4064,
	"actions":[
		"pick_origin","origin:sheriff","visit:cart","talk","tip","trade","buy",
		"visit:gate","side_gate","visit:imp","share_bread","visit:imp","road_leave",
		"visit:toll","toll_password","visit:bell_warden","slip_past","visit:boss","visit:fork_out",
		"chapter:昨日法庭","visit:cart","talk","road_leave","visit:gate","side_gate",
		"visit:toll","toll_password","visit:bell_warden","slip_past","visit:boss","visit:fork_out",
		"chapter:枕下海","visit:cart","talk","road_leave","visit:gate","side_gate",
		"visit:toll","toll_password","visit:boss"
	]
}
var failures := 0
var expected_pixels := Vector2i.ZERO

func expect(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		push_error(message)
	return ok

func capture(title: String) -> void:
	await process_frame
	var ui = current_scene
	var screen := root.get_visible_rect()
	var view: Rect2 = ui.world.get_global_rect()
	var dock: Rect2 = ui.dock.get_global_rect()
	expect(absf(view.size.y/screen.size.y-.75)<.005 and absf(view.end.y-dock.position.y)<2 and dock.end.y<=screen.end.y+1,"fixed bottom dock for "+title)
	var folder := OS.get_environment("SCORN_CAPTURE_DIR")
	if folder.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if expected_pixels!=Vector2i.ZERO: expect(frame.get_size()==expected_pixels,"full native resolution "+title)
	expect(frame.save_png(folder.path_join(title+".png"))==OK,"captured "+title)

func visible_copy(words: String) -> bool:
	if words.strip_edges().is_empty(): return false
	var area: Rect2 = current_scene.notes.get_global_rect().intersection(root.get_visible_rect())
	for node in current_scene.details.find_children("*","Label",true,false):
		if node.is_visible_in_tree() and node.text.contains(words) and area.has_point(node.get_global_rect().get_center()): return true
	return false

func click(prefix: String) -> bool:
	await process_frame
	var target: Button
	for node in current_scene.box.find_children("*","Button",true,false):
		if node.is_visible_in_tree() and not node.disabled and node.text.begins_with(prefix):
			target = node
			break
	if not expect(target!=null,"enabled button "+prefix): return false
	var parent := target.get_parent()
	while parent:
		if parent is ScrollContainer: parent.ensure_control_visible(target)
		parent = parent.get_parent()
	await process_frame
	var point := target.get_global_rect().get_center()
	return await click_point(point,prefix)

func click_point(point: Vector2, label: String) -> bool:
	if not expect(root.get_visible_rect().has_point(point),"click in viewport "+label): return false
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event,true)
	await process_frame
	return true

# Opt-in long test. M opens the map and all decisions go through mouse clicks.
func play_from_start() -> void:
	var ui = current_scene
	if not await click("傲慢的警长") or not await click("以此身份独自出发"): return
	var g = ui.game
	var path: Array = APPROACH.actions.slice(2)
	path.append("final_answer")
	for action in path:
		var before: int = g.history.size()
		if action.begins_with("visit:"):
			var road = g.road.fork_map if g.stage==Run.Stage.FORK else g.road
			var id: String = action.get_slice(":",1)
			var label: String = road.stop_name(id)
			var key := InputEventKey.new()
			key.keycode = KEY_M
			key.pressed = true
			root.push_input(key,true)
			key.pressed = false
			root.push_input(key,true)
			await process_frame
			await process_frame
			if not expect(ui.panels.page=="map","open map at "+label): return
			var marker: Label
			for node in ui.panels.content.find_children("*","Label",true,false):
				if node.text == label: marker=node
			if not expect(marker!=null and marker.is_visible_in_tree(),"accessible map label "+label): return
			var at: Vector2 = marker.get_global_rect().get_center()
			if not await click_point(at,label): return
			for frame in 450:
				if g.history.size()>before: break
				await process_frame
			if not expect(not paused,"map action "+label): return
			if id=="imp" and Run.Finale.TOP not in g.members.sheriff.items: await capture("06-无心小鬼")
		elif action.begins_with("chapter:"):
			if not await click(action.get_slice(":",1)): return
		else:
			var button: Button
			for node in ui.box.find_children("*","Button",true,false):
				if node.is_visible_in_tree() and not node.disabled and node.get_meta("encounter_action","")==action:
					button=node
					break
			if not expect(button!=null,"reachable "+str(action)+" in "+str(g.options().keys())): return
			print(g.road.chapter," · ",button.text)
			if not await click(button.text): return
		if not expect(g.history.size()==before+1 and g.history.back()==action,"expected "+str(action)+" after "+str(g.history.back())): return
	if not expect(g.stage==Run.Stage.END and g.ending == Run.Finale.STRANGERS["听针人"].ending,"complete walking ending"): return
	print("All ",g.history.size()," choices from origin to ending succeeded without loading a replay.")

func fork() -> void:
	var record: Dictionary = APPROACH.duplicate(true)
	record.actions = record.actions.slice(0,record.actions.find("chapter:枕下海"))
	var ui = current_scene
	# Restore identical history for each window. Clicking either side must submit its own chapter.
	for side in 2:
		var recovered := Replay.restore(record)
		if not expect(recovered.has("run"),"approach the last chapter fork"): return
		ui.game = recovered.run
		ui.draw_screen()
		await process_frame
		await process_frame
		var g = ui.game
		if not expect(g.stage==Run.Stage.CHAPTER_CHOICE and g.history.back()=="visit:fork_out","chapter fork at the second exit"): return
		var spread
		for child in ui.world.get_children():
			if child.get_script()==Spread: spread = child
		if not expect(spread!=null and spread.options==g.chapters.offered and spread.options.size()==2 and spread.options[0]!=spread.options[1] and "枕下海" in spread.options,"two distinct offered chapters including Pillow Sea"): return
		var chapter: String = spread.options[side]
		if side==0: await capture("07-章节岔路")
		if DisplayServer.get_name()=="headless":
			if not await click(chapter): return
		else:
			await RenderingServer.frame_post_draw
			if not expect(spread.windows.size()==2 and not spread.windows[0].intersects(spread.windows[1]),"two distinct window hit regions"): return
			var rect: Rect2 = spread.windows[side]
			if not await click_point(spread.global_position+rect.get_center(),chapter): return
		expect(g.stage==Run.Stage.ROAD and g.road.chapter==chapter and g.history.back()=="chapter:"+chapter,"window enters "+chapter)
		if chapter=="枕下海": expect(g.road.finale=="听针人" and Run.Finale.TOP in g.members.sheriff.items,"dream chapter keeps the imp’s gift")

func gate() -> bool:
	var result := Replay.restore(APPROACH)
	if not expect(result.has("run"),"seed 4064 approach: "+str(result.get("error",""))): return false
	var ui = current_scene
	ui.game = result.run
	ui.draw_screen()
	await process_frame
	await process_frame
	var g = ui.game
	var meeting: Dictionary = g.final_gate()
	if not expect(g.stage==Run.Stage.BOSS and meeting.get("name")=="听针人" and g.road.chapter=="枕下海","reached the Needle Listener"): return false
	expect(Run.Finale.TOP in g.members.sheriff.items and g.can_choose("battle") and g.can_choose("final_answer"),"both routes available with the imp’s top")
	expect(visible_copy(meeting.line) and visible_copy(meeting.hint),"the gate displays the stranger’s words and clue")
	return true

func fight() -> void:
	if not await gate(): return
	await capture("07-枕下海")
	if not await click("战斗"): return
	var g = current_scene.game
	if not expect(g.stage==Run.Stage.BATTLE and g.battle.finale=="听针人","choose combat at the final gate"): return
	if not await click("按此阵容开战"): return
	var battle = g.battle
	if not expect(battle.phase==battle.Phase.ACTIVE and battle.units.has("boss") and battle.units.boss.name=="听针人" and "boss" in battle.living(1),"named boss in active enemy line"): return
	await capture("08-听针人")
	for i in 4:
		if not await click("防御"): return
	if not await click("收手"): return
	expect("听针人落下一根针。" in battle.journal,"the boss actually acts in the first round")
	expect("battle" in g.history and "final_answer" not in g.history,"combat did not use the shortcut")

func wake() -> void:
	if not await gate(): return
	if not await click("放下停转的陀螺"): return
	var g = current_scene.game
	if not expect(g.stage==Run.Stage.END and g.battle==null and g.history.back()=="final_answer" and "battle" not in g.history,"the same gate resolves without combat"): return
	await process_frame
	await process_frame
	expect(g.ending==Run.Finale.STRANGERS["听针人"].ending and visible_copy(g.ending),"render the waking ending")
	await capture("09-结局")

func verify() -> void:
	if DisplayServer.get_name()!="headless":
		await process_frame
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--test-window="):
				var dims := arg.trim_prefix("--test-window=").split("x")
				expected_pixels = Vector2i(int(dims[0]),int(dims[1]))
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
				DisplayServer.window_set_size(expected_pixels)
				DisplayServer.window_set_position(Vector2i(-8500,-8500))
				await process_frame
				await process_frame
	root.get_node("Preferences").set_language("zh")
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	if "--journey-seed=4064" in OS.get_cmdline_user_args():
		expect(current_scene.game.initial_seed==4064 and current_scene.pawn_path=="user://preview-pawn.cfg","seeded preview uses a separate ledger")
		if "--walk-test" in OS.get_cmdline_user_args():
			await play_from_start()
			if failures:
				quit(1)
				return
	await fork()
	await fight()
	await wake()
	print("Dream gate mouse routes: ",failures," failures.")
	quit(1 if failures else 0)

func _initialize() -> void:
	call_deferred("verify")
