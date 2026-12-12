extends RefCounted
## Diagnostic replays are scoped to this rules version and Godot 4.7.2.
const Run = preload("res://core/run.gd")

static func restore(record: Dictionary) -> Dictionary:
	if record.get("version") not in [3, 4, 5, 6, 7, 8, 9, 10, 11, 12, Run.REPLAY_VERSION, 14, 15, Run.STORY_VERSION] or typeof(record.get("seed")) != TYPE_INT or typeof(record.get("actions")) != TYPE_ARRAY:
		return {"error": "Invalid replay header"}
	var item = record.get("pledge","")
	if typeof(item) != TYPE_STRING or (item != "" and Run.Characters.slot(item) != "accessory"): return {"error":"Invalid pawn ticket"}
	var game = Run.new(record.seed,item,record.version >= 14)
	game.rules_version = record.version
	for index in record.actions.size():
		var id = record.actions[index]
		# Arrivals imply walking along the unlocked road; per-frame inputs are omitted.
		if typeof(id) == TYPE_STRING and game.stage == Run.Stage.FORK and id.begins_with("visit:"):
			var fork_stop: String = id.trim_prefix("visit:")
			if game.road.fork_map.accessible(fork_stop): game.road.fork_map.x = game.road.fork_map.STOPS[fork_stop]
		if typeof(id) == TYPE_STRING and game.stage == Run.Stage.ROAD and id.begins_with("visit:"):
			var stop: String = id.trim_prefix("visit:")
			if game.road.accessible(stop):
				game.road.x = game.road.STOPS[stop]
				game.road.depth = 0.
		if record.version == 3 and game.stage == Run.Stage.BATTLE and id == "begin":
			return {"error": "此战斗回放使用旧版行动点和首领数值，请用 v0.9 读取。"}
		if typeof(id) != TYPE_STRING or not game.choose(id):
			return {"error": "Invalid action at index %d" % index}
	if record.has("road_x"):
		if game.road == null or typeof(record.road_x) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(record.road_x) or record.road_x < 30 or record.road_x > game.road.limit():
			return {"error":"Invalid road position"}
		game.road.x = record.road_x
	if record.has("fork_x"):
		if game.stage != Run.Stage.FORK or typeof(record.fork_x) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(record.fork_x) or record.fork_x < 30 or record.fork_x > game.road.fork_map.limit(): return {"error":"Invalid fork position"}
		game.road.fork_map.x = record.fork_x
	if game.chapters and game.road:
		var area = game.road.fork_map if game.stage == Run.Stage.FORK else game.road
		for property in ["depth","heading"]:
			var value = record.get(property,0.)
			if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value): return {"error":"Invalid camera position"}
			area.set(property,clampf(value,-2.,2.) if property == "depth" else wrapf(value,-PI,PI))
	return {"run": game}
