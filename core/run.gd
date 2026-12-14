extends RefCounted
## One seeded run. The UI submits only actions returned by options().
enum Stage { GATE, ALTAR, BOSS, SELECT_FIGHTER, SUCCESSION, END, TABLE, BATTLE, WAYPOINT, ROAD, CART, ORIGIN, SPOILS, PURCHASE, SHOP, VERDICT, LETTER, CREATURE, FORK, CHAPTER_CHOICE, CABINET, CHAPEL, YARD }
const Burial=preload("res://core/burial.gd")
var yard:Burial
const Chapel := preload("res://core/fourth_knock.gd")
var chapel: Chapel
const Curses = preload("res://core/curses.gd")
const Finale = preload("res://core/final_gate.gd")
const ForkMap = preload("res://core/fork_map.gd")
const RoadCreatures = preload("res://core/road_creatures.gd")
const Letter = preload("res://core/dead_letter.gd")
var attack_counts := {}
const Market = preload("res://core/market.gd")
var market := Market.new()
var pledge := ""
var initial_pledge := ""
var redeemable := false
var blood_lock := false
var killed := {}
const KILLABLE_ROAD := ["cart","dealer","gate","pawn"]
const BLOOD_THRESHOLD := 1
const BLOOD_FORCE_PERCENT := 40
var hostile := {}
var enemy_skills := {}
var mirror_verdict := false
var mirror_companions := []
var verdict_target := ""
var extra_stock := {"gate":["干粮","备用止血包"],"boss":["干粮","备用止血包"],"inn":["干粮"],"tavern":["干粮"],"notary":[],"paradise":[]}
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
const Chapters = preload("res://core/chapters.gd")
var chapters: Chapters
var undo_point := {}
const REPLAY_VERSION := 13
const STORY_VERSION := 19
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
	if initial_pledge != "": record["pledge"] = initial_pledge
	if road:
		record["road_x"] = road.x
		if chapters:
			var area = road.fork_map if stage == Stage.FORK else road
			record["depth"] = area.depth
			record["heading"] = area.heading
	if stage == Stage.FORK: record["fork_x"] = road.fork_map.x
	return record

func _init(run_seed: int = 1, inherited := "", story := false, version := 17) -> void:
	if story:
		rules_version = version
		chapters = Chapters.new(run_seed, version)
	initial_pledge = inherited
	pledge = inherited
	redeemable = inherited != ""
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

func modern_run() -> bool:
	return rules_version >= 10 and not origin_id.is_empty()

func has_finale() -> bool:
	return rules_version>=16 and chapters!=null and road!=null and road.finale!=""

func final_gate() -> Dictionary:
	if stage!=Stage.BOSS or not has_finale() or all_dead_before_gate(): return {}
	var scene := Finale.story(road.finale)
	if road.finale == Finale.BORROWER and members.values().any(func(p): return Chapel.CLUE in p.items):
		scene.line = "他认出了你袖中的请柬。「禾生等来的就是你？」\n" + str(scene.line)
	return scene

func kill_targets() -> Array:
	if yard:return yard.goals(self)
	if chapters and road:
		var targets := ["cart","gate","imp","toll"] + road.shops
		if road.finale == "": targets.append("bell_warden")
		if chapel: targets.append(Chapel.NPC)
		if road.visible_on_map("court"): targets.append_array(["court","defendant"])
		return targets
	if road and rules_version >= 12 and modern_run():
		return ["cart","gate","court","defendant"] + road.shops + (["imp","toll","bell_warden"] if road.creatures else [])
	return KILLABLE_ROAD + ["court","defendant"] if road and road.mail_case else KILLABLE_ROAD

func all_dead_before_gate() -> bool:
	return (chapters == null or chapters.prior_all_killed) and kill_targets().all(func(id): return killed.has(id))

func record_kill(id: String) -> void:
	if not modern_run() or killed.has(id): return
	killed[id] = true
	if killed.size() + (chapters.prior_kills if chapters else 0) == BLOOD_THRESHOLD+1: events.append("队伍染上嗜血成性。遇人时可能只能动武。")

func forced_fight() -> String:
	if not modern_run() or not blood_lock: return ""
	if stage == Stage.LETTER and road.mail_case.site == "court": return "trial_battle"
	if stage == Stage.CREATURE: return "creature_fight"
	return str({Stage.CART:"cart_fight",Stage.GATE:"gate_battle",Stage.SHOP:"shop_fight",Stage.BOSS:"battle"}.get(stage,""))

func verdict_options() -> Dictionary:
	if yard and yard.attack_id!="":return yard.verdict()
	if verdict_target == Chapel.NPC:
		return {"execute":"处决守夜人","mercy":"放他走"}
	if verdict_target == "imp":
		var bag: Array = road.creatures.lots.imp
		return {"mercy":"拿走%s，让它回去" % bag.front() if not bag.is_empty() else "让空手的小鬼回去","execute":"杀死小鬼，取走全部余物"}
	if verdict_target == "defendant":
		return {"execute":"杀死被告","mercy":"释放被告"}
	if verdict_target in ["court","boss","bell_warden"]:
		return {"execute":"杀死首领，取走 2～3 件战利品（可能有专属）","mercy":"放过首领，只取一件专属道具"}
	return {"execute":"主动杀死对方，取走余货","mercy":"留他一命，离开"}

