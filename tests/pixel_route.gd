extends SceneTree
## Public-command journeys. The combat test does not write to HP, AP,
## encounter results, progression flags, inventories or the random generator.
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
const Chapters = preload("res://core/chapters.gd")
const Goods = preload("res://core/night_goods.gd")
const BLOCKERS := ["gate","toll","bell_warden"]
var errors := 0
var fights := 0
var routes := 0
var seen := {}
var finals := {}
var lengths := {}
var seeds := {}
var tested_undo := false
var tested_shrine := false
var tested_rest := false

func check(ok: bool, label: String) -> bool:
	if not ok:
		errors += 1
		push_error(label)
	return ok

func start(key: int, origin := "thief", ticket := ""):
	var game := Run.new(key,ticket,true,18)
	check(game.choose("pick_origin") and game.choose("origin:"+origin),"start v18")
	return game

func arrival(game, id: String) -> bool:
	return check(id in game.chapter_stops() and game.advance_at(id),"stop %s (seed %d) at %s, available %s" % [id,game.initial_seed,game.road.chapter,game.chapter_stops()])

func play(game, action: String) -> bool:
	return check(game.choose(action),"action %s (seed %d) at stage %s, options %s" % [action,game.initial_seed,game.stage,game.options()])

func restore(game):
	var state: Dictionary = game.replay_record()
	var replay: Dictionary = Replay.restore(state)
	if not check(replay.has("run"),"replay failed: %s" % replay.get("error","")): return null
	var copy = replay.run
	check(copy.history == game.history and copy.stage == game.stage and copy.ending == game.ending and copy.rng.state == game.rng.state,"replay action state")
	check(copy.members == game.members and copy.coins == game.coins and copy.chapters.visited == game.chapters.visited,"replay world state")
	check(copy.events == game.events and copy.options() == game.options(),"replay events and choices")
	check(copy.chapter_stops() == game.chapter_stops(),"replay access")
	return copy

func fight(game, id: String, verdict := "mercy") -> bool:
	var cmd := "gate_battle" if id == "gate" else ("battle" if id == "boss" else "creature_fight")
	if not play(game,cmd) or not play(game,"begin"): return false
	if id == "bell_warden":
		check(game.battle.units.boss.name == Chapters.GUARDIANS[game.road.chapter],"guardian identity")
	if id == "boss":
		check(game.battle.finale == game.road.finale,"final boss entered")
	for i in 100:
		if game.stage != game.Stage.BATTLE: break
		var opts: Dictionary = game.options()
		var action := ""
		if game.rules_version>=19 and game.battle.units[game.leader].hp<=20:
			if "heal" in opts or "eat" in opts:
				if not play(game,"heal" if "heal" in opts else "eat"):return false
				continue
		if id == "bell_warden" and game.battle.units.boss.hp > (30 if game.leader == "thief" else 20) and "skill3:boss" in opts:
			if not play(game,"skill3:boss"): return false
			continue
		if game.leader == "scavenger" and opts.has("skill0:boss"):
			if not play(game,"skill0:boss"): return false
			continue
		for candidate in ["basic:guard","basic:archer","basic:boss","reload","end_turn"]:
			if opts.has(candidate):
				action = candidate
				break
		if not play(game,action): return false
	if not check(game.stage == game.Stage.VERDICT and game.verdict_target == id,"victory %s %s seed %d, ending: %s" % [game.road.chapter,id,game.initial_seed,game.ending]): return false
	check(game.chapter_stops().is_empty() and not game.advance_at("boss"),"no advance during verdict")
	fights += 1
	return play(game,verdict)

func equip_from_train(game) -> bool:
	if not arrival(game,"cart"): return false
	if game.can_choose("talk") and not play(game,"talk"): return false
	if game.can_choose("tip") and not play(game,"tip"): return false
	if not play(game,"trade") or not play(game,"badge" if game.can_choose("badge") else "buy"): return false
	return play(game,"wear:%s:%s:磨刀石" % [game.leader,game.leader])

func extra_branches(game) -> void:
	if not tested_shrine:
		var branch = restore(game)
		if branch == null or not arrival(branch,"fork_shrine") or not play(branch,"back_fork"): return
		if not arrival(branch,"fork_shrine") or not play(branch,"leave"): return
		check("fork_shrine" not in branch.chapter_stops() and "fork_out" in branch.chapter_stops(),"one shrine per fork")
		restore(branch)
		tested_shrine = true
	if not tested_rest and "fork_rest" in game.chapter_stops():
		var branch = restore(game)
		if branch == null or not arrival(branch,"fork_rest") or not play(branch,branch.road.rare_branch): return
		check("fork_rest" not in branch.chapter_stops() and "fork_out" in branch.chapter_stops(),"one rest per fork")
		restore(branch)
		tested_rest = true

