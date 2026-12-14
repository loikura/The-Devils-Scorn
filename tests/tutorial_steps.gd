extends SceneTree
## Exercise the public guide from the title and the pause menu, including wrong
## choices and rewinds. A separate run must not receive a single input.
const Tutorial = preload("res://tutorial.gd")
const Run = preload("res://core/run.gd")
var failures := 0
var guide: Tutorial
var prefs
var capture := ""
var visual := false

func _initialize() -> void:
	call_deferred("verify")

func check(ok: bool, what: String) -> bool:
	if not ok:
		failures += 1
		push_error(what)
	return ok

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)

func click(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		root.push_input(event,true)

func settle() -> void:
	for i in 550:
		await process_frame
		if guide.waiting.is_empty(): break
	check(guide.waiting.is_empty(),"Exercise walk terminates")
	for i in 3: await process_frame

func layout() -> void:
	var screen: Rect2 = current_scene.panels.pane_scroll.get_global_rect().grow(2.)
	var where := "%s %d/%d" % [prefs.language,guide.topic,guide.step]
	for control in [guide.tabs[0],guide.previous,guide.picture,guide.message,guide.feedback,guide.actions]:
		check(screen.encloses(control.get_global_rect()),"Visible %s in %s" % [control.name,where])
	check(not guide.message.text.is_empty() and not guide.feedback.text.is_empty(),"Prompt + feedback in "+where)
	for b in guide.actions.get_children():
		check(screen.encloses(b.get_global_rect()),"Visible action "+b.text+" "+where)

func frame() -> void:
	if not visual or capture=="" or prefs.language!="zh": return
	if not guide.step in [[0,2,5,7,9],[4,5],[2,4,11],[3,5,9,10]][guide.topic]: return
	await create_timer(.31).timeout
	await RenderingServer.frame_post_draw
	var label_ := "%d-%02d.png"%[guide.topic,guide.step]
	check(root.get_texture().get_image().save_png(capture.path_join(label_))==OK,"Captured "+label_)

func check_state() -> void:
	var r := guide.sample
	match guide.topic:
		0:
			if guide.step==1: check(r.road.nearby()=="cabinet","arrived at the real cabinet")
			if guide.step==8: check(r.members.sheriff.gear.skill_item==Run.Chapters.WATCH,"watch equipped through wearable action")
			if guide.step==10: check(r.stage==Run.Stage.CHAPTER_CHOICE,"actual chapter fork")
		1:
			if guide.step==4: check(r.road.speaker=="sheriff" and r.road.patience.cart==r.road.initial_patience(r,"cart")-1,"switch costs patience")
			if guide.step==7: check(Run.Road.KEY in r.members.sheriff.items and Run.Road.TIP in r.members.thief.items,"loot and intel retain the correct owners")
		2:
			if guide.step==1: check(r.stage==Run.Stage.SELECT_FIGHTER and r.wager_actor=="","seating before deal")
			if guide.step==6: check(r.table.last_reveal.is_empty() and r.table.passes[0]==0 and r.table.bags[0].has(Run.Items.STAMP),"pass does not reveal or spend stored stamp")
			if guide.step==11: check(guide.duel.last_reveal==[27,26] and r.stage==Run.Stage.SPOILS,"real suit comparison")
		3:
			if guide.step==4: check(r.battle.ap==2 and r.battle.units.scavenger.guard==3,"defense and AP")
			if guide.step==11: check(r.battle.borrowed_turn and r.battle.turn=="scavenger" and r.battle.ap==3,"watch gave the teammate their own turn")
			if guide.step==14: check(r.stage==Run.Stage.VERDICT and r.road.patience.gate==0,"actual victory and closed negotiation")

func exercise(index: int) -> void:
	guide.tabs[index].pressed.emit()
	await settle()
	for expected in guide.LENGTHS[index]:
		if not check(guide.step==expected,"lesson %d step %d, got %d"%[index,expected,guide.step]): return
		layout()
		check_state()
		await frame()
		if expected==[5,0,4,1][index]:
			var before := guide.sample.history.duplicate()
			var old_line := guide.feedback.text
			click(guide.actions.get_child(1 if index==3 else 0).get_global_rect().get_center())
			await settle()
			check(guide.step==expected and before==guide.sample.history and old_line!=guide.feedback.text,"wrong input gives feedback without committing")
		if expected==[8,5,10,12][index]:
			var saved := guide.sample.history.duplicate()
			guide.tabs[(index+1)%4].pressed.emit()
			guide.tabs[index].pressed.emit()
			await settle()
			check(guide.step==expected and guide.sample.history==saved,"switching lessons preserves progress")
		if expected==[7,4,9,11][index]:
			var before := guide.sample.history.duplicate()
			click(guide.previous.get_global_rect().get_center())
			await settle()
			check(guide.step==expected-1,"rewind one step")
			guide.primary.pressed.emit()
			await settle()
			check(guide.step==expected and guide.sample.history==before,"replaying a step restores the same story")
		if index==0 and expected in [0,1,3,4,6]:
			key({0:KEY_D,1:KEY_E,3:KEY_R,4:KEY_M,6:KEY_TAB}[expected])
		elif visual and ((index==2 and expected in [2,4,8]) or (index==3 and expected in [5,10])):
			var i := guide.primary.get_index()
			if check(guide.picture.areas.has(i),"direct target for mouse"):
				var box: Rect2 = guide.picture.areas[i]
				click(guide.picture.global_position+box.get_center())
		elif expected==guide.LENGTHS[index]-1 and index!=1:
			click(guide.actions.get_child(-1).get_global_rect().get_center())
		else:
			click(guide.primary.get_global_rect().get_center())
		await settle()
	check(guide.finished and guide.completed.has(index),"completed lesson %d"%index)
	var r := guide.sample
	match index:
		0: check(r.road.revisited and r.members.sheriff.fear==15,"revisit increases fear")
		1: check(r.road.progress==2 and r.coins==100 and r.members.sheriff.hp==28,"free side gate bypass")
		2: check(r.members.has("smuggler") and r.stage==Run.Stage.ROAD,"recruit winnings")
		3: check(r.killed.has("gate"),"choosing execution increments kills")

func verify() -> void:
	prefs = root.get_node("Preferences")
	visual = DisplayServer.get_name()!="headless"
	capture = OS.get_environment("SCORN_LESSON_CAPTURE")
	if visual and capture!="":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
		DisplayServer.window_set_size(Vector2i(1280,720))
		DisplayServer.window_set_position(Vector2i(-8500,-8500))
		await process_frame
		await process_frame
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	for language in ["zh","en"]:
		prefs.set_language(language)
		current_scene.panels.open_page("tutorial")
		guide = current_scene.panels.content.get_child(-1)
		for i in 4: await exercise(i)
		guide.primary.pressed.emit()
		check(current_scene.panels.page.is_empty() and not paused,"finish restores title")
		await process_frame
	prefs.set_language("zh")
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	var ui = current_scene
	ui.game = Run.new(19,"",true)
	ui.game.choose("pick_origin")
	ui.game.choose("origin:thief")
	ui.draw_screen()
	var record: Dictionary = ui.game.replay_record()
	var bag: Dictionary = ui.game.members.duplicate(true)
	ui.panels.open_page("menu")
	var top: float = ui.panels.panel.anchor_top
	ui.panels.open_page("tutorial")
	guide = ui.panels.content.get_child(-1)
	await settle()
	layout()
	guide.show_lesson(1)
	guide.primary.pressed.emit()
	key(KEY_ESCAPE)
	check(ui.panels.page=="menu" and ui.panels.panel.anchor_top==top,"regular dock restored")
	key(KEY_ESCAPE)
	check(not paused and ui.game.replay_record()==record and ui.game.members==bag,"practice leaves active journey untouched")
	print("Guided practice: ",failures," failures.")
	quit(1 if failures else 0)
