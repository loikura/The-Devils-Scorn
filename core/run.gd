extends RefCounted
## One seeded run. The UI submits only actions returned by options().
enum Stage { GATE, ALTAR, BOSS, SELECT_FIGHTER, DUEL, SUCCESSION, END, TABLE }

const Table = preload("res://core/wager_table.gd")
var table: Table
var wager_source: int
var wager_target := ""
var coins := 100

const Deck = preload("res://core/deck.gd")
const Encounters = preload("res://core/encounters.gd")
const DEFINITIONS := {
	Stage.GATE: Encounters.GATE,
	Stage.ALTAR: Encounters.ALTAR,
	Stage.BOSS: Encounters.BOSS,
}
const REPLAY_VERSION := 2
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
var dice_gift := false
var fatal_wager := false
var challenger := ""
var refused: Array = []
var salvage: Array = []
var resume_stage := Stage.ALTAR
var deck := Deck.new()
var own_card := 0
var enemy_card := 0
var redraw := true
var events: Array[String] = []
var ending := ""
var rng := RandomNumberGenerator.new()

var initial_seed: int
var history: Array[String] = []

func replay_record() -> Dictionary:
	return {"version": REPLAY_VERSION, "seed": initial_seed, "actions": history.duplicate()}

func _init(run_seed: int = 1) -> void:
	initial_seed = run_seed
	rng.seed = run_seed
	members = ROSTER.duplicate(true)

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
		Stage.TABLE:
			return table.can_choose(action)
		Stage.SELECT_FIGHTER:
			return members.has(action) and (action == leader or not refused.has(action))
		Stage.SUCCESSION:
			return members.has(action)
		Stage.DUEL:
			return action == "reveal" or (action == "redraw" and redraw)
		Stage.END:
			return false
	var definition: Dictionary = DEFINITIONS[stage]
	if not definition.has(action):
		return false
	return meets_requirement(definition[action][1])

func options() -> Dictionary:
	if stage == Stage.TABLE:
		return table.options()
	var actions := {}
	if DEFINITIONS.has(stage):
		var definition: Dictionary = DEFINITIONS[stage]
		for id in definition:
			if meets_requirement(definition[id][1]):
				actions[id] = definition[id][0]
		return actions
	match stage:
		Stage.SELECT_FIGHTER:
			actions[leader] = "主角亲自出战"
			for id in members:
				if id != leader and not refused.has(id):
					actions[id] = "请%s出战（%s%% 可能拒绝）" % [members[id].name, members[id].fear]
		Stage.DUEL:
			actions["reveal"] = "亮牌比大小"
			if redraw:
				actions["redraw"] = "弃掉手牌，重抽一次"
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
	if action.begins_with("wager_") or action == "demon":
		wager_target = action
		wager_source = stage
		var difficulty := 2 if action == "demon" else int(action.trim_prefix("wager_"))
		var rival := {"luck": 50, "fraud": difficulty * 20, "hidden_tray": difficulty == 3}
		table = Table.new(rng, difficulty, members[leader], rival, dice_gift)
		stage = Stage.TABLE
		return true
	match stage:
		Stage.GATE:
			if action == "fight":
				request_fighter("gate")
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
					fatal_wager = true
					dice_gift = true
					events.append("你签下了赌输即死的条款，拿到恒六骰子。")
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
		Stage.DUEL:
			if action == "redraw":
				own_card = deck.draw()
				redraw = false
			else:
				resolve_hand()
		Stage.SUCCESSION:
			leader = action
			members[leader].items.append_array(salvage)
			salvage.clear()
			events.append("%s接过了队伍和遗物。" % members[leader].name)
			stage = resume_stage
	return true

func settle_wager() -> void:
	if not table.note.is_empty():
		events.append(table.note)
	if not table.won and (wager_target == "demon" or fatal_wager):
		finish("恶魔收走全队灵魂。" if wager_target == "demon" else "赌局落败，契约生效。")
	elif table.won and wager_target == "demon":
		dice_gift = true
		fatal_wager = false
		events.append("恶魔交出礼物，烧掉了你的赌约。")
		stage = Stage.BOSS
	else:
		var person: Dictionary = members[leader]
		if table.won:
			members[leader].items.append(["岗哨印记", "精英印记", "首领印记"][table.goal - 1])
			events.append("偷取印记成功。")
		else:
			var fine := Table.charge(25, table.penalty_percent)
			var delta_stat := Table.charge(5, table.penalty_percent)
			var paid := mini(coins, fine)
			var fear_gain := mini(100 - int(person.fear), delta_stat)
			var pride_loss := mini(int(person.pride), delta_stat)
			coins -= paid
			person.fear += fear_gain
			person.pride -= pride_loss
			events.append("实付罚金 %d，怯懦 +%d，傲慢 −%d。" % [paid, fear_gain, pride_loss])
		if wager_source == Stage.BOSS:
			finish("偷得首领印记，通关。" if table.won else "偷窃失败，失去通关资格。")
		else:
			stage = Stage.ALTAR if wager_source == Stage.GATE else Stage.BOSS
	table = null

var opponent := ""
func request_fighter(target: String) -> void:
	opponent = target
	refused.clear()
	stage = Stage.SELECT_FIGHTER

func start_duel(id: String) -> void:
	challenger = id
	deck.shuffle(rng)
	own_card = deck.draw()
	enemy_card = deck.draw()
	redraw = true
	stage = Stage.DUEL
	events.append("%s入座。对方扣下一张牌。" % members[id].name)

func resolve_hand() -> void:
	events.append("亮牌：%d 对 %d。" % [own_card, enemy_card])
	if own_card == enemy_card:
		# Keep a spare card for the optional redraw after a tie.
		if deck.remaining() < 3:
			var had_redraw := redraw
			start_duel(challenger)
			redraw = had_redraw
		else:
			own_card = deck.draw()
			enemy_card = deck.draw()
		events.append("平手，双方重发。")
		return
	if own_card > enemy_card:
		match opponent:
			"boss": finish("你赢下牌战，穿过终点。")
			"gate": stage = Stage.ALTAR
	elif fatal_wager:
		finish("赌局落败，恶魔按契约终止了这次旅程。")
	else:
		var destination := Stage.ALTAR if opponent == "gate" else Stage.BOSS
		lose_member(challenger, destination)

func lose_member(id: String, destination: int) -> void:
	var person: Dictionary = members[id]
	salvage.clear()
	for item in person.items:
		if rng.randi_range(0, 99) >= ITEM_BREAK_PERCENT:
			salvage.append(item)
		else:
			events.append("%s损坏了。" % item)
	members.erase(id)
	events.append("%s阵亡。" % person.name)
	if members.is_empty():
		finish("全队阵亡。")
	elif id == leader:
		resume_stage = destination
		stage = Stage.SUCCESSION
	else:
		members[leader].items.append_array(salvage)
		salvage.clear()
		stage = destination

func finish(result: String) -> void:
	ending = result
	stage = Stage.END
