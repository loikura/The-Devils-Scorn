extends RefCounted
## One seeded run. The UI submits only actions returned by options().
enum Stage { GATE, ALTAR, BOSS, SELECT_FIGHTER, SUCCESSION, END, TABLE, BATTLE, WAYPOINT }

const Waypoint = preload("res://core/waypoint.gd")
var waypoint: Waypoint

const Battle = preload("res://core/battle.gd")
var battle: Battle

const Table = preload("res://core/wager_table.gd")
var table: Table
var wager_source: int
var wager_target := ""
var coins := 100

const Items = preload("res://core/table_items.gd")
const Encounters = preload("res://core/encounters.gd")
const DEFINITIONS := {
	Stage.GATE: Encounters.GATE,
	Stage.ALTAR: Encounters.ALTAR,
	Stage.BOSS: Encounters.BOSS,
}
const REPLAY_VERSION := Battle.RULES_VERSION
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
	return {"version": rules_version, "seed": initial_seed, "actions": history.duplicate()}

func _init(run_seed: int = 1) -> void:
	initial_seed = run_seed
	rng.seed = run_seed
	members = ROSTER.duplicate(true)
	for person in members.values():
		person.max_hp = 28
		person.hp = person.max_hp

func meets_requirement(requirement: String) -> bool:
	match requirement:
		"": return true
		"sign": return has_skill("sign")
		"writing_tools": return members[leader].items.has("纸") and members[leader].items.has("笔")
		"high_pride": return members[leader].pride >= 80
		"gift": return dice_gift
		"contract": return fatal_wager
	return false

func can_choose(action: String) -> bool:
	match stage:
		Stage.WAYPOINT: return waypoint.options().has(action)
		Stage.BATTLE: return battle.options().has(action)
		Stage.TABLE:
			return table.can_choose(action)
		Stage.SELECT_FIGHTER:
			return members.has(action) and (action == leader or not refused.has(action))
		Stage.SUCCESSION:
			return members.has(action)
		Stage.END:
			return false
	var definition: Dictionary = DEFINITIONS[stage]
	if stage == Stage.ALTAR and action.begins_with("envy:"):
		return rules_version >= 5 and members.has(action.trim_prefix("envy:"))
	if not definition.has(action):
		return false
	return meets_requirement(definition[action][1])

func options() -> Dictionary:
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
			if meets_requirement(definition[id][1]):
				actions[id] = definition[id][0]
		if stage == Stage.ALTAR and rules_version >= 5:
			for id in members:
				actions["envy:" + id] = "让%s试签嫉妒契约（免受队友伤害，前往终点）" % members[id].name
		return actions
	match stage:
		Stage.SELECT_FIGHTER:
			actions[leader] = "主角亲自出战"
			for id in members:
				if id != leader and not refused.has(id):
					actions[id] = "请%s出战（%s%% 可能拒绝）" % [members[id].name, members[id].fear]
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
	if stage == Stage.ALTAR and action.begins_with("envy:"):
		var signer: Dictionary = members[action.trim_prefix("envy:")]
		signer["envy_pact"] = true
		events.append("%s签下嫉妒契约，免受队友伤害。" % signer.name)
		stage = Stage.BOSS
		return true
	if action in ["paradise", "notary"]:
		waypoint = Waypoint.new(action == "notary", rng, members[leader].items)
		stage = Stage.WAYPOINT
		return true
	if action == "battle":
		start_battle(false)
		return true
	if action == "steal_hook":
		start_table(action, 3, leader)
		return true
	if action.begins_with("wager_") or action == "demon":
		var difficulty := 2 if action == "demon" else int(action.trim_prefix("wager_"))
		start_table(action, difficulty, leader)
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
					members[leader].items.erase("纸")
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
			if action != leader and rng.randi_range(0, 99) < int(members[action].fear):
				refused.append(action)
				events.append("%s拒绝出战。" % members[action].name)
				if refused.size() == members.size() - 1:
					start_duel(leader)
			else:
				start_duel(action)
		Stage.SUCCESSION:
			leader = action
			members[leader].items.append_array(salvage)
			salvage.clear()
			events.append("%s接过了队伍和遗物。" % members[leader].name)
			stage = resume_stage
	return true

func give_gift(id: String, item: String) -> void:
	if item == "沙漏": item = Items.GLASS
	if item in Items.GIFTS and not Items.owns(members[id].items, item):
		members[id].items.append(item)

func start_table(target: String, difficulty: int, actor: String) -> void:
	wager_source = stage
	wager_target = target
	var rival := {"luck": 50, "fraud": difficulty * 20, "hidden_tray": difficulty == 3}
	table = Table.new(rng, difficulty, members[actor], rival)
	stage = Stage.TABLE

func wager_is_fatal() -> bool:
	var actor := challenger if wager_target == "duel" else leader
	return members.has(actor) and members[actor].get("fatal_pact", false)

func settle_wager() -> void:
	if not table.note.is_empty():
		events.append(table.note)
	if not table.won and (wager_target == "demon" or wager_is_fatal()):
		finish("恶魔收走全队灵魂。" if wager_target == "demon" else "赌局落败，契约生效。")
	elif table.won and wager_target == "demon":
		give_gift(leader, Items.DIE)
		members[leader].erase("fatal_pact")
		if members[leader].has("burdens"):
			members[leader].burdens.erase("致命赌约")
		events.append("恶魔交出礼物，烧掉了你的赌约。")
		stage = Stage.BOSS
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
			members[leader].items.append(["岗哨印记", "精英印记", "首领印记"][table.goal - 1])
			events.append("偷取印记成功。")
		else:
			pay_theft_penalty()
		if wager_source == Stage.BOSS:
			finish("偷得首领印记，通关。" if table.won else "偷窃失败，失去通关资格。")
		else:
			stage = Stage.ALTAR if wager_source == Stage.GATE else Stage.BOSS
	table = null

func pay_theft_penalty() -> void:
	var person: Dictionary = members[leader]
	var paid := mini(coins, Table.charge(25, table.penalty_percent))
	var delta := Table.charge(5, table.penalty_percent)
	var fear_gain := mini(100 - int(person.fear), delta)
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
	var leader_fell := false
	salvage.clear()
	for id in battle.lines[0]:
		members[id].hp = battle.units[id].hp
		if battle.units[id].hp > 0: continue
		collect_loot(id)
		leader_fell = leader_fell or id == leader
	battle = null
	if outcome == "defeat":
		salvage.clear()
		finish("全队在首领战中阵亡。")
		return
	ending = "战胜守门首领，通关。" if outcome == "victory" else "队伍撤离了终点。"
	if leader_fell:
		resume_stage = Stage.END
		stage = Stage.SUCCESSION
	else:
		members[leader].items.append_array(salvage)
		salvage.clear()
		finish(ending)

var opponent := ""
func request_fighter(target: String) -> void:
	opponent = target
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
		members[leader].items.append_array(salvage)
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
