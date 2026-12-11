extends SceneTree
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var failures := 0
var checks := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)
		failures += 1

func new_game(id: String, seed_no := 0):
	var g := Run.new(seed_no)
	check(g.choose("pick_origin") and g.options().size() == 8 and g.members.is_empty(),"eight origins, nobody seated")
	check(g.choose("origin:"+id) and g.members.keys() == [id],"solo origin "+id)
	return g

func visit(g, place: String) -> void:
	g.road.x = g.Road.STOPS[place]
	check(g.choose("visit:"+place),"visit "+place)
	if place == "altar" and g.stage == Run.Stage.FORK:
		g.road.fork_map.x = g.road.fork_map.STOPS.fork_shrine
		check(g.choose("visit:fork_shrine"),"enter shrine")

func royal_roster() -> void:
	for id in Run.Characters.ORIGINS:
		var g = new_game(id)
		check(not g.choose("origin:sheriff"),"cannot select twice")
		visit(g,"cache")
		check(("sign" in g.members[id].skills) == (id != "patient"),"primer learns only on eligible person")
		check(g.choose("wear:%s:%s:铁扣腕带"%[id,id]),"equip obtained accessory")
		check(not g.choose("wear:%s:%s:铁扣腕带"%[id,id]),"no duplicate equip")
		visit(g,"gate")
		if id == "patient":
			check(not g.choose("sign") and g.options().has("ring_bell"),"nonverbal alternative")
		visit_after_gate_battle(g,id)
		var loaded := Replay.restore(g.replay_record())
		check(loaded.has("run") and loaded.run.members == g.members and loaded.run.battle.units == g.battle.units,"solo equipment and combat replay")
	var gifts := 0
	var counts := [0,0,0,0]
	for i in 4096:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var p := Run.Characters.make("scavenger",rng)
		counts[p.items.size()] += 1
		var gift_count := 0
		for item in p.items:
			if item in Run.Items.GIFTS: gift_count += 1
		check(gift_count <= 1,"at most one opening gift")
		gifts += gift_count
	check(gifts > 30 and gifts < 140 and counts[0]==0 and counts.min() == 0 and counts[1]>0 and counts[2]>0 and counts[3]>0,"nonzero rare gift and all three counts")
	print("Scavenger opening gifts: %d/4096; item counts %s" % [gifts,counts])

func visit_after_gate_battle(g,id: String) -> void:
	check(g.choose("gate_battle") and g.choose("line:"+id) and g.choose("begin"),"all origins have valid solo combat")
	check(g.battle.units[id].guard_bonus == 1 and not g.choose("remove:%s:accessory"%id),"actual defense, equipment locked mid-fight")
	check(g.battle.options().size() > 2,"active combat options")

func curse(g,sin_name: String,id: String = "") -> void:
	g.Curses.bind(g,g.leader if id == "" else id,sin_name)