func resolve_verdict(action: String) -> void:
	if yard and yard.attack_id!="":
		yard.resolve(self,action)
		return
	var place := verdict_target
	if road.creatures: road.creatures.resolve(place,false)
	if place == Chapel.NPC:
		if yard:receive(leader,["守夜人的钥匙"])
		chapel.settle_verdict(self,action)
		return
	if action == "execute":
		record_kill(place)
		if place == "boss" and mirror_verdict:
			for id in mirror_companions: record_kill("mirror:"+id)
	if place in ["imp","toll"]:
		var bag: Array = road.creatures.lots[place]
		if action == "execute":
			receive(leader,bag)
			events.append("取走余物："+"、".join(bag) if not bag.is_empty() else "它身上已经没有东西。")
			bag.clear()
		elif place == "imp" and not bag.is_empty():
			var item: String = bag.pop_front()
			receive(leader,[item])
			events.append("无心小鬼递来%s，还有 %d 件。" % [item,bag.size()])
		if place == "imp": road.creatures.imp_dead = action == "execute"
		blood_lock = false
		stage = Stage.ROAD
		return
	if place == "defendant":
		road.mail_case.court_closed = true
		blood_lock = false
		stage = Stage.ROAD
		return
	if place in ["court","boss","bell_warden"]:
		var exclusive := "止摆销" if place == "bell_warden" else Letter.SEAL if place == "court" else ("镜背银扣" if mirror_verdict else "守门人的门闩")
		var goods := [exclusive]
		if action == "execute":
			var count := rng.randi_range(2,3)
			if rng.randi_range(1,100) > 35: goods.clear()
			var other := ["锈迹斑斑的袖剑","愚者的盾牌","备用止血包","错印勘误章"]
			if rules_version >= 13 and goods.is_empty():
				var featured: String = ["锈迹斑斑的袖剑","愚者的盾牌","错印勘误章"][rng.randi_range(0,2)]
				goods.append(featured)
				other.erase(featured)
			while goods.size() < count: goods.append(other.pop_at(rng.randi_range(0,other.size()-1)))
		receive(leader,goods)
		events.append("获得："+"、".join(goods))
		if place == "bell_warden":
			blood_lock = false
			stage = Stage.ROAD
			return
		if place == "court":
			if road.mail_case.defendant_fled:
				road.mail_case.court_closed = true
				blood_lock = false
				stage = Stage.ROAD
				return
			verdict_target = "defendant"
			return
		if has_finale() and not mirror_verdict:
			finish(("你处决了%s，通关。" if action=="execute" else "你放过了%s，通关。") % road.finale)
		else:
			finish("一路全杀，击败并处决镜像队伍。" if mirror_verdict and action == "execute" else ("你饶过了镜中人，通关。" if mirror_verdict else "战胜守门首领，通关。"))
		return
	if yard and market.stocks.has(place) and (action=="mercy" or market.stocks[place].is_empty()):
		var gift:String=market.stocks[place].pop_front() if not market.stocks[place].is_empty() else "干粮"
		receive(leader,[gift])
		events.append("带走了"+gift+"。")
	elif action == "execute":
		var stock: Array = market.stocks[place] if market.stocks.has(place) else extra_stock[place]
		receive(leader,stock)
		stock.clear()
	if market.stocks.has(place): market.closed[place] = true
	blood_lock = false
	stage = Stage.ROAD

func flight_caption(place: String) -> String:
	var person: Dictionary = members[road.speaker]
	return "趁空隙逃过去（50%%，%s怯懦 +%d，失败开战）" % [person.name,road.creatures.fear_cost(person,place)]

func clear_passage(place: String) -> void:
	if road.creatures.must_defeat(place):
		road.set_point(road.site(place))
		blood_lock = false
		stage = Stage.ROAD
		events.append("你撤回路边。%s仍拦着去路。" % road.stop_name(place))
		return
	road.creatures.resolve(place,true)
	if place == "gate": road.progress = 1
	if place == "court": road.mail_case.court_closed = true
	if place in road.creatures.BLOCKERS: road.x = Road.STOPS[place]+30.
	blood_lock = false
	stage = Stage.ROAD

