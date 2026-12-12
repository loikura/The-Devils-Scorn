extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var errors := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

func start(seed_value: int):
	var game := Run.new(seed_value,"",true)
	game.choose("pick_origin")
	game.choose("origin:thief")
	return game

func visit(game, stop: String) -> bool:
	var map = game.road.fork_map if game.stage == game.Stage.FORK else game.road
	map.x = map.STOPS[stop]
	map.depth = 0.
	return game.choose("visit:"+stop)

func cross_chapter(game) -> bool:
	if not visit(game,"cart") or not game.choose("talk"): return false
	if game.can_choose("tip"): game.choose("tip")
	if not game.choose("road_leave") or not visit(game,"gate") or not game.choose("rubble"): return false
	if not visit(game,"toll") or not game.choose("toll_password"): return false
	if game.road.finale == "":
		if not visit(game,"bell_warden") or not game.choose("slip_past") or game.stage == game.Stage.BATTLE: return false
	return visit(game,"boss")

func route_checks() -> void:
	var tested := false
	for seed_value in 500:
		var g = start(seed_value)
		if not cross_chapter(g) or not visit(g,"fork_out"): continue
		var fear_before: int = g.members[g.leader].fear
		if not g.choose("return_chapter"): continue
		check(g.members[g.leader].fear == mini(100,fear_before+5),"return raises the current leader’s fear")
		if not g.road.ash_available: continue
		var first_region: String = g.road.chapter
		check(g.chapters.visited.size()==1 and not g.road.watch_available and not g.road.accessible("watch"),"return keeps chapter difficulty and loses forgotten watch")
		check(g.road.creatures.bell_clear and g.road.creatures.toll_clear and g.road.patience.has("cart"),"return keeps original road and NPC state")
		check(visit(g,"ash") and g.Chapters.ASH in g.members.thief.items,"collect ash on revisit")
		check(visit(g,"cart") and g.choose("trade"),"revisit same train")
		var before: Dictionary = g.replay_record()
		var purse: int = g.coins
		var goods: Array = g.road.stock.duplicate()
		check(g.choose("buy") and g.coins < purse,"complete purchase")
		var restored = g.undo_as("thief")
		check(restored != null,"undo reconstructs the previous decision")
		if restored == null: return
		g = restored
		check(g.stage == g.Stage.CART and g.road.stock == goods and g.coins == purse and not g.Chapters.ASH in g.members.thief.items,"restore both sides, consume ash")
		check(g.undo_as("thief") == null and Replay.restore(g.replay_record()).has("run"),"undo is single use and replayable")
		check(g.history.size() == before.actions.size()+1,"undone decision is replaced")
		check(g.choose("road_leave") and visit(g,"boss") and visit(g,"fork_out"),"return to junction")
		var offers: Array = g.chapters.offered
		check(offers.size() == 2 and offers[0] != offers[1] and not first_region in offers,"two distinct next chapters")
		check(g.choose("chapter:"+str(offers[0])) and g.chapters.visited.size()==2,"advance once")
		if not cross_chapter(g): continue
		check(visit(g,"fork_out"),"second completed chapter reaches final fork")
		check(g.chapters.offered.size()==2 and g.chapters.FINALS.has(g.chapters.offered[0]) and g.chapters.FINALS.has(g.chapters.offered[1]),"two final destinations")
		for final in g.chapters.offered:
			var branch = Replay.restore(g.replay_record()).get("run")
			check(branch != null and branch.choose("chapter:"+str(final)),"replay and take final fork")
			if branch == null: return
			check(cross_chapter(branch) and branch.stage == branch.Stage.BOSS,"reach final gate on either route")
			check(branch.choose("wager_3") and branch.choose(branch.leader),"voluntary final wager starts after seating")
			if branch.stage == branch.Stage.TABLE:
				branch.table.won = true
				branch.settle_wager()
				check(branch.stage == branch.Stage.BATTLE and branch.battle.witness,"a final wager win weakens the defenders")
		tested = true
		print("Complete revisit, purchase undo and final forks, seed ",seed_value)
		break
	check(tested,"found complete repeatable route")

