extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
const Goods = preload("res://core/night_goods.gd")
const Items = preload("res://core/table_items.gd")
const Table = preload("res://core/wager_table.gd")
var problems := 0

func expect(ok: bool, message: String) -> void:
	if not ok:
		problems += 1
		push_error(message)

func begin(seed_value: int):
	var game := Run.new(seed_value,"",true)
	game.choose("pick_origin")
	game.choose("origin:thief")
	return game

func visit(g, id: String) -> bool:
	g.road.x = g.road.STOPS[id]
	g.road.depth = 0
	return g.choose("visit:"+id)

func check_cabinet() -> void:
	var seen := {}
	var places := {}
	for seed_value in 96:
		var g = begin(seed_value)
		expect(visit(g,"cabinet"),"cabinet can open")
		places[g.road.chapter] = true
		var offers: Array = g.road.goods.offers.duplicate()
		var local: Array = Goods.REGIONAL_PAIRS[g.road.chapter]
		expect(offers[0] == Goods.EYE and ((offers[1] == local[0]) != (offers[2] == local[1])),"one regional specialty and the eye")
		expect(offers[1] in g.market.stocks.pawn and offers[2] in g.market.stocks.dealer,"market counterparts")
		expect(g.choose("shut_case") and visit(g,"cabinet") and offers == g.road.goods.offers,"leaving does not reroll stock")
		for item in offers: seen[item] = true
		var purse: int = g.coins
		var item: String = offers[seed_value%3]
		expect(g.choose("claim:"+item) and item in g.members.thief.items and g.coins == purse-Goods.price(item),"one item at its displayed price")
		expect(not g.road.accessible("cabinet") and not g.choose("claim:"+item),"one claim only")
		var restored = Replay.restore(g.replay_record()).get("run")
		expect(restored != null and restored.members.thief.items == g.members.thief.items and restored.road.goods.taken,"cabinet round trip")
	for seed_value in 36:
		var g = begin(seed_value)
		visit(g,"cabinet")
		var actor: Dictionary = g.members.thief
		var cash: int = g.coins
		var hp: int = actor.hp
		actor.items.append_array(["干粮","纸","笔"])
		var deal: Dictionary = g.road.goods.side_offer(g)
		expect(g.choose("keep_vigil") and deal.item in actor.items and g.coins==cash and g.road.goods.taken,"regional trade instead of gold")
		if g.road.chapter=="借火驿道": expect("干粮" not in actor.items,"mill takes food")
		if g.road.chapter=="昨日法庭": expect("纸" not in actor.items and "笔" in actor.items,"file the original sheet")
		if g.road.chapter=="预葬墓园": expect(actor.hp==hp-3,"vigil costs real health")
	expect(seen.size()==14 and places.size()==3,"all fourteen goods across three regional encounters")
	for index in 24:
		var old_story = Replay.restore({"version":15,"seed":index,"actions":["pick_origin","origin:thief"]}).run
		var original := Goods.new(old_story.chapters.chapter_seed())
		expect(original.offers == old_story.road.goods.offers and old_story.rng.state == begin(index).rng.state,"v15 offers and run RNG preserved")
		expect(visit(old_story,"cabinet") and old_story.choose("claim:"+original.offers[1]),"v15 can buy its old stock")
		expect(Replay.restore(old_story.replay_record()).has("run"),"v15 purchase replay")
	var old = Replay.restore({"version":14,"seed":9,"actions":["pick_origin","origin:thief"]}).run
	expect(not old.road.visible_on_map("cabinet"),"earlier chapters do not gain new landmarks")

func check_train() -> void:
	for action in Goods.TABLE_ACTIONS:
		var g = begin(4)
		var item: String = Goods.TABLE_ACTIONS[action]
		g.receive(g.leader,[item])
		visit(g,"cart")
		g.choose("talk" if action in ["cast_key","pack_supper","sign_manifest"] else "trade")
		if action == "pack_supper": expect(not g.can_choose(action) and g.choose("meal"),"meal requires an invitation")
		if action == "sign_manifest": expect(not g.can_choose(action) and g.choose("map"),"signature requires the map")
		var meals: int = g.members.thief.items.count("干粮")
		var stock: Array = g.road.stock.duplicate()
		var price: int = g.road.price(g)
		g.road.patience.cart = 1
		expect(g.choose(action) and g.road.patience.cart == 0 and item not in g.members.thief.items,"last patience resolves "+action)
		match action:
			"find_seam": expect(g.road.stock.size()==stock.size()+1 and Goods.BONE in g.road.stock,"stock grows")
			"pay_tooth": expect(g.Road.TIP in g.members.thief.items,"watchword received")
			"redeem_note": expect(g.road.price(g)==ceili(price/2.0),"discounted real price")
			"cast_key": expect(g.Road.KEY in g.members.thief.items and g.Road.KEY in g.road.stock,"original retained")
			"pack_supper": expect(g.members.thief.items.count("干粮")==meals+2,"packed two rations")
			"sign_manifest": expect(g.Letter.SEAT in g.members.thief.items,"secured witness pass")
			"mend_bell": expect(g.Characters.BELL in g.members.thief.items,"repaired bell returned")
		expect(not g.choose(action) and g.road.refuses(),"closed table rejects repeats")

