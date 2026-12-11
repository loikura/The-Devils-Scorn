extends RefCounted
## One seeded run. The UI submits only actions returned by options().
enum Stage { GATE, ALTAR, BOSS, SELECT_FIGHTER, SUCCESSION, END, TABLE, BATTLE, WAYPOINT, ROAD, CART, ORIGIN, SPOILS, PURCHASE }
const Curses = preload("res://core/curses.gd")
var buyer := ""
var vendor := ""
var after_purchase := Stage.ROAD
const Characters = preload("res://core/characters.gd")
var origin_id := ""
var spared := false
var prize_actor := ""
const Road = preload("res://core/road.gd")
var road: Road
var wager_actor := ""

const Waypoint = preload("res://core/waypoint.gd")
var waypoint: Waypoint

const Battle = preload("res://core/battle.gd")
var battle: Battle

const Table = preload("res://core/wager_table.gd")
var table: Table
var wager_source: int
var wager_target := ""
var wager_difficulty := 1
var coins := 100

const Items = preload("res://core/table_items.gd")
const Encounters = preload("res://core/encounters.gd")
const DEFINITIONS := {
	Stage.GATE: Encounters.GATE,
	Stage.ALTAR: Encounters.ALTAR,
	Stage.BOSS: Encounters.BOSS,
}
const REPLAY_VERSION := 9
# Interim tuning for the existing death/loot prototype until a damage rule is chosen.
const ITEM_BREAK_PERCENT := 30

const ROSTER := {
	"scavenger": {"name":"拾荒者", "fear":15, "luck":70, "pride":15, "skills":["sign"], "items":["纸","笔"]},
	"sheriff": {"name":"警长", "fear":10, "luck":40, "pride":90, "skills":[], "items":["警徽"]},
	"thief": {"name":"扒手", "fear":60, "luck":55, "pride":30, "theft":80, "skills":[], "items":["旧钥匙"]}
}
var members: Dictionary
var leader := "scavenger"
var stage := Stage.GATE
var dice_gift: bool:
	get: return members.has(leader) and Items.DIE in members[leader].items
var fatal_wager: bool:
	get: return members.has(leader) and members[leader].get("fatal_pact", false)
var challenger := ""
var refused: Array = []
var salvage: Array = []
var resume_stage := Stage.ALTAR
var events: Array[String] = []
var ending := ""
var rng := RandomNumberGenerator.new()

var initial_seed: int
var rules_version := REPLAY_VERSION
var history: Array[String] = []

func replay_record() -> Dictionary:
	var record := {"version": rules_version, "seed": initial_seed, "actions": history.duplicate()}
	if road: record["road_x"] = road.x
	return record

func _init(run_seed: int = 1) -> void:
	initial_seed = run_seed
	rng.seed = run_seed
	members = ROSTER.duplicate(true)
	for person in members.values():
		person.max_hp = 28
		person.hp = person.max_hp

func meets_requirement(requirement: String) -> bool:
	var actor: String = road.speaker if road and stage in [Stage.GATE,Stage.BOSS] else leader
	match requirement:
		"": return true
		"sign": return "sign" in members[actor].skills if road else has_skill("sign")
		"writing_tools": return members[actor].items.has("纸") and members[actor].items.has("笔")
		"high_pride": return members[leader].pride >= 80
		"gift": return Items.DIE in members[actor].items
		"contract":
			if selects_wager_player() and stage == Stage.BOSS:
				return has_wager_candidate("demon",stage)
			return members[actor].get("fatal_pact", false)
	return false