func paired_effects() -> void:
	var g = new_game("sheriff")
	curse(g,"贪婪")
	curse(g,"贪婪")
	check(g.coins == 200,"greed grant occurs once")
	visit(g,"cart")
	check(g.stage == Run.Stage.PURCHASE and not g.choose("road_leave") and g.choose("purchase:侧门铜钥匙"),"mandatory purchase, including otherwise optional cart")
	check(g.members.sheriff.items.has(g.Road.KEY) and g.coins == 191,"purchase delivers stock")
	check(g.choose("road_leave"),"leave shop")
	visit(g,"cart")
	check(g.stage == Run.Stage.PURCHASE and g.choose("purchase:干粮"),"returning to a stocked vendor requires another purchase")
	g.choose("road_leave")
	g.coins = 0
	visit(g,"gate")
	check(g.stage == Run.Stage.END and g.members.is_empty(),"insolvent signer dies")
	g = new_game("pacifist")
	curse(g,"色欲")
	curse(g,"贪婪")
	g.coins = 0
	visit(g,"cart")
	check(g.choose("purchase:侧门铜钥匙") and g.coins == 0 and g.members.pacifist.hp == 25,"blood settles greed")
	g.choose("talk")
	check(g.members.pacifist.hp == 22,"talk charges life")
	g.choose("trade")
	check(g.choose("buy") and g.coins == 0 and g.members.pacifist.hp == 19,"blood trade with empty purse")
	g = new_game("patient")
	curse(g,"暴食")
	visit(g,"cache")
	visit(g,"cart")
	g.choose("road_leave")
	g.members.patient.hp = 12
	visit(g,"gate")
	check(g.members.patient.hp == 12 and "干粮" not in g.members.patient.items and g.members.patient.meal_due == 3,"scheduled food gives no healing")
	g.choose("ring_bell")
	visit(g,"post")
	g.choose("case_leave")
	visit(g,"altar")
	g.members.patient.items.erase("干粮")
	g.choose("leave")
	visit(g,"toll")
	check(g.stage == Run.Stage.END,"missing scheduled food kills")
	g = new_game("thief")
	curse(g,"傲慢")
	visit(g,"gate")
	check(g.stage == Run.Stage.BATTLE and g.battle.gate_fight,"forced invitation")
	g = new_game("sheriff")
	curse(g,"暴怒")
	visit(g,"gate")
	g.choose("gate_battle")
	g.choose("line:sheriff")
	g.choose("begin")
	var b = g.battle
	b._hit("boss",3)
	check(b.units.boss.hp == 20,"wrath outgoing double")
	b.turn = "boss"
	b._hit("sheriff",3)
	check(b.units.sheriff.hp == 22,"wrath incoming double")
	b.turn = "sheriff"
	curse(g,"怠惰")
	var before: int = b.ap
	var observed := false
	for i in 128:
		b.rng.seed = i
		b.units.sheriff.guard = 0
		b.ap = 5
		b.choose("defend")
		if b.units.sheriff.guard == 0:
			observed = true
			check(b.ap == 4,"failed action pays AP")
			break
	check(observed and before > 0,"seeded sloth miss")
	curse(g,"暴食")
	g.members.sheriff.items.append("干粮")
	b.units.sheriff.hp = 4
	for i in 100:
		if b.units.sheriff.hp > 4: break
		b.ap = 5
		b.choose("eat")
	check(b.units.sheriff.hp == b.units.sheriff.max_hp,"voluntary food heals to full")

func cart_and_gear() -> void:
	var g = new_game("thief")
	visit(g,"cache")
	visit(g,"cart")
	g.choose("talk")
	g.choose("map")
	g.road.patience.cart = 1
	check(g.choose("lift") and g.Road.KEY in g.members.thief.items and g.road.refuses(),"last patience resolves theft before closure")
	check(g.options().size() == 2 and not g.choose("cart_wager"),"only fighting or leaving at zero")
	check(g.choose("cart_fight") and g.choose("line:thief") and g.choose("begin"),"combat still allowed")
	g.battle.units.boss.hp = 1
	check(g.choose("basic:boss") and g.stage == Run.Stage.SPOILS,"actual battle produces kill/spare choice")
	check(g.choose("spare_foe") and not g.choose("prize_recruit") and g.members.size() == 1,"assaulted merchant refuses recruitment")
	g = new_game("thief")
	visit(g,"cache")
	visit(g,"cart")
	g.choose("cart_wager")
	g.choose("thief")
	g.table.won = true
	g.settle_wager()
	check(g.choose("prize_recruit") and g.members.size() == 2,"unhurt merchant may join after wager")
	check(g.choose("wear:smuggler:thief:铁扣腕带") and "铁扣腕带" not in g.members.thief.items and g.members.smuggler.gear.accessory == "铁扣腕带","transfer and wear one physical item")
	check(not g.choose("wear:thief:smuggler:铁扣腕带") and g.choose("remove:smuggler:accessory"),"cannot duplicate worn gear")
	g = new_game("patient")
	visit(g,"cart")
	check(not g.can_choose("talk") and g.choose("cart_wager") and g.choose("patient"),"silent character can sit at a wager")
	g.table.won = true
	g.settle_wager()
	check(not g.choose("prize_recruit") and g.choose("prize:磨刀石") and not g.choose("prize:干粮"),"one reward and solo restriction")

