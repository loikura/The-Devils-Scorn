extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var failures := 0
var checks := 0

func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func start(role := "thief", seed_value := 0):
	var g := Run.new(seed_value)
	g.choose("pick_origin")
	g.choose("origin:"+role)
	return g

func visit(g, place: String) -> bool:
	var area = g.road.fork_map if g.stage == Run.Stage.FORK else g.road
	area.x = area.STOPS[place]
	return g.choose("visit:"+place)

func deploy(g, entry: String) -> bool:
	return g.choose(entry) and g.choose("line:"+g.leader) and g.choose("begin")

func replay(g) -> void:
	var copy := Replay.restore(g.replay_record())
	expect(copy.has("run"),"restore legal route")
	if copy.has("run"):
		var other = copy.run
		expect(other.stage == g.stage and other.members == g.members and other.rng.state == g.rng.state and other.killed == g.killed and other.road.assaulted == g.road.assaulted and other.road.creatures.streak == g.road.creatures.streak and other.road.creatures.lots == g.road.creatures.lots,"restore fear, hostility and finite stock")

func trust() -> void:
	var g = start()
	visit(g,"cart")
	g.choose("talk")
	expect(g.choose("map") and g.road.distracted,"NPC opens his map")
	g.choose("road_leave")
	visit(g,"cart")
	g.choose("talk")
	expect(not g.road.distracted and g.choose("map") and g.choose("lift") and g.Road.KEY in g.members.thief.items,"only the current distraction gives the key")
	expect(deploy(g,"cart_fight"),"cart fight")
	g.choose("defend")
	expect(not g.road.assaulted.has("cart"),"defense alone does not offend")
	expect(g.choose("basic:boss") and g.road.patience.cart == 0,"first hit clears patience at once")
	replay(g)
	g.battle.units.boss.hp = 1
	g.choose("basic:boss")
	expect(g.choose("spare_foe") and g.stage == Run.Stage.ROAD and not g.choose("prize_recruit") and not g.choose("prize_tip") and not g.choose("prize:磨刀石"),"beaten merchant refuses post-mercy audience")
	g = start("thief",3)
	visit(g,"dealer")
	deploy(g,"shop_fight")
	g.choose("basic:boss")
	g.battle.units.thief.hp = 250
	for i in 6:
		if g.stage != Run.Stage.BATTLE: break
		g.choose("escape")
	expect(g.stage == Run.Stage.ROAD,"escape a surviving merchant")
	if g.stage == Run.Stage.ROAD:
		g.Curses.bind(g,"thief","贪婪")
		visit(g,"dealer")
		expect(g.stage == Run.Stage.SHOP and g.options().has("shop_fight") and not g.choose("trade"),"compulsory purchase cannot reopen an assaulted merchant")

func route() -> void:
	var g = start()
	visit(g,"cache")
	visit(g,"cart")
	g.choose("talk")
	g.choose("tip")
	g.choose("road_leave")
	visit(g,"gate")
	expect(g.choose("sign"),"first dialogue resolved by sign")
	visit(g,"altar")
	expect(g.stage == Run.Stage.FORK and g.options().is_empty(),"independent fork with no forced encounter")
	g.road.fork_map.x = 109
	replay(g)
	expect(visit(g,"fork_out") and g.road.progress == 2 and not g.road.rested,"walk through without touching shrine or rest")
	expect(not visit(g,"boss"),"cannot skip two blockers")
	visit(g,"toll")
	expect(g.choose("toll_password"),"second dialogue resolved by evidence")
	expect(not visit(g,"boss"),"area boss still blocks")
	visit(g,"bell_warden")
	expect(g.choose("return_bell"),"lost bell resolves area boss")
	visit(g,"boss")
	expect(not g.can_choose("slip_past") and not g.can_choose("road_leave"),"final gate has no escape")
	expect(deploy(g,"battle") and not g.choose("escape"),"final battle has no escape")
	replay(g)