func can_choose(action: String) -> bool:
	if action == "deceive_devil": return stage == Stage.ALTAR and leader == "swindler" and not remaining_gifts().is_empty()
	if action == "pick_origin": return rules_version >= 8 and history.is_empty() and stage == Stage.GATE
	if stage == Stage.ORIGIN: return action.begins_with("origin:") and Characters.ORIGINS.has(action.trim_prefix("origin:"))
	if action.begins_with("wear:") or action.begins_with("remove:"):
		var args := action.split(":")
		return can_equip() and args.size() >= 3 and action in Characters.equipment_actions(members,args[1])
	if stage == Stage.PURCHASE: return purchase_options().has(action)
	if stage == Stage.SPOILS: return prize_options().has(action)
	if action == "start_road":
		return rules_version >= 7 and stage == Stage.GATE and history.is_empty()
	if road and stage in [Stage.CART, Stage.ROAD, Stage.GATE, Stage.BOSS]:
		if road.choices(self).has(action): return true
		if road.refuses(): return stage == Stage.BOSS and action == "battle"
		if stage in [Stage.CART, Stage.ROAD] or action == "scorn": return false
	match stage:
		Stage.WAYPOINT: return waypoint.options().has(action)
		Stage.BATTLE: return battle.options().has(action)
		Stage.TABLE:
			return table.can_choose(action)
		Stage.SELECT_FIGHTER:
			return members.has(action) and not refused.has(action) and (not selects_wager_player() or eligible_for_wager(action,wager_target,wager_source))
		Stage.SUCCESSION:
			return members.has(action)
		Stage.END:
			return false
	var definition: Dictionary = DEFINITIONS[stage]
	if stage == Stage.ALTAR and action.begins_with("envy:"):
		return rules_version >= 5 and members.has(action.trim_prefix("envy:"))
	if not definition.has(action) or forbids(action):
		return false
	return meets_requirement(definition[action][1])

func forbids(action: String) -> bool:
	if origin_id.is_empty(): return false
	if selects_wager_player() and (action.begins_with("wager_") or action == "steal_hook"):
		return not has_wager_candidate(action,stage)
	var who: String = road.speaker if stage in [Stage.GATE,Stage.BOSS] else leader
	return who == "judge" and (action.begins_with("wager_") or action == "steal_hook")

func options() -> Dictionary:
	if stage == Stage.ORIGIN:
		var roles := {}
		for id in Characters.ORIGINS: roles["origin:" + id] = Characters.ORIGINS[id][0]
		return roles
	if stage == Stage.PURCHASE: return purchase_options()
	if stage == Stage.SPOILS: return prize_options()
	if stage == Stage.WAYPOINT:
		return waypoint.options()
	if stage == Stage.BATTLE:
		return battle.options()
	if stage == Stage.TABLE:
		return table.options()
	var actions := {}
	if DEFINITIONS.has(stage):
		var definition: Dictionary = DEFINITIONS[stage]
		for id in definition:
			if not forbids(id) and meets_requirement(definition[id][1]):
				actions[id] = definition[id][0]
		if stage == Stage.ALTAR and leader == "swindler" and not remaining_gifts().is_empty(): actions["deceive_devil"] = "骗取一件恶魔礼物（失败将被献祭）"
		if stage == Stage.ALTAR and rules_version >= 5:
			for id in members:
				actions["envy:" + id] = ("让%s试签嫉妒契约（免受队友伤害，前往终点）" if origin_id.is_empty() else "让%s签下嫉妒（免友伤，自己更易误伤队友）") % members[id].name
		if road and stage in [Stage.GATE,Stage.BOSS]:
			if road.refuses():
				actions.clear()
				if stage == Stage.BOSS: actions["battle"] = Encounters.BOSS.battle[0]
			actions.erase("scorn")
			actions.merge(road.choices(self))
		return actions
	if road and stage in [Stage.ROAD, Stage.CART]: return road.choices(self)
	match stage:
		Stage.SELECT_FIGHTER:
			if can_choose(leader):
				actions[leader] = "%s亲自上桌" % members[leader].name if selects_wager_player() else "主角亲自出战"
			for id in members:
				if id != leader and can_choose(id):
					var caption := "请%s上桌（%s%% 可能拒绝）" if selects_wager_player() else "请%s出战（%s%% 可能拒绝）"
					actions[id] = caption % [members[id].name, members[id].fear]
		Stage.SUCCESSION:
			for id in members:
				actions[id] = "指定%s接任" % members[id].name
	return actions

func has_skill(skill: String) -> bool:
	for id in members:
		if members[id].skills.has(skill):
			return true
	return false