func can_choose(action: String) -> bool:
	if yard and stage==Stage.YARD:return yard.choices(self).has(action)
	if yard and stage==Stage.ROAD:
		if action.begins_with("yard:"):return yard.visible_sites().has(action.trim_prefix("yard:")) or (action=="yard:baby" and yard.dreaming and not yard.inside)
		if action.begins_with("visit:") and action.trim_prefix("visit:") not in chapter_stops():return false
		if yard.inside and action=="enter_chapel":return false
	if rules_version >= 18 and chapters and history.is_empty(): return action == "pick_origin"
	if stage == Stage.CHAPTER_CHOICE: return chapter_choices().has(action)
	if forced_fight() != "": return action == forced_fight()
	if stage == Stage.FORK and not (action.begins_with("wear:") or action.begins_with("remove:") or action.begins_with("revise:")): return road.fork_map.choices().has(action)
	if action == "back_fork": return stage == Stage.ALTAR and road != null and road.fork_map != null
	if stage == Stage.CREATURE: return road.creatures.choices(self).has(action)
	if stage == Stage.CABINET: return road.goods.choices(self).has(action)
	if stage == Stage.LETTER: return road.mail_case.choices(self).has(action)
	if stage == Stage.VERDICT: return verdict_options().has(action)
	if stage == Stage.ALTAR and road and road.fork_map and road.fork_map.nearby() == "fork_rest":
		return action == road.rare_branch and not road.rested
	if action in ["rest_inn","rest_tavern"]:
		return stage == Stage.ALTAR and road != null and action == road.rare_branch and not road.rested and (road.fork_map == null or road.fork_map.nearby() == "fork_rest")
	if action == "deceive_devil": return stage == Stage.ALTAR and leader == "swindler" and not remaining_gifts().is_empty()
	if action == "pick_origin": return rules_version >= 8 and history.is_empty() and stage == Stage.GATE
	if stage == Stage.ORIGIN: return action.begins_with("origin:") and Characters.ORIGINS.has(action.trim_prefix("origin:"))
	if action.begins_with("revise:") or action.begins_with("wear:") or action.begins_with("remove:"):
		var args := action.split(":")
		return can_equip() and args.size() >= 3 and action in Characters.equipment_actions(members,args[1])
	if action == "enter_chapel": return stage == Stage.ROAD and chapel != null and road.chapter == "预葬墓园"
	if stage == Stage.CHAPEL:
		if action.begins_with("see:"): return chapel.available(self,action.trim_prefix("see:"))
		return chapel.choices(self).has(action)
	if stage == Stage.SHOP: return market.choices(self).has(action)
	if stage == Stage.PURCHASE: return purchase_options().has(action)
	if stage == Stage.SPOILS: return prize_options().has(action)
	if action == "start_road":
		return rules_version >= 7 and stage == Stage.GATE and history.is_empty()
	if road and stage in [Stage.CART, Stage.ROAD, Stage.GATE, Stage.BOSS]:
		if road.choices(self).has(action): return true
		if stage == Stage.GATE and road.creatures and road.creatures.must_defeat("gate"): return false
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
	if stage==Stage.BOSS and action=="roll" and has_finale() and road.finale==Finale.PROGRAM: return true
	if rules_version >= 12 and modern_run() and stage == Stage.ALTAR and action in ["paradise","take_glass","take_left_hand","take_future"]:
		return action != road.rare_branch
	if origin_id.is_empty(): return false
	if selects_wager_player() and (action.begins_with("wager_") or action == "steal_hook"):
		return not has_wager_candidate(action,stage)
	var who: String = road.speaker if stage in [Stage.GATE,Stage.BOSS] else leader
	return who == "judge" and (action.begins_with("wager_") or action == "steal_hook")

