extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
const Ledger = preload("res://core/pawn_ledger.gd")
var failures := 0
var checks := 0

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func game(id := "sheriff", seed_value := 2, item := "", version := 12):
	var g := Run.new(seed_value,item)
	g.rules_version = version # Fixed-route fixtures also serve the v10-v12 replay comparison.
	g.choose("pick_origin")
	g.choose("origin:"+id)
	return g

func visit(g,place: String) -> void:
	g.road.x = g.road.STOPS[place]
	check(g.choose("visit:"+place),"reachable "+place)

func combat(g,order: String) -> void:
	check(g.choose("line:"+order) and g.choose("begin"),"deploy "+order)

func equip_and_attack() -> void:
	var g = game()
	var p: Dictionary = g.members.sheriff
	g.receive("sheriff",["愚者的盾牌","锈迹斑斑的袖剑","铁扣腕带","送葬钩","错印勘误章"])
	check(g.choose("wear:sheriff:sheriff:愚者的盾牌") and g.choose("wear:sheriff:sheriff:锈迹斑斑的袖剑"),"two trinkets")
	check(not g.choose("wear:sheriff:sheriff:铁扣腕带") and not g.choose("remove:sheriff:weapon"),"fixed identity and two slot limit")
	check(g.choose("wear:sheriff:sheriff:送葬钩"),"independent item skill slot")
	var old: String = p.common
	var learned: String = "虚晃一招" if old == "落井下石" else "落井下石"
	check(g.choose("revise:sheriff:"+learned) and p.common == learned and not g.choose("revise:sheriff:"+old),"stamp consumed")
	p.common = "落井下石"
	g.members.smuggler = g.Characters.make("smuggler",g.rng)
	g.members.smuggler.common = p.common
	visit(g,"gate")
	check(g.choose("gate_battle"),"gate battle")
	combat(g,"sheriff,smuggler")
	var b = g.battle
	check(b.Skills.names(b.units.sheriff).size() == 4 and b.Skills.names(b.units.smuggler).size() == 3,"optional fourth skill")
	var hp: int = b.units.boss.hp
	check(g.choose("skill2:boss") and b.common_uses == [1,0] and hp-b.units.boss.hp == 4,"shared attack and exactly one sleeve strike")
	b.turn = "smuggler"
	b.ap = 5
	hp = b.units.boss.hp
	check(g.choose("skill2:boss") and hp-b.units.boss.hp == 4 and b.common_uses == [2,0],"ally inherits only friendly battle stack")
	b.turn = "sheriff"
	b.ap = 5
	check(g.choose("defend") and b.units.sheriff.guard >= 5,"fool shield increases guard")
	g.start_battle(false)
	check(g.battle.common_uses == [0,0],"new battle resets stack")

func market_and_pawn() -> void:
	var g = game("sheriff",3) # Both stores are present.
	visit(g,"dealer")
	check(g.choose("trade"),"open dealer")
	check(g.choose("buy_one:锈迹斑斑的袖剑") and g.market.cash.dealer == 45 and g.coins == 85,"money changes hands")
	check(g.choose("sell_one:锈迹斑斑的袖剑") and g.market.cash.dealer == 34 and g.coins == 96,"dealer buys higher")
	check(g.choose("buy_one:锈迹斑斑的袖剑"),"buy back actual stock")
	g.choose("road_leave")
	visit(g,"gate")
	g.choose("rubble")
	visit(g,"altar")
	g.choose("leave")
	visit(g,"pawn")
	g.choose("trade")
	check(g.choose("improve:锈迹斑斑的袖剑") and g.choose("buy_one:隔世当票"),"upgrade physical accessory and buy ticket")
	check(g.choose("pledge:精制·锈迹斑斑的袖剑") and not g.choose("redeem") and "隔世当票" not in g.members.sheriff.items,"deposit removes item and ticket")
	var restored := Replay.restore(g.replay_record())
	check(restored.has("run") and restored.run.pledge == g.pledge,"replay reproduces deposit without filesystem")
	var path := OS.get_environment("TEMP").path_join("devils-pawn-test-%s.cfg"%OS.get_process_id())
	check(Ledger.replace_item(path,"",g.pledge),"commit actual ledger")
	g.lose_member("sheriff",Run.Stage.END)
	g = game("thief",3,Ledger.read_item(path))
	g.road.progress = 2
	visit(g,"pawn")
	g.choose("trade")
	check(g.choose("redeem") and "精制·锈迹斑斑的袖剑" in g.members.thief.items and not g.choose("redeem"),"death plus new origin redeems quality exactly once")
	check(Ledger.replace_item(path,"精制·锈迹斑斑的袖剑","") and Ledger.read_item(path) == "","persist redemption over existing file")
	DirAccess.remove_absolute(path)
	g.Curses.bind(g,"thief","贪婪")
	g.choose("road_leave")
	visit(g,"pawn")
	check(g.stage == Run.Stage.PURCHASE and g.choose("purchase:隔世当票"),"forced purchase with stock")
	g.choose("road_leave")
	visit(g,"pawn")
	check(g.stage == Run.Stage.PURCHASE and g.choose("purchase_all"),"repeat encounter demands purchase")
	g.choose("road_leave")
	visit(g,"pawn")
	check(g.stage == Run.Stage.SHOP,"empty vendor cannot collect debt")