func choose(action: String) -> bool:
	var accepted := _choose(action)
	if accepted and road:
		if not origin_id.is_empty():
			if action.begins_with("visit:"):
				start_purchases(action.trim_prefix("visit:"))
			elif action in ["paradise","notary"]: start_purchases(action)
			elif stage == Stage.PURCHASE: next_purchase()
		if not members.has(road.speaker): road.speaker = leader
		if (stage == Stage.ALTAR and road.progress == 0) or (stage == Stage.BOSS and road.progress == 1):
			road.progress += 1
			stage = Stage.ROAD
	return accepted

func _choose(action: String) -> bool:
	if action == "pick_origin" or stage == Stage.ORIGIN:
		if not can_choose(action): return false
		history.append(action)
		if action == "pick_origin":
			members.clear()
			leader = ""
			stage = Stage.ORIGIN
		else:
			origin_id = action.trim_prefix("origin:")
			leader = origin_id
			members[leader] = Characters.make(leader,rng)
			road = Road.new()
			road.has_inn = true
			road.stock.append("干粮")
			road.speaker = leader
			stage = Stage.ROAD
		return true
	if action.begins_with("wear:") or action.begins_with("remove:"):
		if not can_equip() or not Characters.equip(action,members): return false
		if battle:
			var changed_id: String = action.split(":")[1]
			battle.weapons[changed_id] = Characters.weapon(members[changed_id])
		history.append(action)
		return true
	if stage == Stage.PURCHASE:
		if not can_choose(action): return false
		history.append(action)
		var goods := vendor_stock().duplicate() if action == "purchase_all" else [action.trim_prefix("purchase:")]
		if Curses.has(members[buyer],"色欲"):
			members[buyer].hp -= Curses.BLOOD_PRICE
		else: coins -= goods.size() * purchase_cost()
		receive(buyer,goods)
		if vendor == "cart":
			for item in goods: road.stock.erase(item)
		road.obligations_paid[vendor + ":" + buyer] = true
		return true
	if stage == Stage.SPOILS:
		if not can_choose(action): return false
		history.append(action)
		take_prize(action)
		return true
	if action == "start_road":
		if not can_choose(action): return false
		road = Road.new()
		road.speaker = leader
		members.thief.items.append(Road.GLOVE)
		history.append(action)
		stage = Stage.ROAD
		return true
	if road and stage in [Stage.ROAD,Stage.CART,Stage.GATE,Stage.BOSS] and road.choices(self).has(action):
		history.append(action)
		if action in ["intimidate","side_gate"] and (action == "intimidate" or Road.TIP in members[road.speaker].items) and not pay_blood(road.speaker): return true
		road.act(action, self)
		return true
	if stage == Stage.WAYPOINT:
		if not waypoint.choose(action, self): return false
		history.append(action)
		if waypoint.phase == Waypoint.Phase.DONE:
			waypoint = null
			stage = Stage.BOSS
		return true
	if stage == Stage.BATTLE:
		if not battle.choose(action): return false
		history.append(action)
		if battle.phase == Battle.Phase.DONE:
			settle_battle()
		return true
	if stage == Stage.TABLE:
		if not table.choose(action):
			return false
		history.append(action)
		if table.phase == Table.Phase.DONE:
			settle_wager()
		return true
	if not can_choose(action):
		return false
	history.append(action)
	if road and action in ["sign","write"] and not pay_blood(road.speaker): return true
	if action == "deceive_devil":
		var person: Dictionary = members[leader]
		var times: int = person.get("cons",0)
		person.cons = times+1
		if times > 0 and rng.randi_range(1,100) <= mini(95,times*30):
			lose_member(leader,Stage.ALTAR)
		else:
			var gifts := remaining_gifts()
			var gift: String = gifts[rng.randi_range(0,gifts.size()-1)]
			give_gift(leader,gift)
			events.append("你骗到了%s，没有签约。" % gift)
		return true
	if stage == Stage.ALTAR and action.begins_with("envy:"):
		var signer: Dictionary = members[action.trim_prefix("envy:")]
		if origin_id.is_empty(): signer["envy_pact"] = true
		else: Curses.bind(self,action.trim_prefix("envy:"),"嫉妒")
		events.append("%s签下嫉妒契约，免受队友伤害。" % signer.name)
		stage = Stage.BOSS
		return true
	if action in ["paradise", "notary"]:
		waypoint = Waypoint.new(action == "notary", rng, members[leader].items, 20 if leader == "pacifist" else 40, not origin_id.is_empty())
		stage = Stage.WAYPOINT
		return true
	if action == "battle":
		start_battle(false)
		return true
	if action == "steal_hook":
		enter_wager(action, 3, road.speaker if road else leader)
		return true
	if action.begins_with("wager_") or action == "demon":
		var difficulty := 2 if action == "demon" else int(action.trim_prefix("wager_"))
		enter_wager(action, difficulty, road.speaker if road and stage in [Stage.GATE, Stage.BOSS] else leader)
		return true
	match stage:
		Stage.GATE:
			if action == "fight":
				request_fighter("gate")
			elif action == "rubble":
				for person in members.values(): person.hp = maxi(1, person.hp - 4)
				coins += 12
				stage = Stage.ALTAR
				events.append("碎石划伤了队员。你拾起 12 金币，绕过岗哨。")
			else:
				if action == "write":
					if not origin_id.is_empty(): road.spend_patience(self)
					members[road.speaker if road else leader].items.erase("纸")
				events.append("守卫盖上了无声的印章。你直接通过岗哨。")
				stage = Stage.ALTAR
		Stage.ALTAR, Stage.BOSS:
			match action:
				"fight": request_fighter("boss")
				"scorn": finish("胆小鬼听完第一句就跑了。你靠讥讽通关。")
				"roll": finish("骰子停在六点。胆小鬼认输了。")
				"sign_pact":
					members[leader]["fatal_pact"] = true
					give_gift(leader, Items.DIE)
					events.append("你签下了赌输即死的条款，拿到恒六骰子。")
					stage = Stage.BOSS
				"take_glass", "take_left_hand", "take_future":
					var gift: String = {"take_glass": Items.GLASS, "take_left_hand": Items.LEFT_HAND, "take_future": Items.FUTURE}[action]
					give_gift(leader, gift)
					events.append("%s与你绑定。每场赌局可用一次。" % gift)
					stage = Stage.BOSS
				"leave": stage = Stage.BOSS
		Stage.SELECT_FIGHTER:
			choose_wager_player(action)
		Stage.SUCCESSION:
			leader = action
			if resume_stage == Stage.SPOILS: prize_actor = leader
			receive(leader,salvage)
			salvage.clear()
			events.append("%s接过了队伍和遗物。" % members[leader].name)
			stage = resume_stage
	return true

