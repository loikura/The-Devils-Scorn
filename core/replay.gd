extends RefCounted
## Diagnostic replays are scoped to this rules version and Godot 4.7.2.
const Run = preload("res://core/run.gd")

static func restore(record: Dictionary) -> Dictionary:
	if record.get("version") != Run.REPLAY_VERSION or typeof(record.get("seed")) != TYPE_INT or typeof(record.get("actions")) != TYPE_ARRAY:
		return {"error": "Invalid replay header"}
	var game = Run.new(record.seed)
	for index in record.actions.size():
		var id = record.actions[index]
		if typeof(id) != TYPE_STRING or not game.choose(id):
			return {"error": "Invalid action at index %d" % index}
	return {"run": game}
