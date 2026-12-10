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
				checksum += g.own_card * 16 + g.enemy_card
				g.events.clear()
			1:
				g = Run.new(i)
				g.choose("fight")
				g.choose("scavenger")
				g.choose("redraw")
				g.choose("reveal")
				checksum += g.stage * 32 + g.own_card + g.enemy_card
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