func remaining_gifts() -> Array:
	var left := []
	for item in Items.GIFTS:
		if not Items.owns(members[leader].items,item): left.append(item)
	return left

func give_gift(id: String, item: String) -> void:
	if item == "沙漏": item = Items.GLASS
	if item in Items.GIFTS and not Items.owns(members[id].items, item):
		members[id].items.append(item)

func can_equip() -> bool:
	return not origin_id.is_empty() and (stage in [Stage.ROAD,Stage.GATE,Stage.CART,Stage.ALTAR,Stage.BOSS] or (stage == Stage.BATTLE and battle.phase == Battle.Phase.SETUP))

func receive(id: String, things: Array) -> void:
	members[id].items.append_array(things)
	Characters.learn(members[id])

func vendor_stock() -> Array:
	return road.stock if vendor == "cart" and not road.stock.is_empty() else ["干粮","备用止血包"]

func purchase_cost() -> int:
	return 9 if vendor == "cart" else 5

func purchase_options() -> Dictionary:
	var out := {}
	var goods := vendor_stock()
	for item in goods:
		var cost := purchase_cost()
		if Curses.has(members[buyer],"色欲"):
			if members[buyer].hp > Curses.BLOOD_PRICE: out["purchase:" + item] = "以 %d 生命购买%s" % [Curses.BLOOD_PRICE,item]
		elif cost <= coins: out["purchase:" + item] = "购买%s（%d 金币）" % [item,cost]
	if goods.size() > 1 and not out.is_empty():
		var total := goods.size()*purchase_cost()
		if Curses.has(members[buyer],"色欲"): out.purchase_all = "以 %d 生命买下全部 %d 件" % [Curses.BLOOD_PRICE,goods.size()]
		elif coins >= total: out.purchase_all = "买下全部 %d 件（%d 金币）" % [goods.size(),total]
	return out