func combinations() -> void:
	var g = new_game("swindler")
	visit(g,"cache")
	visit(g,"gate")
	g.choose("sign")
	visit(g,"altar")
	check(g.choose("deceive_devil") and g.members.swindler.cons == 1 and g.members.swindler.get("curses",[]).is_empty(),"first swindle gets an unbound-by-contract gift")
	var got_gift := false
	for item in g.members.swindler.items: got_gift = got_gift or item in g.Items.GIFTS
	check(got_gift,"swindler receives a real gift")
	g.choose("envy:swindler")
	check(g.Curses.has(g.members.swindler,"嫉妒") and g.members.swindler.envy_pact,"natural altar binds both halves")
	var restored := Replay.restore(g.replay_record())
	check(restored.has("run") and restored.run.members == g.members,"replay restores acquired skill and signed curse")
	g = new_game("judge")
	visit(g,"cache")
	visit(g,"cart")
	g.choose("talk")
	g.members.judge.items.append(g.Road.GLOVE)
	check(not g.choose("lift") and not g.choose("bluff"),"judge cannot exploit a prop to cheat or steal")
	g = new_game("plague")
	g.members.smuggler = g.Characters.make("smuggler",g.rng)
	curse(g,"嫉妒","smuggler")
	visit(g,"gate")
	g.choose("gate_battle")
	g.choose("line:plague,smuggler")
	g.choose("begin")
	g.choose("basic:boss")
	check(g.battle.units.smuggler.hp == 28 and g.battle.units.smuggler.toxin == 0,"envy blocks plague friendly hit and poison")
	g = new_game("thief")
	g.members.smuggler = g.Characters.make("smuggler",g.rng)
	curse(g,"贪婪")
	g.coins = 0
	visit(g,"cart")
	check(g.stage == Run.Stage.SUCCESSION and g.choose("smuggler") and g.stage == Run.Stage.CART and g.road.speaker == "smuggler","insolvency kills only the signer and resumes encounter")
	g = new_game("judge")
	curse(g,"色欲")
	visit(g,"cart")
	g.choose("cart_wager")
	g.choose("judge")
	check(g.table.distributions[0].tickets.keys() == ["lust"],"lust locks personal wager pool")
	for sin_name in g.Curses.DESCRIPTIONS:
		check(not g.Characters.WEAPONS.has(sin_name) and g.Characters.slot(sin_name) == "","curse is never equipment")

func paradise_contracts() -> void:
	var observed := {}
	for seed_no in 1800:
		var g = Run.new(seed_no)
		g.choose("pick_origin")
		g.choose("origin:thief")
		if g.road.rare_branch != "paradise": continue
		visit(g,"gate")
		g.choose("rubble")
		visit(g,"altar")
		g.choose("paradise")
		g.choose("consent")
		if g.waypoint.phase != g.Waypoint.Phase.TRAP: continue
		for i in g.waypoint.choices.size():
			var sin_name: String = g.waypoint.choices[i]
			if observed.has(sin_name): continue
			check(g.choose("pick_%d" % i) and g.Curses.has(g.members.thief,sin_name),"natural trap binds " + sin_name)
			check(sin_name not in g.members.thief.items and g.members.thief.burdens.is_empty(),"one automatic passive instead of a legacy penalty")
			var loaded := Replay.restore(g.replay_record())
			check(loaded.has("run") and loaded.run.members == g.members and loaded.run.coins == g.coins,"replay actual curse "+sin_name)
			observed[sin_name] = true
			break
		if observed.size() == 7: break
	check(observed.size() == 7,"all seven curses reachable")

func _initialize() -> void:
	royal_roster()
	paired_effects()
	cart_and_gear()
	combinations()
	paradise_contracts()
	print("%d origin, equipment, curse and encounter checks; %d failures" % [checks,failures])
	quit(1 if failures else 0)
