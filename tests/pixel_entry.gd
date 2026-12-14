extends SceneTree
## Fixture uses the real title, origin controls, pause drawers, atlas walking
## and Run actions. Each command-line scenario starts in its own process.
const Run := preload("res://core/run.gd")
var ui
var errors := 0
var steps := 0
var stops := 0
var output := OS.get_environment("PIXEL_ENTRY_CAPTURE")

func capture(label: String) -> void:
	if output == "" or DisplayServer.get_name()=="headless": return
	for frame in 4: await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(output.path_join(label+".png"))==OK,label)

func check(ok: bool, label: String) -> bool:
	if not ok:
		errors += 1
		push_error(label)
	return ok

func press_key(code: Key) -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		root.push_input(key)

func atlas_button(parent: Control, id: String) -> Button:
	for b in parent.find_children("*","Button",true,false):
		if b.get_meta("atlas_stop","")==id: return b
	return null

func panels() -> void:
	var view = ui.atlas_view
	var start: Vector2 = view.at
	press_key(KEY_TAB)
	await process_frame
	check(paused and ui.panels.page=="inventory" and not view.can_process(),"inventory freezes movement")
	press_key(KEY_M)
	await process_frame
	check(paused and ui.panels.page=="map" and not view.can_process(),"switch drawers without unpausing")
	check(is_instance_valid(ui.panels.content.find_child("AtlasDiagram",true,false)),"real map drawer")
	await capture("atlas-map")
	check(view.at==start,"party stays put under overlay")
	for id in view.stops:
		check(view.targets.has(id) and is_instance_valid(atlas_button(ui.panels.content,id)),"navigable target "+str(id))
	press_key(KEY_ESCAPE)
	await process_frame
	check(not paused and ui.panels.page=="" and view.can_process() and not ui.dock.visible and ui.note.visible,"restore unobstructed exploration")
	view.move(Vector2.UP,1./30.,true)
	check(view.at!=start,"movement resumes after drawers")

func walk(id: String, drawer := false) -> bool:
	var map = ui.atlas_view
	if not check(is_instance_valid(map) and map.targets.has(id),"missing destination "+id): return false
	var where: String = ui.atlas_key
	var history: int = ui.game.history.size()
	var target: Vector2 = map.targets[id]
	if not check(not ui.dock.visible and ui.box.get_child_count()==0,"no field buttons"):return false
	press_key(KEY_M)
	await process_frame
	var b := atlas_button(ui.panels.content,id)
	if not check(is_instance_valid(b),"missing map destination "+id): return false
	if id == "fork_out" and drawer:
		var mini = ui.panels.content.find_child("AtlasDiagram",true,false)
		var click := InputEventMouseButton.new()
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = mini.point(target)
		mini._gui_input(click)
	else: b.pressed.emit()
	if not check(not paused and ui.panels.page=="" and map.can_process(),"routing unpauses"): return false
	for i in 320:
		if not is_instance_valid(map) or ui.atlas_view != map: break
		if map.waypoint=="":
			await process_frame
			break
		var from: Vector2 = map.at
		var bend: Vector2 = map.path[0] if not map.path.is_empty() else from
		map.move(Vector2.ZERO,1./30.,true)
		steps+=1
		# A step of 0.227 can round one 0.25-grid corner in the same frame.
		var clear: bool = map.paths.clear(from,map.at)
		if not clear and from.distance_to(bend)+bend.distance_to(map.at) <= .227:
			clear = map.paths.clear(from,bend) and map.paths.clear(bend,map.at)
		if not check(clear and map.paths.free_at(map.at),"crossed wall %s %s / %s → %s → %s" % [where,id,from,bend,map.at]): return false
	await process_frame
	await process_frame
	var command := id if id == "enter_chapel" else "visit:"+id
	if history == ui.game.history.size() and is_instance_valid(map):
		print("Unfinished route ",id," at ",map.at," target ",target," assigned ",map.waypoint," path ",map.path," nearest ",map.paths.nearest(map.at,[],true)," new path ",map.paths.route(map.at,target))
	if not check(ui.game.history.size() == history+1 and ui.game.history.back()==command,"one arrival "+id+" in "+where): return false
	if not check(ui.atlas_positions[where].distance_squared_to(target)<=1.54,"approached on foot "+id): return false
	stops+=1
	return true

