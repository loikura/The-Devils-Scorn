extends RefCounted
## One seeded run. The UI submits only actions returned by options().
enum Stage { GATE, ALTAR, BOSS, SELECT_FIGHTER, DUEL, SUCCESSION, END }

const Deck = preload("res://core/deck.gd")
const Encounters = preload("res://core/encounters.gd")
const DEFINITIONS := {
	Stage.GATE: Encounters.GATE,
	Stage.ALTAR: Encounters.ALTAR,
	Stage.BOSS: Encounters.BOSS,
}
const REPLAY_VERSION := 1

const ROSTER := {
	"scavenger": {"name":"拾荒者", "fear":15, "luck":70, "pride":15, "skills":["sign"], "items":["纸","笔"]},
	"sheriff": {"name":"警长", "fear":10, "luck":40, "pride":90, "skills":[], "items":["警徽"]},
	"thief": {"name":"扒手", "fear":60, "luck":55, "pride":30, "skills":[], "items":["旧钥匙"]}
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
	if not can_choose(action):
		return false
	history.append(action)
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
				"demon": request_fighter("demon")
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
			"demon":
				fatal_wager = false
				dice_gift = true
				events.append("恶魔交出礼物，烧掉了你的赌约。")
				stage = Stage.BOSS
			"boss": finish("你赢下牌战，穿过终点。")
			"gate": stage = Stage.ALTAR
	elif opponent == "demon":
		finish("恶魔收走全队灵魂。")
	elif fatal_wager:
		finish("赌局落败，恶魔按契约终止了这次旅程。")
	else:
		var destination := Stage.ALTAR if opponent == "gate" else Stage.BOSS
		lose_member(challenger, destination)

func lose_member(id: String, destination: int) -> void:
	var person: Dictionary = members[id]
	salvage.clear()
	for item in person.items:
		if rng.randi_range(0, 99) < int(person.luck):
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
