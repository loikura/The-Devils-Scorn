extends SceneTree
## Compare two revisions with the same engine, seeds, and workloads.
const Run = preload("res://core/run.gd")
const ITERATIONS := 12000
const SAMPLES := 7

func measure(case_id: int, loops: int) -> Array:
	var checksum := 0
	var g = Run.new(1907)
	var begin := Time.get_ticks_usec()
	for i in loops:
		match case_id:
			0:
				g.start_duel(g.leader)
				checksum += g.table.hands[0][0] * 54 + g.table.hands[1][0]
				g.events.clear()
			1:
				g = Run.new(i)
				g.choose("fight")
				g.choose("scavenger")
				g.choose("take_0")
				g.choose("cards")
				checksum += g.stage * 54 + g.table.hands[0][0]
			2:
				g.stage = Run.Stage.SELECT_FIGHTER
				if g.choose("absent"):
					checksum += 1
	return [Time.get_ticks_usec() - begin, checksum]

func _initialize() -> void:
	for key in 3:
		measure(key, 1200)
		var times: Array[int] = []
		var checksum := 0
		for sample_index in SAMPLES:
			var result := measure(key, ITERATIONS)
			times.append(result[0])
			checksum = result[1]
		times.sort()
		print(["deal", "gate_fight", "reject_invalid"][key], " median_us=", times[SAMPLES >> 1], " samples=", times, " checksum=", checksum)
	quit()
