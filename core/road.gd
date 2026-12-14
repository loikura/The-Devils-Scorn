extends RefCounted
## Landmark arrivals and table decisions are recorded. Walking the network never rolls the run RNG.
const Goods = preload("res://core/night_goods.gd")
var goods
var has_cabinet := false
const Trail = preload("res://core/trail.gd")
const STOPS := Trail.STOPS
var trail:
	get: return Trail.for_region(chapter)
const NAMES := {"watchman":"守夜人","cabinet":"失物橱窗","watch":"遗落的怀表","ash":"灰里的指印","imp":"无心小鬼","toll":"截票差役","bell_warden":"驿道收钟人","post":"渡鸦邮局","court":"昨日法庭","grave":"预葬墓园 · 拓印台","dealer":"奸商摊位","pawn":"当铺","cache":"遗落的行囊","cart":"熄火的蒸汽列车","gate":"无声岗哨","inn":"驿站","altar":"岔路祭坛","boss":"终点门楼"}
const KEY := "侧门铜钥匙"
const TIP := "情报·岗哨交班暗号"
const MANUAL := "职业骗子手册"
const GLOVE := "盗贼手套"
const VENOM := "寂宴印"
var chapter := ""
var finale := ""
var depth := 0.0
var heading := 0.0
var watch_available := true
var ash_available := false
var revisited := false
var market
var creatures
var fork_map
var mail_case
var progress := 0
var x := 70.0
var speaker := ""
var seated := {}
var obligations_paid := {}
var meal_stops := {}
# Map rolls have their own RNG. Inspecting the map or choosing a different origin never rerolls landmarks.
const DEALER_CHANCE := 18
const PAWN_CHANCE := 8
const CACHE_CHANCE := 15
const REST_HEAL := 8
var shops := ["dealer","pawn"]
var has_cache := true
var rare_branch := ""
var has_inn := false
var rested := false
const PRIDE := {"watchman":45,"court":80,"bell_warden":65,"toll":40,"imp":0,"pawn":40,"dealer":70,"cart":50, "gate":75, "boss":25}
var patience := {}
var assaulted := {}
var npc := ""
var tab := "meet"
var cached := false
var distracted := false
var invited := false
var angry := false
var closed := ""
var stock := [KEY, "磨刀石", "备用止血包"]

func roll_landmarks(run_seed: int) -> void:
	var layout := RandomNumberGenerator.new()
	layout.seed = run_seed ^ 0x4B17BC23
	shops.clear()
	if layout.randi_range(1,100) <= DEALER_CHANCE: shops.append("dealer")
	if layout.randi_range(1,100) <= PAWN_CHANCE: shops.append("pawn")
	has_cache = layout.randi_range(1,100) <= CACHE_CHANCE
	var roll := layout.randi_range(1,100)
	if roll <= 8: rare_branch = "rest_inn"
	elif roll <= 16: rare_branch = "rest_tavern"
	elif roll <= 26: rare_branch = "paradise"
	elif roll <= 29: rare_branch = ["take_glass","take_left_hand","take_future"][roll-27]
	else: rare_branch = ""

func take_rest(game) -> void:
	rested = true
	var place := "驿站" if rare_branch == "rest_inn" else "酒馆"
	for person in game.members.values():
		person.hp = person.max_hp if game.members.has("plague") else mini(person.max_hp,person.hp+REST_HEAL)
	if rare_branch == "rest_inn":
		game.receive(game.road.speaker if game.members.has(game.road.speaker) else game.leader,["干粮","无主碑拓"])
		game.events.append("驿站留下了一份干粮和一张无主碑拓。")
	game.events.append(place + ("休整：瘟疫使者使全队回满生命。" if game.members.has("plague") else "休整：每位存活成员恢复 %d 生命。" % REST_HEAL))

func limit() -> float:
	if creatures and progress == 2 and not creatures.toll_clear: return STOPS.toll+25.
	if creatures and progress == 2 and finale == "" and not creatures.bell_clear: return STOPS.bell_warden+25.
	return [STOPS.gate + 35., STOPS.altar + 35., STOPS.boss + 35.][progress]

