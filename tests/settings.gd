extends SceneTree
var failures := 0
var checks := 0

func expect(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func key(code: int, pressed: bool = true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: int) -> void:
	key(code)
	key(code,false)

func click_text(parent: Node, caption: String) -> void:
	for b in parent.find_children("*","Button",true,false):
		if b.text == caption and b.is_visible_in_tree():
			b.pressed.emit()
			return
	expect(false,"Missing button: " + caption)

func has_text(parent: Node, fragment: String) -> bool:
	for l in parent.find_children("*","Label",true,false):
		if l.is_visible_in_tree() and fragment in l.text: return true
	return false

func _initialize() -> void: call_deferred("verify")

func check_seat_costs(prefs) -> void:
	var game = preload("res://core/run.gd").new(23,"",true)
	game.choose("pick_origin")
	game.choose("origin:thief")
	game.members.sheriff = game.Characters.make("sheriff",game.rng)
	game.Curses.bind(game,"sheriff","色欲")
	game.road.x = game.road.STOPS.cart
	expect(game.choose("visit:cart") and game.choose("trade"),"open the trade table")
	game.members.sheriff.hp = 4
	var change := "speak:sheriff"
	expect("支付 3 生命" in game.options()[change] and "阵亡" not in game.options()[change],"a paid switch shows its blood cost")
	game.members.sheriff.hp = 3
	expect("阵亡" in game.options()[change],"lethal switch is identified before clicking")
	game.road.patience.cart = 1
	expect("收桌" in game.options()[change] and "生命" not in game.options()[change],"last patience closes without charging blood")
	expect(game.choose(change) and game.members.sheriff.hp == 3,"no blood payment at a closed table")
	game.stage = game.Stage.BOSS
	game.road.npc = "boss"
	game.road.tab = "meet"
	game.road.patience.boss = 5
	game.members.sheriff.fatal_pact = true
	var menu = preload("res://encounter_actions.gd").new()
	root.add_child(menu)
	menu.build(game,prefs,game.options(),null,func(_key,caption): return caption)
	var buttons := {}
	for b in menu.find_children("*","Button",true,false):
		if b.has_meta("encounter_action"): buttons[b.get_meta("encounter_action")] = b
	expect(buttons.wagers.tooltip_text.is_empty() and not buttons.fight.is_visible_in_tree(),"boss stakes hidden before entering")
	buttons.wagers.button_pressed = true
	expect(buttons.fight.tooltip_text.is_empty() and not buttons.fight.is_visible_in_tree(),"no stakes before assigning a player")
	buttons["seat:thief"].pressed.emit()
	expect("阵亡" in buttons.fight.tooltip_text and "罚金" in buttons.wager_3.tooltip_text,"duel and seal distinguish their defeat costs")
	buttons["seat:sheriff"].pressed.emit()
	expect("旅程结束" in buttons.fight.tooltip_text and "旅程结束" in buttons.wager_3.tooltip_text,"changing to a pact holder refreshes both warnings")
	menu.free()

func verify() -> void:
	var p = root.get_node("Preferences")
	var old_path: String = p.path
	var temp: String = OS.get_environment("TEMP")
	p.path = (temp if not temp.is_empty() else "user://").path_join("devils-menu-%d.cfg" % OS.get_process_id())
	p.load_preferences()
	expect(p.fullscreen,"new profiles start fullscreen")
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	var home = current_scene
	expect(home.get_node("Menu").get_child_count() == 5,"title, start, tutorial, settings and exit")
	home.get_node("Menu/Settings").pressed.emit()
	await create_timer(0.45).timeout
	var overlays = home.panels
	var s = overlays.settings
	expect(paused and s.page == 0 and has_text(s,"Tab"),"controls show live bindings")
	s.select_page(1)
	s.capture("inventory",0)
	for code in [KEY_W,KEY_S,KEY_Q,KEY_R]:
		tap(code)
		expect(s.capturing == "inventory" and p.keys.inventory[0] == KEY_TAB and "Q / R" in s.hint.text and not p.rebind("walk_left",0,code),"fixed exploration keys cannot shadow bindings")
	tap(KEY_M)
	expect(s.capturing == "inventory" and p.keys.inventory[0] == KEY_TAB,"reject conflicting binding")
	tap(KEY_ESCAPE)
	expect(s.capturing.is_empty() and overlays.page == "settings","Escape cancels capture without closing settings")
	s.capture("inventory",0)
	tap(KEY_I)
	expect(p.keys.inventory[0] == KEY_I and p.key_text("inventory") == "I","capture rebinding")
	s.capture("interact",0)
	tap(KEY_F)
	s.capture("walk_right",0)
	tap(KEY_L)
	s.select_page(2)
	var switches = s.body.find_children("*","CheckButton",true,false)
	switches[0].button_pressed = false
	switches[1].button_pressed = false
	var rates: OptionButton = s.body.find_children("*","OptionButton",true,false)[0]
	rates.item_selected.emit(p.RATES.find(30))
	expect(Engine.max_fps == 30 and not p.vsync,"video updates")
	s.select_page(3)
	var sliders = s.body.find_children("*","HSlider",true,false)
	sliders[0].value = 0
	sliders[2].value = 42
	expect(AudioServer.is_bus_mute(0) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))),0.42),"master mute and SFX gain")
	s.select_page(4)
	click_text(s,"English")
	expect(home.get_node("Menu/Settings").text == "Settings" and s.heading.text == "Settings","live language change")
	tap(KEY_ESCAPE)
	expect(not paused and overlays.page.is_empty(),"settings returns to title")
	p.keys.inventory = [KEY_Z]
	p.fps = 120
	p.fullscreen = true
	p.language = "zh"
	p.load_preferences()
	expect(not p.fullscreen,"saved windowed mode survives restart")
	expect(p.keys.inventory[0] == KEY_I and p.language == "en" and p.fps == 30 and p.volumes.SFX == 42,"settings reload from disk")
	home.get_node("Menu/StartGame").pressed.emit()
	await scene_changed
	var ui = current_scene
	overlays = ui.panels
	expect(ui.game.stage == ui.Run.Stage.ORIGIN,"starting a run requires choosing an origin")
	ui.act("origin:thief")
	var before: Dictionary = ui.game.replay_record()
	tap(KEY_TAB)
	expect(overlays.page.is_empty(),"old inventory key released")
	tap(KEY_I)
	expect(paused and overlays.page == "inventory" and has_text(overlays.content,"Thief’s gloves"),"real key opens the correct bag")
	expect(ui.game.members.size() == 1 and not has_text(overlays.content,"Badge"),"only the selected member has a bag")
	expect(ui.game.members.thief.gear.weapon == "匕首" and not ui.game.choose("remove:thief:weapon"),"identity attack is fixed")
	expect(ui.game.members.thief.has("common"),"character sheet has a common skill")
	before = ui.game.replay_record()
	key(KEY_D)
	for frame in 3: await process_frame
	key(KEY_D,false)
	tap(KEY_E)
	expect(ui.game.replay_record() == before,"game input and movement blocked in overlay")
	tap(KEY_M)
	expect(overlays.page == "map" and has_text(overlays.content,"Road locked"),"map shows locked route")
	tap(KEY_M)
	expect(overlays.page.is_empty() and not paused,"same key dismisses")
	var start_x: float = ui.game.road.x
	key(KEY_D)
	for frame in 3: await process_frame
	key(KEY_D,false)
	expect(ui.game.road.x == start_x,"old movement binding released")
	key(KEY_L)
	for frame in 3: await process_frame
	key(KEY_L,false)
	expect(ui.game.road.x > start_x,"remapped movement works")
	ui.game.road.x = ui.game.Road.STOPS.cart
	tap(KEY_E)
	expect(ui.game.stage == ui.Run.Stage.ROAD,"old interact binding released")
	tap(KEY_F)
	expect(ui.game.stage == ui.Run.Stage.CART,"gameplay input restored")
	var patience_before: Dictionary = ui.game.road.patience.duplicate()
	var row_titles := []
	for b in ui.box.find_children("*","Button",true,false):
		if b.has_meta("encounter_action") and b.is_visible_in_tree():
			row_titles.append(b.text)
			if b.text == "Wager": expect(b.tooltip_text.is_empty(),"wager entry does not reveal the reward")
	expect(row_titles == ["Fight","Trade","Talk","Wager","Leave"],"encounter action order in English")
	p.set_language("zh")
	row_titles.clear()
	for b in ui.box.find_children("*","Button",true,false):
		if b.has_meta("encounter_action") and b.is_visible_in_tree():
			row_titles.append(b.text)
	expect(row_titles == ["战斗","交易","交流","赌博","逃走"],"short Chinese labels and exit last")
	expect(ui.game.road.patience == patience_before,"language switch costs no patience")
	check_seat_costs(p)
	p.set_language("en")
	click_text(ui.box,"Wager")
	await process_frame
	expect(ui.game.stage == ui.Run.Stage.SELECT_FIGHTER and ui.game.table == null,"enter selection before dealing")
	click_text(ui.box,"Pickpocket")
	expect(ui.game.stage == ui.Run.Stage.TABLE and ui.game.wager_actor == "thief" and ui.game.road.patience == patience_before,"seating is free in the playable UI")
	before = ui.game.replay_record()
	tap(KEY_I)
	expect(has_text(overlays.content,"Current wager items"),"table inventory belongs to the seated participant")
	tap(KEY_ESCAPE)
	expect(ui.game.replay_record() == before,"inspecting wager does not spend cards, patience or turns")
	tap(KEY_ESCAPE)
	click_text(overlays.content,"Settings")
	s = overlays.settings
	s.select_page(1)
	click_text(s,"Restore default keys")
	s.select_page(0)
	expect(has_text(s,"Tab"),"controls reflect restored defaults")
	tap(KEY_ESCAPE)
	expect(overlays.page == "menu" and paused,"settings returns to journey menu")
	tap(KEY_ESCAPE)
	tap(KEY_TAB)
	expect(overlays.page == "inventory","default key restored in live game")
	tap(KEY_TAB)
	var bad := ConfigFile.new()
	var old_keys: Dictionary = p.DEFAULT_KEYS.duplicate(true)
	old_keys.walk_left[0] = KEY_Q
	old_keys.interact[0] = KEY_A
	old_keys.inventory[0] = KEY_I
	bad.set_value("input","bindings",old_keys)
	bad.save(p.path)
	p.load_preferences()
	expect(p.keys.walk_left[0] == KEY_E and p.keys.interact[0] == KEY_A and p.keys.inventory[0] == KEY_I,"legacy camera conflicts preserve unrelated rebindings")
	bad.set_value("input","bindings",{"inventory":[KEY_M]})
	bad.set_value("video","fps",-9)
	bad.set_value("audio","Master",1500)
	bad.save(p.path)
	p.load_preferences()
	expect(p.keys == p.DEFAULT_KEYS and p.fps == 60 and p.volumes.Master == 100,"invalid local values repaired")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.path))
	p.path = old_path
	p.load_preferences()
	print("%d settings, input and overlay checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)
