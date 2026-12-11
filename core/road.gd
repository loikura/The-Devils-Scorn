extends RefCounted
## Landmark arrivals and table decisions are recorded. Walking between them is cosmetic.
const STOPS := {"cache": 230., "cart": 570., "gate": 1100., "inn":1380., "altar": 1710., "boss": 2350.}
const NAMES := {"cache":"遗落的行囊","cart":"走私货车","gate":"无声岗哨","inn":"驿站","altar":"岔路祭坛","boss":"终点门楼"}
const KEY := "侧门铜钥匙"
const TIP := "情报·岗哨交班暗号"
const MANUAL := "职业骗子手册"
const GLOVE := "盗贼手套"
const VENOM := "寂宴印"
var progress := 0
var x := 70.0
var speaker := ""
var seated := {}
var obligations_paid := {}
var meal_stops := {}
var has_inn := false
var rested := false
const PRIDE := {"cart":50, "gate":75, "boss":25}
var patience := {}
var npc := ""
var tab := "meet"
var cached := false
var distracted := false
var invited := false
var angry := false
var closed := ""
var stock := [KEY, "磨刀石", "备用止血包"]

func limit() -> float:
	return [STOPS.gate + 35., STOPS.altar + 35., STOPS.boss + 35.][progress]

func accessible(stop: String) -> bool:
	match stop:
		"inn": return has_inn and progress >= 1 and not rested
		"cache": return not cached
		"cart": return closed.is_empty()
		"gate": return progress == 0
		"altar": return progress == 1
		"boss": return progress == 2
	return false

func nearby() -> String:
	for stop in STOPS:
		if accessible(stop) and absf(x - STOPS[stop]) <= 72.0: return stop
	return ""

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
	return stock.size() * (12 if speaker == "swindler" else 9)

func choices(game) -> Dictionary:
	var out := {}
	if game.stage == game.Stage.ROAD:
		var stop := nearby()
		if not stop.is_empty(): out["visit:" + stop] = NAMES[stop]
		for id in game.members:
			if id != speaker: out["speak:" + id] = "由%s出面" % game.members[id].name
		return out
	var person: Dictionary = game.members[speaker]
	out["road_leave"] = "离席，回到路上"
	if game.stage == game.Stage.GATE: out["gate_battle"] = "战斗 · 闯过岗哨"
	if game.stage == game.Stage.CART: out["cart_fight"] = "战斗"
	if refuses(): return out
	if game.selects_wager_player() and game.stage in [game.Stage.GATE,game.Stage.BOSS] and game.members.size() > 1 and tab != "talk":
		out["talk"] = "交流"
	match game.stage:
		game.Stage.GATE:
			if game.Characters.BELL in person.items: out["ring_bell"] = "把铜铃抛到门楼另一侧，引开守卫"
			if TIP in person.items or KEY in person.items:
				out["side_gate"] = "递上交班暗号" if TIP in person.items else "用铜钥匙开侧门"
		game.Stage.BOSS:
			if speaker != "patient" and person.pride >= 80: out["intimidate"] = "交流 · 你自己来拿"
		game.Stage.CART:
			if not game.origin_id.is_empty(): out["cart_wager"] = "赌博 · 赢一项回报"
			if tab != "talk" and speaker != "patient": out["talk"] = "交流（支付 3 生命）" if game.Curses.has(person,"色欲") else "交流"
			if tab != "trade": out["trade"] = "交易（支付 3 生命，货物免金币）" if game.Curses.has(person,"色欲") else "交易"
			if tab == "trade":
				if speaker == "sheriff" and "警徽" in person.items: out["badge"] = "把警徽放在货箱上"
				if stock.size() >= 2 and (game.Curses.has(person,"色欲") or game.coins >= price(game)):
					out["buy"] = "以已支付的生命取货" if game.Curses.has(person,"色欲") else "整箱买下（%d 金币）" % price(game)
			if tab == "talk" and speaker != "patient":
				if not distracted: out["map"] = "请他展开送货地图"
				if TIP not in person.items: out["tip"] = "问岗哨几时交班"
				if not invited: out["meal"] = "聊聊路上的晚饭"
				if not angry: out["taunt"] = "当面嘲讽他的胆量"
				if speaker != "judge" and GLOVE in person.items and KEY in stock: out["lift"] = "戴盗贼手套，取桌角的钥匙"
				if speaker != "judge" and MANUAL in person.items: out["bluff"] = "翻开职业骗子手册，冒充收货人"
				if invited and VENOM in person.items: out["curse"] = "使用寂宴印，在宴杯中下毒"
	if game.selects_wager_player() and tab not in ["talk","trade"]: return out
	for id in game.members:
		if id == speaker: continue
		var left: int = patience[npc] - 1
		var warning := "将收桌" if left == 0 else "剩 %d 耐心" % left
		out["speak:" + id] = "换%s出面（%s）" % [game.members[id].name, warning]
	return out

func act(action: String, game) -> void:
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
		if stop in ["cart", "gate", "boss"]:
			npc = stop
			if game.selects_wager_player(): tab = "meet"
			if not patience.has(stop): patience[stop] = initial_patience(game,stop)
			if game.members.has(seated.get(stop, "")): speaker = seated[stop]
			seated[stop] = speaker
		match stop:
			"inn":
				rested = true
				game.receive(speaker,["干粮"])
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
			"cart":
				tab = "meet"
				game.stage = game.Stage.CART
			"gate": game.stage = game.Stage.GATE
			"altar": game.stage = game.Stage.ALTAR
			"boss": game.stage = game.Stage.BOSS
		return
	match action:
		"ring_bell":
			bag.erase(game.Characters.BELL)
			game.events.append("铃声把守卫引到门后，队伍趁机通过。")
			game.stage = game.Stage.ALTAR
		"side_gate":
			game.events.append("守卫让开侧门，你穿过了岗哨。")
			game.stage = game.Stage.ALTAR
		"intimidate": game.finish("守门人听见%s的声音，主动让出了大门。" % game.members[speaker].name)
		"road_leave": game.stage = game.Stage.ROAD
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
				bag.append(KEY)
				game.events.append("钥匙滑入掌心，地图还没有合上。")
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
	collect(game, speaker)
	closed = result
	game.events.append(result + "。")
	game.stage = game.Stage.ROAD