func options() -> Dictionary:
	if yard and stage==Stage.YARD:return yard.choices(self)
	if yard and stage==Stage.ROAD:
		var ops:=road.choices(self)
		for id in ops.keys():
			if id.begins_with("visit:") and not can_choose(id):ops.erase(id)
		for id in yard.visible_sites():ops["yard:"+str(id)]=yard.names[id]
		if not yard.inside:ops.enter_chapel="守夜礼拜堂"
		return ops
	if rules_version >= 18 and chapters and history.is_empty(): return {"pick_origin":"选择职业"}
	if stage == Stage.CHAPTER_CHOICE: return chapter_choices()
	if forced_fight() != "":
		var caption := "迎战镜像队伍" if stage == Stage.BOSS and all_dead_before_gate() else "嗜血成性 · 战斗"
		return {forced_fight():caption}
	if stage == Stage.FORK: return road.fork_map.choices()
	if stage == Stage.GATE and road and road.creatures and road.creatures.must_defeat("gate"): return road.choices(self)
	if stage == Stage.CREATURE: return road.creatures.choices(self)
	if stage == Stage.CABINET: return road.goods.choices(self)
	if stage == Stage.LETTER: return road.mail_case.choices(self)
	if stage == Stage.VERDICT: return verdict_options()
	if stage == Stage.ALTAR and road and road.fork_map and road.fork_map.nearby() == "fork_rest":
		var out := {"back_fork":"回到岔路"}
		out[road.rare_branch] = "休整（全队回满）" if members.has("plague") else "休整（每人回复 %d 生命）" % Road.REST_HEAL
		return out
	if stage == Stage.ORIGIN:
		var roles := {}
		for id in Characters.ORIGINS: roles["origin:" + id] = Characters.ORIGINS[id][0]
		return roles
	if stage == Stage.CHAPEL: return chapel.choices(self)
	if stage == Stage.ROAD and chapel:
		var route := road.choices(self)
		route.enter_chapel = "守夜礼拜堂"
		return route
	if stage == Stage.SHOP: return market.choices(self)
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
		if stage == Stage.ALTAR and road and road.fork_map:
			actions["back_fork"] = "继续探索岔路"
		if stage == Stage.ALTAR and leader == "swindler" and not remaining_gifts().is_empty(): actions["deceive_devil"] = "骗取一件恶魔礼物（失败将被献祭）"
		if stage == Stage.ALTAR and road and road.rare_branch in ["rest_inn","rest_tavern"] and can_choose(road.rare_branch):
			var at_inn: bool = road.rare_branch == "rest_inn"
			var heal := "全队回满" if members.has("plague") else "全队各恢复 %d 生命" % Road.REST_HEAL
			actions[road.rare_branch] = ("沿岔路去驿站（%s，领取干粮和碑拓）" if at_inn else "沿岔路去酒馆（%s）") % heal
		if stage == Stage.ALTAR and rules_version >= 5:
			for id in members:
				actions["envy:" + id] = ("让%s试签嫉妒契约（免受队友伤害，前往终点）" if origin_id.is_empty() else "让%s签下嫉妒（免友伤，自己更易误伤队友）") % members[id].name
		if road and stage in [Stage.GATE,Stage.BOSS]:
			if road.refuses():
				actions.clear()
				if stage == Stage.BOSS: actions["battle"] = Encounters.BOSS.battle[0]
			actions.erase("scorn")
			actions.merge(road.choices(self))
			if stage==Stage.BOSS and has_finale():
				if actions.has("fight"): actions.fight = "向%s发起牌战（败者出战人阵亡）" % road.finale
				if actions.has("battle"): actions.battle = "整队迎战"+road.finale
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
	if action.begins_with("burn_ash:"):
		var owner := action.trim_prefix("burn_ash:")
		if not chapters or not members.has(owner) or not Chapters.ASH in members[owner].items: return false
		members[owner].items.erase(Chapters.ASH)
		history.append(action)
		undo_point.clear()
		events.append("悔笔化尽，上一步已经撤销。")
		return true
	var checkpoint := {}
	if chapters and road:
		var carriers := members.keys().filter(func(id): return Chapters.ASH in members[id].items)
		if not carriers.is_empty():
			var area = road.fork_map if stage == Stage.FORK else road
			checkpoint = {"count":history.size(),"owners":carriers,"x":road.x,"fork":road.fork_map.x,"in_fork":stage == Stage.FORK,"depth":area.depth,"heading":area.heading,"label":str(options().get(action,action))}
	var previous := stage
	var old_yard:=yard
	var bag_before:=yard.bag_snapshot(self) if yard and not yard.unlocked else {}
	var accepted := _choose(action)
	if accepted and chapters: undo_point = checkpoint
	if accepted and road:
		if not origin_id.is_empty():
			if road.fork_map and action in ["visit:altar","visit:fork_out"]: pass
			elif action == "visit:fork_shrine": start_purchases("altar")
			elif action == "visit:fork_rest": pass
			elif chapters and action in ["visit:watch","visit:ash","visit:cabinet"]: pass
			elif chapters and action == "visit:boss" and stage == Stage.FORK: pass
			elif action.begins_with("visit:"):
				var stop := action.trim_prefix("visit:")
				if road.creatures and road.creatures.must_defeat(stop):
					events.append("%s拦住去路。打赢后才能继续前进。" % road.stop_name(stop))
				elif road.creatures and stop in road.creatures.BLOCKERS:
					events.append({"gate":"守卫抬起手，指向无声的通行口。","toll":"差役拦住去路：「这一班的交接暗号？」","bell_warden":"收钟人拉紧钟绳：「末班钟还少一只铃。」","boss":"门楼里的身影扣上了最后一道闩。"}[stop])
				start_purchases(stop)
			elif action in ["paradise","notary"]: start_purchases(action)
			elif action in ["rest_inn","rest_tavern"]: start_purchases(action.trim_prefix("rest_"))
			elif stage == Stage.PURCHASE: next_purchase()
		if not members.has(road.speaker): road.speaker = leader
		if road.creatures and stage == Stage.ALTAR and road.progress == 0: road.creatures.resolve("gate",false)
		if (stage == Stage.ALTAR and road.progress == 0) or (stage == Stage.BOSS and road.progress == 1):
			road.progress += 1
			stage = Stage.ROAD
	if accepted and chapters and road:
		if stage == Stage.ROAD and road.progress == 1: road.progress = 2
		if stage == Stage.BOSS and previous in [Stage.ALTAR,Stage.WAYPOINT,Stage.SELECT_FIGHTER,Stage.TABLE] and road.npc != "boss":
			var fork_stop: String = road.fork_map.nearby()
			if fork_stop != "": road.fork_map.spent[fork_stop] = true
			stage = Stage.FORK
	if accepted and yard!=null and yard==old_yard:
		yard.check_gain(self,bag_before,action,previous)
	return accepted

## The pixel map owns world coordinates. Story gates, one-shot sites and
## replay actions still use the same validated stops as the walkable road.
func chapter_stops() -> Array:
	if road == null or stage not in [Stage.ROAD,Stage.FORK]: return []
	var area = road.fork_map if stage == Stage.FORK else road
	var stops := []
	if yard and stage==Stage.ROAD and yard.inside:return stops
	for stop in area.STOPS:
		if yard and stage==Stage.ROAD and stop not in ["cart","cabinet","watch","ash","pawn","dealer","grave","cache"]:continue
		if area.accessible(stop): stops.append(stop)
	return stops

func advance_at(stop: String) -> bool:
	if stop not in chapter_stops(): return false
	var area = road.fork_map if stage == Stage.FORK else road
	var before: Vector2 = area.world_point()
	area.set_point(area.site(stop))
	if choose("visit:"+stop): return true
	area.set_point(before)
	return false

func chapter_choices() -> Dictionary:
	var choices := {}
	for region in chapters.offered: choices["chapter:"+str(region)] = region
	var gain := 0 if leader == "patient" else mini(5,100-int(members[leader].fear))
	choices["return_chapter"] = "翻回上一章（队长怯懦 +%d）" % gain
	return choices