func test_undo(game) -> void:
	var branch = restore(game)
	if branch == null or not play(branch,"remove:"+branch.leader+":accessory2"): return
	var restored = branch.undo_as(branch.leader)
	if not check(restored!=null,"rebuild pre-decision state"): return
	check(restored.members[game.leader].gear==game.members[game.leader].gear and Chapters.ASH not in restored.members[game.leader].items,"consumed ash restores equipment")
	check(restored.undo_as(game.leader)==null,"cannot reuse ash")
	restore(restored)
	tested_undo = true

func clear_region(game, revisit: bool, share := false) -> bool:
	var region: String = game.road.chapter
	if not check(region in Chapters.REGIONS and game.chapters.visited.count(region)==1,"distinct regular chapter"): return false
	seen[region] = true
	check(not game.advance_at("bad_id") and not game.advance_at("toll") and not game.advance_at("bell_warden") and not game.advance_at("boss"),"deny remote skips")
	if game.chapters.visited.size() <= 2 and not equip_from_train(game): return false
	if game.chapters.visited.size() == 1:
		if not arrival(game,"watch"): return false
		check(not game.advance_at("watch"),"watch is finite")
	# The peaceful cemetery route has no mandatory bell guardian or drop.
	if game.chapters.visited.size() == 2 and (game.rules_version<19 or "止摆销" in game.members[game.leader].items) and not play(game,"wear:%s:%s:止摆销" % [game.leader,game.leader]): return false
	for id in BLOCKERS:
		if not arrival(game,id): return false
		for forbidden in ["rubble","sign","side_gate","slip_past","toll_password","return_bell","fight","wager_1"]:
			check(not game.can_choose(forbidden) and not game.choose(forbidden),"must defeat %s, no %s" % [id,forbidden])
		if not play(game,"road_leave") or not arrival(game,id): return false
		if not fight(game,id): return false
		if share and id == "gate" and (not arrival(game,"imp") or not play(game,"share_bread")): return false
		check(not game.advance_at(id),"no repeated opponent "+id)
		if id != "bell_warden": check(not game.advance_at("boss"),"exit still closed")
	if not arrival(game,"boss"): return false
	extra_branches(game)
	if not arrival(game,"fork_out"): return false
	if revisit:
		var offers: Array = game.chapters.offered.duplicate()
		if not play(game,"return_chapter"): return false
		for id in BLOCKERS+["watch"]:
			check(id not in game.chapter_stops(),"revisit preserves cleared checkpoints")
		if "ash" in game.chapter_stops():
			if not arrival(game,"ash"): return false
			check(not game.advance_at("ash"),"ash is finite")
			if not tested_undo: test_undo(game)
		if not arrival(game,"boss") or not arrival(game,"fork_out"): return false
		check(game.chapters.offered==offers,"no route reroll")
	return true

func journey(key: int, branch_bits := 0) -> void:
	var game = start(key)
	var length: int = game.chapters.regular_count
	if not check(length in [3,4],"journey length"): return
	lengths[length] = true
	for step in length:
		if not clear_region(game,step == 1): return
		var offers: Array = game.chapters.offered
		if not check(offers.size() == 2 and offers[0] != offers[1],"two choices"): return
		for name in offers:
			check(name not in game.chapters.visited and (name in Chapters.FINALS if step == length-1 else name in Chapters.REGIONS),"valid branch "+name)
		if step+1 < length and not play(game,"chapter:"+str(offers[(branch_bits >> step) & 1])): return
	for final in game.chapters.offered:
		var end = restore(game)
		if end == null or not play(end,"chapter:"+str(final)): return
		check(end.chapters.final_chapter() and "bell_warden" not in end.chapter_stops(),"final chapter")
		if not arrival(end,"gate") or not play(end,"side_gate"): return
		if not arrival(end,"toll") or not play(end,"toll_password"): return
		if not arrival(end,"boss"): return
		if end.can_choose("final_answer"):
			var alternate = restore(end)
			if alternate and play(alternate,"final_answer"):
				check(alternate.stage==Run.Stage.END and not alternate.ending.is_empty(),"alternative ending")
				restore(alternate)
		if not fight(end,"boss"): return
		check(end.stage==Run.Stage.END and "通关" in end.ending,"combat ending")
		restore(end)
		finals[final] = true
		routes += 1
		if length not in seeds: seeds[length] = [key,end.chapters.visited]

