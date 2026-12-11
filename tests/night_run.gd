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
	for seed_value in 48:
		var g = begin(seed_value)
		expect(visit(g,"cabinet"),"cabinet can open")
		places[g.road.chapter] = true
		var offers: Array = g.road.goods.offers.duplicate()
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
	expect(seen.size()==8 and places.size()==3,"all eight goods across three regional encounters")
	var old = Replay.restore({"version":14,"seed":9,"actions":["pick_origin","origin:thief"]}).run
	expect(not old.road.visible_on_map("cabinet"),"earlier chapters do not gain new landmarks")

func check_train() -> void:
	for action in Goods.TABLE_ACTIONS:
		var g = begin(4)
		var item: String = Goods.TABLE_ACTIONS[action]
		g.receive(g.leader,[item])
		visit(g,"cart")
		g.choose("talk" if action=="cast_key" else "trade")
		var stock: Array = g.road.stock.duplicate()
		var price: int = g.road.price(g)
		g.road.patience.cart = 1
		expect(g.choose(action) and g.road.patience.cart == 0 and item not in g.members.thief.items,"last patience resolves "+action)
		match action:
			"find_seam": expect(g.road.stock.size()==stock.size()+1 and Goods.BONE in g.road.stock,"stock grows")
			"pay_tooth": expect(g.Road.TIP in g.members.thief.items,"watchword received")
			"redeem_note": expect(g.road.price(g)==ceili(price/2.0),"discounted real price")
			"cast_key": expect(g.Road.KEY in g.members.thief.items and g.Road.KEY in g.road.stock,"original retained")

func check_battle() -> void:
	for item in Goods.COMBAT:
		var g = begin(9)
		g.receive(g.leader,[item])
		visit(g,"cart")
		g.choose("cart_fight")
		expect(g.choose("begin"),"solo formation ready")
		var b = g.battle
		b.units.boss.guard = 10
		b.units.thief.toxin = 3
		var ap: int = b.ap
		var target := "thief" if item in [Goods.VEIL,Goods.JAR] else "boss"
		var hp: int = b.units.boss.hp
		expect(g.choose("relic:"+item+":"+target) and b.ap==ap-1 and item not in g.members.thief.items,"use and consume "+item)
		match item:
			Goods.EYE: expect(b.units.boss.guard==5 and b.units.thief.guard==5,"guard transfer")
			Goods.THREAD: expect(b.units.boss.has("disarmed"),"disarm")
			Goods.VEIL: expect(b.units.thief.guard==3,"shield for each enemy")
			Goods.JAR: expect(b.units.thief.toxin==0 and b.units.thief.guard==6,"cleanse")
			Goods.BONE: expect(b.units.boss.guard==0 and b.units.boss.hp==hp-5,"shield conversion")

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
	check_battle()
	check_wagers()
	print("Dark fairytale playtest: ",problems," failures.")
	quit(1 if problems else 0)
