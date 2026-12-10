extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func press_action(journey, action: String) -> bool:
	var caption: String = journey.game.options().get(action, "")
	for button in journey.box.find_children("*", "Button", true, false):
		if not caption.is_empty() and button.text == caption:
			button.pressed.emit()
			return true
	expect(false, "Missing action button: " + action)
	return false

func verify() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	expect(path == "res://Start.tscn", "Expected title screen as project entry point")
	change_scene_to_file(path)
	await scene_changed
	expect(current_scene.get_node("Menu/StartGame").has_focus(), "Start must take keyboard focus")
	current_scene.get_node("Menu/StartGame").pressed.emit()
	await scene_changed
	var journey = current_scene
	expect(journey.game.stage == journey.Run.Stage.GATE, "Expected a fresh run at the gate")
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
	journey.new_run()
	if press_action(journey, "sign") and press_action(journey, "take_glass") and press_action(journey, "wager_3"):
		if press_action(journey, "take_0") and press_action(journey, "cards") and press_action(journey, "glass"):
			press_action(journey, "own_0")
			press_action(journey, "back_0")
			press_action(journey, "flip")
			expect(not journey.game.options().has("glass"), "Hourglass must be spent in the playable UI")
	journey.new_run()
	for action in ["sign","leave","battle","line:scavenger,sheriff,thief","equip:scavenger:bell","begin","basic:all"]:
		if not press_action(journey, action): break
	expect(journey.game.battle != null and journey.game.battle.ap == 2, "Front-row bell attack spends one of three AP")
	journey.new_run()
	for action in ["sign","paradise","inspect","consent","pick_0"]:
		if not press_action(journey, action): break
	expect(journey.game.stage == journey.Run.Stage.BOSS, "Paradise choice reaches the boss")
	journey.new_run()
	for action in ["sign","notary","decline"]:
		if not press_action(journey, action): break
	expect(journey.game.stage == journey.Run.Stage.BOSS, "Notary refusal reaches the boss")
	for gift in ["take_left_hand", "take_future"]:
		journey.new_run()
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
			for label in journey.box.find_children("*", "Label", true, false):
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
