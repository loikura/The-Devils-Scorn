extends SceneTree

const Replay = preload("res://core/replay.gd")
const Run = preload("res://core/run.gd")
const Deck = preload("res://core/deck.gd")

func verify() -> String:
	var run = Run.new(1907)
	for id in ["fight", "scavenger", "take_0", "cards"]:
		if not run.choose(id):
			return "rejected " + id
	var record: Dictionary = run.replay_record()
	var result := Replay.restore(record)
	var older := record.duplicate(true)
	older.version = 3
	if not Replay.restore(older).has("run"):
		return "legacy noncombat replay rejected"
	older.actions = ["sign","leave","battle","line:scavenger,sheriff,thief","begin"]
	if not Replay.restore(older).has("error"):
		return "incompatible old battle silently replayed"
	if not result.has("run"):
		return "valid replay rejected"
	var copy = result.run
	if run.rng.state != copy.rng.state or run.members != copy.members or run.options() != copy.options() or run.events != copy.events:
		return "divergent replay"
	if run.choose("missing") or record != run.replay_record():
		return "invalid command mutated history"
	record.actions.append("missing")
	if not Replay.restore(record).has("error") or run.history.size() != 4:
		return "invalid record or history alias"
	var deck := Deck.new()
	deck.shuffle(run.rng)
	var counts := {}
	while deck.remaining() > 0:
		var rank := deck.draw()
		counts[rank] = counts.get(rank, 0) + 1
	for rank in range(2, 15):
		if counts.get(rank) != 4:
			return "invalid card distribution"
	return ""

func _initialize() -> void:
	var error := verify()
	if not error.is_empty():
		push_error(error)
	else:
		print("Replay, rejection and deck distribution passed")
	quit(0 if error.is_empty() else 1)