func crossed_blocker(before: float, after: float) -> String:
	if creatures == null or before >= after: return ""
	for place in creatures.BLOCKERS:
		var edge: float = STOPS[place]-45.
		if before < edge and after >= edge and accessible(place): return place
	return ""

func stop_name(stop: String) -> String:
	if stop!="imp" and stop in preload("res://core/burial.gd").ICONS:return preload("res://core/burial.gd").ICONS[stop]
	if stop == "bell_warden" and creatures and creatures.chapter_guardian != "": return creatures.chapter_guardian
	if stop == "cabinet" and goods and chapter in Goods.CASES: return Goods.CASES[chapter][0]
	if chapter != "" and stop == "boss": return "终章门楼" if finale != "" else "章末岔路"
	if creatures and stop == "altar": return "岔路入口"
	if creatures and creatures.swift.has(stop): return str(NAMES[stop])+" · 疾速"
	return NAMES[stop]

func visible_on_map(stop: String) -> bool:
	if stop == "cabinet": return has_cabinet and goods != null and chapter in Goods.CASES and not goods.taken
	if stop == "watch": return chapter != "" and finale == "" and watch_available
	if stop == "ash": return chapter != "" and ash_available
	if chapter != "":
		if stop == "altar" or (stop == "bell_warden" and finale != ""): return false
		if stop == "post": return chapter == "借火驿道"
		if stop == "court": return chapter == "昨日法庭"
		if stop == "grave": return chapter == "预葬墓园"
	if stop in ["imp","toll","bell_warden"]: return creatures != null
	if stop == "cache": return has_cache
	if stop in ["dealer","pawn"]: return market != null and stop in shops
	if stop in ["post","court","grave"]: return mail_case != null
	return stop != "inn" or has_inn

func accessible(stop: String) -> bool:
	if not visible_on_map(stop): return false
	if stop in ["watch","ash","cabinet"]: return STOPS[stop] <= limit()
	if creatures:
		if not STOPS.has(stop) or STOPS[stop] > limit(): return false
		if stop == "bell_warden": return progress == 2 and creatures.toll_clear and not creatures.bell_clear
		if stop == "toll": return progress == 2 and not creatures.toll_clear
		if stop == "imp": return progress >= 1 and not creatures.imp_dead
	if mail_case and stop in mail_case.SITES:
		return STOPS[stop] <= limit() and mail_case.available(stop)
	match stop:
		"dealer","pawn": return market != null and stop in shops and not market.closed.has(stop) and STOPS[stop] <= limit()
		"inn": return has_inn and progress >= 1 and not rested
		"cache": return has_cache and not cached
		"cart": return closed.is_empty()
		"gate": return progress == 0
		"altar": return progress == 1
		"boss": return progress == 2
	return false

func world_point() -> Vector2:
	return Vector2(x,trail.datum(x)+depth*Trail.DEPTH_UNIT)

func set_point(p: Vector2) -> void:
	x = p.x
	depth = (p.y-trail.datum(p.x))/Trail.DEPTH_UNIT

func site(stop: String) -> Vector2:
	return trail.addresses[stop]

func nearby() -> String:
	var here := world_point()
	var nearest := ""
	var best := 72. * 72.
	for id in STOPS:
		if absf(x-STOPS[id]) > 72. or not accessible(id): continue
		var gap := here.distance_squared_to(site(id))
		if gap <= best:
			best = gap
			nearest = id
	return nearest

func collect(game, recipient: String) -> void:
	game.receive(recipient,stock)
	stock.clear()

static func patience_cap(pride: int) -> int:
	return 1 + floori((100 - clampi(pride, 0, 100)) / 25.0)

func initial_patience(game,stop: String) -> int:
	return patience_cap(PRIDE[stop]) + (0 if game.origin_id.is_empty() else 3)

func refuses() -> bool:
	return not npc.is_empty() and int(patience.get(npc, 1)) == 0

func price(game) -> int:
	var total := stock.size() * (12 if speaker == "swindler" else 9)
	return ceili(total/2.0) if goods and goods.discounted else total

