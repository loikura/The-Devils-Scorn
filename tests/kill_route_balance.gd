extends "res://tests/combat_market.gd"

func _initialize() -> void:
	for variant in [[10,"repeat"],[11,"repeat"],[11,"guard"],[11,"adapt"],[12,"adapt"]]:
		var early_losses := 0
		var mirror_losses := 0
		var clears := 0
		for seed_value in 128:
			var g := Run.new(seed_value)
			g.rules_version = variant[0]
			g.choose("pick_origin")
			g.choose("origin:thief")
			if not reach_mirror(g):
				early_losses += 1
			elif fight_naturally(g,"battle",variant[1]) and g.choose("execute") and "全杀" in g.ending:
				clears += 1
			else:
				mirror_losses += 1
		print("rules %d policy %s: pre-final losses %d, mirror losses %d, clears %d / 128" % [variant[0],variant[1],early_losses,mirror_losses,clears])
		if variant[0] == 10: check(clears == 128,"historical baseline")
		elif variant[1] == "repeat": check(clears == 0,"repeated attacks no longer clear the mirror")
		elif variant[1] == "adapt": check(clears > 0,"route has a playable counter")
	quit(1 if failures else 0)