func interrupted() -> void:
	var escaped := false
	for value in range(20):
		var g = start(value)
		if not arrival(g,"gate") or not play(g,"gate_battle") or not play(g,"begin"): return
		if not play(g,"escape"): return
		if g.stage == Run.Stage.ROAD:
			check("gate" in g.chapter_stops() and "toll" not in g.chapter_stops(),"battle withdrawal keeps gate")
			restore(g)
			escaped = true
			break
	check(escaped,"found an escape")
	var g = start(5)
	if not arrival(g,"gate") or not play(g,"gate_battle") or not play(g,"begin"): return
	for i in 15:
		if g.stage != Run.Stage.BATTLE: break
		if not play(g,"end_turn"): return
	check(g.stage==Run.Stage.END and "阵亡" in g.ending and not g.advance_at("toll"),"defeat ends journey")
	restore(g)

func legacy_and_stock() -> void:
	var blank := Run.new(1,"",true,18)
	check(not blank.choose("start_road") and not blank.choose("rubble"),"cannot start a v18 run on an old bypass")
	# Fixed historical actions, independent of today's default constructor.
	for version in [14,15,16,17]:
		var old_record := {"version":version,"seed":4075,"actions":["pick_origin","origin:scavenger","visit:gate","rubble"]}
		var historic = Replay.restore(old_record).get("run")
		if not check(historic!=null,"load v%d" % version): return
		check(historic.rules_version==version and historic.chapters.regular_count==2 and historic.road.chapter=="预葬墓园","unchanged old story")
		check(historic.chapters.offered==["借火驿道","昨日法庭"] and (historic.chapel!=null)==(version==17),"unchanged old choices")
		check(historic.road.accessible("toll") and not historic.road.accessible("gate"),"old bypass remains open")
		restore(historic)
	var old = Run.new(4075,"",true)
	if not play(old,"pick_origin") or not play(old,"origin:scavenger"): return
	check(old.rules_version == 17 and old.chapters.regular_count == 2 and old.chapel != null,"legacy knock scene")
	if not arrival(old,"gate") or not play(old,"rubble"): return
	restore(old)
	var g = start(2,"thief","愚者的盾牌")
	if not arrival(g,"gate") or not fight(g,"gate","execute"): return
	if not arrival(g,"pawn") or not play(g,"trade") or not play(g,"redeem"): return
	check(g.killed.has("gate") and not g.redeemable and "愚者的盾牌" in g.members.thief.items,"execution and existing pledge")
	restore(g)
	var invalid: Dictionary = start(1).replay_record()
	invalid.actions.append("visit:boss")
	check(Replay.restore(invalid).has("error"),"reject a forged skip")
	var visited := {}
	for key in 100:
		g = start(key,"judge")
		var region: String = g.road.chapter
		if region in visited: continue
		visited[region] = key
		if not arrival(g,"cabinet"): return
		var offers: Array = g.road.goods.offers
		check(offers.size()==3 and Goods.CASES.has(region) and Goods.REGIONAL_PAIRS.has(region),"chapter stock "+region)
		var pair: Array = Goods.REGIONAL_PAIRS[region]
		check((offers[1] == pair[0]) != (offers[2] == pair[1]),"exactly one local specialty")
		for item in offers:
			check(item in Goods.VALUE and item in Goods.DESCRIPTIONS,"stock data "+item)
		var deal: Dictionary = g.road.goods.side_offer(g)
		if deal.ready:
			if not play(g,"keep_vigil"): return
			check(deal.item in g.members.judge.items,"cabinet reward")
		elif not play(g,"claim:"+str(offers[1])): return
		check(not g.advance_at("cabinet"),"no repeat cabinet reward")
		restore(g)
	check(visited.size()==Chapters.REGIONS.size(),"all ten first chapters")
	print("Opening seeds: ",visited)

func all_origins() -> void:
	var selected := 5
	for role in Run.Characters.ORIGINS:
		var g = start(selected,role)
		for step in 3:
			if not clear_region(g,false,step == 0): return
			var next: String = "明日总装厂" if step == 2 else g.chapters.offered.front()
			if not play(g,"chapter:"+next): return
		if not arrival(g,"gate") or not play(g,"side_gate") or not arrival(g,"toll"): return
		if role == "patient":
			if not fight(g,"toll"): return
		elif not play(g,"toll_password"): return
		if not arrival(g,"boss") or not play(g,"final_answer"): return
		if not check(g.stage == Run.Stage.END and "零号总工" in g.ending,"engineer answer "+role): return
		if role == "thief": print("Engineer path: ",g.chapters.visited)
		restore(g)
	print("Eight origins reached the engineer with the imp's note, seed ",selected)

func legacy_preview() -> void:
	var fixtures = load("res://review_fixtures.gd")
	for chapter in fixtures.chapters():
		var g = fixtures.start("scavenger",3,chapter)
		if chapter == fixtures.FORK: g.stage = Run.Stage.FORK
		var free = fixtures.free_map(g)
		check(g.rules_version==17 and (chapter==fixtures.FORK or chapter in Chapters.LEGACY_REGIONS or chapter in Chapters.FINALS),"preview chapter "+chapter)
		for id in free.STOPS:
			check(not free.accessible(id),"preview has no forced encounter")
	for rival in fixtures.foes():
		var g = fixtures.start("sheriff",1,fixtures.chapter_for(rival))
		check(fixtures.start_fight(g,rival,false),"preview fight "+rival)
	for event in fixtures.SITES:
		var g = fixtures.start("thief",1,fixtures.chapter_for(event))
		check(fixtures.site(g,fixtures.SITES[event],false),"preview event "+event)