func watch_checks() -> void:
	var game = start(5)
	check(visit(game,"watch") and game.Chapters.WATCH in game.members.thief.items,"take the watch before leaving")
	var party := {"thief":game.members.thief,"sheriff":game.Characters.make("sheriff",game.rng,true)}
	party.thief.gear.skill_item = game.Chapters.WATCH
	party.sheriff.gear.skill_item = game.Chapters.WATCH
	var b := Run.Battle.new(party,"thief",false,game.rng)
	b.rules_version = 14
	b.chapter_depth = 1
	b.gate_fight = true
	b.formation = ["sheriff","thief"]
	b.start()
	check(b.units.boss.max_hp > 26,"late chapter scales enemies")
	b.turn = "thief"
	b.ap = 5
	var original := b.queue.duplicate()
	check(b.choose("skill3:sheriff") and b.turn=="sheriff" and b.ap==b.units.sheriff.max_ap,"give teammate their own full action")
	check(b.queue==original and b.borrowed_turn and not b.options().has("skill3:thief"),"regular turn retained, no recursive borrowing")

func ui_checks() -> void:
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	var ui = current_scene
	ui.game = start(23)
	ui.draw_screen()
	var map = ui.world.find_children("*","Control",true,false).filter(func(n): return n.get_script()==ui.RoadView)[0]
	var location := Vector2(410,28)
	for i in 8:
		map.orbit(PI/4.)
		check(map.ground_at(map.project_ground(location)).distance_to(location)<0.001,"map inverse works at every angle")
	check(visit(ui.game,"cart") and ui.game.choose("talk") and ui.game.choose("map"),"prepare identical table actions")
	var other = Replay.restore(ui.game.replay_record()).run
	other.choose("lift")
	ui.draw_screen()
	ui.panels.open_page("inventory")
	var uses = ui.panels.content.find_children("*","Button",true,false).filter(func(n): return n.text in ["使用","Use"])
	check(uses.size()==1,"backpack offers only usable table prop")
	if not uses.is_empty(): uses[0].pressed.emit()
	check(ui.panels.page=="" and ui.game.replay_record()==other.replay_record() and ui.game.road.patience==other.road.patience and ui.game.members.thief.items==other.members.thief.items,"inventory use and table use share exact outcome")
	ui.panels.open_page("tutorial")
	check(ui.panels.content.find_children("*","Button",true,false).size()>=6,"four tutorial topics, practice and return")
	ui.panels.close_page()
	check(ui.game.choose("road_leave") and visit(ui.game,"gate"),"reach a table with several wagers")
	ui.draw_screen()
	var bets: Button
	var seat: Button
	var deal: Button
	for b in ui.box.find_children("*","Button",true,false):
		match b.get_meta("encounter_action",""):
			"wagers": bets = b
			"seat:thief": seat = b
			"wager_1": deal = b
	check(bets != null and seat != null and deal != null,"multiple wagers share one entrance")
	if bets != null and seat != null and deal != null:
		check(bets.tooltip_text.is_empty() and not seat.is_visible_in_tree() and not deal.is_visible_in_tree(),"no pre-wager roster or stakes")
		bets.button_pressed = true
		check(seat.is_visible_in_tree() and not deal.is_visible_in_tree(),"choose a player before stakes")
		seat.pressed.emit()
		check(deal.is_visible_in_tree(),"the seated player can select a legal bet")
		var patience: Dictionary = ui.game.road.patience.duplicate()
		deal.pressed.emit()
		check(ui.game.stage == ui.game.Stage.TABLE and ui.game.wager_actor == "thief" and patience == ui.game.road.patience,"deal with selected player without charging patience")

func verify() -> void:
	route_checks()
	watch_checks()
	await ui_checks()
	print("Story foundations: ",errors," failures")
	quit(1 if errors else 0)

func _initialize() -> void: call_deferred("verify")