func flight() -> void:
	var escaped := false
	var failed := false
	for seed_value in 40:
		var g = start("sheriff",seed_value)
		visit(g,"gate")
		expect(g.choose("slip_past") and g.members.sheriff.fear == 15 and g.road.creatures.streak == 1,"fear charged on attempt")
		if g.stage == Run.Stage.ROAD:
			escaped = true
			expect(g.road.progress == 1 and not g.killed.has("gate"),"escape passes living gate")
			replay(g)
		else:
			failed = true
			expect(g.stage == Run.Stage.BATTLE,"failed escape starts combat")
			g.choose("line:sheriff")
			g.choose("begin")
			expect(g.choose("escape") and g.members.sheriff.fear == 28,"dialogue and combat share streak")
		if escaped and failed: break
	expect(escaped and failed,"both escape outcomes")
	var boss_passed := false
	var swift_seen := false
	for seed_value in 80:
		var g = start("thief",seed_value)
		g.road.progress = 2
		visit(g,"toll")
		if g.road.creatures.swift.has("toll"):
			swift_seen = true
			expect(not g.choose("slip_past") and deploy(g,"creature_fight") and not g.choose("escape"),"swift prevents flight at both entrances")
		g = start("thief",seed_value)
		g.road.progress = 2
		g.road.creatures.toll_clear = true
		g.road.creatures.streak = 2
		visit(g,"bell_warden")
		if g.road.creatures.swift.has("bell_warden"):
			expect(not g.choose("slip_past"),"swift boss is explicitly exceptional")
			continue
		expect(g.choose("slip_past") and g.members.thief.fear == 91,"boss attempt costs 15 + 16")
		if g.stage == Run.Stage.ROAD:
			boss_passed = true
			expect(g.road.accessible("boss") and not g.killed.has("bell_warden"),"escape grants passage without a kill")
		if swift_seen and boss_passed: break
	expect(swift_seen and boss_passed,"normal boss and swift patrol differ")
	var g = start("patient")
	expect(g.road.creatures.attempt(g.members.patient,"bell_warden") == 0,"patient exemption")
	g = start()
	g.road.creatures.attempt(g.members.thief,"gate")
	var before: int = g.members.thief.fear
	g.road.creatures.resolve("cart",false)
	expect(g.road.creatures.streak == 0 and g.members.thief.fear == before,"reset chain without fear decay")
	g.Curses.bind(g,"thief","怠惰")
	expect(g.road.creatures.attempt(g.members.thief,"toll") == 0,"sloth exemption")

func pockets() -> void:
	var g = start()
	visit(g,"gate")
	g.choose("rubble")
	var pride: int = g.members.thief.pride
	var original: Array = g.road.creatures.lots.imp.duplicate()
	for item in original:
		expect(visit(g,"imp") and g.stage == Run.Stage.CREATURE,"imp encounter is neutral")
		expect(deploy(g,"creature_fight"),"player initiates")
		var hp: int = g.battle.units.thief.hp
		g.choose("end_turn")
		expect(g.battle.units.thief.hp == hp,"imp waits for first blow")
		for i in 3: g.choose("basic:boss")
		var n: int = g.members.thief.items.count(item)
		expect(g.choose("mercy") and g.members.thief.items.count(item) == n+1 and not g.road.assaulted.has("imp"),"one physical item each time")
	expect(g.road.creatures.lots.imp.is_empty() and g.members.thief.pride == pride,"finite inventory with no farmed victory buff")
	visit(g,"imp")
	deploy(g,"creature_fight")
	for i in 3: g.choose("basic:boss")
	var n: int = g.members.thief.items.size()
	expect(g.choose("execute") and g.members.thief.items.size() == n and not g.road.accessible("imp") and g.killed.has("imp"),"permanent death, no extra reward")
	replay(g)
	var rolls := [0,0,0]
	for seed_value in 20000:
		var c := Run.RoadCreatures.new(seed_value)
		for i in 3:
			if c.lots[["imp","gate","toll"][i]].back() in c.PREMIUM: rolls[i] += 1
	expect(rolls[0]>0 and rolls[0]<60 and rolls[1]>250 and rolls[1]<550 and rolls[2]>1100 and rolls[2]<1700,"loot gradient and rare exception")
	print("Premium items in 20,000 layouts (imp, gate, toll): ",rolls)

func map_view(ui):
	for node in ui.world.get_children():
		if node.get_script() == ui.RoadView and not node.is_queued_for_deletion(): return node
	return null

func screen() -> void:
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	var ui = current_scene
	ui.game = start()
	ui.game.road.x = 1010
	ui.draw_screen()
	var map = map_view(ui)
	map.destination = 1130
	map._process(0.4)
	expect(ui.game.stage == Run.Stage.GATE,"movement opens mandatory dialogue without E")
	ui.act("rubble")
	visit(ui.game,"altar")
	ui.draw_screen()
	map = map_view(ui)
	map.destination = 800
	map._process(3.0)
	expect(ui.game.stage == Run.Stage.FORK and ui.game.road.fork_map.nearby() == "fork_out","can walk past all fork stops")
	map.interact()
	expect(ui.game.stage == Run.Stage.ROAD and ui.game.road.progress == 2,"fork exit actually works in the viewport")

func verify() -> void:
	trust()
	route()
	flight()
	pockets()
	await screen()
	print("%d exploration, hostility and loot checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _initialize() -> void: call_deferred("verify")
