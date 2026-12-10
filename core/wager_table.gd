extends RefCounted
## Private table state. UI consumes visible() and options() only.
const Cards = preload("res://core/table_cards.gd")
const Items = preload("res://core/table_items.gd")
const Odds = preload("res://core/item_odds.gd")
enum Phase { DRAFT, OBSERVE, PICK, COMPARE, APPEAL, DONE }

var rng: RandomNumberGenerator
var goal: int
var luck: Array
var distributions: Array
var fixed_die: bool
var hidden_tray: bool
var phase: Phase
var round_no: int
var scores: Array
var passes: Array
var hands: Array
var bags: Array
var trays: Array
var masks: Array
var choices: Array
var scoped: Array
var selected: Array
var npc_pass := false
var used_die := false
var won := false
var penalty_percent := 100
var last_die := 0
var note := ""

func _init(random: RandomNumberGenerator, target: int, actor: Dictionary, rival: Dictionary, gift: bool = false) -> void:
	rng = random
	goal = clampi(target, 1, 3)
	luck = [actor.get("luck", 0), rival.get("luck", 0)]
	distributions = [Odds.weights(actor, luck[0], actor.get("table_classes", [])),
		Odds.weights(rival, luck[1], rival.get("table_classes", []))]
	fixed_die = gift
	hidden_tray = rival.get("hidden_tray", false)
	_restart()

func _restart() -> void:
	round_no = 0
	scores = [0, 0]
	passes = [goal, goal]
	bags = [{}, {}]
	hands = Cards.deal([6, 12, 20][goal - 1], luck[0], luck[1], rng)
	_next_round()

func _next_round() -> void:
	round_no += 1
	trays = [Items.offer(distributions[0], rng), []]
	masks = [[], []]
	choices = [-1, -1]
	scoped = [false, false]
	selected = [-1, -1]
	npc_pass = false
	phase = Phase.DRAFT

func _has(seat: int, item: String) -> bool:
	return int(bags[seat].get(item, 0)) > 0

func _use(seat: int, item: String) -> void:
	bags[seat][item] -= 1
	if item == Items.SCOPE:
		scoped[seat] = true
	else:
		masks[seat] = Items.disguise(trays[seat], rng)

func observed_tray(target: int) -> Array:
	if target == 1 and hidden_tray:
		return []
	return (trays[target] if masks[target].is_empty() else masks[target]).duplicate()

func observed_pick(observer: int) -> String:
	var target := 1 - observer
	if not scoped[observer] or choices[target] < 0:
		return ""
	var reported: Array = trays[target] if masks[target].is_empty() else masks[target]
	return reported[choices[target]]

func _store_picks() -> void:
	for seat in 2:
		var item: String = trays[seat][choices[seat]]
		bags[seat][item] = int(bags[seat].get(item, 0)) + 1

func can_pass(seat: int) -> bool:
	return passes[seat] > 0 and round_no < 4 * goal - 1

func _card_id(action: String) -> int:
	if not action.begins_with("play_"):
		return -1
	var suffix := action.substr(5)
	if not suffix.is_valid_int():
		return -1
	var card := int(suffix)
	return card if str(card) == suffix and hands[0].has(card) else -1

func can_choose(action: String) -> bool:
	match phase:
		Phase.PICK:
			return _card_id(action) >= 0
		Phase.COMPARE:
			return action == "compare" or (action == "skip" and can_pass(0))
		Phase.DRAFT:
			if action in ["take_0", "take_1", "take_2", "take_3"]: return true
			if action == "glove": return _has(0, Items.GLOVE) and masks[0].is_empty()
			return action == "scope" and _has(0, Items.SCOPE) and not scoped[0]
		Phase.OBSERVE:
			return action == "cards" or (action == "scope" and _has(0, Items.SCOPE) and not scoped[0])
		Phase.APPEAL:
			return action == "die" or action == "accept"
	return false

