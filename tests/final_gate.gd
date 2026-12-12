extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
const Gate = preload("res://core/final_gate.gd")
const Chapters = preload("res://core/chapters.gd")
var failures := 0

func check(ok: bool, notes: String) -> void:
	if ok: return
	failures += 1
	push_error(notes)

func start(seed_value: int, version := 16):
	var game := Run.new(seed_value,"",true)
	game.rules_version = version
	game.choose("pick_origin")
	game.choose("origin:sheriff")
	return game

func visit(game, stop: String) -> bool:
	var area = game.road.fork_map if game.stage==game.Stage.FORK else game.road
	area.x = area.STOPS[stop]
	area.depth = 0.
	return game.choose("visit:"+stop)

func cross(g, share := false) -> bool:
	if not visit(g,"cart") or not g.choose("talk"): return false
	if g.can_choose("tip"): g.choose("tip")
	if share:
		if not g.choose("trade") or not g.choose("buy"): return false
	elif not g.choose("road_leave"): return false
	if not visit(g,"gate") or not g.choose("side_gate"): return false
	if share:
		if not visit(g,"imp") or not g.choose("share_bread"): return false
		check(visit(g,"imp") and not g.can_choose("share_bread") and g.choose("road_leave"),"one shared meal per chapter")
	if not visit(g,"toll") or not g.choose("toll_password"): return false
	if g.road.finale=="":
		if not visit(g,"bell_warden") or not g.choose("slip_past") or g.stage==g.Stage.BATTLE: return false
	return visit(g,"boss")

func dream_path() -> void:
	# Pin the playable route; a silent change to placement, options or RNG must fail.
	for seed_value in [4064]:
		var c := Chapters.new(seed_value)
		c.visited.append(c.names_for_next().front())
		if not Gate.has_top(c.chapter_seed()): continue
		for region in c.names_for_next():
			var g = start(seed_value)
			if not cross(g,true) or not visit(g,"fork_out") or not g.choose("chapter:"+region): continue
			if "枕下海" not in g.chapters.offered: continue
			if not cross(g) or not visit(g,"fork_out") or not g.choose("chapter:枕下海") or not cross(g): continue
			var bag: Array = g.members.sheriff.items
			check(Gate.TOP in bag and Gate.NOTE in bag,"the imp gives a message and a rare toy")
			check(g.market.price("pawn",Gate.TOP,true)==81,"valuable but pawnshop can pay")
			var record: Dictionary = g.replay_record()
			check(g.choose("final_answer") and g.ending==Gate.STRANGERS[Gate.DREAMER].ending,"top ends the dream")
			var restored = Replay.restore(g.replay_record()).get("run")
			check(restored!=null and restored.ending==g.ending,"replay entire rare ending")
			record.version = 15
			check(Replay.restore(record).has("error"),"v15 cannot inject a share action")
			var old: Dictionary = record.duplicate(true)
			old.actions[old.actions.find("share_bread")] = "road_leave"
			old.actions.append("battle")
			old.actions.append("begin")
			var legacy = Replay.restore(old).get("run")
			check(legacy!=null and legacy.battle.finale=="" and legacy.battle.units.boss.name=="守门首领","v15 replay retains the original gate")
			print("Rare dream route: ",seed_value," ",g.chapters.visited)
			return
	check(false,"seeded top route reaches the dream")

func scene_at(name: String, version := 16):
	var g = start(5,version)
	g.begin_chapter(g.chapters.offered.front())
	g.begin_chapter(Chapters.FINALS.find_key(name))
	g.road.progress = 2
	g.road.creatures.toll_clear = true
	return g

func gate_checks() -> void:
	var proofs := {Gate.ENGINEER:[Gate.NOTE],Gate.KING:[Chapters.WATCH,Run.Characters.BELL],
		Gate.BORROWER:[Run.Letter.RUBBING],Gate.PROGRAM:["纸","笔",Run.Road.TIP],
		Gate.SISYPHUS:[Chapters.ASH],Gate.DREAMER:[Gate.TOP]}
	for name in Chapters.FINALS.values():
		var g = scene_at(name)
		check(visit(g,"boss"),"reach gate "+name)
		var state: int = g.rng.state
		check(g.final_gate().get("name")==name and not g.final_gate().line.is_empty() and not g.final_gate().hint.is_empty(),"unique dialogue")
		check(not g.options().has("final_answer") and not g.choose("final_answer") and state==g.rng.state,"missing answer cannot be forged")
		g.receive(g.leader,proofs[name])
		check(g.options().has("final_answer") and g.choose("final_answer") and g.stage==g.Stage.END and g.ending==Gate.STRANGERS[name].ending,"ending "+name)
		g = scene_at(name)
		check(visit(g,"boss") and g.choose("wager_3") and g.choose(g.leader),"final wager")
		g.table.won = true
		g.settle_wager()
		check(g.battle.witness and g.battle.finale==name and g.choose("begin") and not g.battle.units.has("archer"),"a wager removes an archer and preserves the stranger")
		g = scene_at(name)
		g.chapters.prior_all_killed = true
		for id in g.kill_targets(): g.killed[id] = true
		g.receive(g.leader,proofs[name])
		check(visit(g,"boss") and g.final_gate().is_empty() and g.options().keys()==["battle"] and not g.choose("final_answer"),"mirror cannot be bypassed")
		check(g.choose("battle") and g.battle.mirror and g.battle.finale=="","mirror battle unchanged")
	var old = scene_at(Gate.KING,15)
	old.receive(old.leader,[Run.Letter.RUBBING])
	check(visit(old,"boss") and old.final_gate().is_empty() and old.choose("intimidate") and old.stage==old.Stage.END,"old intimidation still works")
	var today = scene_at(Gate.KING)
	today.receive(today.leader,[Run.Letter.RUBBING])
	check(visit(today,"boss") and today.choose("intimidate") and today.battle.silenced_opening,"true name suppresses one opening")
	var computer = scene_at(Gate.PROGRAM)
	computer.receive(computer.leader,[Run.Items.DIE])
	check(visit(computer,"boss") and not computer.can_choose("roll") and computer.choose("final_answer"),"constant die can halt the program")

