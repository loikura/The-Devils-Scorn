extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var total := 0
var failed := 0

func expect(ok: bool, message: String) -> void:
	total += 1
	if not ok:
		failed += 1
		push_error(message)

func start(id: String):
	var g = Run.new(7)
	g.rules_version = 12 # Fixed-route witnesses and historical replay fixtures.
	g.choose("pick_origin")
	g.choose("origin:"+id)
	return g

func visit(g,id: String) -> void:
	g.road.x = g.road.STOPS[id]
	expect(g.choose("visit:"+id), "arrive "+id)

func enter_court(g) -> void:
	visit(g,"gate")
	expect(g.choose("rubble"),"cross the gate")
	visit(g,"court")

func replay(g) -> void:
	var restored := Replay.restore(g.replay_record())
	expect(restored.has("run"),"restore replay")
	if restored.has("run"):
		var other = restored.run
		expect(other.stage == g.stage and other.members == g.members and other.options() == g.options() and other.rng.state == g.rng.state and other.attack_counts == g.attack_counts,"restore actors, decisions and RNG")

func letters() -> void:
	var g = start("patient")
	expect(not g.road.accessible("court"),"court is behind gate")
	visit(g,"post")
	expect(g.choose("collect_letter") and not g.road.accessible("post"),"only one original")
	enter_court(g)
	var before: Dictionary = g.replay_record()
	expect(not g.choose("file_notice") and before == g.replay_record(),"reject fictional evidence")
	expect(g.choose("deliver_letter") and g.Letter.SEAT in g.members.patient.items and g.Letter.LETTER not in g.members.patient.items,"nonverbal delivery")
	expect(not g.road.accessible("court"),"closed trial cannot be farmed")
	visit(g,"altar")
	g.choose("leave")
	visit(g,"grave")
	expect(not g.options().has("trace_name"),"no second use of original")
	g.choose("case_leave")
	visit(g,"boss")
	expect(g.choose("call_witness"),"use witness in boss encounter")
	g.choose("line:patient")
	g.choose("begin")
	expect(g.battle.living(1) == ["guard","boss"] and g.battle.units.boss.guard == 0,"witness removes archer and lamp shield")
	replay(g)
	g = start("sheriff")
	visit(g,"post")
	g.choose("collect_letter")
	visit(g,"gate")
	g.choose("rubble")
	visit(g,"altar")
	g.choose("leave")
	visit(g,"grave")
	expect(g.choose("trace_name") and not g.road.accessible("grave"),"exchange the original once")
	visit(g,"boss")
	expect(g.choose("intimidate") and g.stage == Run.Stage.END,"signed rubbing enables personal high-pride solution")
	replay(g)
	for open_here in [true,false]:
		g = start("thief")
		visit(g,"post")
		g.choose("read_letter" if open_here else "collect_letter")
		enter_court(g)
		if not open_here: expect(g.choose("open_letter"),"defer the decision until court")
		expect(not g.choose("deliver_letter") and g.choose("file_notice"),"opening destroys original but voids first decree")
		g.choose("line:thief")
		g.choose("begin")
		g.choose("defend")
		expect(g.battle.decree() == "" and g.battle.court_evidence.is_empty(),"valid appeal")
		replay(g)
	g = start("judge")
	enter_court(g)
	expect(g.choose("challenge_signature") and g.Letter.SEAT in g.members.judge.items,"professional solution requires no letter")
	replay(g)

