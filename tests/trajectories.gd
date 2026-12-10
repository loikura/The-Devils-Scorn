extends SceneTree
## Run this against two revisions and compare the printed corpus digest.
const Run = preload("res://core/run.gd")

func _initialize() -> void:
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	var steps := 0
	for seed_index in 1024:
		var run = Run.new(seed_index)
		var pilot := RandomNumberGenerator.new()
		pilot.seed = seed_index + 1024
		for turn in 900:
			var choices: Dictionary = run.options()
			var state := [run.stage, run.members, run.leader, run.refused, run.salvage,
				run.coins, run.challenger, run.wager_target, run.ending, run.events,
				run.fatal_wager, run.dice_gift, run.rng.state, choices]
			if run.table:
				state.append(run.table.visible())
			digest.update(var_to_bytes(state))
			steps += 1
			if run.stage == Run.Stage.END:
				break
			if choices.is_empty():
				push_error("No choices for seed %d" % seed_index)
				quit(1)
				return
			var id = choices.keys()[pilot.randi_range(0, choices.size() - 1)]
			if not run.choose(id):
				push_error("Rejected a displayed action")
				quit(1)
				return
		if run.stage != Run.Stage.END:
			push_error("Seed did not terminate: %d" % seed_index)
			quit(1)
			return
	print("1024 runs; states=", steps, "; sha256=", digest.finish().hex_encode())
	quit()
