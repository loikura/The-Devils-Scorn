extends RefCounted
## Diagnostic replays are scoped to this rules version and Godot 4.7.2.
const Run = preload("res://core/run.gd")

static func restore(record: Dictionary) -> Dictionary:
	if record.get("version") not in [3, 4, 5, Run.REPLAY_VERSION] or typeof(record.get("seed")) != TYPE_INT or typeof(record.get("actions")) != TYPE_ARRAY:
		return {"error": "Invalid replay header"}
	var game = Run.new(record.seed)
	game.rules_version = record.version
	for index in record.actions.size():
		var id = record.actions[index]
		if record.version == 3 and game.stage == Run.Stage.BATTLE and id == "begin":
			return {"error": "此战斗回放使用旧版行动点和首领数值，请用 v0.9 读取。"}
		if typeof(id) != TYPE_STRING or not game.choose(id):
			return {"error": "Invalid action at index %d" % index}
	return {"run": game}
