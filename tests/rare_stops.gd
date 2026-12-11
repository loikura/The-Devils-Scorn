extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var failures := 0

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func start(seed_value: int, role := "thief"):
	var g := Run.new(seed_value)
	g.choose("pick_origin")
	g.choose("origin:"+role)
	return g

func visit(g, stop: String) -> bool:
	g.road.x = g.road.STOPS[stop]
	if not g.choose("visit:"+stop): return false
	if stop == "altar" and g.stage == Run.Stage.FORK:
		var target := "fork_rest" if g.road.rare_branch.begins_with("rest_") else "fork_shrine"
		g.road.fork_map.x = g.road.fork_map.STOPS[target]
		return g.choose("visit:"+target)
	return true

func layout_histogram() -> Dictionary:
	var counts := {}
	var first := {}
	for seed_value in 10000:
		var road := Run.Road.new()
		road.roll_landmarks(seed_value)
		var generated: Array = road.shops.duplicate()
		if road.has_cache: generated.append("cache")
		generated.append(road.rare_branch)
		if road.shops.size() == 2 and road.has_cache: generated.append("all_stores_cache")
		if road.shops.is_empty(): generated.append("no_stores")
		for key in generated:
			counts[key] = int(counts.get(key,0))+1
			if not first.has(key): first[key] = seed_value
	var expected := {"dealer":1800,"pawn":800,"cache":1500,"rest_inn":800,"rest_tavern":800,"paradise":1000,"take_glass":100,"take_future":100,"take_left_hand":100}
	for key in expected:
		expect(absi(counts.get(key,0)-expected[key]) < maxi(40,expected[key]/7),"distribution "+key)
	print("10,000 seeded routes: ",counts,"; first seeds: ",first)
	return first

func branches(first: Dictionary) -> void:
	for branch in ["","paradise","rest_inn","rest_tavern","take_glass","take_left_hand","take_future"]:
		var g = start(first[branch],"plague" if branch == "rest_tavern" else "thief")
		expect(not g.can_choose("rest_inn") and not g.road.visible_on_map("inn"),"no road rest")
		visit(g,"gate")
		g.choose("rubble")
		visit(g,"altar")
		for option in ["paradise","rest_inn","rest_tavern","take_glass","take_left_hand","take_future"]:
			expect(g.can_choose(option) == (option == branch) and g.options().has(option) == (option == branch),"only the generated branch is offered")
		if not branch.begins_with("rest_"): continue
		var rec: Dictionary = g.replay_record()
		var hp: int = g.members[g.leader].hp
		expect(g.choose(branch) and g.stage == Run.Stage.ROAD and g.road.progress == 2 and g.road.rested,"one visit opens the final road")
		expect(g.members[g.leader].hp == mini(28,hp+8),"heal capped")
		var restored := Replay.restore(g.replay_record())
		expect(restored.has("run") and restored.run.members == g.members and restored.run.road.rare_branch == branch,"replay identical recovery")
		expect(not g.choose(branch) and not visit(g,"inn") and not visit(g,"altar"),"no revisit via coordinates or stale command")
		var deep = Replay.restore(rec).run
		deep.members[deep.leader].hp = 1
		deep.members.smuggler = deep.Characters.make("smuggler",deep.rng)
		deep.members.smuggler.hp = 2
		deep.choose(branch)
		expect(deep.members[deep.leader].hp == (28 if branch == "rest_tavern" else 9) and deep.members.smuggler.hp == (28 if branch == "rest_tavern" else 10),"one rest resolves for each party member")

func rest_costs(seed_value: int) -> void:
	var g = start(seed_value)
	visit(g,"gate")
	g.choose("rubble")
	visit(g,"altar")
	g.Curses.bind(g,"thief","贪婪")
	g.members.thief.hp = 10
	expect(g.choose("rest_inn") and g.stage == Run.Stage.PURCHASE and g.members.thief.hp == 10,"rest awaits the compulsory transaction")
	expect(g.choose("purchase:干粮") and g.stage == Run.Stage.ROAD and g.members.thief.hp == 18 and g.road.progress == 2,"pay then rest exactly once")
	expect(not g.choose("rest_inn"),"return cannot renew rest")
	g = start(seed_value)
	visit(g,"gate")
	g.choose("rubble")
	visit(g,"altar")
	g.Curses.bind(g,"thief","贪婪")
	g.coins = 0
	expect(g.choose("rest_inn") and g.stage == Run.Stage.END and not g.road.rested,"insolvency cannot claim rewards")

func fight(g, place: String) -> void:
	visit(g,place)
	expect(g.choose("shop_fight") and g.choose("line:thief") and g.choose("begin"),"normal shop combat")