func check_regional_routes() -> void:
	var seen := {}
	for seed_value in 96:
		var g = begin(seed_value)
		var item: String = g.road.goods.offers[1]
		if item in seen or item not in [Goods.LUNCHBOX,Goods.AFFIDAVIT,Goods.CLAPPER]: continue
		seen[item] = true
		expect(visit(g,"cabinet") and g.choose("claim:"+item),"regional item on sale")
		expect(visit(g,"cart") and g.choose("talk") and g.choose("tip") and g.choose("road_leave"),"obtain the watchword")
		expect(visit(g,"gate") and g.choose("side_gate"),"past the checkpoint")
		match item:
			Goods.LUNCHBOX:
				var pockets: Array = g.road.creatures.lots.imp.duplicate()
				expect(visit(g,"imp") and g.choose("feed_imp"),"swap for imp's finite inventory")
				expect(g.road.creatures.lots.imp.is_empty() and not g.road.creatures.imp_dead,"imp lives and cannot duplicate loot")
				for gift in pockets: expect(gift in g.members.thief.items,"pocket item received")
			Goods.AFFIDAVIT:
				expect(visit(g,"court") and g.choose("blank_testimony"),"dismissal before combat")
				expect(g.road.mail_case.court_closed and g.Letter.SEAT not in g.members.thief.items,"no pass for a blank testimony")
			Goods.CLAPPER:
				expect(visit(g,"grave") and g.choose("wake_name"),"recover a true name without a letter")
				expect(g.road.mail_case.grave_done and g.Letter.RUBBING in g.members.thief.items,"one inscription")
		expect(g.stage == Run.Stage.ROAD and item not in g.members.thief.items and g.killed.is_empty(),"peaceful trade consumes the item")
		var copy = Replay.restore(g.replay_record()).get("run")
		expect(copy != null and copy.members == g.members and copy.road.creatures.lots == g.road.creatures.lots and copy.road.mail_case.court_closed == g.road.mail_case.court_closed and copy.road.mail_case.grave_done == g.road.mail_case.grave_done,"regional replay")
		var cart = begin(seed_value)
		expect(visit(cart,"cabinet") and cart.choose("claim:"+item) and visit(cart,"cart"),"same seed, same goods")
		var action: String = Goods.TABLE_ACTIONS.find_key(item)
		expect(cart.choose("trade" if item == Goods.CLAPPER else "talk"),"matching table")
		if item == Goods.LUNCHBOX: expect(cart.choose("meal"),"meal requested")
		if item == Goods.AFFIDAVIT: expect(cart.choose("map"),"map requested")
		var patience: int = cart.road.patience.cart
		expect(cart.choose(action) and cart.road.patience.cart == patience-1,"one patience per item")
		var copy_cart = Replay.restore(cart.replay_record()).get("run")
		expect(copy_cart != null and copy_cart.members == cart.members and copy_cart.road.patience == cart.road.patience,"table replay")
		cart.receive(cart.leader,[item])
		if item == Goods.AFFIDAVIT: cart.choose("map")
		expect(not cart.choose(action) and item in cart.members.thief.items,"each table exchange occurs once")
	expect(seen.size() == 3,"both branches of each regional specialty")