func begin_chapter(region: String) -> void:
	if road:
		chapters.prior_all_killed = all_dead_before_gate()
		chapters.prior_kills += killed.size()
		killed.clear()
		hostile.clear()
		enemy_skills.clear()
		extra_stock = {"gate":[],"boss":["干粮","备用止血包"],"inn":["干粮"],"tavern":["干粮"],"notary":[],"paradise":[]}
	chapters.visited.append(region)
	chapters.offered = chapters.names_for_next()
	var layout_seed := chapters.chapter_seed()
	market = Market.new()
	road = Road.new()
	road.chapter = region
	chapel = Chapel.new() if rules_version >= 17 and region == "预葬墓园" else null
	road.finale = Chapters.FINALS.get(region,"")
	road.market = market
	if rules_version >= 15:
		road.goods = Road.Goods.new(layout_seed,region if rules_version >= 16 else "")
		road.has_cabinet = chapters.visited.size() == 1 or posmod(layout_seed,4) == 0
		market.stocks.pawn.append(road.goods.offers[1])
		market.stocks.dealer.append(road.goods.offers[2])
	road.mail_case = Letter.new()
	road.roll_landmarks(layout_seed)
	# A ticket from the previous run always gets one chance to be redeemed.
	if rules_version >= 18 and chapters.visited.size() == 1 and redeemable and "pawn" not in road.shops:
		road.shops.append("pawn")
	road.creatures = RoadCreatures.new(layout_seed)
	if rules_version >= 18 and road.finale == "":
		road.creatures.chapter_guardian = Chapters.GUARDIANS[region]
	road.fork_map = ForkMap.new(road.rare_branch)
	road.fork_map.NAMES.fork_out = "章节岔路"
	extra_stock.gate = road.creatures.lots.gate
	road.stock.append("干粮")
	yard=Burial.new(layout_seed) if rules_version>=19 and region==Burial.REGION else null
	if yard:
		road.progress=2
		road.creatures.toll_clear=true
		road.creatures.bell_clear=true
		road.creatures.chapter_guardian=""
	road.speaker = leader
	stage = Stage.ROAD
	blood_lock = false
	events.append(chapters.heading())

func undo_as(owner: String):
	if not undo_point.get("owners",[]).has(owner) or not members.has(owner) or not Chapters.ASH in members[owner].items: return null
	var record := {"version":rules_version,"seed":initial_seed,"pledge":initial_pledge,"actions":history.slice(0,undo_point.count),"road_x":undo_point.x,"depth":undo_point.depth,"heading":undo_point.heading}
	if undo_point.in_fork: record.fork_x = undo_point.fork
	var result: Dictionary = load("res://core/replay.gd").restore(record)
	if not result.has("run") or not result.run.choose("burn_ash:"+owner): return null
	return result.run

