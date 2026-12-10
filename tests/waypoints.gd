extends SceneTree
const Run = preload("res://core/run.gd")
const Visit = preload("res://core/waypoint.gd")
const Replay = preload("res://core/replay.gd")
const Items = preload("res://core/table_items.gd")
var failures := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func visit(seed_no: int, door: String):
	var game = Run.new(seed_no)
	game.choose("sign")
	game.choose(door)
	return game

func paradise() -> void:
	var sins := {}
	var rewards := {}
	var outcomes := {}
	for seed_no in 128:
		var game = visit(seed_no, "paradise")
		var event = game.waypoint
		var snapshot: int = game.rng.state
		check(event.title == "极乐世界" and game.options().keys() == ["inspect","consent","decline"], "same door")
		event.description()
		check(not game.choose("pick_0") and game.choose("inspect") and not game.choose("inspect") and game.rng.state == snapshot, "observation never rerolls")
		outcomes[[event.fake,event.omen]] = true
		for person in game.members.values(): person.hp = 12
		game.choose("consent")
		check(not game.choose("consent") and not game.choose("decline") and event.choices.size() == 3 and game.options().size() == 3, "irreversible offer")
		for item in event.choices: check(event.choices.count(item) == 1, "unique choice")
		var choice = event.choices[0]
		if event.fake:
			sins[choice] = true
			check(game.members.thief.hp == 12, "trap grants no healing")
		else:
			rewards[choice] = true
			for person in game.members.values(): check(person.hp == person.max_hp, "full party heal")
		game.choose("pick_0")
		check(game.stage == Run.Stage.BOSS and not game.choose("pick_0"), "one settlement")
		var person: Dictionary = game.members[game.leader]
		if event.fake:
			check(person.burdens == [choice] and not game.members.thief.has("burdens"), "personal burden")
			match choice:
				"暴食": check(person.max_hp == 22 and person.hp == 12, "max hp penalty")
				"暴怒": check(person.hp == 4, "wrath wound")
				"嫉妒": check(person.hp == 9, "envy wound")
				"贪婪": check(person.luck == 50, "luck penalty")
				"傲慢": check(person.pride == 45, "pride penalty")
				"色欲": check(person.fear == 40, "fear penalty")
		else:
			check(choice in Visit.REWARDS and choice not in Items.GIFTS and person.items.count(choice) == 1, "real ordinary reward")
		game.choose("battle")
		game.choose("line:scavenger,sheriff,thief")
		game.choose("begin")
		var unit: Dictionary = game.battle.units[game.leader]
		check(unit.hp == person.hp and unit.max_hp == person.max_hp, "travel health carried into battle")
		match choice:
			"怠惰": check(game.battle.ap == 2, "opening AP penalty")
			"备用止血包": check(unit.supplies == 2, "extra kit")
			"磨刀石": check(unit.attack_bonus == 1, "sharpening stone")
			"铁扣腕带": check(unit.guard_bonus == 1, "guard bracelet")
			"苦艾药膏": check(unit.heal_bonus == 2, "ointment")
	check(sins.size() == 7 and rewards.size() == 4 and outcomes.size() == 4, "all reward, burden and clue combinations reachable")
	var declined = visit(4,"paradise")
	var before: Dictionary = declined.members.duplicate(true)
	check(declined.choose("decline") and declined.members == before, "can leave before consent")
	for seed_no in 128:
		var wounded = Run.new(seed_no)
		check(wounded.choose("rubble") and wounded.coins == 112 and wounded.members.sheriff.hp == 24, "playable paid shortcut")
		wounded.choose("paradise")
		if wounded.waypoint.fake: continue
		wounded.choose("consent")
		wounded.choose("pick_0")
		var replay := Replay.restore(wounded.replay_record())
		check(wounded.members.sheriff.hp == 28 and replay.has("run") and replay.run.members == wounded.members, "travel healing via real route and replay")
		break

func notary() -> void:
	var sizes := {}
	var signed := {}
	for seed_no in 80:
		var game = visit(seed_no, "notary")
		var event = game.waypoint
		sizes[event.choices.size()] = true
		check(game.options().has("decline") and event.choices.size() in [1,2,3], "may refuse")
		for offer in event.choices: check(event.choices.count(offer) == 1, "distinct terms")
		var deal: Array = event.choices[0]
		signed[deal[1]] = true
		game.choose("pick_0")
		check(game.members[game.leader].items.count(deal[0]) == 1 and deal[1] in game.members[game.leader].burdens, "both sides settle once")
		check(game.fatal_wager == (deal[0] == Items.DIE), "die retains fatal wager clause")
		var restored := Replay.restore(game.replay_record())
		check(restored.has("run") and restored.run.members == game.members and restored.run.rng.state == game.rng.state, "reproducible signed offer")
	check(sizes.size() == 3 and signed.size() == 3, "one to three offers reachable")
	var game = visit(3,"notary")
	game.choose("decline")
	check(game.stage == Run.Stage.BOSS and game.members.scavenger.items == ["纸","笔"], "refusal is free")
	var exhausted := Visit.new(true,game.rng,Items.GIFTS)
	check(exhausted.options().keys() == ["decline"], "no duplicate gift")

func bench(battle, fast: bool) -> Array:
	var hits := 0
	var start := Time.get_ticks_usec()
	for _step in 20000:
		for mask in 8:
			var units_: Array = battle.lines[0]
			for i in 3: battle.units[units_[i]].hp = (mask >> i) & 1
			var defeated: bool = battle.party_defeated() if fast else battle.living(0).is_empty()
			if defeated: hits += 1
	return [Time.get_ticks_usec()-start,hits]

func speed() -> void:
	var game = Run.new()
	for action in ["sign","leave","battle","line:scavenger,sheriff,thief","begin"]: game.choose(action)
	var slow := []
	var fast := []
	for i in 6:
		var first := bench(game.battle, i%2 == 1)
		var second := bench(game.battle, i%2 == 0)
		check(first[1] == 20000 and second[1] == 20000, "all eight casualty masks")
		if i > 0:
			slow.append(first[0] if i%2 == 0 else second[0])
			fast.append(second[0] if i%2 == 0 else first[0])
	slow.sort(); fast.sort()
	print("160000 defeat checks incl HP setup, median us: list=",slow[2]," early=",fast[2])

func _initialize() -> void:
	paradise()
	notary()
	speed()
	print("Waypoint rules and battle benchmark: %d failures" % failures)
	quit(1 if failures else 0)