func kill_route() -> void:
	var g = game("thief",912) # Both stores and the roadside cache are present.
	visit(g,"cache")
	visit(g,"cart")
	for action in ["talk","meal","curse"]: check(g.choose(action),"poison route "+action)
	check(g.killed.has("cart"),"poison is active kill")
	for place in ["dealer","gate","court","pawn"]:
		if place == "pawn":
			visit(g,"altar")
			g.choose("leave")
		visit(g,place)
		check(g.choose("trial_battle" if place == "court" else ("gate_battle" if place == "gate" else "shop_fight")),"fight at "+place)
		combat(g,"thief")
		if place == "court": check(g.choose("bolt_door"),"secure the courtroom")
		g.battle.units.boss.hp = 1
		g.battle.units.boss.guard = 0 # Isolate the verdict from the pawn shield, covered by rare_stops.
		check(g.choose("basic:boss") and g.stage == Run.Stage.VERDICT,"knockdown awaits decision")
		check(g.choose("execute") and g.killed.has(place),"decision records "+place)
		if place == "court": check(g.choose("execute"),"independent defendant verdict")
	visit(g,"boss")
	check(g.options().keys() == ["battle"] and not g.choose("roll") and not g.choose("road_leave"),"no alternate mirror ending")
	g.members.smuggler = g.Characters.make("smuggler",g.rng)
	g.members.thief.fear = 0
	g.choose("battle")
	combat(g,"thief,smuggler")
	var b = g.battle
	check(b.mirror and b.living(1) == ["mirror_thief","mirror_smuggler"] and b.units.mirror_thief.common == b.units.thief.common,"whole formation mirrored")
	b.units.mirror_thief.hp = 1
	check(g.choose("basic:mirror_thief") and g.stage == Run.Stage.BATTLE,"must defeat both mirrors")
	b.turn = "smuggler"
	b.ap = 5
	b.units.mirror_smuggler.hp = 1
	check(g.choose("basic:mirror_smuggler") and g.stage == Run.Stage.VERDICT,"mirror judgment")
	var before: int = g.members.thief.items.size()
	check(g.choose("execute") and g.members.thief.items.size()-before in [2,3] and "全杀" in g.ending,"kill ending and rewards")
	g = game()
	g.road.progress = 2
	visit(g,"boss")
	g.choose("battle")
	combat(g,"sheriff")
	g.battle.units.boss.guard = 0
	g.battle.units.boss.hp = 1
	g.choose("basic:boss")
	before = g.members.sheriff.items.size()
	check(g.choose("mercy") and g.members.sheriff.items.size() == before+1 and g.members.sheriff.items.back() == "守门人的门闩" and not g.killed.has("boss"),"mercy grants exclusive, no kill")