func _choose(action: String) -> bool:
	if yard and (stage==Stage.YARD or (stage==Stage.ROAD and action.begins_with("yard:"))):
		if not can_choose(action):return false
		history.append(action)
		if stage==Stage.ROAD:yard.enter(self,action.trim_prefix("yard:"))
		else:yard.act(self,action)
		return true
	if yard and stage==Stage.ROAD and action.begins_with("visit:") and action.trim_prefix("visit:") not in chapter_stops():return false
	if stage == Stage.CHAPTER_CHOICE:
		if not can_choose(action): return false
		history.append(action)
		if action == "return_chapter":
			var captain: Dictionary = members[leader]
			var cost := 0 if leader == "patient" else mini(5,100-int(captain.fear))
			captain.fear += cost
			if not road.revisited: road.ash_available = (chapters.chapter_seed() % 2 == 0)
			road.revisited = true
			road.x = road.STOPS.boss-100.
			road.depth = 0.
			blood_lock = false
			stage = Stage.ROAD
			events.append("重返%s，%s怯懦 +%d。" % [road.chapter,captain.name,cost])
		else: begin_chapter(action.trim_prefix("chapter:"))
		return true
	if chapters and stage == Stage.ROAD and action == "visit:boss" and road.finale == "":
		if not can_choose(action): return false
		history.append(action)
		road.x = road.STOPS.boss
		road.depth = 0.
		road.watch_available = false
		road.fork_map.x = 45.
		road.fork_map.depth = 0.
		stage = Stage.FORK
		return true
	if forced_fight() != "" and action != forced_fight(): return false
	if stage == Stage.FORK and action.begins_with("visit:"):
		if not can_choose(action): return false
		history.append(action)
		var stop := action.trim_prefix("visit:")
		road.fork_map.x = road.fork_map.STOPS[stop]
		road.fork_map.depth = 0.
		stage = (Stage.CHAPTER_CHOICE if chapters else Stage.BOSS) if stop == "fork_out" else Stage.ALTAR
		return true
	if action == "back_fork":
		if not can_choose(action): return false
		history.append(action)
		stage = Stage.FORK
		return true
	if action == "slip_past":
		if not can_choose(action): return false
		history.append(action)
		var place: String = road.npc
		var gain: int = road.creatures.attempt(members[road.speaker],place)
		var escaped := rng.randi_range(0,1) == 0
		events.append("%s试图逃跑，怯懦 +%d。%s" % [members[road.speaker].name,gain,"已越过对方。" if escaped else "被截住，进入战斗。"])
		if escaped: clear_passage(place)
		else:
			start_battle(false)
			battle.gate_fight = place == "gate"
			battle.trial = place == "court"
			if place in ["toll","bell_warden"]: battle.creature = place
		return true
	if stage == Stage.CREATURE:
		if not can_choose(action): return false
		history.append(action)
		match action:
			"creature_fight":
				start_battle(false)
				battle.creature = road.npc
			"road_leave": road.act(action,self)
			"share_bread": Finale.share_bread(self)
			"feed_imp":
				var recipient := road.speaker
				members[recipient].items.erase(Road.Goods.LUNCHBOX)
				var contents: Array = road.creatures.lots.imp
				receive(recipient,contents)
				events.append("小鬼把口袋里的%s倒进你的手，抱着空饭盒听里面的咀嚼声。" % "、".join(contents))
				contents.clear()
				stage = Stage.ROAD
			"toll_password":
				road.creatures.resolve("toll",false)
				events.append("差役核对交班暗号，抬起票杆。")
				stage = Stage.ROAD
			"return_bell":
				members[road.speaker].items.erase(Characters.BELL)
				road.creatures.resolve("bell_warden",false)
				events.append("收钟人把失铃系回钟架，让出出口。")
				stage = Stage.ROAD
		return true
	if stage == Stage.CABINET:
		if not can_choose(action): return false
		history.append(action)
		road.goods.choose(self,action)
		return true
	if stage == Stage.LETTER:
		if not can_choose(action): return false
		history.append(action)
		road.mail_case.act(self,action)
		return true
	if stage == Stage.VERDICT:
		if not verdict_options().has(action): return false
		history.append(action)
		resolve_verdict(action)
		return true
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
			members[leader] = Characters.make(leader,rng,rules_version >= 10)
			if chapters:
				begin_chapter(chapters.names_for_next().front())
				return true
			road = Road.new()
			if rules_version >= 10: road.market = market
			if rules_version >= 11: road.mail_case = Letter.new()
			if rules_version >= 12: road.roll_landmarks(initial_seed)
			else: road.has_inn = true
			if rules_version >= 13:
				road.creatures = RoadCreatures.new(initial_seed)
				road.fork_map = ForkMap.new(road.rare_branch)
				extra_stock.gate = road.creatures.lots.gate
			road.stock.append("干粮")
			road.speaker = leader
			stage = Stage.ROAD
		return true
	if action.begins_with("revise:") or action.begins_with("wear:") or action.begins_with("remove:"):
		if not can_equip() or not Characters.equip(action,members): return false
		if battle:
			var changed_id: String = action.split(":")[1]
			battle.weapons[changed_id] = Characters.weapon(members[changed_id])
		history.append(action)
		return true
	if action == "enter_chapel" or stage == Stage.CHAPEL:
		if not can_choose(action): return false
		history.append(action)
		if action == "enter_chapel":
			blood_lock = false
			stage = Stage.CHAPEL
		else:
			chapel.act(self,action)
		return true
	if stage == Stage.SHOP:
		if not can_choose(action): return false
		history.append(action)
		market.act(self,action)
		return true
	if stage == Stage.PURCHASE:
		if not can_choose(action): return false
		history.append(action)
		var goods := vendor_stock().duplicate() if action == "purchase_all" else [action.trim_prefix("purchase:")]
		if Curses.has(members[buyer],"色欲"):
			members[buyer].hp -= Curses.BLOOD_PRICE
		else:
			for item in goods:
				if vendor in market.cash: market.pay(self,vendor,purchase_cost(item))
				else: coins -= purchase_cost(item)
		receive(buyer,goods)
		if vendor == "cart":
			for item in goods: road.stock.erase(item)
		elif rules_version >= 10:
			for item in goods: vendor_stock().erase(item)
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
		if rules_version >= 13 and road and battle.hit_by_party and not battle.contact.is_empty() and battle.contact != "imp":
			if not road.assaulted.has(battle.contact):
				road.assaulted[battle.contact] = true
				road.patience[battle.contact] = 0
				var target_name: String = yard.names[battle.contact] if battle.burial_actor else (road.stop_name(battle.contact) if rules_version >= 18 else Road.NAMES[battle.contact])
				events.append("%s挨了打，耐心归零。换人或回来也不会再开桌。" % target_name)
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
	if action in ["rest_inn","rest_tavern"]:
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
				"roll": finish("骰子停在六点。%s认输了。" % road.finale if has_finale() else "骰子停在六点。胆小鬼认输了。")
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
	return not origin_id.is_empty() and (stage in [Stage.ROAD,Stage.FORK,Stage.GATE,Stage.CART,Stage.ALTAR,Stage.BOSS] or (stage == Stage.CHAPEL and chapel.topic.is_empty()) or (stage == Stage.BATTLE and battle.phase == Battle.Phase.SETUP))

func receive(id: String, things: Array) -> void:
	members[id].items.append_array(things)
	Characters.learn(members[id])

func vendor_stock() -> Array:
	if rules_version >= 10:
		if vendor == "cart": return road.stock
		return market.stocks.get(vendor,extra_stock.get(vendor,[]))
	return road.stock if vendor == "cart" and not road.stock.is_empty() else ["干粮","备用止血包"]

func purchase_cost(item := "") -> int:
	if vendor in market.cash: return market.price(vendor,item)
	return 9 if vendor == "cart" else 5

