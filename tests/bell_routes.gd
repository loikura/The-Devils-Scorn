extends SceneTree
## Headless. All decisions (including card draws and combat) go through Run.choose.
## No save files, debug grants, preset winners or edited HP in the four main routes.
const Run = preload("res://core/run.gd")
const Story = preload("res://core/fourth_knock.gd")
const Replay = preload("res://core/replay.gd")
const Goods = preload("res://core/night_goods.gd")
var checks := 0
var failures := 0

func check(value: bool, note: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error(note)
	return value

func step(g, actions: Array) -> bool:
	for action in actions:
		if not check(g.choose(action), "Seed %d, stage %d, rejected %s. Offered %s" % [g.initial_seed,g.stage,action,g.options().keys()]): return false
	return true

func start(seed_value: int, role := "thief"):
	var g := Run.new(seed_value,"",true)
	step(g,["pick_origin","origin:"+role])
	return g

func first(role := "thief", require_clapper := false):
	for n in 100:
		var g = start(n,role)
		if not g.chapel: continue
		if require_clapper and not Goods.CLAPPER in g.road.goods.offers: continue
		return g
	check(false,"No start found")
	return null

func replay(g) -> void:
	var result := Replay.restore(g.replay_record())
	if not check(result.has("run"),"Replay failed: "+str(result.get("error",""))): return
	var copy = result.run
	check(copy.stage == g.stage and copy.members == g.members and copy.killed == g.killed and copy.coins == g.coins and copy.rng.state == g.rng.state and copy.events == g.events,"Run changed on replay")
	check(copy.chapel.route == g.chapel.route and copy.chapel.stock == g.chapel.stock and copy.chapel.warden_gone == g.chapel.warden_gone and copy.chapel.wager_lost == g.chapel.wager_lost and copy.chapel.clues() == g.chapel.clues() and copy.chapel.invitation == g.chapel.invitation,"Cellar changed on replay")

func invitation() -> void:
	for gift in Story.Invitation.CHOICES:
		var g = first()
		step(g,["enter_chapel",gift,"leave_chapel","enter_chapel"])
		for other in Story.Invitation.CHOICES:
			check(not g.choose(other),"One invitation per chapter")
		check(g.chapel.invitation == gift,"Kept decision at the gate")
		check(g.coins == (125 if gift == "gift_coin" else 100),"Gift gold")
		check((Goods.CLAPPER in g.members.thief.items) == (gift == "gift_bell"),"Gift clapper")
		check(g.chapel.known_name == (gift == "gift_hand") and g.chapel.heard.has(1) == g.chapel.known_name,"Gift name and first knock")
		replay(g)

func collect(g, route: String) -> void:
	if not check(g.stage == Run.Stage.CHAPEL and g.chapel.route == route and not g.chapel.stock.is_empty(),"First unlock "+route): return
	if g.chapel.topic != "": step(g,["step_away"])
	check(not g.choose("gift_coin"),"Invitation ends when cellar unlocks")
	var before: Array = g.members[g.leader].items.duplicate()
	var loot := [Run.Letter.RUBBING, Goods.GROOM, Story.CLUE]
	step(g,["see:cellar","descend"])
	check(g.chapel.stock.is_empty() and g.members[g.leader].items == before + loot,"Cellar contents "+route)
	check(not g.choose("descend"),"Cannot duplicate reward with a second press")
	step(g,["step_away","see:exit","enter_chapel","see:cellar"])
	check(not g.choose("descend") and g.members[g.leader].items == before + loot,"Cannot duplicate after returning")
	step(g,["step_away","see:coffin_1"])
	check(not g.choose("wake"),"Cannot spend another clapper")
	step(g,["step_away"])
	replay(g)

func talk() -> void:
	var g = first()
	step(g,["enter_chapel","see:cellar"])
	check(not g.choose("descend") and not g.choose("see:warden"),"Must unlock and leave current topic")
	step(g,["step_away","see:warden","chapel_talk","ask_again"])
	check(not g.choose("answer"),"Missing name and order")
	step(g,["step_away","see:grave","step_away","see:coffin_0","step_away","leave_chapel","enter_chapel","see:coffin_2","step_away","see:coffin_1","step_away","see:warden","chapel_talk","answer","name:禾安","name:禾生","beat:0"])
	check(not g.choose("beat:0"),"One knock per coffin")
	step(g,["beat:1","beat:2"])
	check(g.chapel.route == "" and g.chapel.beat.is_empty(),"Retry wrong order")
	step(g,["beat:1","beat:2","beat:0"])
	collect(g,"talk")
	step(g,["see:warden"])
	check(not g.choose("chapel_wager") and not g.choose("chapel_talk"),"No second key")
	# A later fight uses the same inventory.
	step(g,["chapel_fight","begin"])
	win_fight(g)
	step(g,["mercy","see:cellar"])
	check(not g.choose("descend") and g.chapel.route == "talk","A second route cannot refill the cellar")
	replay(g)
	print("Talk, wrong guesses, second route seed ",g.initial_seed)
	g = first("judge")
	step(g,["enter_chapel","see:altar","step_away","see:grave","step_away","see:warden","chapel_talk","answer","name:禾生","beat:1","beat:2","beat:0"])
	collect(g,"talk")

func clapper() -> void:
	var g = first("patient",true)
	g.road.set_point(g.road.site("cabinet"))
	step(g,["visit:cabinet","claim:"+Goods.CLAPPER,"enter_chapel","see:warden"])
	check(not g.choose("chapel_talk"),"The silent loner cannot speak")
	step(g,["step_away","see:coffin_2","wake"])
	check(not Goods.CLAPPER in g.members.patient.items,"Spend the clapper exactly once")
	collect(g,"clapper")
	print("Clapper from a real cabinet seed ",g.initial_seed)

func play_cards(g, appeal := false) -> int:
	step(g,["enter_chapel","see:warden","chapel_wager"])
	if not check(g.stage == Run.Stage.SELECT_FIGHTER,"Choose a seat before drawing"): return -1
	step(g,[g.leader])
	var table = g.table
	for i in 60:
		if g.stage != Run.Stage.TABLE: return table.last_die
		match g.table.phase:
			Run.Table.Phase.DRAFT: step(g,["take_0"])
			Run.Table.Phase.OBSERVE: step(g,["cards"])
			Run.Table.Phase.PICK: step(g,[g.table.options().keys().front()])
			Run.Table.Phase.COMPARE: step(g,["compare"])
			Run.Table.Phase.APPEAL: step(g,["die" if appeal else "accept"])
	check(false,"Wager never settled")
	return -1

func wager() -> void:
	var results := {}
	for n in [1,2,26,82]:
		var g = start(n)
		if not g.chapel: continue
		var fear: int = g.members.thief.fear
		var pride: int = g.members.thief.pride
		var die := play_cards(g,results.has("loss"))
		if not check(g.stage == Run.Stage.CHAPEL and g.table == null and g.road.patience.watchman == g.road.initial_patience(g,Story.NPC),"Table returns to chapel without patience cost"): break
		if g.chapel.wager_lost:
			var charged := 30 if die in [1,2,3,4,5] else 25
			var delta := 6 if charged == 30 else 5
			check(g.coins == 100-charged and g.members.thief.fear == fear+delta and g.members.thief.pride == pride-delta,"Defeat penalty includes failed appeal")
			step(g,["step_away","leave_chapel","enter_chapel","see:warden"])
			check(not g.choose("chapel_wager") and g.choose("chapel_talk"),"Cannot reroll wager, can still negotiate")
			replay(g)
			if not results.has("loss"):
				var fatal = start(n)
				fatal.members.thief.fatal_pact = true
				play_cards(fatal)
				check(fatal.stage == Run.Stage.END and fatal.table == null,"Fatal wager cannot return")
			var result := "restart_loss" if die == 6 else ("loss" if charged == 25 else "appeal_loss")
			if not results.has(result): results[result] = n
		elif not results.has("win"):
			results.win = n
			collect(g,"wager")
		if results.size() == 4: break
	check(results.size() == 4,"Both wager results and both appeal results reached")
	print("Card seeds ",results)

func win_fight(g) -> void:
	# A single thief can end this fight with one defence and six attacks.
	step(g,["defend","basic:boss","basic:boss","basic:boss","basic:boss"])
	if not check(g.stage == Run.Stage.BATTLE,"Still fighting after first exchange"): return
	check(g.battle.units.boss.hp == 8 and g.battle.units.thief.hp == 25,"The fourth knock rebounds even if the initial shield breaks")
	step(g,["basic:boss","basic:boss"])
	check(g.stage == Run.Stage.VERDICT and g.verdict_target == Story.NPC,"Victory offers the correct verdict")

func fight() -> void:
	for verdict in ["mercy","execute"]:
		var g = first()
		step(g,["enter_chapel","see:warden","chapel_fight","begin"])
		win_fight(g)
		step(g,[verdict])
		check(g.chapel.warden_gone and not g.choose("see:warden") and not g.choose(verdict),"The watchman only leaves once")
		check(g.killed.has(Story.NPC) == (verdict == "execute") and Story.NPC in g.kill_targets(),"Only execution counts toward the mirror")
		collect(g,"fight")
	var defeat = first()
	step(defeat,["enter_chapel","see:warden","chapel_fight","begin","end_turn","end_turn","end_turn"])
	check(defeat.stage == Run.Stage.END and defeat.members.is_empty() and not defeat.choose("leave_chapel"),"Party death ends this run")
	replay(defeat)
	var disarm = first("sheriff")
	step(disarm,["enter_chapel","see:warden","chapel_fight","begin","skill1:boss","end_turn"])
	check(disarm.battle.units.sheriff.hp == 22 and disarm.battle.units.boss.hp == 30,"Disarm prevents the final six damage")
	var attempts := {}
	for n in 100:
		var g = start(n)
		if not g.chapel: continue
		step(g,["enter_chapel","see:warden","chapel_fight","begin","basic:boss","escape"])
		if g.stage == Run.Stage.CHAPEL:
			attempts.success = n
			check(g.chapel.route == "" and not g.chapel.warden_gone and g.members.thief.fear == 65,"Retreat restores exploration without a key")
			step(g,["see:warden"])
			check(not g.choose("chapel_talk") and not g.choose("chapel_wager") and g.road.patience.watchman == 0,"Injured watchman refuses all table actions")
			replay(g)
		elif g.stage == Run.Stage.BATTLE:
			attempts.failure = n
			check(g.members.thief.fear == 65 and g.battle.units.thief.hp == 16,"Failed retreat consumes the turn")
		if attempts.size() == 2: break
	check(attempts.size() == 2,"Both escape results reached")
	print("Fight, verdict and death seed ",defeat.initial_seed,"; retreat seeds ",attempts)

func visit(g, stop: String) -> bool:
	var road = g.road.fork_map if g.stage == Run.Stage.FORK else g.road
	road.set_point(road.site(stop))
	return g.choose("visit:"+stop)

func cross(g) -> bool:
	if not visit(g,"cart") or not g.choose("talk"): return false
	if g.can_choose("tip"): g.choose("tip")
	if not g.choose("road_leave") or not visit(g,"gate") or not g.choose("side_gate"): return false
	if not visit(g,"toll") or not g.choose("toll_password"): return false
	if g.road.finale == "":
		if not visit(g,"bell_warden") or not g.choose("slip_past") or g.stage == Run.Stage.BATTLE: return false
	return visit(g,"boss")

func theatre() -> void:
	var g = start(74,"sheriff")
	step(g,["enter_chapel","gift_bell","see:coffin_1","wake","step_away","see:cellar","descend","step_away","leave_chapel"])
	for next in ["昨日法庭","身后戏院"]:
		if not check(cross(g) and visit(g,"fork_out") and g.choose("chapter:"+next),"Next fork offers "+next): return
	if not check(cross(g) and g.final_gate().get("line","").contains("禾生") and g.choose("final_answer"),"The guest recognizes the wedding invitation and accepts the rubbing"): return
	var restored = Replay.restore(g.replay_record()).get("run")
	check(restored != null and restored.stage == Run.Stage.END and restored.ending == Run.Finale.STRANGERS[Run.Finale.BORROWER].ending,"Cellar to theatre ending survives replay")
	print("Chapel to theatre ending seed ",g.initial_seed," ",g.chapters.visited)

func bloodlust() -> void:
	var g = first()
	g.hostile[Story.NPC] = true
	step(g,["enter_chapel","see:warden"])
	check(g.options().keys() == ["chapel_fight"] and not g.choose("step_away"),"Bloodlust blocks walking away from the watchman")
	step(g,["chapel_fight","begin"])
	win_fight(g)
	step(g,["mercy"])
	check(not g.blood_lock and not g.killed.has(Story.NPC),"Forced fight still allows mercy")

func succession() -> void:
	# Controlled fixtures only for rare curse and succession boundaries.
	var g = first()
	g.members.sheriff = Run.Characters.make("sheriff",g.rng,true)
	g.members.thief.hp = 1
	g.Curses.bind(g,"thief","色欲")
	step(g,["enter_chapel","see:warden","chapel_talk","sheriff"])
	check(g.stage == Run.Stage.CHAPEL and g.road.speaker == "sheriff" and g.chapel.topic == "","Blood payment death must not warp the successor to the road")
	g = first()
	g.members.sheriff = Run.Characters.make("sheriff",g.rng,true)
	g.Curses.bind(g,"thief","暴食")
	g.members.thief.meal_due = 1
	step(g,["enter_chapel","see:warden","sheriff"])
	check(g.stage == Run.Stage.CHAPEL and g.road.speaker == "sheriff" and g.options().has("chapel_talk") and not g.chapel.message.is_empty(),"Starvation does not strand the successor at an empty dialogue")
	g = first()
	g.Curses.bind(g,"thief","暴食")
	g.members.thief.meal_due = 1
	step(g,["enter_chapel","see:warden"])
	check(g.stage == Run.Stage.END and g.members.is_empty(),"Starvation of the last member ends the run")
	g = first()
	g.members.sheriff = Run.Characters.make("sheriff",g.rng,true)
	g.members.thief.hp = 1
	step(g,["enter_chapel","see:warden","chapel_fight","line:sheriff,thief","begin","end_turn"])
	for i in 30:
		if g.stage != Run.Stage.BATTLE: break
		var action := "basic:boss" if g.options().has("basic:boss") else "reload"
		if g.battle.ap == 1: action = "defend"
		step(g,[action])
	if check(g.stage == Run.Stage.SUCCESSION,"Choose new leader before verdict"):
		step(g,["sheriff","mercy","see:cellar","descend"])
		check(g.stage == Run.Stage.CHAPEL and Story.CLUE in g.members.sheriff.items,"Only the new leader receives the cellar goods")

func _initialize() -> void:
	invitation()
	talk()
	clapper()
	wager()
	fight()
	succession()
	bloodlust()
	theatre()
	print("Bell route assertions ",checks,", failures ",failures)
	quit(1 if failures else 0)
