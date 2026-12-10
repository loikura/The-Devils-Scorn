extends SceneTree
const Run = preload("res://core/run.gd")
const Battle = preload("res://core/battle.gd")
const Replay = preload("res://core/replay.gd")
var checks := 0
var failures := 0
const LINE := "line:scavenger,sheriff,thief"

func expect(test: bool, title: String) -> void:
	checks += 1
	if not test:
		failures += 1
		push_error(title)

func setup(seed_no := 1):
	var g = Run.new(seed_no)
	for action in ["sign","leave","battle",LINE]:
		if not g.choose(action): push_error("setup: " + action)
	return g

func formations_and_turns() -> void:
	var g = setup()
	var b: Battle = g.battle
	for order in b.formations():
		expect(order[0] != "thief" and order[-1] != "sheriff", "personality restrictions")
	for id in g.members:
		g.members[id].fear = 50
		g.members[id].pride = 50
	expect(b.formations().size() == 6, "exactly 50 is unrestricted")
	for id in g.members:
		g.members[id].fear = 90
		g.members[id].pride = 90
	expect(b.formations().size() == 2 and b.formations()[0][0] == g.leader, "forced front and unavoidable rear")
	g.members.thief.initiative = -1
	g.members.sheriff.initiative = 1
	g.choose("begin")
	expect(b.turn == "thief" and b.ap == 5, "first initiative without moving")
	expect(b.queue[-1] == "sheriff" and b.queue.count("sheriff") == 1, "last initiative exactly once")
	g = setup()
	g.choose("begin")
	b = g.battle
	expect(b.turn == "scavenger" and b.queue == ["guard","sheriff","archer","thief","boss"], "initiative interleaving")
	g.choose("basic:guard")
	expect(b.ap == 2 and b.turn == "scavenger" and b.units.guard.hp == 18 and b.units.guard.guard == 0, "opening guard absorbs first strike")
	g.choose("basic:guard")
	expect(b.units.guard.hp == 14 and not g.choose("skill2:all"), "combo and over-budget rejection")
	g.choose("end_turn")
	expect(b.turn == "sheriff" and b.ap == 4 and b.units.scavenger.hp < 28 and g.options().has("skill2:boss"), "middle-row sheriff can use signature move")
	g.choose("basic:archer")
	g.choose("basic:boss")
	expect(not g.choose("basic:boss") and g.choose("reload") and b.ap == 1, "gun capacity and reload cost")

func equipment_and_ranges() -> void:
	var g = setup()
	g.choose("equip:scavenger:bell")
	g.choose("begin")
	var b: Battle = g.battle
	g.choose("basic:all")
	expect([b.units.guard.hp,b.units.archer.hp,b.units.boss.hp] == [18,14,54] and b.units.boss.guard == 4 and b.units.guard.guard == 1 and b.ap == 2, "bell hits all for one AP")
	b.units.scavenger.hp = 9
	expect(g.choose("heal") and b.units.scavenger.hp == 15 and b.ap == 1 and not g.choose("heal"), "one consumable")
	b.units.guard.hp = 0
	b.units.archer.hp = 0
	for reach in ["front","rear","any","all"]:
		expect(b.targets("thief",reach) == ["boss"], "sole boss first and last")
	expect(b.targets("sheriff","middle").is_empty() and b.targets("thief","mirror").is_empty(), "no phantom slots")
	g = setup()
	g.choose("equip:scavenger:shield")
	g.choose("begin")
	b = g.battle
	b.units.guard.hp = 0
	g.choose("defend")
	g.choose("end_turn")
	expect(b.units.scavenger.guard == 10, "shield reserve granted once")
	g = setup()
	g.choose("equip:scavenger:hammer")
	g.choose("begin")
	b = g.battle
	b.units.guard.guard = 5
	g.choose("basic:guard")
	expect(b.units.guard.guard == 0 and b.units.guard.hp == 17, "hammer strips guard before damage")
	b.units.scavenger.weapon = "poison"
	g.choose("basic:guard")
	expect(b.units.guard.toxin == 2, "poison applied")
	var before: int = b.units.guard.hp
	g.choose("end_turn")
	expect(b.units.guard.hp == before - 2 and b.units.guard.toxin == 0, "poison resolves at target turn")
	for pair in [["sword","front"],["hammer","front"],["dagger","mirror"],["bow","any"],["hook","rear"],["poison","front"],["spear","middle"],["gun","any"],["shield","front"],["bell","all"]]:
		expect(Battle.WEAPONS[pair[0]][1] == pair[1], "catalog " + pair[0])