func act(command: String) -> bool:
	var before: int = ui.game.history.size()
	ui.act(command)
	return check(ui.game.history.size()==before+1 and ui.game.history.back()==command,"rejected "+command)

func fight(id: String) -> bool:
	if not await walk(id,id=="toll"): return false
	var position: Vector2 = ui.atlas_positions[ui.atlas_key]
	if not act("gate_battle" if id=="gate" else "creature_fight") or not act("begin"): return false
	if ui.game.chapters.visited.size()==1 and id=="bell_warden": await capture("atlas-battle")
	if id == "bell_warden" and ui.game.battle.units.boss.hp>30 and not act("skill3:boss"): return false
	for i in 10:
		if ui.game.stage!=Run.Stage.BATTLE: break
		if not act("basic:boss"): return false
	if not act("mercy"): return false
	await process_frame
	return check(ui.game.stage==Run.Stage.ROAD and ui.atlas_view.at.distance_to(position)<.4 and id not in ui.atlas_view.stops,"return after battle "+id)

func journey(peace: bool) -> void:
	var route := ["沉井铸币厂","黑蜡陈列馆","明日总装厂"] if peace else ["失页书库","昨日法庭","断旗军营","照常镇"]
	var first := "昨日法庭" if peace else "赊命酒馆"
	if not check(ui.game.road.chapter==first and ui.pawn_path=="user://pixel-preview-pawn.cfg","seeded journey"): return
	for i in route.size():
		if i<2:
			if not await walk("cart",true): return
			if not act("talk"): return
			if i==0 and not act("tip"): return
			if not act("trade") or not act("buy"): return
			var map = ui.atlas_view
			if not act("wear:thief:thief:磨刀石"): return
			check(map == ui.atlas_view,"equipping does not reload the map")
			if i==1 and not act("wear:thief:thief:止摆销"): return
		if not await fight("gate"): return
		if i==0 and peace:
			if not await walk("imp",true) or not act("share_bread"): return
		if not await fight("toll") or not await fight("bell_warden"): return
		if not await walk("boss"): return
		if not check(ui.atlas_view.place=="岔路" and ui.game.stage==Run.Stage.FORK,"fork scene"): return
		if not await walk("fork_out",true): return
		if not check(ui.game.stage==Run.Stage.CHAPTER_CHOICE,"fork offers chapters"): return
		if not act("chapter:"+str(route[i])): return
		await process_frame
	if not await walk("gate") or not act("side_gate"): return
	if not await walk("toll") or not act("toll_password"): return
	if not await walk("boss"): return
	if peace:
		if not act("final_answer"): return
		check(ui.game.stage==Run.Stage.END and "零号总工" in ui.game.ending,"engineer answered")
	else:
		if not act("battle") or not act("begin"): return
		for i in 36:
			if ui.game.stage!=Run.Stage.BATTLE: break
			var enemy: String = ui.game.battle.living(1).front()
			if not act("basic:"+enemy): return
		if not act("mercy"): return
		check(ui.game.stage==Run.Stage.END and "西西弗斯" in ui.game.ending,"combat victory")

