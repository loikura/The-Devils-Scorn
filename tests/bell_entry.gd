extends SceneTree
func _initialize(): call_deferred("start")
func start():
	var catalog = load("res://review.gd").new()
	root.add_child(catalog)
	await process_frame
	catalog.open({"kind":"chapel","leader":"scavenger","count":1,"inside":false,"pixel":true,"provision":false})
	await process_frame
	if not catalog.session or not catalog.session.world.get_node_or_null("Chapel/ChapelWalk"):
		print("FAIL no playable chapel in review")
		quit(1)
		return
	print("PASS review chapel entry")
	catalog.back()
	await process_frame
	quit(0)