func bridges() -> void:
	for won in [false,true]:
		var g = Run.new(9)
		for op in ["sign","leave","steal_hook"]: g.choose(op)
		g.table.won = won
		g.settle_wager()
		expect(g.stage == Run.Stage.BATTLE and g.table == null and g.battle.stolen == won, "table to fight")
		expect(g.options().has("equip:scavenger:hook") == won and g.coins == (100 if won else 75), "stake and loot")
		if won:
			g.choose("equip:sheriff:hook")
			g.choose("equip:thief:hook")
			expect(g.battle.weapons.sheriff != "hook" and g.battle.weapons.thief == "hook", "one stolen hook")
		g.choose(LINE)
		g.choose("begin")
		expect(g.battle.units.boss.weapon == ("sword" if won else "hook"), "actual boss disarmed")
	var g = setup()
	g.choose("begin")
	g.choose("skill0:boss")
	var restored := Replay.restore(g.replay_record())
	expect(restored.has("run") and restored.run.battle.units == g.battle.units and restored.run.battle.ap == g.battle.ap, "combat replay")
	var b: Battle = g.battle
	b.units.scavenger.hp = 0
	b.units.thief.hp = 0
	b.units.boss.hp = 0
	b.result = "victory"
	g.settle_battle()
	expect(g.stage == Run.Stage.SUCCESSION and g.choose("sheriff") and g.stage == Run.Stage.END, "post-battle succession")
	expect(g.ending.contains("通关") and g.members.size() == 1, "victory and multiple casualties")

func stone_skill() -> void:
	var front = setup()
	front.members.scavenger.items.append("磨刀石")
	front.choose("begin")
	var b: Battle = front.battle
	var before := b.rng.state
	expect(b.options()["skill0:boss"].contains("伤害 12") and b.options()["skill0:archer"].contains("伤害 4"), "equipment and live rear in preview")
	expect(front.choose("skill0:boss") and b.ap == 1 and b.units.boss.hp == 48 and b.rng.state == before, "front safe, rear triple before shield, pay two AP")
	expect(not front.choose("skill0:archer") and b.rng.state == before, "unaffordable throw does not roll")
	var snapshot := {}
	for pact in ["envy:thief", "envy:scavenger"]:
		for seed_no in 40:
			var g = Run.new(seed_no)
			for op in ["sign",pact,"battle","line:sheriff,thief,scavenger","begin","end_turn","end_turn"]:
				if not g.choose(op): push_error("stone route: " + op)
			var match_: Battle = g.battle
			expect(match_.turn == "scavenger" and match_._ally_ahead() == "thief", "closest living teammate in front")
			var probe := RandomNumberGenerator.new()
			var roll_state := match_.rng.state
			probe.state = roll_state
			var misfire := probe.randi_range(0, 99) < Battle.STONE_MISFIRE_PERCENT
			var guarded: bool = pact == "envy:thief"
			snapshot[[guarded,misfire]] = true
			var before_throw := match_.units.duplicate(true)
			expect(match_.options()["skill0:boss"].contains("误中扒手"), "risk shown before committing")
			g.choose("skill0:boss")
			var ally_loss := 4 if misfire and not guarded else 0
			var boss_loss := 0 if misfire else 9
			expect(match_.units.thief.hp == before_throw.thief.hp - ally_loss and match_.units.sheriff == before_throw.sheriff, "only intended intercept, recipient immunity")
			expect(match_.units.boss.hp + match_.units.boss.guard == before_throw.boss.hp + before_throw.boss.guard - boss_loss, "one stone hits exactly one target")
			expect(match_.rng.state == probe.state and match_.ap == 3, "one roll and same cost for hit, miss and immunity")
			var copy := Replay.restore(g.replay_record())
			expect(copy.has("run") and copy.run.battle.units == match_.units and copy.run.rng.state == match_.rng.state, "pact and stone replay identically")
			if misfire:
				match_.units.thief.guard = 3
				match_.rng.state = roll_state
				match_.choose("skill0:boss")
				expect(match_.units.thief.guard == (3 if guarded else 0), "immunity preserves shield; other friendly hits absorb after halving")
			match_.units.thief.hp = 0
			expect(match_._ally_ahead() == "sheriff", "fallen interceptor no longer blocks")
			match_.units.sheriff.hp = 0
			expect(match_._ally_ahead().is_empty(), "no friendly fire when alone")
	expect(snapshot.size() == 4, "both risk outcomes seen with and without immunity")
	var old := {"version":4,"seed":1,"actions":["sign","leave","battle",LINE,"begin","skill0:boss"]}
	var restored := Replay.restore(old)
	expect(restored.has("run") and restored.run.battle.ap == 2 and restored.run.battle.units.boss.guard == 5, "old replay keeps the one-point stone")