func purchase_options() -> Dictionary:
	var out := {}
	var goods := vendor_stock()
	for item in goods:
		var cost := purchase_cost(item)
		if Curses.has(members[buyer],"色欲"):
			if members[buyer].hp > Curses.BLOOD_PRICE: out["purchase:" + item] = "以 %d 生命购买%s" % [Curses.BLOOD_PRICE,item]
		elif cost <= coins: out["purchase:" + item] = "购买%s（%d 金币）" % [item,cost]
	if goods.size() > 1 and not out.is_empty():
		var total := 0
		for item in goods: total += purchase_cost(item)
		if Curses.has(members[buyer],"色欲"): out.purchase_all = "以 %d 生命买下全部 %d 件" % [Curses.BLOOD_PRICE,goods.size()]
		elif coins >= total: out.purchase_all = "买下全部 %d 件（%d 金币）" % [goods.size(),total]
	return out

func start_purchases(npc_id: String) -> void:
	if modern_run():
		road.obligations_paid.clear()
		blood_lock = false
		if npc_id in KILLABLE_ROAD or npc_id in ["boss","court","toll",Chapel.NPC]:
			if killed.size() + (chapters.prior_kills if chapters else 0) > BLOOD_THRESHOLD and not hostile.has(npc_id):
				hostile[npc_id] = rng.randi_range(1,100) <= BLOOD_FORCE_PERCENT
			blood_lock = hostile.get(npc_id,false)
		if npc_id == "boss" and all_dead_before_gate():
			blood_lock = true
			extra_stock.boss.clear()
			events.append("门楼里站着你们自己的镜像。")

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
		if road.assaulted.has(vendor): continue # A shuttered table offers no goods for a compulsory purchase.
		if vendor_stock().is_empty() or vendor not in ["cart","gate","boss","notary","paradise","inn","tavern","pawn","dealer"]: continue
		if not Curses.has(person,"贪婪") or road.obligations_paid.has(arrival): continue
		buyer = id
		stage = Stage.PURCHASE
		if not purchase_options().is_empty(): return
		events.append("%s买不起货物，贪婪收走了性命。" % members[id].name)
		lose_member(id,Stage.PURCHASE)
		if stage != Stage.PURCHASE: return
	buyer = ""
	stage = after_purchase
	if vendor == Chapel.NPC and stage == Stage.CHAPEL:
		if not members.has(road.speaker): road.speaker = leader
		chapel.greet(self)
		return
	if rules_version >= 12 and vendor in ["inn","tavern"] and not road.rested:
		road.take_rest(self)
	if vendor == "court" and road.mail_case:
		for person in members.values():
			if Curses.has(person,"傲慢"):
				events.append("先判官发出挑战，队伍因傲慢应战。")
				road.mail_case.act(self,"trial_battle")
				return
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
		lose_member(id,Stage.CHAPEL if stage == Stage.CHAPEL else Stage.ROAD)
		return false
	person.hp -= Curses.BLOOD_PRICE
	events.append("%s付出 %d 生命。" % [person.name,Curses.BLOOD_PRICE])
	return true

func prize_options() -> Dictionary:
	var out := {}
	if spared:
		out["finish_foe"] = "杀死走私犯，取走全部余货"
		out["spare_foe"] = "放过他，取走一件" if yard and road.assaulted.has("cart") else "放他离开" if road.assaulted.has("cart") else "放他一条生路，索取一项回报"
		return out
	for item in road.stock: out["prize:" + item] = "选取一件：" + item
	if Road.TIP not in members[prize_actor].items: out["prize_tip"] = "索取岗哨交班暗号"
	if leader != "patient" and members.size() < 3 and not members.has("smuggler"): out["prize_recruit"] = "邀请走私犯入队"
	out["prize_leave"] = "不取回报，离开"
	return out

func take_prize(action: String) -> void:
	if road.creatures: road.creatures.resolve("cart",false)
	if action == "spare_foe":
		spared = false
		if road.assaulted.has("cart"):
			if yard:
				var gift:String=road.stock.pop_front() if not road.stock.is_empty() else "干粮"
				receive(prize_actor,[gift])
			road.closed = "走私犯带着余货离去"
			events.append("你让开了路。走私犯收起货物，没有回头。")
			stage = Stage.ROAD
		return
	if action == "finish_foe":
		if yard and road.stock.is_empty():receive(prize_actor,["干粮"])
		record_kill("cart")
		road.collect(self,prize_actor)
	elif action == "prize_tip": receive(prize_actor,[Road.TIP])
	elif action == "prize_recruit":
		members.smuggler = Characters.make("smuggler",rng,rules_version >= 10)
		if enemy_skills.has("cart:boss"): members.smuggler.common = enemy_skills["cart:boss"]
	elif action.begins_with("prize:"):
		var item := action.trim_prefix("prize:")
		road.stock.erase(item)
		receive(prize_actor,[item])
	road.closed = "列车遭遇结束"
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
	events.append("%s入座，赌上通行权与性命。" % members[id].name if wager_target == "duel" and not (chapters and wager_source == Stage.BOSS) else "%s入座，开始赌局。" % members[id].name)

