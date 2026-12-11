extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var checks := 0
var failures := 0

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func fresh(seed_no := 42):
	var game := Run.new(seed_no)
	check(game.choose("start_road"), "one entry into the road")
	return game

func perform(g, actions: Array) -> void:
	for id in actions:
		if id.begins_with("visit:"): g.road.x = g.Road.STOPS[id.trim_prefix("visit:")]
		check(g.choose(id), "expected action " + id)

func patience_and_loot() -> void:
	var g = fresh()
	var cap := 6
	for pride in range(101):
		var value: int = g.Road.patience_cap(pride)
		check(value <= cap and value >= 1 and value <= 5,"monotone patience")
		cap = value
	check(not g.choose("visit:cart") and not g.choose("visit:altar"), "no remote interaction or premature crossing")
	perform(g, ["visit:cart","talk","tip","speak:thief","map","lift"])
	check(g.road.patience.cart == 2 and g.Road.KEY in g.members.thief.items, "free clever theft and one point spent on switching")
	check(g.Road.TIP in g.members.scavenger.items and not g.choose("lift"), "retains earlier speaker's intel; no duplicate theft")
	perform(g, ["speak:sheriff","trade"])
	check(g.options().has("badge") and g.options()["speak:thief"].contains("将收桌"), "role-specific tool and final-switch warning")
	perform(g, ["speak:thief"])
	check(g.options().size() == 2 and g.options().has("road_leave") and g.options().has("cart_fight"), "exactly leave or fight at zero")
	var record = g.replay_record()
	check(not g.choose("badge") and not g.choose("talk") and g.replay_record() == record, "refused actions cannot change the run")
	perform(g, ["road_leave","speak:sheriff","visit:cart"])
	check(g.road.patience.cart == 0 and g.road.speaker == "thief" and not g.choose("trade"), "re-entry cannot reset patience or bypass lock")
	perform(g, ["road_leave","visit:gate","side_gate","visit:altar","leave","speak:sheriff","visit:boss","intimidate"])
	check(g.stage == Run.Stage.END, "key and later pride lead all the way to ending")
	var restored := Replay.restore(g.replay_record())
	check(restored.has("run") and restored.run.ending == g.ending and restored.run.members == g.members and restored.run.road.patience == g.road.patience, "road replay with different speakers")

func tricks() -> void:
	for method in ["badge","buy","bluff","curse"]:
		var g = fresh()
		if method in ["bluff","curse"]: perform(g, ["visit:cache"])
		perform(g, ["visit:cart"])
		match method:
			"badge": perform(g, ["trade","speak:sheriff","badge"])
			"buy": perform(g, ["trade","buy"])
			"bluff": perform(g, ["talk","tip","bluff"])
			"curse":
				perform(g, ["talk"])
				check(not g.choose("curse"), "meal prop absent until invited")
				perform(g, ["meal","curse"])
		check(g.stage == Run.Stage.ROAD and not g.road.closed.is_empty() and g.road.stock.is_empty(), "resolved cart on the road")
		check(g.coins == (73 if method == "buy" else 100), "price and confiscation")
		check(g.members[g.road.speaker].items.count("磨刀石") == 1 and not g.choose("visit:cart"), "award exactly once")
	for item in ["lift","bluff"]:
		var g = fresh()
		if item == "bluff": perform(g, ["visit:cache"])
		else: perform(g, ["speak:thief"])
		perform(g, ["visit:cart","talk",item])
		check(g.stage == Run.Stage.TABLE and g.wager_actor == g.road.speaker, "risky approach seats the real speaker at the wager")
		g.table.won = true
		g.settle_wager()
		check(g.stage == Run.Stage.ROAD and g.Road.KEY in g.members[g.road.speaker].items, "wager loot returns to the speaker")
	var lost = fresh()
	perform(lost, ["speak:thief","visit:cart","talk","lift"])
	lost.table.won = false
	lost.settle_wager()
	check(lost.coins == 75 and lost.members.thief.fear == 65 and lost.members.scavenger.fear == 15, "stake charged to person at table")