func simulate(focus_boss: bool) -> void:
	var wins := 0
	var opener_kills := 0
	var actions := 0
	for seed_no in 64:
		var g = setup(seed_no)
		if focus_boss: g.choose("equip:scavenger:bell")
		g.choose("begin")
		var b: Battle = g.battle
		for step in 250:
			if b.phase == Battle.Phase.DONE: break
			var opts := g.options()
			var move := ""
			if focus_boss:
				for key in ["basic:boss","basic:all","skill2:boss","skill1:boss","skill0:boss"]:
					if opts.has(key):
						move = key
						break
			if move.is_empty():
				for key in opts:
					if key.begins_with("basic:"):
						move = key
						break
			if move.is_empty(): move = "reload" if opts.has("reload") else "end_turn"
			var guard_exposed: bool = b.round_no == 1 and b.turn == "scavenger" and b.units.guard.hp > 0
			if not g.choose(move): break
			actions += 1
			if guard_exposed and b.units.guard.hp == 0:
				opener_kills += 1
		expect(b.phase == Battle.Phase.DONE, "simulation terminates")
		if b.result == "victory": wins += 1
	print("policy boss focus=",focus_boss," wins=",wins,"/64; actions=",actions," first-turn guard KOs=",opener_kills)

func _initialize() -> void:
	var solo = setup()
	solo.members.erase("sheriff")
	solo.members.erase("thief")
	solo.start_battle(false)
	solo.choose("line:scavenger")
	solo.choose("begin")
	expect(solo.battle.ap == 5, "solo can use full skill set")
	expect(Battle.position_ap(0,2) == 3 and Battle.position_ap(1,2) == 5, "short party uses front and rear")
	var burst = setup()
	burst.members.scavenger.attack_bonus = 59
	burst.choose("begin")
	var trial: Battle = burst.battle
	expect(trial.units.boss.guard == 6 and trial.units.boss.hp == 54, "finite protection")
	expect(burst.choose("skill0:boss") and trial.result == "victory" and trial.units.guard.hp == 18 and trial.units.archer.hp == 16, "one hit through full shield ends fight")
	var lamp = setup()
	lamp.choose("begin")
	var encounter: Battle = lamp.battle
	encounter.units.archer.hp = 0
	encounter.units.boss.guard = 0
	while encounter.round_no == 1 and encounter.phase == Battle.Phase.ACTIVE:
		lamp.choose("end_turn")
	expect(encounter.units.boss.guard == 0 and encounter.units.boss.max_ap == 5, "dead lantern cannot refresh, AP stays with opening slot")
	formations_and_turns()
	stone_skill()
	equipment_and_ranges()
	bridges()
	simulate(false)
	simulate(true)
	print("%d battle checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