func start_table(target: String, difficulty: int, actor: String, source := -1) -> void:
	wager_actor = actor
	wager_source = stage if source < 0 else source
	wager_target = target
	var rival := {"luck": 50, "fraud": difficulty * 20, "hidden_tray": difficulty == 3}
	table = Table.new(rng, difficulty, members[actor], rival, false, rules_version >= 15)
	table.indexed_duplicates = rules_version >= 16
	table.double_draft = rules_version >= 19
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
	elif wager_target=="grave_prize" and yard:
		yard.settle_bet(self)
	elif wager_target == Chapel.WAGER:
		chapel.settle_wager(self)
		stage = Stage.CHAPEL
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
		elif opponent == "boss" and chapters:
			events.append("赢下赌约，提灯弩手退出终战。")
			start_battle(false)
			battle.witness = true
		elif opponent == "boss":
			finish("你赢下牌战，穿过终点。")
		else:
			stage = destination
	elif wager_target == "steal_hook":
		if not table.won:
			pay_theft_penalty()
		events.append("夺得钩爪，首领改用备用刀。" if table.won else "偷钩失手，首领持钩应战。")
		if table.won and modern_run(): receive(wager_actor,["送葬钩"])
		start_battle(table.won)
	else:
		if table.won:
			members[wager_actor].items.append(["岗哨印记", "精英印记", "首领印记"][table.goal - 1])
			events.append("偷取印记成功。")
		else:
			pay_theft_penalty()
		if wager_source == Stage.BOSS and chapters:
			events.append("首领印记调走了提灯弩手。" if table.won else "偷取失手，守军整队迎战。")
			start_battle(false)
			battle.witness = table.won
		elif wager_source == Stage.BOSS:
			finish("偷得首领印记，通关。" if table.won else "偷窃失败，失去通关资格。")
		else:
			stage = Stage.ALTAR if wager_source == Stage.GATE else Stage.BOSS
	table = null

func pride_reward(id: String) -> void:
	if not members.has(id) or not Curses.has(members[id],"傲慢"): return
	var pool := Characters.NEW_POOL if rules_version >= 10 else Characters.RANDOM_POOL
	for i in 2: receive(id,[pool[rng.randi_range(0,pool.size()-1)]])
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
	if rules_version >= 15 and members.size() == 1: battle.formation = members.keys()
	if road: battle.flight = road.creatures
	if road and modern_run() and rules_version >= 13:
		if stage == Stage.BOSS: battle.contact = "boss"
		elif stage == Stage.LETTER: battle.contact = road.mail_case.site
		elif stage in [Stage.CART,Stage.GATE,Stage.BOSS,Stage.SHOP,Stage.CREATURE]: battle.contact = road.npc
		elif stage == Stage.TABLE and wager_source == Stage.BOSS: battle.contact = "boss"
	battle.enemy_skills = enemy_skills
	battle.attack_counts = attack_counts
	battle.mirror = modern_run() and stage == Stage.BOSS and all_dead_before_gate()
	if battle.contact=="boss" and has_finale() and not battle.mirror: battle.finale = road.finale
	if chapters:
		battle.chapter_depth = maxi(0,chapters.visited.size()-1)
	if battle.mirror and rules_version >= 11: battle.read_opener()
	stage = Stage.BATTLE

func settle_battle() -> void:
	var outcome := battle.result
	var at_cart := battle.cart_fight
	var at_gate := battle.gate_fight
	var at_court := battle.trial
	if at_court and outcome == "victory" and not battle.court_door:
		road.mail_case.defendant_fled = true
		events.append("先判官倒下了。被告从侧门逃走，本次旅程失去全杀资格。")
	var contact := battle.contact
	var encounter := battle.creature
	var shop := battle.merchant
	var mirrored := battle.mirror
	if mirrored:
		mirror_companions = battle.formation.duplicate()
		mirror_companions.erase(leader)
	if modern_run():
		for victim in battle.kills_by_party:
			record_kill(victim)
	var leader_fell := false
	salvage.clear()
	for id in battle.lines[0]:
		members[id].hp = battle.units[id].hp
		if battle.units[id].hp > 0: continue
		collect_loot(id)
		leader_fell = leader_fell or id == leader
	battle = null
	if outcome == "escape" and road and road.creatures:
		if yard and yard.attack_id!="":
			yard.attack_id=""
			yard.caught=false
			stage=Stage.ROAD
		else:clear_passage(contact)
		if contact == Chapel.NPC: chapel.retreat(self)
		if leader_fell:
			resume_stage = stage
			stage = Stage.SUCCESSION
		else:
			receive(leader,salvage)
			salvage.clear()
		return
	if outcome == "victory" and encounter != "imp":
		for id in members:
			if modern_run(): Characters.grow(members[id],"pride",6)
			pride_reward(id)
	if outcome == "defeat":
		salvage.clear()
		finish("墓门缓缓合上，全队葬在了这里。" if yard and yard.attack_id!="" else "钟声落尽，全队在守夜礼拜堂阵亡。" if contact == Chapel.NPC else ("全队在路上阵亡。" if at_cart or at_gate else "全队在首领战中阵亡。"))
		return
	if modern_run() and outcome == "victory" and not at_cart:
		verdict_target = encounter if encounter != "" else "court" if at_court else (shop if shop != "" else ("gate" if at_gate else "boss"))
		mirror_verdict = mirrored
		if at_gate: road.progress = 1
		if leader_fell:
			resume_stage = Stage.VERDICT
			stage = Stage.SUCCESSION
		else:
			receive(leader,salvage)
			salvage.clear()
			stage = Stage.VERDICT
		return
	if at_cart or at_gate or shop != "" or at_court or encounter != "":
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
