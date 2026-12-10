extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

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