func courtroom() -> void:
	for shut in [false,true]:
		for mercy in [false,true]:
			var g = start("thief")
			enter_court(g)
			g.choose("trial_battle")
			g.choose("line:thief")
			g.choose("begin")
			expect(g.battle.decree() == "防御","announced first decree")
			g.choose("defend")
			expect(g.battle.court_evidence.has("thief"),"evidence belongs to actor")
			if shut: expect(g.choose("bolt_door") and not g.choose("bolt_door"),"spend once on door")
			g.battle.units.boss.hp = 1
			g.choose("basic:boss")
			var items: int = g.members.thief.items.size()
			g.choose("mercy" if mercy else "execute")
			var added: int = g.members.thief.items.size()-items
			expect((added == 1 and g.Letter.SEAL in g.members.thief.items) if mercy else added in [2,3],"court boss follows reward rule")
			expect(g.killed.has("court") != mercy,"separate judge verdict")
			if shut: expect(g.choose("execute") and g.killed.has("defendant"),"can decide defendant's fate")
			else: expect(not g.choose("execute") and not g.killed.has("defendant"),"escaped defendant stays alive")
			expect(not g.road.accessible("court"),"one resolution")
	var g = start("thief")
	enter_court(g)
	g.choose("trial_battle")
	g.choose("line:thief")
	g.choose("begin")
	g.choose("defend")
	g.choose("end_turn")
	expect(g.battle.court_evidence.is_empty() and g.battle.decree() == "普攻","next judge action resolves evidence, new round rotates decree")
	g = start("thief")
	g.receive("thief",[g.Letter.SEAL])
	g.choose("wear:thief:thief:"+g.Letter.SEAL)
	enter_court(g)
	g.choose("trial_battle")
	g.choose("line:thief")
	g.choose("begin")
	g.choose("defend")
	expect(g.choose("skill3:thief") and g.battle.court_evidence.is_empty(),"seal clears recorded evidence")

func mirror_setup(hp: int, mixed := false):
	var g = start("thief")
	g.members.thief.hp = hp
	for target in g.kill_targets(): g.record_kill(target)
	g.attack_counts["普攻"] = 7
	if mixed: g.attack_counts["落井下石"] = 4
	g.road.progress = 2
	visit(g,"boss")
	g.choose("battle")
	expect("普攻" in g.battle.summary(),"telegraph before deploying")
	g.choose("line:thief")
	g.choose("begin")
	return g

func mirror_rules() -> void:
	var g = mirror_setup(1)
	expect(g.choose("basic:mirror_thief") and g.stage == Run.Stage.END and g.members.is_empty(),"matching attack at one HP loses before it can strike")
	g = mirror_setup(28)
	var fixed = g.battle
	expect(fixed.predictable and g.choose("basic:mirror_thief") and g.choose("defend") and fixed.read_actor == "thief","strong read survives guarding, defense still grants shield")
	expect(fixed.units.thief.guard > 0,"guard still works")
	g = mirror_setup(28,true)
	var b = g.battle
	g.choose("defend")
	expect(not b.reacted,"nonmatching move is safe")
	g.choose("basic:mirror_thief")
	expect(b.reacted and b.units.mirror_thief.has("borrowed_ap") and b.ap == 3,"counter once and charge one enemy point")
	var hp: int = b.units.thief.hp
	var foe_hp: int = b.units.mirror_thief.hp
	g.choose("basic:mirror_thief")
	expect(b.units.thief.hp == hp and b.units.mirror_thief.hp == foe_hp and b.ap == 2,"repeating wastes AP without another counter")
	expect(g.choose("defend") and b.read_actor == "","changing stance breaks the read")
	g.choose("end_turn")
	expect(not b.units.mirror_thief.has("borrowed_ap"),"debt repaid on next turn")
	for history in [[3,0,false],[4,2,true],[5,3,false]]:
		b.attack_counts = {"普攻":history[0],"落井下石":history[1]}
		b.read_opener()
		expect(b.predictable == history[2],"minimum count and exact two-thirds boundary")
	var old := Replay.restore({"version":10,"seed":0,"actions":["pick_origin","origin:thief"]})
	expect(old.has("run") and old.run.road.mail_case == null and not old.run.road.accessible("post") and old.run.kill_targets().size() == 4,"preserve rules for old replays")

func _initialize() -> void:
	letters()
	courtroom()
	mirror_rules()
	print("%d letter, court and mirror checks; %d failures"%[total,failed])
	quit(1 if failed else 0)