func targeting_and_curve() -> void:
	var g = game()
	var p: Dictionary = g.members.sheriff
	p.pride = 20
	var low: int = g.Characters.grow(p,"pride",10)
	p.pride = 90
	check(low == 8 and g.Characters.grow(p,"pride",10) == 1,"high attributes grow slowly")
	g.members.smuggler = g.Characters.make("smuggler",g.rng)
	g.receive("sheriff",["愚者的盾牌"])
	g.choose("wear:sheriff:sheriff:愚者的盾牌")
	g.road.progress = 2
	visit(g,"boss")
	check(not g.options().has("intimidate"),"pride alone cannot bypass boss")
	g.receive("sheriff",[g.Road.TIP,"无主碑拓"])
	check(g.options().has("intimidate"),"weakness plus clue combo")
	g.choose("battle")
	combat(g,"sheriff,smuggler")
	var b = g.battle
	var saw_cover := false
	var saw_hide := false
	for i in 120:
		b.turn = "sheriff"
		b.units.sheriff.erase("hide")
		b.units.smuggler.erase("cover")
		b.defend(b.units.sheriff)
		b.turn = "archer"
		if b.units.sheriff.has("hide"): saw_hide = b.intercept("sheriff") == "smuggler"
		if b.units.smuggler.has("cover"): saw_cover = b.intercept("smuggler") == "sheriff"
	check(saw_hide and saw_cover,"fool shield redirects actual opposing single-target hits")
	g = game()
	g.road.progress = 2
	for id in g.kill_targets(): g.record_kill(id)
	visit(g,"boss")
	g.choose("battle")
	combat(g,"sheriff")
	b = g.battle
	b.turn = "mirror_sheriff"
	for i in 5: b._apply_damage(b.units.sheriff,1)
	check(b.units.sheriff.hp == 22,"mirror's five one-point hits deal six")
	var old := Replay.restore({"version":9,"seed":3,"actions":["pick_origin","origin:thief","remove:thief:weapon","wear:thief:thief:匕首"]})
	check(old.has("run") and old.run.members.thief.gear.weapon == "匕首","v9 replays preserve legacy equipment")

func simulate() -> void:
	for id in Run.Characters.ORIGINS:
		for variant in 4:
			var g = game(id,variant + 7)
			g.road.progress = 2
			if variant % 2 == 1:
				for place in g.kill_targets(): g.record_kill(place)
			var party: Array = [id]
			if id != "patient":
				g.members.smuggler = g.Characters.make("smuggler",g.rng)
				party.append("smuggler")
			visit(g,"boss")
			g.choose("battle")
			var formation: Array = g.battle.formations()[0]
			combat(g,",".join(formation))
			var ai := RandomNumberGenerator.new()
			ai.seed = 21+variant
			for step in 500:
				if g.stage != Run.Stage.BATTLE: break
				var actions: Array = g.options().keys()
				actions.erase("escape")
				check(not actions.is_empty() and g.choose(actions[ai.randi_range(0,actions.size()-1)]),"seeded combat advances")
			check(g.stage != Run.Stage.BATTLE,"fight terminates")

func walk(g,place: String) -> bool:
	g.road.x = g.road.STOPS[place]
	return g.choose("visit:"+place)

func fight_naturally(g,entry: String, response := "adapt") -> bool:
	if not g.choose(entry): return false
	var order: Array = g.battle.formations()[0]
	if not g.choose("line:"+",".join(order)) or not g.choose("begin"): return false
	for step in 220:
		if g.stage != Run.Stage.BATTLE: break
		var options: Dictionary = g.options()
		var b = g.battle
		var u: Dictionary = b.units[b.turn]
		var target: String = b.living(1).back()
		var move := "basic:"+target
		if response != "repeat" and b.mirror and b.round_no == 1 and b.read_actor == b.turn:
			move = "defend"
			if response == "adapt" and b.predictable:
				if b.prediction != "普攻" and options.has("basic:"+target):
					move = "basic:"+target
				else:
					for choice in options:
						if str(choice).begins_with("skill"):
							var slot := int(str(choice).split(":")[0].right(1))
							if b.Skills.names(u)[slot] != b.prediction:
								move = choice
								break
		elif options.has("bolt_door"): move = "bolt_door"
		elif options.has("skill1:"+target) and b.turn == "sheriff": move = "skill1:"+target
		elif u.hp <= 11 and options.has("heal"): move = "heal"
		elif u.hp <= 13 and options.has("eat"): move = "eat"
		elif u.weapon == "gun" and u.ammo == 0: move = "reload"
		if not options.has(move): move = "end_turn"
		if not g.choose(move): return false
	return g.stage in [Run.Stage.VERDICT,Run.Stage.SPOILS]