func kill(game, id: String) -> bool:
	if game.stage == Run.Stage.ROAD and not game.advance_at(id): return false
	var cmd: String = {"cart":"cart_fight","gate":"gate_battle","boss":"battle"}.get(id,"creature_fight")
	if not game.choose(cmd) or not game.choose("begin"): return false
	if id == "boss" and not game.battle.mirror: return false
	for step in 60:
		if game.stage != Run.Stage.BATTLE: break
		var b = game.battle
		var u: Dictionary = b.units.thief
		var options: Dictionary = game.options()
		var target: String = b.living(1).front()
		var move := "basic:"+target
		if b.mirror and b.read_actor == "thief" and b.round_no == 1:
			move = "skill2:"+target if options.has("skill2:"+target) else "defend"
		elif id in ["imp","gate","toll"] and u.hp <= 22 and options.has("heal"): move = "heal"
		elif id in ["imp","gate","toll"] and u.hp <= 25 and options.has("eat"): move = "eat"
		if not game.choose(move): return false
	return game.choose("finish_foe" if id == "cart" else "execute")

func mirror_route(key: int) -> bool:
	var game = start(key)
	for i in game.chapters.regular_count+1:
		if not game.road.shops.is_empty() or game.road.chapter in ["预葬墓园","昨日法庭"]: return false
		if "cache" in game.chapter_stops(): game.advance_at("cache")
		if game.Road.VENOM in game.members.thief.items and game.advance_at("cart") and game.can_choose("talk"):
			if not game.choose("talk") or not game.choose("meal") or not game.choose("curse"): return false
		elif not kill(game,"cart"): return false
		if i < 2 and not game.choose("wear:thief:thief:磨刀石"): return false
		for id in ["gate","imp","toll"]:
			if not kill(game,id): return false
		if game.has_finale():
			if not game.all_dead_before_gate() or not kill(game,"boss"): return false
			if not check("全杀" in game.ending,"mirror ending"): return false
			var copy = restore(game)
			if copy == null: return false
			print("Mirror ending: ",key," ",game.chapters.visited," actions ",game.history.size())
			return true
		if not kill(game,"bell_warden") or not game.advance_at("boss") or not game.advance_at("fork_out"): return false
		if not game.choose("chapter:"+str(game.chapters.offered[0])): return false
	return false

func sample_seeds() -> void:
	var sample := RandomNumberGenerator.new()
	sample.seed = 0xDEC1818
	var counts := {3:0,4:0}
	var places := {}
	var outcomes := {}
	for i in 4096:
		var key: int = (sample.randi()<<24) ^ sample.randi()
		if i%2: key = -key
		var chapters := Chapters.new(key,18)
		var length := chapters.regular_count
		counts[length] += 1
		for step in length+1:
			var options := chapters.names_for_next()
			if not check(options == chapters.names_for_next() and options.size()==2 and options[0] != options[1],"stable branches seed %d"%key): return
			for name in options:
				if not check(name not in chapters.visited and (name in Chapters.FINALS if step==length else name in Chapters.REGIONS),"region type seed %d"%key): return
			var selected: String = options[0 if step==0 else sample.randi_range(0,1)]
			chapters.visited.append(selected)
			if step==0: places[selected] = true
			if step==length: outcomes[selected] = true
	check(places.size()==10 and outcomes.size()==6,"random initial and final chapter coverage")
	var before := routes
	for i in 64:
		if errors: return
		var key: int = (sample.randi()<<24) ^ sample.randi()
		journey(key if i%2 else -key,sample.randi_range(0,7))
	check(routes-before==128,"random journeys through both final destinations")
	print("Sampled 4096 seeds ", counts, " and ", routes-before, " additional final branches")

func _initialize() -> void:
	legacy_and_stock()
	legacy_preview()
	interrupted()
	for value in 16:
		if errors: break
		journey(value)
	check(lengths.size()==2 and seen.size()==10 and finals.size()==6,"coverage of both lengths, ten chapters and six finales")
	check(tested_undo and tested_shrine and tested_rest,"revisit undo and optional fork sites exercised")
	check(mirror_route(23),"all-kill route")
	all_origins()
	if "--stress" in OS.get_cmdline_user_args(): sample_seeds()
	print("Pixel routes: ",routes," endings, ",fights," battles, ",errors," errors. Samples: ",seeds)
	quit(1 if errors else 0)