func options() -> Dictionary:
	var actions := {}
	match phase:
		Phase.DRAFT:
			for i in 4:
				actions["take_%d" % i] = "选取 " + str(trays[0][i])
			if _has(0, Items.GLOVE) and masks[0].is_empty():
				actions["glove"] = "使用魔术师手套"
			if _has(0, Items.SCOPE) and not scoped[0]:
				actions["scope"] = "用望远镜观察这次选择"
		Phase.OBSERVE:
			if _has(0, Items.SCOPE) and not scoped[0]:
				actions["scope"] = "用望远镜看对手选了什么"
			actions["cards"] = "出牌"
		Phase.PICK:
			for card in hands[0]:
				actions["play_%d" % card] = Cards.label(card)
		Phase.COMPARE:
			actions["compare"] = "接受比较"
			if can_pass(0):
				actions["skip"] = "跳过这轮（两张出牌均弃置）"
		Phase.APPEAL:
			actions["accept"] = "接受原定代价"
			actions["die"] = "掷骰申诉（6 重开；否则数值代价 ×1.2）"
	return actions

func _npc_select() -> void:
	trays[1] = Items.offer(distributions[1], rng)
	if _has(1, Items.GLOVE):
		_use(1, Items.GLOVE)
	if _has(1, Items.SCOPE):
		_use(1, Items.SCOPE)
	var pick := rng.randi_range(0, 3)
	# AI reads only what its telescope reports, including misinformation.
	var preferred := Items.GLOVE if observed_pick(1) == Items.SCOPE else Items.SCOPE
	if trays[1].has(preferred):
		pick = trays[1].find(preferred)
	elif trays[1].has(Items.GLOVE):
		pick = trays[1].find(Items.GLOVE)
	choices[1] = pick
	phase = Phase.OBSERVE

func _npc_play() -> void:
	# Keep the strongest card for later if an unusually weak hand is skipped.
	var strongest: int = hands[1].max()
	npc_pass = can_pass(1) and Cards.rank_of(strongest) <= 11
	selected[1] = hands[1].min() if npc_pass else strongest

func _loss() -> void:
	phase = Phase.DONE if used_die else Phase.APPEAL

func _compare(player_pass: bool) -> void:
	for seat in 2:
		hands[seat].erase(selected[seat])
	if player_pass or npc_pass:
		if player_pass:
			passes[0] -= 1
		if npc_pass:
			passes[1] -= 1
		note = "本轮作废。双方已出的牌和用过的道具已消耗。"
	else:
		var winner := 0 if selected[0] > selected[1] else 1
		scores[winner] += 1
		note = "%s 对 %s。%s赢一分。" % [Cards.label(selected[0]), Cards.label(selected[1]), "你" if winner == 0 else "对手"]
		if scores[winner] == goal:
			won = winner == 0
			if won:
				phase = Phase.DONE
			else:
				_loss()
			return
	_next_round()

func choose(action: String) -> bool:
	if not can_choose(action):
		return false
	match action:
		"glove": _use(0, Items.GLOVE)
		"scope": _use(0, Items.SCOPE)
		"cards":
			_store_picks()
			_npc_play()
			phase = Phase.PICK
		"compare", "skip": _compare(action == "skip")
		"accept": phase = Phase.DONE
		"die":
			used_die = true
			last_die = 6 if fixed_die else rng.randi_range(1, 6)
			if last_die == 6:
				note = "掷出 6，整场重开。申诉机会已用。"
				_restart()
			else:
				note = "掷出 %d，数值代价 ×1.2。" % last_die
				penalty_percent = 120
				phase = Phase.DONE
		_:
			if phase == Phase.DRAFT:
				choices[0] = int(action.trim_prefix("take_"))
				_npc_select()
			else:
				selected[0] = int(action.trim_prefix("play_"))
				phase = Phase.COMPARE
	return true

func visible() -> Dictionary:
	return {"round": round_no, "limit": 4 * goal - 1, "goal": goal, "scores": scores.duplicate(),
		"passes": passes.duplicate(), "hand": hands[0].duplicate(), "bag": bags[0].duplicate(),
		"selected_card": selected[0], "opponent_tray": observed_tray(1),
		"observed_pick": observed_pick(0), "die_available": not used_die, "note": note}

static func charge(base: int, percent: int) -> int:
	return roundi(float(base * percent) / 100.0)