func team_battle(name: String, seed_value := 19):
	var g = scene_at(name)
	g.members.thief = Run.Characters.make("thief",g.rng,true)
	g.members.scavenger = Run.Characters.make("scavenger",g.rng,true)
	visit(g,"boss")
	g.choose("battle")
	g.battle.rng.seed = seed_value
	g.choose("line:sheriff,scavenger,thief")
	g.choose("begin")
	var b = g.battle
	b.turn = "boss"
	b.ap = 5
	b.stolen = true
	b.round_no = 2
	return b

func team_checks() -> void:
	var b = team_battle(Gate.KING)
	var queue: Array = b.queue.duplicate()
	b._enemy_turn()
	check(b.living(0)==["thief","scavenger","sheriff"] and b.queue==queue and b.units.thief.hp==24,"the king moves slots without giving an extra turn")
	b = team_battle(Gate.BORROWER)
	b._enemy_turn()
	check(b.units.sheriff.hp==24 and b.turn=="boss","possessed rogue obeys the friendly damage rule")
	b.units.sheriff.curses = ["嫉妒"]
	b.ap = 5
	b._enemy_turn()
	check(b.units.sheriff.hp==24,"envy blocks friendly damage from a possessed ally")
	var skills := {}
	for index in 384:
		b = team_battle(Gate.SISYPHUS,index)
		b.units.thief.guard = 3
		b.units.guard.disarmed = true
		b._enemy_turn()
		for line in b.journal:
			if line.begins_with("西西弗斯使用"): skills[line.trim_prefix("西西弗斯使用").trim_suffix("。")] = true
		check(b.ap==0 and b.turn=="boss","skill execution always yields")
	check(skills.size()==Run.Battle.Skills.DATA.size(),"every skill can appear for Sisyphus")

func combat_checks() -> void:
	for name in Chapters.FINALS.values():
		var g = scene_at(name)
		check(visit(g,"boss") and g.choose("battle") and g.battle.summary().contains(name) and g.choose("begin"),"start by choice")
		var b = g.battle
		check(b.units.boss.name==name and not b.options().has("escape"),"named boss cannot be fled")
		b.turn = "boss"
		b.ap = 5
		b.stolen = true
		b.round_no = 2
		var hero: Dictionary = b.units.sheriff
		hero.guard = 0
		var hp: int = hero.hp
		b._enemy_turn()
		check(b.ap==0,"signature spends turn")
		match name:
			Gate.ENGINEER: check(hero.hp==hp-4,"second shift deals four damage")
			Gate.KING: check(hero.hp==hp-4,"alone on the inverted throne")
			Gate.BORROWER:
				check(hero.hp<hp,"guard acts on behalf of borrower")
				b.units.guard.hp = 0
				b.units.archer.hp = 0
				b.stolen = false
				b.ap = 5
				hp = hero.hp
				b._enemy_turn()
				check(hero.hp==hp,"borrower cannot attack alone")
			Gate.PROGRAM:
				check(hero.hp==hp-4,"zero guard exposed")
				hero.guard = 3
				b.ap = 5
				b._enemy_turn()
				check(hero.hp==hp-4 and hero.guard==2,"guard blocks zero check")
			Gate.DREAMER:
				check(hero.hp==hp-3,"single needle triples")
				b.turn = "sheriff"
				b.units.boss.guard = 0
				var before: int = b.units.boss.hp
				b._hit("boss",2)
				check(b.units.boss.hp==before-6,"player can exploit dream too")
			Gate.SISYPHUS: check("使用" in " ".join(b.journal),"sisyphus borrows a skill")

func _initialize() -> void:
	gate_checks()
	combat_checks()
	team_checks()
	dream_path()
	print("Last strangers: ",failures," failures.")
	quit(1 if failures else 0)
