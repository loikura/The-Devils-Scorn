extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func press_action(journey, action: String) -> bool:
	if journey.game.stage == journey.Run.Stage.ROAD and not action.begins_with("speak:"):
		var stop: String = ["gate","altar","boss"][journey.game.road.progress]
		walk_to(journey, stop)
	var caption: String = journey.game.options().get(action, "")
	var buttons: Array = journey.box.find_children("*", "Button", true, false)
	if action in journey.EncounterActions.BETS:
		for button in buttons:
			if button.get_meta("encounter_action","") == "wagers":
				var before: Dictionary = journey.game.replay_record()
				button.button_pressed = true
				expect(journey.game.replay_record() == before,"viewing stakes costs nothing")
	for button in buttons:
		if button.is_visible_in_tree() and not caption.is_empty() and (button.text == caption or button.get_meta("encounter_action","") == action or button.tooltip_text == caption):
			button.pressed.emit()
			return true
	expect(false, "Missing action button: " + action)
	return false

func walk_to(journey, stop: String) -> void:
	var map
	for node in journey.world.get_children():
		if node.get_script() == journey.RoadView: map = node
	if map == null:
		expect(false, "Missing side-scrolling exploration view")
		return
	map.destination = journey.game.road.STOPS[stop]
	for frame in 540:
		map._process(1.0/60.0)
		if map.destination < 0: break
	expect(journey.game.road.nearby() == stop, "walk to " + stop)
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	map._input(key)

func legacy_fixture(journey) -> void:
	journey.game = journey.Run.new(42)
	journey.game.choose("start_road")
	journey.draw_screen()

func verify() -> void:
	# This fixture drives Chinese captions and the default E key, independently of the player's saved profile.
	var prefs = root.get_node("Preferences")
	prefs.set_language("zh")
	prefs.restore_keys()
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	expect(path == "res://Start.tscn", "Expected title screen as project entry point")
	change_scene_to_file(path)
	await scene_changed
	expect(current_scene.get_node("Menu/StartGame").has_focus(), "Start must take keyboard focus")
	current_scene.get_node("Menu/StartGame").pressed.emit()
	await scene_changed
	var journey = current_scene
	expect(journey.game.stage == journey.Run.Stage.ORIGIN and journey.game.members.is_empty(), "Title requires an origin")
	journey.preview_role("sheriff")
	for b in journey.box.find_children("*","Button",true,false):
		if b.text == "以此身份独自出发":
			b.pressed.emit()
			break
	expect(journey.game.stage == journey.Run.Stage.ROAD and journey.game.members.keys() == ["sheriff"], "selected sheriff starts alone")
	legacy_fixture(journey)
	walk_to(journey,"cart")
	press_action(journey,"trade")
	press_action(journey,"speak:sheriff")
	for node in journey.world.get_children():
		if node.get_script() == journey.Surface:
			var payload := {"board":node.get_instance_id(),"action":"badge"}
			expect(not node._can_drop_data(node.board_transform()*Vector2(120,12),payload),"only table accepts a prop")
			node._drop_data(node.board_transform()*Vector2(node.size.x/node.board_transform().x.x*0.5,96),payload)
			break
	expect(journey.game.stage == journey.Run.Stage.ROAD and journey.game.Road.KEY in journey.game.members.sheriff.items, "badge drop settles and returns to the road")
	journey.game = journey.Run.new(42)
	journey.draw_screen()
	if press_action(journey, "wager_1") and press_action(journey, "take_0") and press_action(journey, "cards"):
		var table = journey.game.table
		var first_card: int = table.playable(0)[0]
		if press_action(journey, "play_%d" % first_card) and press_action(journey, "skip"):
			var view: Dictionary = table.visible()
			expect(view.round == 2 and view.scores == [0, 0], "Skip must advance the table without a point")
			expect(view.passes[0] == 0 and view.hand.size() == 5, "A skip spends one pass and one card")
			expect(journey.game.options().has("take_0"), "Round two must offer items again")
	legacy_fixture(journey)
	if press_action(journey, "sign") and press_action(journey, "take_glass") and press_action(journey, "wager_3"):
		if press_action(journey, "take_0") and press_action(journey, "cards") and press_action(journey, "glass"):
			press_action(journey, "own_0")
			press_action(journey, "back_0")
			press_action(journey, "flip")
			expect(not journey.game.options().has("glass"), "Hourglass must be spent in the playable UI")
	legacy_fixture(journey)
	for action in ["sign","leave","battle","line:scavenger,sheriff,thief","equip:scavenger:bell","begin","basic:all"]:
		if not press_action(journey, action): break
	expect(journey.game.battle != null and journey.game.battle.ap == 2, "Front-row bell attack spends one of three AP")
	legacy_fixture(journey)
	for action in ["sign","paradise","inspect","consent","pick_0"]:
		if not press_action(journey, action): break
	expect(journey.game.stage == journey.Run.Stage.ROAD and journey.game.road.progress == 2, "Paradise opens the road to the boss")
	legacy_fixture(journey)
	for action in ["sign","notary","decline"]:
		if not press_action(journey, action): break
	expect(journey.game.stage == journey.Run.Stage.ROAD and journey.game.road.progress == 2, "Notary refusal opens the boss road")
	for gift in ["take_left_hand", "take_future"]:
		legacy_fixture(journey)
		for action in ["sign", gift, "wager_3", "take_0", "cards"]:
			if not press_action(journey, action): break
		if gift == "take_left_hand":
			press_action(journey, "left_hand")
			press_action(journey, "gild_2")
			press_action(journey, "play_53")
			expect(not journey.game.options().has("skip"), "mandatory joker cannot be skipped in the UI")
		else:
			press_action(journey, "future")
			var found := false
			for label in journey.details.find_children("*", "Label", true, false):
				if label.text.begins_with("瓶中所见"): found = true
			expect(found, "forecast must be readable before playing a card")
	journey.game.finish("测试结算")
	journey.draw_screen()
	var back: Button
	for child in journey.box.get_children():
		if child is Button and child.text == "返回首页":
			back = child
	expect(back != null, "Missing route back to title")
	if back:
		back.pressed.emit()
		await scene_changed
		expect(current_scene.scene_file_path == path, "Return must load the title screen")
	print("Title screen flow: %d failures" % failures)
	quit(1 if failures else 0)