func will_pay_to_switch(game, id: String) -> bool:
	# The last point of patience closes the table before blood is collected.
	return game.stage == game.Stage.CART and tab in ["talk","trade"] and int(patience.get(npc,0)) > 1 and game.Curses.has(game.members[id],"色欲")

func blood_warning(game, person: Dictionary) -> String:
	var cost: int = game.Curses.BLOOD_PRICE
	return "支付 %d 生命%s" % [cost,"，将阵亡" if person.hp <= cost else ""]

func choices(game) -> Dictionary:
	var out := {}
	if game.stage == game.Stage.ROAD:
		var stop := nearby()
		if not stop.is_empty(): out["visit:" + stop] = stop_name(stop)
		for id in game.members:
			if id != speaker: out["speak:" + id] = "由%s出面" % game.members[id].name
		return out
	var person: Dictionary = game.members[speaker]
	out["road_leave"] = "离席，回到路上"
	if game.stage == game.Stage.GATE: out["gate_battle"] = "战斗 · 闯过岗哨"
	if game.stage == game.Stage.GATE and creatures and creatures.must_defeat("gate"): return out
	if game.stage == game.Stage.CART: out["cart_fight"] = "战斗"
	if creatures and game.stage == game.Stage.BOSS: out.erase("road_leave")
	if creatures and game.stage == game.Stage.GATE: out.slip_past = game.flight_caption("gate")
	if refuses(): return out
	if game.selects_wager_player() and game.stage in [game.Stage.GATE,game.Stage.BOSS] and game.members.size() > 1 and tab != "talk":
		out["talk"] = "交流"
	match game.stage:
		game.Stage.GATE:
			if game.Characters.BELL in person.items: out["ring_bell"] = "把铜铃抛到门楼另一侧，引开守卫"
			if TIP in person.items or KEY in person.items:
				out["side_gate"] = "递上交班暗号" if TIP in person.items else "用铜钥匙开侧门"
		game.Stage.BOSS:
			var proof: bool = TIP in person.items and "无主碑拓" in person.items
			if mail_case and mail_case.RUBBING in person.items: proof = true
			if game.has_finale():
				if game.Finale.has_answer(game): out.final_answer = game.Finale.STRANGERS[finale].answer
				if finale!=game.Finale.BORROWER and game.Finale.knows_name(game):
					out.intimidate = "叫出真名，封住首轮招牌技后开战"
			elif speaker != "patient" and person.pride >= 80 and (not game.modern_run() or proof):
				out.intimidate = "交流 · 出示碑拓，叫出守门人的名字"
			if mail_case and mail_case.SEAT in person.items: out.call_witness = "出示证人席牌，调走提灯弩手后开战"
		game.Stage.CART:
			if goods: out.merge(goods.table_options(self,person))
			if not game.origin_id.is_empty(): out["cart_wager"] = "赌博"
			var cost := blood_warning(game,person) if game.Curses.has(person,"色欲") else ""
			if tab != "talk" and speaker != "patient": out["talk"] = "交流（%s）" % cost if cost != "" else "交流"
			if tab != "trade":
				if cost != "" and person.hp > game.Curses.BLOOD_PRICE: cost += "，货物免金币"
				out["trade"] = "交易（%s）" % cost if cost != "" else "交易"
			if tab == "trade":
				if speaker == "sheriff" and "警徽" in person.items: out["badge"] = "把警徽放在货箱上"
				if stock.size() >= 2 and (game.Curses.has(person,"色欲") or game.coins >= price(game)):
					out["buy"] = "以已支付的生命取货" if game.Curses.has(person,"色欲") else "整箱买下（%d 金币）" % price(game)
			if tab == "talk" and speaker != "patient":
				if not distracted: out["map"] = "请走私犯摊开货运图，指一指送货路线" if game.rules_version >= 13 else "请他展开送货地图"
				if TIP not in person.items: out["tip"] = "问岗哨几时交班"
				if not invited: out["meal"] = "聊聊路上的晚饭"
				if not angry: out["taunt"] = "当面嘲讽他的胆量"
				if speaker != "judge" and GLOVE in person.items and KEY in stock:
					out["lift"] = "趁他双手撑图，用手套取钥匙（必成，耗 1 耐心）" if game.rules_version >= 13 and distracted else "戴盗贼手套，取桌角的钥匙"
				if speaker != "judge" and MANUAL in person.items: out["bluff"] = "翻开职业骗子手册，冒充收货人"
				if invited and VENOM in person.items: out["curse"] = "使用寂宴印，在宴杯中下毒"
	if game.selects_wager_player() and tab not in ["talk","trade"]: return out
	for id in game.members:
		if id == speaker: continue
		var left: int = patience[npc] - 1
		var warning := "将收桌" if left == 0 else "剩 %d 耐心" % left
		if will_pay_to_switch(game,id): warning += "，" + blood_warning(game,game.members[id])
		out["speak:" + id] = "换%s出面（%s）" % [game.members[id].name, warning]
	return out

