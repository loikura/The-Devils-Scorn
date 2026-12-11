extends RefCounted
## Diagnostic replays are scoped to this rules version and Godot 4.7.2.
const Run = preload("res://core/run.gd")

static func restore(record: Dictionary) -> Dictionary:
	if record.get("version") not in [3, 4, 5, 6, 7, 8, Run.REPLAY_VERSION] or typeof(record.get("seed")) != TYPE_INT or typeof(record.get("actions")) != TYPE_ARRAY:
		return {"error": "Invalid replay header"}
	var game = Run.new(record.seed)
	game.rules_version = record.version
	for index in record.actions.size():
		var id = record.actions[index]
		# Arrivals imply walking along the unlocked road; per-frame inputs are omitted.
		if typeof(id) == TYPE_STRING and game.stage == Run.Stage.ROAD and id.begins_with("visit:"):
			var stop: String = id.trim_prefix("visit:")
			if game.road.accessible(stop): game.road.x = game.road.STOPS[stop]
		if record.version == 3 and game.stage == Run.Stage.BATTLE and id == "begin":
			return {"error": "此战斗回放使用旧版行动点和首领数值，请用 v0.9 读取。"}
		if typeof(id) != TYPE_STRING or not game.choose(id):
			return {"error": "Invalid action at index %d" % index}
	if record.has("road_x"):
		if game.road == null or typeof(record.road_x) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(record.road_x) or record.road_x < 30 or record.road_x > game.road.limit():
			return {"error":"Invalid road position"}
		game.road.x = record.road_x
	return {"run": game}
