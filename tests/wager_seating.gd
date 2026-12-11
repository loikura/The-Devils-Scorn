extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func fresh(id := "thief", seed_no := 1):
	var g = Run.new(seed_no)
	g.choose("pick_origin")
	g.choose("origin:" + id)
	return g

func visit(g, stop: String) -> void:
	g.road.x = g.Road.STOPS[stop]
	check(g.choose("visit:" + stop),"arrive at " + stop)

func group(id := "thief"):
	var g = fresh(id)
	for ally in ["smuggler","pacifist"]:
		g.members[ally] = g.Characters.make(ally,g.rng)
	return g

func entry_and_result() -> void:
	var g = group()
	visit(g,"cart")
	var before: int = g.road.patience.cart
	check(not g.options().has("speak:smuggler") and not g.choose("speak:smuggler"),"neutral NPC screen cannot switch speaker")
	check(g.choose("trade") and g.choose("speak:smuggler"),"switching is available during trade")
	check(g.road.patience.cart == before-1,"actual trade switch costs one")
	before = g.road.patience.cart
	var old_rng: int = g.rng.state
	check(g.choose("cart_wager") and g.stage == Run.Stage.SELECT_FIGHTER and g.table == null,"enter before deal")
	check(g.rng.state == old_rng and g.wager_actor.is_empty(),"no early deal or assigned player")
	g.members.pacifist.fear = 0
	g.give_gift("pacifist",g.Items.GLASS)
	check(g.choose("pacifist") and g.wager_actor == "pacifist" and g.stage == Run.Stage.TABLE,"selected companion sits")
	check(g.road.speaker == "smuggler" and g.road.seated.cart == "smuggler" and g.wager_source == Run.Stage.CART,"bargainer remains seated for trade")
	check(g.Items.GLASS in g.table.starting_tools[0] and g.road.patience.cart == before,"personal gift is active for free")
	check(not g.choose("thief") and not g.choose("speak:smuggler"),"seated player locked")
	g.table.won = true
	g.settle_wager()
	check(g.choose("prize:侧门铜钥匙") and g.Road.KEY in g.members.pacifist.items and g.Road.KEY not in g.members.smuggler.items,"prize goes to gambler")
	check(g.road.patience.cart == before,"settlement leaves patience untouched")

func refusals_and_limits() -> void:
	var g = group()
	visit(g,"gate")
	check(not g.choose("speak:smuggler") and g.choose("talk") and g.choose("speak:smuggler"),"gate negotiation opens speaker controls")
	g.road.patience.gate = 1
	var old_seats: Dictionary = g.road.seated.duplicate()
	g.members.smuggler.fear = 100
	g.members.pacifist.fear = 100
	g.members.thief.fear = 100
	g.choose("fight")
	check(g.choose("smuggler") and g.table == null and g.stage == Run.Stage.SELECT_FIGHTER,"keep asking after first refusal")
	var record: Dictionary = g.replay_record()
	check(not g.choose("smuggler") and record == g.replay_record(),"cannot retry refusal in same selection")
	check(g.choose("pacifist") and g.wager_actor == "thief" and g.challenger == "thief","last refusal seats the leader even at fear 100")
	check(g.road.patience.gate == 1 and old_seats == g.road.seated and g.table.goal == 1,"duel preserved cost and source")
	g = fresh()
	visit(g,"cart")
	g.road.patience.cart = 0
	check(not g.choose("cart_wager") and g.options().size() == 2,"closed NPC still only allows fight and leave")
	g = group("judge")
	visit(g,"gate")
	g.members.smuggler.fear = 100
	g.members.pacifist.fear = 100
	check(g.choose("wager_1") and not g.choose("judge"),"judge cannot take a theft seat")
	g.choose("smuggler")
	g.choose("pacifist")
	check(g.stage == Run.Stage.GATE and g.table == null and g.road.patience.gate == 5,"nobody eligible accepted, encounter resumes without charge")
	g.members.smuggler.fear = 0
	g.choose("wager_1")
	check(g.choose("smuggler") and g.wager_source == Run.Stage.GATE,"eligible companion can steal on a new attempt")
	g.table.won = false
	g.settle_wager()
	check(g.members.smuggler.fear == 5 and g.members.judge.fear == 15,"loss belongs to seated companion")
	g = group()
	g.members.smuggler.fatal_pact = true
	g.members.smuggler.fear = 0
	g.road.progress = 2
	g.road.creatures.toll_clear = true
	g.road.creatures.bell_clear = true
	visit(g,"boss")
	check(g.choose("demon") and g.options().keys() == ["smuggler"],"only signer can wager for release")
	g.choose("smuggler")
	g.table.won = true
	g.settle_wager()
	check(not g.members.smuggler.has("fatal_pact") and g.Items.DIE in g.members.smuggler.items,"signer owns released contract and gift")

func play(g) -> void:
	for step in 100:
		if g.stage != Run.Stage.TABLE: return
		var id := ""
		match g.table.phase:
			g.Table.Phase.DRAFT: id = "take_0"
			g.Table.Phase.OBSERVE: id = "cards"
			g.Table.Phase.PICK: id = "play_%d" % g.table.playable(0).max()
			g.Table.Phase.COMPARE: id = "compare"
			g.Table.Phase.APPEAL: id = "accept"
		check(g.choose(id),"progress through real wager")

func replay_paths() -> void:
	var saw := false
	for i in 80:
		var g = fresh("thief",i)
		visit(g,"cart")
		g.choose("cart_wager")
		g.choose("thief")
		play(g)
		if g.stage != Run.Stage.SPOILS: continue
		g.choose("prize_recruit")
		visit(g,"gate")
		g.choose("wager_1")
		var waiting := Replay.restore(g.replay_record())
		check(waiting.has("run") and waiting.run.options() == g.options() and waiting.run.table == null and waiting.run.rng.state == g.rng.state,"restore before dealing")
		g.choose("smuggler")
		play(g)
		var finished := Replay.restore(g.replay_record())
		check(finished.has("run") and finished.run.members == g.members and finished.run.road.patience == g.road.patience and finished.run.rng.state == g.rng.state and finished.run.stage == g.stage,"restore recruitment, consent, cards and settlement")
		if g.wager_actor == "smuggler":
			saw = true
			break
	check(saw,"a recruited NPC played through an actual match")
	var old := {"version":8,"seed":23,"actions":["pick_origin","origin:thief","visit:cart","cart_wager","take_0"]}
	var previous := Replay.restore(old)
	check(previous.has("run") and previous.run.wager_actor == "thief" and previous.run.table != null,"v8 seats directly as recorded")

func _initialize() -> void:
	entry_and_result()
	refusals_and_limits()
	replay_paths()
	print("%d wager seating and patience checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)