func start_purchases(npc_id: String) -> void:
	vendor = npc_id
	after_purchase = stage
	next_purchase()

func next_purchase() -> void:
	for id in members.keys():
		var person: Dictionary = members[id]
		var arrival: String = vendor + ":" + id
		if Curses.has(person,"暴食") and not road.meal_stops.has(arrival):
			road.meal_stops[arrival] = true
			person.meal_due -= 1
			if person.meal_due == 0:
				if "干粮" in person.items:
					person.items.erase("干粮")
					person.meal_due = Curses.MEAL_INTERVAL
					events.append("%s吃掉口粮，仅抵消饥饿。" % person.name)
				else:
					events.append("%s缺粮饿死。" % person.name)
					stage = Stage.PURCHASE
					lose_member(id,Stage.PURCHASE)
					if stage != Stage.PURCHASE: return
					continue
		if vendor not in ["cart","gate","boss","notary","paradise","inn"]: continue
		if not Curses.has(person,"贪婪") or road.obligations_paid.has(arrival): continue
		buyer = id
		stage = Stage.PURCHASE
		if not purchase_options().is_empty(): return
		events.append("%s买不起货物，贪婪收走了性命。" % members[id].name)
		lose_member(id,Stage.PURCHASE)
		if stage != Stage.PURCHASE: return
	buyer = ""
	stage = after_purchase
	if vendor in ["gate","boss"] or (vendor == "cart" and road.angry): demand_battle(vendor)

func demand_battle(place: String) -> void:
	for person in members.values():
		if Curses.has(person,"傲慢"):
			events.append("对手发出战斗邀请，%s的傲慢迫使队伍应战。" % person.name)
			start_battle(false)
			battle.cart_fight = place == "cart"
			battle.gate_fight = place == "gate"
			battle.enraged = road.angry
			return

func pay_blood(id: String) -> bool:
	var person: Dictionary = members[id]
	if not Curses.has(person,"色欲"): return true
	if person.hp <= Curses.BLOOD_PRICE:
		events.append("%s无法支付色欲的生命代价。" % person.name)
		lose_member(id,Stage.ROAD)
		return false
	person.hp -= Curses.BLOOD_PRICE
	events.append("%s付出 %d 生命。" % [person.name,Curses.BLOOD_PRICE])
	return true

func prize_options() -> Dictionary:
	var out := {}
	if spared:
		out["finish_foe"] = "杀死走私犯，取走全部余货"
		out["spare_foe"] = "放他一条生路，索取一项回报"
		return out
	for item in road.stock: out["prize:" + item] = "选取一件：" + item
	if Road.TIP not in members[prize_actor].items: out["prize_tip"] = "索取岗哨交班暗号"
	if leader != "patient" and members.size() < 3 and not members.has("smuggler"): out["prize_recruit"] = "邀请走私犯入队"
	out["prize_leave"] = "不取回报，离开"
	return out

func take_prize(action: String) -> void:
	if action == "spare_foe":
		spared = false
		return
	if action == "finish_foe": road.collect(self,prize_actor)
	elif action == "prize_tip": receive(prize_actor,[Road.TIP])
	elif action == "prize_recruit": members.smuggler = Characters.make("smuggler",rng)
	elif action.begins_with("prize:"):
		var item := action.trim_prefix("prize:")
		road.stock.erase(item)
		receive(prize_actor,[item])
	road.closed = "货车遭遇结束"
	spared = false
	stage = Stage.ROAD

func selects_wager_player() -> bool:
	return rules_version >= 9 and not origin_id.is_empty()

func eligible_for_wager(id: String, target: String, source: int) -> bool:
	if target == "demon" and source == Stage.BOSS: return members[id].get("fatal_pact",false)
	return id != "judge" or (not target.begins_with("wager_") and target != "steal_hook")