func kill(id: String) -> bool:
	if not await walk(id,true): return false
	var g = ui.game
	if id == "cart" and g.Road.VENOM in g.members.thief.items and g.can_choose("talk"):
		return act("talk") and act("meal") and act("curse")
	var cmd: String = {"cart":"cart_fight","gate":"gate_battle","boss":"battle"}.get(id,"creature_fight")
	if not act(cmd) or not act("begin"): return false
	if id=="boss" and not check(g.battle.mirror,"the final fight mirrors the party"): return false
	for step in 60:
		if g.stage != Run.Stage.BATTLE: break
		var b = g.battle
		var unit: Dictionary = b.units.thief
		var options: Dictionary = g.options()
		var enemy: String = b.living(1).front()
		var move := "basic:"+enemy
		if b.mirror and b.read_actor=="thief" and b.round_no==1:
			move = "skill2:"+enemy if options.has("skill2:"+enemy) else "defend"
		elif id in ["imp","gate","toll"] and unit.hp<=22 and options.has("heal"): move = "heal"
		elif id in ["imp","gate","toll"] and unit.hp<=25 and options.has("eat"): move = "eat"
		if not act(move): return false
	return act("finish_foe" if id=="cart" else "execute")

func mirror_journey() -> void:
	var g = ui.game
	for i in g.chapters.regular_count+1:
		if "cache" in g.chapter_stops() and not await walk("cache",true): return
		if not await kill("cart"): return
		if i<2 and not act("wear:thief:thief:磨刀石"): return
		for place in ["gate","imp","toll"]:
			if not await kill(place): return
		if g.has_finale():
			if not check(g.all_dead_before_gate() and ui.atlas_view.place=="镜像队伍","mirror map reached only after clearing every target"): return
			await capture("atlas-mirror")
			if not await kill("boss"): return
			check(g.stage==Run.Stage.END and "全杀" in g.ending,"all-kill ending")
			return
		if not await kill("bell_warden") or not await walk("boss") or not await walk("fork_out",true): return
		if not act("chapter:"+str(g.chapters.offered[0])): return

func verify() -> void:
	var args := OS.get_cmdline_user_args()
	if output != "" and DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.borderless=true
		root.position=Vector2i(-5000,-5000)
		root.size=Vector2i(1920,1080)
	root.get_node("Preferences").restore_keys()
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	if "--knock" not in args: current_scene.get_node("Menu/StartGame").pressed.emit()
	await scene_changed
	ui = current_scene
	if "--knock" in args:
		check(ui.game.rules_version==17 and ui.game.stage==Run.Stage.CHAPEL and ui.game.chapel!=null and ui.pawn_path=="user://knock-pawn.cfg","legacy chapel boot")
		return
	check(ui.game.stage==Run.Stage.ORIGIN,"origin picker")
	ui.preview_role("thief")
	ui.box.get_child(0).commit.pressed.emit()
	await process_frame
	await process_frame
	if not check(ui.game.stage==Run.Stage.ROAD and ui.game.leader=="thief","origin enters world"): return
	if "--journey-seed=4075" in args:
		check(ui.game.rules_version==17 and ui.game.road.chapter=="预葬墓园" and ui.atlas_view==null and ui.pawn_path=="user://preview-pawn.cfg","v17 seeded journey")
		return
	if not check(ui.game.rules_version==18 and is_instance_valid(ui.atlas_view),"v18 atlas boot"): return
	check(ui.atlas_view.place==ui.game.road.chapter and ui.atlas_view.roster==["thief"],"atlas matches origin and chapter")
	check("boss" not in ui.atlas_view.stops and "gate" in ui.atlas_view.stops,"cannot walk straight to exit")
	await capture("atlas-entrance")
	await panels()
	if "--pixel-seed=5" in args or "--pixel-seed=0" in args: await journey("--pixel-seed=5" in args)
	elif "--pixel-seed=23" in args: await mirror_journey()
	elif "enter_chapel" in ui.atlas_view.stops:
		if await walk("enter_chapel",true): check(ui.game.stage==Run.Stage.CHAPEL and ui.game.chapel.pixel,"pixel chapel")
	else: await walk("cart",true)

func run_checks() -> void:
	await verify()
	print("Atlas boot ",OS.get_cmdline_user_args()," / ",stops," stops / ",steps," walking updates / ",errors," errors")
	quit(1 if errors else 0)

func _initialize() -> void:
	call_deferred("run_checks")
