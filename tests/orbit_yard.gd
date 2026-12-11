extends SceneTree
var errors := 0

func expect(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func run_checks() -> void:
	change_scene_to_file("res://previews/orbit_yard.tscn")
	await scene_changed
	var scene = current_scene
	var start_pos: Vector3 = scene.camera.position
	var legend: Label = scene.get_node("CanvasLayer").get_child(0) if scene.has_node("CanvasLayer") else null
	if not legend:
		for child in scene.get_children():
			if child is CanvasLayer: legend = child.get_child(0)
	expect(legend != null,"fixed screen-space label")
	var label_pos: Vector2 = legend.position
	for i in 72:
		scene.orbit(TAU/72.0)
		var offset: Vector3 = scene.camera.position - scene.focus
		expect(is_equal_approx(offset.y,scene.HEIGHT) and is_equal_approx(Vector2(offset.x,offset.z).length(),scene.RADIUS),"fixed height and orbital radius")
		expect(legend.position == label_pos,"HUD remains still")
	expect(start_pos.distance_to(scene.camera.position)<0.001,"full turn returns to origin")
	scene.orbit(-TAU-0.1)
	expect(scene.heading<0 and absf(scene.heading+0.1)<0.001,"drag wraps in both directions")
	print("360-degree orbit and HUD checks: %d failures"%errors)
	quit(1 if errors else 0)

func _initialize() -> void: call_deferred("run_checks")