func check_battle() -> void:
	var party = begin(9)
	party.members.sheriff = party.Characters.make("sheriff",party.rng)
	party.receive("sheriff",[Goods.HAND])
	expect(visit(party,"cart") and party.choose("cart_fight") and party.choose("line:sheriff,thief") and party.choose("begin"),"two-member turn order")
	var fight = party.battle
	expect(party.choose("relic:"+Goods.HAND+":sheriff") and fight.ap==4,"frontliner borrows fourth point")
	fight.units.sheriff.disarmed = true
	expect(party.choose("end_turn") and fight.turn=="thief","backliner gets first turn")
	expect(party.choose("end_turn") and fight.turn=="thief" and fight.round_no==2 and fight.ap==5,"disarm and repayment leave no free actions at zero AP")
	for item in Goods.COMBAT:
		var g = begin(9)
		g.receive(g.leader,[item])
		visit(g,"cart")
		g.choose("cart_fight")
		expect(g.choose("begin"),"solo formation ready")
		var b = g.battle
		b.units.boss.guard = 10
		b.units.thief.toxin = 3
		if item == Goods.MATCH:
			expect(not g.can_choose("relic:"+item+":boss"),"a match needs guard")
			b.units.thief.guard = 8
		var ap: int = b.ap
		var target := "thief" if item in [Goods.VEIL,Goods.JAR,Goods.GROOM,Goods.HAND] else "boss"
		var hp: int = b.units.boss.hp
		var expected_ap: int = ap+1 if item == Goods.HAND else ap-1
		expect(g.choose("relic:"+item+":"+target) and b.ap==expected_ap and item not in g.members.thief.items,"use and consume "+item)
		match item:
			Goods.EYE: expect(b.units.boss.guard==5 and b.units.thief.guard==5,"guard transfer")
			Goods.THREAD: expect(b.units.boss.has("disarmed"),"disarm")
			Goods.VEIL: expect(b.units.thief.guard==3,"shield for each enemy")
			Goods.JAR: expect(b.units.thief.toxin==0 and b.units.thief.guard==6,"cleanse")
			Goods.BONE: expect(b.units.boss.guard==0 and b.units.boss.hp==hp-5,"shield conversion")
			Goods.MATCH: expect(b.units.thief.guard == 2 and b.units.boss.guard == 0 and b.units.boss.hp == hp-2,"burn at most six guard, respect target guard")
			Goods.HAND:
				g.receive(g.leader,[item])
				expect(not g.choose("relic:"+item+":thief"),"no second loan")
				b.units.thief.toxin = 0
				expect(g.choose("end_turn") and b.ap == ap-1,"debt collected on next turn")
				expect(g.choose("end_turn") and b.ap == ap,"debt paid once")
			Goods.GROOM:
				g.receive(g.leader,[item])
				expect(not g.choose("relic:"+item+":thief"),"no stacking paper doubles")
				var wearer: Dictionary = b.units.thief
				wearer.guard = 4
				b._apply_damage(wearer,wearer.hp)
				expect(wearer.hp == 4 and wearer.has("paper_groom"),"guard absorbs first")
				b._apply_damage(wearer,8)
				expect(wearer.hp == 1 and not wearer.has("paper_groom"),"one fatal blow intercepted")
				b._apply_damage(wearer,1)
				expect(wearer.hp == 0,"next hit kills")

func tabletop():
	var r := RandomNumberGenerator.new()
	r.seed = 71
	return Table.new(r,2,{}, {},false,true)

func check_wagers() -> void:
	# Inputs and outputs are encoded in ascending rank, then clubs/diamonds/hearts/spades.
	for spec in [[Items.STAMP,9,2,11,2],[Items.FILE,3,39,3,35],[Items.COIN,15,8,23,8],[Items.CROWN,37,4,51,4],[Items.OBIT,3,50,3,34],[Items.VEIL,3,42,3,36],[Items.KISS,6,10,18,10],[Items.SHOE,7,27,7,15]]:
		var t = tabletop()
		t.phase = Table.Phase.COMPARE
		t.selected = [spec[1],spec[2]]
		t._add_item(0,spec[0])
		expect(t.choose("reveal:"+spec[0]) and not t.choose("reveal:"+spec[0]),"spend "+str(spec[0])+" once")
		expect(t.revealed_card(0)==spec[3] and t.revealed_card(1)==spec[4],"effective faces "+str(spec[0]))
		t.selected = [53,52]
		expect(t.revealed_card(0)==53 and t.revealed_card(1)==52,"jokers remain wild")
	var s = tabletop()
	s.selected = [11,15]
	s.hands = [[11,18],[15,22]]
	s.phase = Table.Phase.COMPARE
	s._add_item(0,Items.COFFIN)
	s.choose("reveal:"+Items.COFFIN)
	s.choose("skip")
	expect(s.hands[0].has(11) and s.passes[0]==1,"coffin returns skipped card")
	s.selected = [18,22]
	s.npc_pass = true
	s.phase = Table.Phase.COMPARE
	s._add_item(0,Items.CLAIM)
	s.choose("reveal:"+Items.CLAIM)
	s.choose("compare")
	expect(22 in s.hands[0] and 22 not in s.hands[1],"claimed card changes owner")
	var coat = tabletop()
	coat._add_item(0,Items.COAT)
	coat.choose("coat")
	coat.choose("take_0")
	var other: String = coat.trays[1][coat.choices[1]]
	coat.choose("cards")
	expect(coat.bags[0].has(other),"coat awards the selected opposite item")
	for seed_value in 180:
		var t = tabletop()
		t.rng.seed = seed_value
		var steps := 0
		while t.phase != Table.Phase.DONE and steps < 180:
			var choice := ""
			match t.phase:
				Table.Phase.DRAFT:
					for id in t.trays[0]: expect(Items.SHORT.has(id),"real draft item")
					choice = "take_"+str(seed_value%4)
				Table.Phase.OBSERVE: choice="cards"
				Table.Phase.PICK: choice = "play_%d" % t.playable(0).max()
				Table.Phase.COMPARE:
					for id in t.options():
						if id.begins_with("reveal:"): t.choose(id)
					choice = "compare"
				Table.Phase.APPEAL: choice="accept"
			expect(t.choose(choice),"table action "+choice)
			steps += 1
		expect(t.phase==Table.Phase.DONE,"finite table")

func _initialize() -> void:
	check_cabinet()
	check_train()
	check_regional_routes()
	check_battle()
	check_wagers()
	print("Dark fairytale playtest: ",problems," failures.")
	quit(1 if problems else 0)
