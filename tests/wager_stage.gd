extends SceneTree
## Real Main redraws and real table actions, with prepared hands for coverage.
const Run = preload("res://core/run.gd")
var failures := 0
var directory := OS.get_environment("SCORN_WAGER_CAPTURE")
var ui

func check(ok: bool, label_: String) -> void:
	if not ok:
		failures += 1
		push_error(label_)

func capture(label_: String, delay := .0) -> void:
	if DisplayServer.get_name()=="headless": return
	if delay > 0.: await create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	if directory.is_empty(): return
	check(root.get_texture().get_image().save_png(directory.path_join(label_+".png"))==OK,"save "+label_)

func enter_table(goal := 1):
	var g := Run.new(23,"",true)
	g.choose("pick_origin")
	g.choose("origin:thief")
	g.road.x = g.road.STOPS.cart
	g.choose("visit:cart")
	g.choose("cart_wager")
	g.wager_difficulty = goal
	g.choose("thief")
	var t = g.table
	t.trays[0] = [g.Items.STAMP,g.Items.HOOK,g.Items.GLOVE,g.Items.KISS]
	t.passes[1] = 0
	t.hands[0] = [25,39,42,45,52,53] + t.hands[0].slice(6)
	t.hands[1] = [26,0,1,2,3,4] + t.hands[1].slice(6)
	ui.game = g
	ui.draw_screen()
	return t

func choose(action: String) -> void:
	check(ui.game.can_choose(action),"legal wager action "+action)
	ui.act(action)

func move_over(key: String, down: bool) -> void:
	if DisplayServer.get_name()=="headless": return
	var board = ui.world.get_child(0)
	if not board.hit_areas.has(key):
		check(false,"visible target "+key)
		return
	var at: Vector2 = board.global_position+board.hit_areas[key].get_center()
	var hover := InputEventMouseMotion.new()
	hover.position = at
	root.push_input(hover,true)
	if not down: return
	for pressed_ in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = at
		mouse.pressed = pressed_
		root.push_input(mouse,true)
		if pressed_: await capture("06-压牌")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	root.get_node("Preferences").set_language("zh")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--test-window=") and DisplayServer.get_name() != "headless":
			var dims := arg.trim_prefix("--test-window=").split("x")
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
			DisplayServer.window_set_size(Vector2i(int(dims[0]),int(dims[1])))
			DisplayServer.window_set_position(Vector2i(-8500,-8500))
			await process_frame
			await process_frame
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	ui = current_scene
	var t = enter_table()
	var fx = ui.get_node("WagerEffects").get_child(0)
	check(fx.mouse_filter==Control.MOUSE_FILTER_IGNORE and fx.receipt.is_empty(),"results never take input")
	await capture("00-选物",.48)
	await move_over("take_0",false)
	await capture("01-悬停",.15)
	choose("take_0")
	t.trays[1][t.choices[1]] = Run.Items.SCOPE
	check(fx.item==Run.Items.STAMP and fx.item_was_taken,"selected item flies into view")
	await capture("02-对方选物",.38)
	choose("cards")
	await capture("03-发牌",.07)
	await capture("04-手牌",.43)
	await move_over("play_25|0",false)
	await capture("05-抬牌",.16)
	if DisplayServer.get_name()=="headless": choose("play_25")
	else: await move_over("play_25|0",true)
	check(t.phase==t.Phase.COMPARE and t.visible().forecast.is_empty() and t.last_reveal.is_empty() and fx.receipt.is_empty(),"unsettled cards stay private")
	await capture("07-牌背",.48)
	choose("reveal:"+Run.Items.STAMP)
	check(fx.item==Run.Items.STAMP and not fx.item_was_taken and fx.receipt.is_empty(),"tool use does not disclose the other card")
	await capture("08-印章",.25)
	choose("compare")
	check(fx.receipt.get("pair",[])==[27,26] and fx.receipt.get("verdict","")=="win" and ui.game.table==null,"final result survives scene change and uses modified faces")
	check(ui.game.stage==Run.Stage.SPOILS and ui.world.get_child_count()>0,"reward scene opens underneath the receipt")
	await capture("09-翻开",.11)
	await capture("10-胜负",.43)
	var history: Dictionary = ui.game.replay_record()
	var state: int = ui.game.rng.state
	await process_frame
	check(history==ui.game.replay_record() and state==ui.game.rng.state,"rendering is not a game action")
	for route in ["skip","tie","loss","forced"]:
		fx.stop()
		t = enter_table()
		if route=="tie": t.hands[0][0]=26
		choose("take_0")
		t.trays[1][t.choices[1]]=Run.Items.SCOPE
		choose("cards")
		choose("play_26" if route=="tie" else "play_25")
		check(fx.receipt.is_empty(),"no old receipt on another table")
		if route=="forced": t.used_items[1][Run.Items.WRIT]=true
		choose("skip" if route in ["skip","forced"] else "compare")
		check(fx.receipt.get("pair",[])==t.last_reveal and fx.receipt.get("verdict","")==("loss" if route=="forced" else route),"only publish settled pair for "+route)
		if route=="skip": check(fx.receipt.pair.is_empty(),"pass never exposes an opponent")
		if route=="forced": check(fx.receipt.forced,"writ announces the denial")
		await capture("11-"+route,.47)
	fx.stop()
	t = enter_table(3)
	choose("take_0")
	check(t.visible().opponent_tray.is_empty(),"third difficulty hides candidate items")
	await capture("12-暗盘",.47)
	choose("cards")
	await capture("13-长手牌",.49)
	t.bags[0][Run.Items.GLASS] = 1
	choose("glass")
	choose("own_0")
	choose("back_4")
	choose("back_7")
	check(ui.world.get_child(0).changing_slots.is_empty(),"targeting does not redeal the hand")
	await capture("14-天秤",.12)
	if DisplayServer.get_name()!="headless":
		var active: Dictionary = ui.world.get_child(0).hit_areas
		check(active.has("flip") and active.has("cancel"),"scales can be confirmed directly on the table")
	choose("flip")
	check(ui.world.get_child(0).changing_slots.keys()==[0] and fx.receipt.is_empty(),"only a public, changed hand card animates")
	await capture("15-翻转",.17)
	t.bags[0][Run.Items.LEFT_HAND] = 1
	choose("left_hand")
	choose("gild_3")
	check(t.visible().forced_prefix==3 and not t.can_pass(0),"left hand forces the first three positions")
	await capture("16-左手",.45)
	choose("play_53")
	check(t.visible().forecast.is_empty() and fx.receipt.is_empty(),"a previous result cannot expose the new deal")
	await create_timer(.5).timeout
	print("Wager stage: ",failures," failures.")
	quit(1 if failures else 0)