func has_wager_candidate(target: String, source: int) -> bool:
	for id in members:
		if eligible_for_wager(id,target,source): return true
	return false

func enter_wager(target: String, difficulty: int, previous_actor: String) -> void:
	if not selects_wager_player():
		start_table(target,difficulty,previous_actor)
		return
	wager_source = stage
	wager_target = target
	wager_difficulty = difficulty
	wager_actor = ""
	challenger = ""
	refused.clear()
	stage = Stage.SELECT_FIGHTER

func choose_wager_player(id: String) -> void:
	if id != leader and rng.randi_range(0,99) < int(members[id].fear):
		refused.append(id)
		events.append(("%s拒绝上桌。" if selects_wager_player() else "%s拒绝出战。") % members[id].name)
		for other in members:
			if other != leader and can_choose(other): return
		if not can_choose(leader):
			stage = wager_source
			events.append("无人愿意且有资格入座，赌局没有开始。")
			return
		id = leader
	if not selects_wager_player():
		start_duel(id)
		return
	if wager_target == "duel": challenger = id
	start_table(wager_target,wager_difficulty,id,wager_source)
	events.append("%s入座，赌上通行权与性命。" % members[id].name if wager_target == "duel" else "%s入座，开始赌局。" % members[id].name)

func start_table(target: String, difficulty: int, actor: String, source := -1) -> void:
	wager_actor = actor
	wager_source = stage if source < 0 else source
	wager_target = target
	var rival := {"luck": 50, "fraud": difficulty * 20, "hidden_tray": difficulty == 3}
	table = Table.new(rng, difficulty, members[actor], rival)
	stage = Stage.TABLE

func wager_is_fatal() -> bool:
	var actor := wager_actor if wager_actor != "" else leader
	return members.has(actor) and members[actor].get("fatal_pact", false)

func settle_wager() -> void:
	if not table.note.is_empty():
		events.append(table.note)
	if table.won: pride_reward(wager_actor)
	if not table.won and (wager_target == "demon" or wager_is_fatal()):
		finish("恶魔收走全队灵魂。" if wager_target == "demon" else "赌局落败，契约生效。")
	elif table.won and wager_target == "demon":
		give_gift(wager_actor, Items.DIE)
		members[wager_actor].erase("fatal_pact")
		if members[wager_actor].has("burdens"):
			members[wager_actor].burdens.erase("致命赌约")
		events.append("恶魔交出礼物，烧掉了你的赌约。")
		stage = Stage.BOSS
	elif wager_target == "cart_prize":
		if table.won:
			prize_actor = wager_actor
			spared = false
			stage = Stage.SPOILS
		else:
			pay_theft_penalty()
			stage = Stage.ROAD
	elif wager_target in ["cart_key", "cart_bluff"]:
		if not table.won:
			pay_theft_penalty()
			road.angry = true
			stage = Stage.ROAD
		elif wager_target == "cart_key":
			road.stock.erase(Road.KEY)
			members[wager_actor].items.append(Road.KEY)
			stage = Stage.ROAD
		else:
			road.close_cart(self, "走私犯信了你的说辞，交出整箱货")
	elif wager_target == "duel":
		var destination := Stage.ALTAR if opponent == "gate" else Stage.BOSS
		if not table.won:
			lose_member(challenger, destination)
		elif opponent == "boss":
			finish("你赢下牌战，穿过终点。")
		else:
			stage = destination
	elif wager_target == "steal_hook":
		if not table.won:
			pay_theft_penalty()
		events.append("夺得钩爪，首领改用备用刀。" if table.won else "偷钩失手，首领持钩应战。")
		start_battle(table.won)
	else:
		if table.won:
			members[wager_actor].items.append(["岗哨印记", "精英印记", "首领印记"][table.goal - 1])
			events.append("偷取印记成功。")
		else:
			pay_theft_penalty()
		if wager_source == Stage.BOSS:
			finish("偷得首领印记，通关。" if table.won else "偷窃失败，失去通关资格。")
		else:
			stage = Stage.ALTAR if wager_source == Stage.GATE else Stage.BOSS
	table = null