func road_battles() -> void:
	for angry in [false,true]:
		var g = fresh()
		perform(g, ["visit:cart","talk"])
		if angry: perform(g, ["taunt"])
		perform(g, ["cart_fight","line:scavenger,sheriff,thief","begin","end_turn"])
		check(g.battle.units.size() == 4 and g.battle.units.boss.name == "走私犯", "road encounter uses its own enemy")
		check(g.battle.units.boss.guard == (0 if angry else 6), "dialogue changes enemy combat behavior")
		g.battle.units.boss.hp = 1
		g.battle.units.boss.guard = 0
		perform(g, ["basic:boss"])
		check(g.stage == Run.Stage.ROAD and g.Road.KEY in g.members[g.leader].items, "victory resumes exploration with loot")
	var g = fresh()
	perform(g, ["visit:gate","speak:sheriff","speak:thief"])
	check(g.options().size() == 2 and not g.choose("rubble"), "closed gate also disallows social and other event actions")
	perform(g, ["gate_battle","line:scavenger,sheriff,thief","begin"])
	g.battle.units.boss.hp = 1
	perform(g, ["basic:boss"])
	check(g.stage == Run.Stage.ROAD and g.road.progress == 1, "gate combat unlocks onward travel")

func wager_journeys() -> void:
	var wins := 0
	for seed_no in 64:
		var game = fresh(seed_no)
		perform(game, ["speak:thief","visit:cart","talk","lift"])
		for step in 64:
			if game.stage != Run.Stage.TABLE: break
			var action := ""
			match game.table.phase:
				game.Table.Phase.DRAFT: action = "take_0"
				game.Table.Phase.OBSERVE: action = "cards"
				game.Table.Phase.PICK: action = "play_%d" % game.table.playable(0)[0]
				game.Table.Phase.COMPARE: action = "compare"
				game.Table.Phase.APPEAL: action = "accept"
			check(game.choose(action), "legal physical wager, seed %d" % seed_no)
		check(game.stage == Run.Stage.ROAD, "wager returns to the cart")
		var has_key: bool = game.Road.KEY in game.members.thief.items
		wins += int(has_key)
		check(has_key == (game.Road.KEY not in game.road.stock), "key can only be in one place")
		check(game.coins == (100 if has_key else 75), "settlement matches actual card result")
		if has_key: perform(game, ["visit:gate","side_gate"])
		else: perform(game, ["speak:scavenger","visit:gate","sign"])
		perform(game, ["visit:altar","leave","speak:sheriff","visit:boss","intimidate"])
		var restored := Replay.restore(game.replay_record())
		check(restored.has("run") and restored.run.ending == game.ending and restored.run.members == game.members and restored.run.road.stock == game.road.stock and restored.run.rng.state == game.rng.state, "replay full exploration and wager")
	check(wins > 0 and wins < 64, "seed corpus exercised both wager outcomes")

func exhausted_boss() -> void:
	var g = fresh()
	perform(g, ["visit:gate","sign","visit:altar","leave","visit:boss","speak:sheriff","speak:thief","speak:scavenger","speak:sheriff"])
	check(g.options().size() == 2 and g.options().has("road_leave") and g.options().has("battle") and not g.choose("intimidate"), "high pride does not reopen an exhausted boss")
	perform(g, ["road_leave","visit:boss","battle"])
	check(g.stage == Run.Stage.BATTLE, "closed boss table permits combat")
	g = fresh()
	perform(g, ["visit:gate","fight"])
	check(g.stage == Run.Stage.SELECT_FIGHTER, "explicit high-stakes duel still invites a volunteer")

func _initialize() -> void:
	patience_and_loot()
	tricks()
	road_battles()
	wager_journeys()
	exhausted_boss()
	print("%d road, patience and settlement checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)