func merchants(first: Dictionary) -> void:
	var empty = start(first.no_stores)
	for shop in ["dealer","pawn"]:
		expect(shop not in empty.kill_targets() and not empty.road.visible_on_map(shop) and not visit(empty,shop),"absent shop is never a target, marker or command")
	var g = start(first.all_stores_cache)
	g.road.progress = 2
	for site in g.kill_targets():
		if site != "dealer": g.record_kill(site)
	expect(not g.all_dead_before_gate(),"bypassing a generated store is not all-kill")
	g.receive("thief",["锈迹斑斑的袖剑","磨刀石"])
	g.choose("wear:thief:thief:锈迹斑斑的袖剑")
	g.choose("wear:thief:thief:磨刀石")
	g.hostile.dealer = false
	visit(g,"dealer")
	g.choose("trade")
	g.choose("buy_one:干粮")
	g.choose("sell_one:盗贼手套")
	var remaining: Array = g.market.stocks.dealer.duplicate()
	var bag: Array = g.members.thief.items.duplicate()
	g.choose("shop_fight")
	g.choose("line:thief")
	g.choose("begin")
	var b = g.battle
	expect(b.units.boss.max_hp == b.DEALER_HP and not b.units.boss.has("common"),"dealer uses boss rules")
	var hp: int = b.units.thief.hp
	for i in 3:
		g.choose("basic:boss")
		expect(b.units.thief.hp == hp-(b.DEALER_CHANGE if i == 2 else 0),"counter counts actions, ignores sleeve follow-ups")
	expect(b.units.boss.hp == b.DEALER_HP-18,"dagger + stone + sleeve = 6 per clean attack")
	b.units.boss.hp = 1
	g.choose("basic:boss")
	expect(g.choose("execute") and g.members.thief.items == bag + remaining,"execute transfers actual remaining stock, including goods previously sold")
	expect(g.all_dead_before_gate() and g.market.stocks.dealer.is_empty() and not visit(g,"dealer"),"single transfer and all-kill updated")
	g = start(first.pawn)
	g.road.progress = 2
	fight(g,"pawn")
	b = g.battle
	expect(b.units.boss.hp == 84 and b.units.boss.guard == 10,"pawn shield and health")
	b.units.thief.hp = 200
	b.units.thief.max_hp = 200
	g.choose("end_turn")
	expect(b.units.thief.hp == 165 and b.units.boss.guard == 10,"shield persists into own turn, five hits at seven, resets next round")
	for i in 3: g.choose("basic:boss")
	expect(b.units.boss.guard == 0,"can remove shield early")
	g.choose("end_turn")
	expect(b.units.thief.hp == 140 and b.units.boss.guard == 10,"breaking shield cuts each hit to five")
	g = start(first.pawn)
	g.members.thief.hp = 14
	g.road.progress = 2
	fight(g,"pawn")
	b = g.battle
	expect(not g.can_choose("heal"),"combat cannot create a first-aid kit")
	expect(g.choose("skill0:boss") and b.ap == 3 and b.units.thief.guard == 10 and b.units.boss.guard == 0,"pickpocket spends two AP to steal the pawn shield")
	g = start(first.dealer)
	g.members.thief.hp = 10
	g.receive("thief",["备用止血包"])
	fight(g,"dealer")
	expect(g.choose("heal") and g.battle.units.thief.hp == 16 and not g.choose("heal") and "备用止血包" not in g.members.thief.items,"first aid spends one real unit and cannot be repeated")
	g.start_battle(false)
	g.choose("line:thief")
	g.choose("begin")
	expect(not g.can_choose("heal"),"next encounter does not replenish medicine")
	var old := Replay.restore({"version":11,"seed":first.no_stores,"actions":["pick_origin","origin:thief","visit:dealer","shop_fight","line:thief","begin"]})
	expect(old.has("run") and old.run.battle.units.boss.hp == 24 and old.run.road.has_inn,"v11 replays keep deterministic shops and old combat")

# Identical prepared two-member parties across opponents. Measures this policy only.
func boss_comparison(plan: String) -> Dictionary:
	var results := {}
	for site in ["court","ordinary","dealer","pawn"]:
		var wins := 0
		var health := 0
		for seed_value in 128:
			var g = start(seed_value,"sheriff")
			g.members.smuggler = g.Characters.make("smuggler",g.rng)
			for id in g.members:
				g.receive(id,["磨刀石","锈迹斑斑的袖剑","备用止血包"])
				g.choose("wear:%s:%s:磨刀石" % [id,id])
				g.choose("wear:%s:%s:锈迹斑斑的袖剑" % [id,id])
			if plan == "wrath_and_healing": g.Curses.bind(g,"smuggler","暴怒")
			g.start_battle(false)
			var b = g.battle
			b.trial = site == "court"
			if site in ["dealer","pawn"]: b.merchant = site
			b.choose("line:sheriff,smuggler")
			b.choose("begin")
			for step in 200:
				if b.phase == b.Phase.DONE: break
				var actions: Dictionary = b.options()
				var action := "end_turn"
				if b.turn == "sheriff" and actions.has("skill1:boss"): action = "skill1:boss"
				elif plan != "press" and b.units[b.turn].hp <= 14 and actions.has("heal"): action = "heal"
				elif b.units[b.turn].weapon == "gun" and b.units[b.turn].ammo == 0: action = "reload"
				else:
					for target in ["archer","boss","guard"]:
						if actions.has("basic:"+target):
							action = "basic:"+target
							break
				b.choose(action)
			if b.result == "victory":
				wins += 1
				for id in b.living(0): health += b.units[id].hp
		results[site] = wins
		print("Prepared sheriff and smuggler, %s, vs %s: %d / 128 wins; surviving HP total %d" % [plan,site,wins,health])
	return results

func _initialize() -> void:
	var first := layout_histogram()
	branches(first)
	rest_costs(first.rest_inn)
	merchants(first)
	var press := boss_comparison("press")
	var heal := boss_comparison("healing")
	var risk := boss_comparison("wrath_and_healing")
	expect(press.ordinary > press.dealer and heal.dealer > heal.pawn,"attacking merchants has a measurable premium for this party")
	expect(risk.pawn > 0 and heal.dealer > 0,"both merchants are beatable with preparation")
	print("Rare stops, rests and shop bosses: %d failures" % failures)
	quit(1 if failures else 0)