func pride_reward(id: String) -> void:
	if not members.has(id) or not Curses.has(members[id],"傲慢"): return
	for i in 2: receive(id,[Characters.RANDOM_POOL[rng.randi_range(0,Characters.RANDOM_POOL.size()-1)]])
	events.append("傲慢使%s额外获得了两件道具。" % members[id].name)

func pay_theft_penalty() -> void:
	var person: Dictionary = members[wager_actor if members.has(wager_actor) else leader]
	var paid := mini(coins, Table.charge(25, table.penalty_percent))
	var delta := Table.charge(5, table.penalty_percent)
	var fear_gain := 0 if person.get("origin","") == "patient" else mini(100 - int(person.fear), delta)
	var pride_loss := mini(int(person.pride), delta)
	coins -= paid
	person.fear += fear_gain
	person.pride -= pride_loss
	events.append("实付罚金 %d，怯懦 +%d，傲慢 −%d。" % [paid, fear_gain, pride_loss])

func start_battle(has_hook: bool) -> void:
	battle = Battle.new(members, leader, has_hook, rng)
	battle.rules_version = rules_version
	stage = Stage.BATTLE

func settle_battle() -> void:
	var outcome := battle.result
	var at_cart := battle.cart_fight
	var at_gate := battle.gate_fight
	var leader_fell := false
	salvage.clear()
	for id in battle.lines[0]:
		members[id].hp = battle.units[id].hp
		if battle.units[id].hp > 0: continue
		collect_loot(id)
		leader_fell = leader_fell or id == leader
	battle = null
	if outcome == "victory":
		for id in members: pride_reward(id)
	if outcome == "defeat":
		salvage.clear()
		finish("全队在路上阵亡。" if at_cart or at_gate else "全队在首领战中阵亡。")
		return
	if at_cart or at_gate:
		if outcome == "victory" and at_gate:
			road.progress = 1
		var next := Stage.ROAD
		if outcome == "victory" and at_cart and not origin_id.is_empty():
			spared = true
			prize_actor = leader
			next = Stage.SPOILS
		elif outcome == "victory" and at_cart:
			road.closed = "走私犯已被击败"
			salvage.append_array(road.stock)
			road.stock.clear()
		events.append("战斗结束，你重新踏上驿道。")
		if leader_fell:
			resume_stage = next
			stage = Stage.SUCCESSION
		else:
			receive(leader,salvage)
			salvage.clear()
			stage = next
		return
	ending = "战胜守门首领，通关。" if outcome == "victory" else "队伍撤离了终点。"
	if leader_fell:
		resume_stage = Stage.END
		stage = Stage.SUCCESSION
	else:
		receive(leader,salvage)
		salvage.clear()
		finish(ending)

var opponent := ""
func request_fighter(target: String) -> void:
	opponent = target
	if selects_wager_player():
		enter_wager("duel",3 if target == "boss" else 1,leader)
		return
	refused.clear()
	stage = Stage.SELECT_FIGHTER

func start_duel(id: String) -> void:
	challenger = id
	start_table("duel", 3 if opponent == "boss" else 1, id)
	events.append("%s入座，赌上通行权与性命。" % members[id].name)

func lose_member(id: String, destination: int) -> void:
	salvage.clear()
	collect_loot(id)
	if members.is_empty():
		finish("全队阵亡。")
	elif id == leader:
		resume_stage = destination
		stage = Stage.SUCCESSION
	else:
		receive(leader,salvage)
		salvage.clear()
		stage = destination

func collect_loot(id: String) -> void:
	var person: Dictionary = members[id]
	for item in person.items:
		if item in Items.GIFTS or item == "沙漏":
			events.append("%s随持有者消失。" % item)
			continue
		if rng.randi_range(0, 99) >= ITEM_BREAK_PERCENT:
			salvage.append(item)
		else:
			events.append("%s损坏了。" % item)
	members.erase(id)
	events.append("%s阵亡。" % person.name)

func finish(result: String) -> void:
	ending = result
	stage = Stage.END