func reach_mirror(g) -> bool:
	if g.road.has_cache: walk(g,"cache")
	walk(g,"cart")
	if g.Road.VENOM in g.members.thief.items:
		for act in ["talk","meal","curse"]:
			if not g.choose(act): return false
	elif not fight_naturally(g,"cart_fight") or not g.choose("finish_foe"): return false
	if "dealer" in g.road.shops:
		walk(g,"dealer")
		g.choose("trade")
		g.choose("buy_one:锈迹斑斑的袖剑")
		g.choose("road_leave")
		g.choose("wear:thief:thief:锈迹斑斑的袖剑")
	g.choose("wear:thief:thief:磨刀石")
	if "dealer" in g.road.shops:
		walk(g,"dealer")
		if not fight_naturally(g,"shop_fight") or not g.choose("execute"): return false
	walk(g,"gate")
	if not fight_naturally(g,"gate_battle") or not g.choose("execute"): return false
	if g.road.has_inn: walk(g,"inn")
	if g.rules_version >= 11:
		walk(g,"court")
		if not fight_naturally(g,"trial_battle") or not g.choose("execute") or not g.choose("execute"): return false
	if g.road.creatures:
		walk(g,"imp")
		if not fight_naturally(g,"creature_fight") or not g.choose("execute"): return false
	walk(g,"altar")
	if g.stage == Run.Stage.FORK:
		var fork_stop := "fork_rest" if g.road.rare_branch.begins_with("rest_") else "fork_out"
		g.road.fork_map.x = g.road.fork_map.STOPS[fork_stop]
		g.choose("visit:"+fork_stop)
	if g.road.rare_branch.begins_with("rest_"): g.choose(g.road.rare_branch)
	else: g.choose("leave")
	if "pawn" in g.road.shops:
		walk(g,"pawn")
		if not fight_naturally(g,"shop_fight") or not g.choose("execute"): return false
	if g.road.creatures:
		for place in ["toll","bell_warden"]:
			walk(g,place)
			if not fight_naturally(g,"creature_fight") or not g.choose("execute"): return false
	return walk(g,"boss")

func natural_ending() -> void:
	for seed_value in 128:
		var g = game("thief",seed_value,"",Run.REPLAY_VERSION)
		if not reach_mirror(g): continue
		if not fight_naturally(g,"battle") or not g.choose("execute"): continue
		var loaded := Replay.restore(g.replay_record())
		check(loaded.has("run") and loaded.run.ending == g.ending and loaded.run.killed == g.killed and loaded.run.members == g.members,"unmodified complete route replays")
		print("Full kill route completed through %d public actions, seed %d." % [g.history.size(),seed_value])
		return
	check(false,"full kill route reachable without injected stats")

func ui_path() -> void:
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	var ui = current_scene
	ui.game = Run.new(3) # Deterministic encounter for the interactive shop test.
	ui.game.choose("pick_origin")
	ui.act("origin:thief")
	ui.game.road.x = ui.game.Road.STOPS.dealer
	ui.act("visit:dealer")
	ui.act("trade")
	ui.act("buy_one:愚者的盾牌")
	ui.act("road_leave")
	ui.game.road.x = ui.game.Road.STOPS.gate
	ui.act("visit:gate")
	ui.act("gate_battle")
	ui.act("line:thief")
	ui.act("begin")
	await process_frame
	var captions := []
	for button in ui.box.find_children("*","Button",true,false): captions.append(button.text)
	check("攻击" in captions and "防御" in captions and "顺手牵羊" in captions and "道具" in captions and "逃跑" in captions,"actual combat bar")
	ui.toggle_combat("basic")
	for button in ui.box.find_children("*","Button",true,false):
		if "匕首普攻" in button.text:
			button.pressed.emit()
			break
	check(ui.game.battle.ap == 4,"target selection from on-screen attack button")
	ui.game.battle.units.boss.hp = 1
	ui.act("basic:boss")
	check(ui.game.stage == Run.Stage.VERDICT,"actual verdict screen")
	ui.act("mercy")

func verify() -> void:
	equip_and_attack()
	market_and_pawn()
	kill_route()
	targeting_and_curve()
	simulate()
	natural_ending()
	await ui_path()
	print("%d new combat, merchant, ledger and kill-route checks; %d failures"%[checks,failures])
	quit(1 if failures else 0)

func _initialize() -> void: call_deferred("verify")