func act(action: String, game) -> void:
	if game.rules_version >= 13 and game.stage == game.Stage.CART and action not in ["map","lift"]: distracted = false
	if action.begins_with("speak:"):
		speaker = action.trim_prefix("speak:")
		if game.stage != game.Stage.ROAD:
			seated[npc] = speaker
			patience[npc] -= 1
			if refuses(): game.events.append("对方收了桌，不愿再谈。")
			elif game.stage == game.Stage.CART and tab in ["talk","trade"]: game.pay_blood(speaker)
		return
	var bag: Array = game.members[speaker].items
	if action.begins_with("visit:"):
		var stop := action.trim_prefix("visit:")
		x = STOPS[stop]
		depth = 0.
		if stop in ["cart","gate","boss","dealer","pawn","imp","toll","bell_warden","court"] and (stop != "court" or creatures != null):
			npc = stop
			if game.selects_wager_player(): tab = "meet"
			if not patience.has(stop): patience[stop] = initial_patience(game,stop)
			if game.members.has(seated.get(stop, "")): speaker = seated[stop]
			seated[stop] = speaker
		match stop:
			"cabinet": game.stage = game.Stage.CABINET
			"watch":
				watch_available = false
				game.receive(speaker,[game.Chapters.WATCH])
				game.events.append("你收起了那块仍在走的怀表。")
			"ash":
				ash_available = false
				game.receive(speaker,[game.Chapters.ASH])
				game.events.append("你从旧脚印里捻起一撮悔笔。")
			"imp","toll","bell_warden": game.stage = game.Stage.CREATURE
			"post","court","grave":
				mail_case.site = stop
				game.stage = game.Stage.LETTER
			"inn":
				rested = true
				game.receive(speaker,["干粮"])
				if game.modern_run():
					game.receive(speaker,["无主碑拓"])
					game.events.append("驿站留着一张无主碑拓。落款暗号像是岗哨的人写的。")
				if game.members.has("plague"):
					for person in game.members.values(): person.hp = person.max_hp
					game.events.append("瘟疫使者让全队在驿站回满生命。")
				game.events.append("驿站给了你一份干粮。")
			"cache":
				cached = true
				if game.origin_id.is_empty():
					game.receive(speaker,[MANUAL, VENOM])
					game.events.append("行囊里有一本骗子手册和一枚寂宴印。")
				else:
					game.receive(speaker,[MANUAL, VENOM,game.Characters.LESSON,game.Characters.BELL,"铁扣腕带","干粮"])
					game.events.append("你找到手语基础教学、驿站铜铃、铁扣腕带、骗子手册与寂宴印。")
			"dealer","pawn": game.stage = game.Stage.SHOP
			"cart":
				tab = "meet"
				game.stage = game.Stage.CART
			"gate": game.stage = game.Stage.GATE
			"altar": game.stage = game.Stage.FORK if fork_map else game.Stage.ALTAR
			"boss": game.stage = game.Stage.BOSS
		return
	if goods and action in Goods.TABLE_ACTIONS:
		goods.use_on_table(game,action)
		return
	match action:
		"ring_bell":
			bag.erase(game.Characters.BELL)
			game.events.append("铃声把守卫引到门后，队伍趁机通过。")
			game.stage = game.Stage.ALTAR
		"side_gate":
			game.events.append("守卫让开侧门，你穿过了岗哨。")
			game.stage = game.Stage.ALTAR
		"call_witness":
			bag.erase(mail_case.SEAT)
			spend_patience(game)
			game.start_battle(false)
			game.battle.witness = true
		"final_answer": game.Finale.answer(game)
		"intimidate":
			if game.has_finale():
				game.start_battle(false)
				game.battle.silenced_opening = true
			else: game.finish("守门人听见%s的声音，主动让出了大门。" % game.members[speaker].name)
		"road_leave":
			if creatures and npc in creatures.BLOCKERS: x = STOPS[npc]-96.
			game.stage = game.Stage.ROAD
		"gate_battle":
			game.start_battle(false)
			game.battle.gate_fight = true
		"talk", "trade":
			if game.stage != game.Stage.CART or game.pay_blood(speaker): tab = action
		"map":
			distracted = true
			game.events.append("走私犯双手撑开地图，桌角的铜钥匙无人看管。")
		"tip":
			bag.append(TIP)
			game.events.append("他把交班暗号写在一张纸上。")
		"meal":
			invited = true
			game.events.append("他邀你同桌，摆上两只宴杯。")
		"taunt":
			angry = true
			if game.modern_run(): game.Characters.grow(game.members[speaker],"pride",12)
			game.events.append("他踢开护板。若是开战，他会把行动点全留给攻击。")
			game.demand_battle("cart")
		"cart_wager": game.enter_wager("cart_prize",1,speaker)
		"cart_fight":
			game.start_battle(false)
			game.battle.cart_fight = true
			game.battle.enraged = angry
		"lift":
			if distracted or (not game.origin_id.is_empty() and game.rng.randi_range(1,100) <= clampi(10 + int(game.members[speaker].get("theft",0) / 5.0) - (5 if speaker == "swindler" else 0),5,30)):
				stock.erase(KEY)
				if game.modern_run(): game.Characters.grow(game.members[speaker],"theft",8)
				bag.append(KEY)
				game.events.append("钥匙滑入掌心。" if game.rules_version >= 13 and not distracted else "钥匙滑入掌心，地图还没有合上。")
				if game.rules_version >= 13: distracted = false
			elif game.origin_id.is_empty():
				game.start_table("cart_key", 1, speaker)
			else:
				game.events.append("走私犯盯住了你的手，铜钥匙还在桌上。")
		"bluff":
			if TIP not in bag and not game.origin_id.is_empty():
				if game.rng.randi_range(1,100) <= 10 + int(game.members[speaker].get("fraud",0)/2.0):
					close_cart(game,"走私犯信了你的说辞，交出整箱货")
				else: game.events.append("走私犯起了疑心，拒绝交货。")
			elif TIP not in bag:
				game.start_table("cart_bluff", 2, speaker)
			else:
				close_cart(game, "验过暗号，整箱交货")
		"badge": close_cart(game, "走私犯被捕，桌上货物全部没收")
		"curse":
			game.record_kill("cart")
			bag.erase(VENOM)
			close_cart(game, "寂宴印生效，走私犯倒下了")
		"buy":
			if not game.Curses.has(game.members[speaker],"色欲"): game.coins -= price(game)
			close_cart(game, "整箱售罄")

	if not game.origin_id.is_empty() and action in ["badge","lift","bluff","curse","side_gate","ring_bell"]:
		spend_patience(game)

func spend_patience(game) -> void:
	patience[npc] = maxi(0,patience[npc]-1)
	if refuses() and (npc != "cart" or closed.is_empty()): game.events.append("道具已经结算，对方收起了桌子。")

func close_cart(game, result: String) -> void:
	if creatures: creatures.resolve("cart",false)
	if game.modern_run() and result in ["走私犯信了你的说辞，交出整箱货","验过暗号，整箱交货"]: game.Characters.grow(game.members[speaker],"fraud",8)
	collect(game, speaker)
	closed = result
	game.events.append(result + "。")
	game.stage = game.Stage.ROAD
