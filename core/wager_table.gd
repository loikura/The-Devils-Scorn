extends RefCounted
## The UI submits action IDs and reads visible(). Seat 0 is the player.
const Cards = preload("res://core/table_cards.gd")
const Items = preload("res://core/table_items.gd")
const Odds = preload("res://core/item_odds.gd")
enum Phase { DRAFT, OBSERVE, PICK, COMPARE, APPEAL, DONE }

var rng: RandomNumberGenerator
var goal: int
var luck: Array
var distributions: Array
var fixed_die: bool
var live_catalog := false
# Story v19 reserves the first pick and commits both picks together. Old
# recordings keep the original single click, same NPC draw and RNG sequence.
var double_draft := false
var first_choices := [-1,-1]
# Keep the historical play_<face> action for the first copy. Later copies also
# identify the exact slot because a left-hand gift depends on the surviving order.
var indexed_duplicates := false
var picked_slot := -1
var hidden_tray: bool
var starting_tools := [[], []]
var weeping_unlocked := [false, false]
# Terminal relics belong to the player at this seat. Commit on target confirmation only.
var relics: Array = []
var joke_slot := -1
var joke_finisher := false
var dream_open := false
var dream_round := 0
var dream_slot := -1
var forced_prefix: Array
var future_open := false
var phase: Phase
var round_no: int
var ties: int
var scores: Array
var passes: Array
var hands: Array
var bags: Array
var deferred_loot: Array
var trays: Array
var masks: Array
var choices: Array
var scoped: Array
var selected: Array
var used_items: Array
var colors: Array
var targeting := ""
var own_slot := -1
var marked_backs := {}
var npc_pass := false
var used_die := false
var won := false
var penalty_percent := 100
var last_die := 0
var note := ""
# Settled public cards only. A pass discloses neither face.
var last_reveal: Array = []

func _init(random: RandomNumberGenerator, target: int, actor: Dictionary, rival: Dictionary, gift: bool = false, live := false) -> void:
	live_catalog = live
	if live: relics = actor.get("items", [])
	rng = random
	goal = clampi(target, 1, 3)
	luck = [actor.get("luck", 0), rival.get("luck", 0)]
	distributions = [Odds.weights(actor, luck[0], actor.get("table_classes", [])),
		Odds.weights(rival, luck[1], rival.get("table_classes", []))]
	fixed_die = gift or Items.DIE in actor.get("items", [])
	var players := [actor, rival]
	for seat in 2:
		weeping_unlocked[seat] = live_catalog and Items.WEEPING in players[seat].get("items", [])
		for tool in Items.TABLE_GIFTS:
			if Items.owns(players[seat].get("items", []), tool):
				starting_tools[seat].append(tool)
	hidden_tray = rival.get("hidden_tray", false)
	_restart()

func _restart() -> void:
	# An appeal redeals the hand. An opened dream lasts for the entire wager.
	joke_slot = -1
	joke_finisher = false
	dream_round = 0
	last_reveal = []
	round_no = 1
	ties = 0
	scores = [0, 0]
	passes = [goal, goal]
	bags = [{}, {}]
	deferred_loot = [[], []]
	forced_prefix = [0, 0]
	for seat in 2:
		for tool in starting_tools[seat]:
			_add_item(seat, tool)
	hands = Cards.deal([6, 12, 20][goal - 1], luck[0], luck[1], rng)
	_draft()

func _draft() -> void:
	dream_slot = -1
	for seat in 2:
		for item in deferred_loot[seat]:
			_add_item(seat, item)
	deferred_loot = [[], []]
	trays = [Items.offer(distributions[0], rng, live_catalog, weeping_unlocked[0]), []]
	masks = [[], []]
	first_choices = [-1, -1]
	choices = [-1, -1]
	scoped = [false, false]
	selected = [-1, -1]
	used_items = [{}, {}]
	colors = ["", ""]
	npc_pass = false
	future_open = false
	_clear_target()
	phase = Phase.DRAFT

func _clear_target() -> void:
	targeting = ""
	own_slot = -1
	marked_backs.clear()

func _add_item(seat: int, item: String) -> void:
	bags[seat][item] = int(bags[seat].get(item, 0)) + 1

func _available(seat: int, item: String) -> bool:
	return int(bags[seat].get(item, 0)) > 0 and not used_items[seat].has(item)

func _spend(seat: int, item: String) -> void:
	used_items[seat][item] = true
	bags[seat][item] -= 1
	if bags[seat][item] == 0:
		bags[seat].erase(item)

func _use_draft_tool(seat: int, item: String) -> void:
	_spend(seat, item)
	match item:
		Items.SCOPE:
			scoped[seat] = true
		Items.GLOVE:
			masks[seat] = Items.disguise(trays[seat], rng, live_catalog)
		Items.PURSE:
			var stock: Dictionary = bags[1 - seat]
			var total := 0
			for key in stock:
				if key not in Items.GIFTS:
					total += int(stock[key])
			if total == 0:
				return
			var pick := rng.randi_range(0, total - 1)
			for key in stock.keys():
				if key in Items.GIFTS:
					continue
				pick -= int(stock[key])
				if pick < 0:
					stock[key] -= 1
					if stock[key] == 0:
						stock.erase(key)
					deferred_loot[seat].append(key)
					return

func observed_tray(target: int) -> Array:
	if target == 1 and hidden_tray:
		return []
	return (trays[target] if masks[target].is_empty() else masks[target]).duplicate()

func observed_picks(observer: int) -> Array:
	var target := 1 - observer
	if not scoped[observer] or choices[target] < 0:
		return []
	var reported: Array = trays[target] if masks[target].is_empty() else masks[target]
	if double_draft: return [reported[first_choices[target]],reported[choices[target]]]
	return [reported[choices[target]]]

func observed_pick(observer: int) -> String:
	return "、".join(observed_picks(observer))

func _npc_select() -> void:
	trays[1] = Items.offer(distributions[1], rng, live_catalog, weeping_unlocked[1])
	if _available(1,Items.COAT): _spend(1,Items.COAT)
	for item in [Items.PURSE, Items.GLOVE, Items.SCOPE]:
		if _available(1, item):
			_use_draft_tool(1, item)
	var preferred := Items.GLOVE if Items.SCOPE in observed_picks(1) else Items.SCOPE
	var options_ := [0,1,2,3]
	if double_draft:
		first_choices[1] = _npc_item(options_, preferred)
		options_.erase(first_choices[1])
	choices[1] = _npc_item(options_, preferred)
	phase = Phase.OBSERVE

func _npc_item(candidates: Array, preferred: String) -> int:
	var pick: int = candidates[rng.randi_range(0,candidates.size()-1)]
	for item in [preferred, Items.WEEPING, Items.HOOK, Items.DANCE, Items.WRIT, Items.TICKET, Items.GLOVE, Items.PURSE]:
		var slot: int = trays[1].find(item)
		if slot in candidates: return slot
	return pick

func can_pass(seat: int) -> bool:
	return forced_prefix[seat] == 0 and passes[seat] > 0 and round_no < 4 * goal - 1

func playable(seat: int) -> Array:
	if forced_prefix[seat] > 0:
		return [hands[seat][0]]
	if colors[seat] != "":
		var allowed := []
		for card in hands[seat]:
			if Cards.color(card) == colors[seat]:
				allowed.append(card)
		if not allowed.is_empty():
			return allowed
	return hands[seat]

func _alter_card(seat: int, item: String, index: int) -> void:
	_spend(seat, item)
	if item == Items.TICKET:
		if seat == 0 and index == joke_slot: joke_slot = -1
		hands[seat][index] = Cards.draw(luck[seat], rng)
	elif item == Items.WEEPING:
		hands[seat][index] = Cards.ACE_CLUBS
	else:
		var other_index := rng.randi_range(0, hands[1 - seat].size() - 1)
		if (index if seat == 0 else other_index) == joke_slot: joke_slot = -1
		var swap: int = hands[seat][index]
		hands[seat][index] = hands[1 - seat][other_index]
		hands[1 - seat][other_index] = swap

func _use_glass(seat: int, own: int, backs: Array) -> void:
	_spend(seat, Items.GLASS)
	if own >= 0:
		hands[seat][own] = Cards.mirror(hands[seat][own])
	for index in backs:
		hands[1 - seat][index] = Cards.mirror(hands[1 - seat][index])

func _dance(seat: int, color: String) -> void:
	_spend(seat, Items.DANCE)
	colors[1 - seat] = color

func _gild_prefix(seat: int, count: int) -> void:
	_spend(seat, Items.LEFT_HAND)
	for index in count:
		hands[seat][index] = Cards.COUNT - 1
	forced_prefix[seat] = count

func _npc_prepare() -> void:
	for item in [Items.TICKET, Items.HOOK]:
		if _available(1, item):
			_alter_card(1, item, hands[1].find(hands[1].min()))
	if _available(1, Items.WEEPING) and hands[1].min() < Cards.ACE_CLUBS:
		_alter_card(1, Items.WEEPING, hands[1].find(hands[1].min()))
	if _available(1, Items.GLASS):
		var own: int = hands[1].find(hands[1].min())
		var backs := []
		for i in hands[0].size():
			if rng.randi_range(0, 1) == 1:
				backs.append(i)
		if Cards.mirror(hands[1][own]) <= hands[1][own]:
			own = -1
		if own >= 0 or not backs.is_empty():
			_use_glass(1, own, backs)
	if _available(1, Items.DANCE):
		_dance(1, "red" if rng.randi_range(0, 1) == 1 else "black")
	if _available(1, Items.LEFT_HAND):
		_gild_prefix(1, mini(goal - scores[1], hands[1].size()))

func _npc_plan() -> Dictionary:
	var allowed := playable(1)
	var strongest: int = allowed.max()
	var skip := can_pass(1) and Cards.rank_of(strongest) <= 11
	return {"card": allowed.min() if skip else strongest, "skip": skip,
		"writ": not skip and can_pass(0) and _available(1, Items.WRIT)}

func _npc_lock() -> void:
	var plan := _npc_plan()
	npc_pass = plan.skip
	selected[1] = plan.card
	for item in planned_reveal(plan.card,plan.skip):
		_spend(1,item)
	if plan.writ:
		_spend(1, Items.WRIT)

func planned_reveal(card: int, skipping: bool) -> Array:
	var result := []
	if not live_catalog: return result
	for item in Items.REVEAL:
		if not _available(1,item): continue
		if item == Items.COFFIN and not skipping: continue
		if item == Items.STAMP and (card >= 52 or card%4 != 1): continue
		if item == Items.COIN and Cards.rank_of(card) > 6: continue
		if item == Items.CROWN and Cards.rank_of(card) != 11: continue
		result.append(item)
	return result

func revealed_card(seat: int) -> int:
	var card: int = selected[seat]
	if card >= 52: return card
	var rank_ := Cards.rank_of(card)
	var suit := card%4
	var own: Dictionary = used_items[seat]
	var other: Dictionary = used_items[1-seat]
	var same := Cards.color(card) == Cards.color(selected[1-seat])
	var face := rank_
	if own.has(Items.CROWN) and rank_ == 11: face = 14; suit = 3
	if other.has(Items.OBIT) and rank_ == 14: face = 10
	if own.has(Items.STAMP) and card%4 == 1: suit = 3
	if other.has(Items.VEIL) and card%4 == 2: suit = 0; face -= 1
	if own.has(Items.COIN) and rank_ <= 6: face += 2
	if other.has(Items.FILE) and rank_ in [11,12,13]: face -= 1
	if same and Cards.color(card) == "red" and own.has(Items.KISS): face += 3
	if same and Cards.color(card) == "black" and other.has(Items.SHOE): face -= 3
	return (clampi(face,2,14)-2)*4+suit

func _forecast() -> Dictionary:
	if not future_open or phase not in [Phase.PICK, Phase.COMPARE]:
		return {}
	var tools := []
	for item in used_items[1]:
		if item in Items.REVEAL or item in [Items.TICKET, Items.WEEPING, Items.HOOK, Items.GLASS, Items.DANCE, Items.LEFT_HAND, Items.WRIT]:
			tools.append(item)
	if phase == Phase.COMPARE:
		return {"card": selected[1], "tools": tools}
	var plan := _npc_plan()
	tools.append_array(planned_reveal(plan.card,plan.skip))
	if plan.writ:
		tools.append(Items.WRIT)
	return {"card": plan.card, "tools": tools}

func _own_play_slot() -> int:
	return picked_slot if picked_slot >= 0 else hands[0].find(selected[0])

func _may_dream() -> bool:
	return (dream_open or Items.DREAM in relics) and dream_round != round_no and hands[1].size() > 1

func _dream(back: int) -> void:
	# Public indices enumerate only the hidden cards left in hand. Never expose
	# where the opponent's already selected card came from, even for duplicates.
	if not dream_open:
		relics.erase(Items.DREAM)
		dream_open = true
	dream_round = round_no
	var original: int = hands[1].find(selected[1])
	dream_slot = back if back < original else back+1
	selected[1] = hands[1][dream_slot]
	_clear_target()

func _compare(player_pass: bool) -> void:
	var own := _own_play_slot()
	var played_joke := joke_slot >= 0 and own == joke_slot
	if played_joke: joke_slot = -1
	elif own < joke_slot: joke_slot -= 1
	for seat in 2:
		if seat == 1 and dream_slot >= 0:
			# The original choice stays in hand. Ignore the normal choice restrictions
			# but still spend exactly one card, preserving the order of every other card.
			hands[1].remove_at(dream_slot)
			if dream_slot < forced_prefix[1]: forced_prefix[1] -= 1
		elif forced_prefix[seat] > 0:
			hands[seat].pop_front()
			forced_prefix[seat] -= 1
		elif seat == 0 and picked_slot >= 0:
			hands[0].remove_at(picked_slot)
		else:
			hands[seat].erase(selected[seat])
	picked_slot = -1
	var skipped := [player_pass, npc_pass]
	for seat in 2:
		if skipped[seat]:
			passes[seat] -= 1
	var forced: bool = player_pass != npc_pass and used_items[0 if npc_pass else 1].has(Items.WRIT)
	var revealed := [revealed_card(0),revealed_card(1)] if live_catalog else selected
	last_reveal = [] if (player_pass or npc_pass) and not forced else revealed.duplicate()
	if (player_pass or npc_pass) and not forced:
		note = "本轮跳过。双方已出的牌和用过的道具均消耗。"
		for seat in 2:
			if not skipped[seat]: continue
			var owner := -1
			if used_items[1-seat].has(Items.CLAIM): owner = 1-seat
			elif used_items[seat].has(Items.COFFIN): owner = seat
			if owner >= 0:
				if seat == 0 and owner == 0 and played_joke: joke_slot = hands[0].size()
				hands[owner].append(selected[seat])
				note = "本轮跳过。%s收下%s。" % ["你" if owner == 0 else "对手",Cards.label(selected[seat])]
	elif revealed[0] == revealed[1]:
		ties += 1
		for seat in 2:
			hands[seat].append(Cards.draw(luck[seat], rng))
		note = "双方同为%s，平局。各补一张，本轮重新选物、出牌。" % Cards.label(revealed[0])
		if forced:
			note = "跳过被否决。" + note
		_draft()
		return
	else:
		var winner := 0 if revealed[0] > revealed[1] else 1
		scores[winner] += 1
		note = "%s 对 %s。%s赢一分。" % [Cards.label(revealed[0]), Cards.label(revealed[1]), "你" if winner == 0 else "对手"]
		if forced:
			note = "跳过被否决。" + note
		if winner == 0 and played_joke:
			joke_finisher = true
			scores[0] = goal
			note = "%s 对 %s。荒谬笑话让你赢下整场。" % [Cards.label(revealed[0]), Cards.label(revealed[1])]
		if scores[winner] == goal:
			won = winner == 0
			phase = Phase.DONE if won or used_die else Phase.APPEAL
			return
	round_no += 1
	_draft()

func slot_action(slot: int) -> String:
	var face: int = hands[0][slot]
	if indexed_duplicates and hands[0].find(face) != slot:
		return "play_%d_%d" % [face,slot]
	return "play_%d" % face

func _play_id(action: String) -> int:
	if not action.begins_with("play_"):
		return -1
	var suffix := action.substr(5)
	if indexed_duplicates and "_" in suffix:
		var pos := suffix.get_slice("_",1)
		if forced_prefix[0] > 0 or not pos.is_valid_int(): return -1
		var index := int(pos)
		if index < 1 or index >= hands[0].size() or slot_action(index) != action: return -1
		suffix = suffix.get_slice("_",0)
	if not suffix.is_valid_int():
		return -1
	var card := int(suffix)
	return card if str(card) == suffix and playable(0).has(card) else -1

func can_choose(action: String) -> bool:
	# Common actions validate without building UI labels for the hand and all blind targets.
	if phase == Phase.DRAFT and action in ["take_0", "take_1", "take_2", "take_3"]:
		return not double_draft or first_choices[0] != int(action.right(1))
	if phase == Phase.OBSERVE and action == "cards":
		return true
	if phase == Phase.COMPARE:
		if targeting == Items.DREAM: return options().has(action)
		if action == "dream": return _may_dream()
		if action.begins_with("reveal:"):
			var item := action.trim_prefix("reveal:")
			return item in Items.REVEAL and _available(0,item)
		return action == "compare" or (action == "skip" and can_pass(0)) or (action == "writ" and _available(0, Items.WRIT))
	if phase == Phase.PICK and targeting.is_empty() and action.begins_with("play_"):
		return _play_id(action) >= 0
	if phase == Phase.PICK and not targeting.is_empty():
		if action == "cancel":
			return true
		if action == "flip":
			return targeting == Items.GLASS and (own_slot >= 0 or not marked_backs.is_empty())
		var parts := action.split("_")
		if parts.size() != 2 or not parts[1].is_valid_int():
			return false
		var index := int(parts[1])
		if index < 0 or str(index) != parts[1]:
			return false
		if targeting == Items.LEFT_HAND:
			return parts[0] == "gild" and index >= 1 and index <= hands[0].size()
		return (parts[0] == "own" and index < hands[0].size()) or (parts[0] == "back" and targeting == Items.GLASS and index < hands[1].size())
	return options().has(action)

func options() -> Dictionary:
	var actions := {}
	match phase:
		Phase.DRAFT:
			for i in 4:
				if double_draft and first_choices[0] == i: continue
				actions["take_%d" % i] = "选取 " + str(trays[0][i])
			if _available(0, Items.COAT): actions["coat"] = "挂起错号衣帽牌"
			if _available(0, Items.GLOVE): actions["glove"] = "使用魔术师手套"
			if _available(0, Items.SCOPE): actions["scope"] = "用望远镜观察"
			if _available(0, Items.PURSE): actions["purse"] = "打开夹层钱袋"
		Phase.OBSERVE:
			if _available(0, Items.SCOPE): actions["scope"] = "用望远镜看对手的选择"
			if _available(0, Items.PURSE): actions["purse"] = "打开夹层钱袋"
			actions["cards"] = "出牌"
		Phase.PICK:
			if not targeting.is_empty():
				if targeting == Items.LEFT_HAND:
					for count in range(1, hands[0].size() + 1):
						actions["gild_%d" % count] = "前 %d 张" % count
					actions["cancel"] = "取消"
					return actions
				for i in hands[0].size():
					var face := Cards.label(hands[0][i])
					if targeting == Items.GLASS:
						face += " → " + Cards.label(Cards.mirror(hands[0][i]))
					elif targeting == Items.WEEPING:
						face += " → " + Cards.label(Cards.ACE_CLUBS)
					actions["own_%d" % i] = ("✓ " if i == own_slot else "") + face
				if targeting == Items.GLASS:
					for i in hands[1].size():
						actions["back_%d" % i] = ("✓ " if marked_backs.has(i) else "") + "对手牌背 %d" % (i + 1)
					if own_slot >= 0 or not marked_backs.is_empty():
						actions["flip"] = "确认翻转"
				actions["cancel"] = "取消选取"
				return actions
			var legal := playable(0)
			for slot in (1 if forced_prefix[0] > 0 else hands[0].size()):
				var face: int = hands[0][slot]
				if face in legal: actions[slot_action(slot)] = Cards.label(face)
			if joke_slot < 0 and Items.JOKE in relics: actions["joke"] = Items.JOKE
			if _available(0, Items.TICKET): actions["ticket"] = "用车票换一张手牌"
			if _available(0, Items.WEEPING): actions["weeping"] = "变一张为梅花 A"
			if _available(0, Items.HOOK): actions["hook"] = "用银钩交换一张手牌"
			if _available(0, Items.GLASS): actions["glass"] = "用天秤翻转牌面"
			if _available(0, Items.LEFT_HAND): actions["left_hand"] = "用贪婪的左手点金"
			if _available(0, Items.FUTURE): actions["future"] = "打开简易的瓶中未来（预见本轮）"
			if _available(0, Items.DANCE):
				actions["red"] = "邀对手与红牌共舞"
				actions["black"] = "邀对手与黑牌共舞"
		Phase.COMPARE:
			if targeting == Items.DREAM:
				for i in hands[1].size()-1:
					actions["swap_%d" % i] = "牌背 %d" % (i+1)
				actions["cancel"] = "取消"
				return actions
			if _may_dream(): actions["dream"] = "再入梦境" if dream_open else Items.DREAM
			for item in Items.REVEAL:
				if _available(0,item): actions["reveal:"+item] = "暗用"+item
			if _available(0, Items.WRIT): actions["writ"] = "暗用伪造的弃权书"
			actions["compare"] = "接受比较"
			if can_pass(0): actions["skip"] = "跳过这轮（两张出牌均弃置）"
		Phase.APPEAL:
			actions["accept"] = "接受原定代价"
			actions["die"] = "掷骰申诉（6 重开，否则数值代价 ×1.2）"
	return actions

func choose(action: String) -> bool:
	if not can_choose(action):
		return false
	if action.begins_with("reveal:"):
		_spend(0,action.trim_prefix("reveal:"))
		return true
	match action:
		"coat": _spend(0, Items.COAT)
		"glove": _use_draft_tool(0, Items.GLOVE)
		"scope": _use_draft_tool(0, Items.SCOPE)
		"purse": _use_draft_tool(0, Items.PURSE)
		"cards":
			for seat in 2:
				var source := 1-seat if used_items[0].has(Items.COAT) != used_items[1].has(Items.COAT) else seat
				if double_draft: _add_item(seat, trays[source][first_choices[source]])
				_add_item(seat, trays[source][choices[source]])
			phase = Phase.PICK
			_npc_prepare()
		"glass": targeting = Items.GLASS
		"left_hand": targeting = Items.LEFT_HAND
		"future":
			_spend(0, Items.FUTURE)
			future_open = true
		"ticket": targeting = Items.TICKET
		"weeping": targeting = Items.WEEPING
		"joke": targeting = Items.JOKE
		"dream": targeting = Items.DREAM
		"hook": targeting = Items.HOOK
		"cancel": _clear_target()
		"flip":
			_use_glass(0, own_slot, marked_backs.keys())
			_clear_target()
		"red", "black": _dance(0, action)
		"writ": _spend(0, Items.WRIT)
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
			var parts := action.split("_")
			var index := int(parts[1])
			match parts[0]:
				"gild":
					_gild_prefix(0, index)
					_clear_target()
				"take":
					if double_draft and first_choices[0]<0:
						first_choices[0] = index
					else:
						choices[0] = index
						_npc_select()
				"swap": _dream(index)
				"own":
					if targeting == Items.JOKE:
						relics.erase(Items.JOKE)
						joke_slot = index
						_clear_target()
					elif targeting == Items.GLASS:
						own_slot = -1 if own_slot == index else index
					else:
						_alter_card(0, targeting, index)
						_clear_target()
				"back":
					if marked_backs.has(index):
						marked_backs.erase(index)
					else:
						marked_backs[index] = true
				"play":
					_npc_lock()
					selected[0] = index
					picked_slot = int(parts[2]) if parts.size() == 3 else -1
					phase = Phase.COMPARE
	return true

func visible() -> Dictionary:
	return {"round": round_no, "limit": 4 * goal - 1, "ties": ties, "goal": goal, "scores": scores.duplicate(),
		"passes": passes.duplicate(), "hand": hands[0].duplicate(), "bag": bags[0].duplicate(),
		"forced_prefix": forced_prefix[0], "forecast": _forecast(),
		"joke_slot": joke_slot, "playing_joke": phase == Phase.COMPARE and joke_slot >= 0 and _own_play_slot() == joke_slot,
		"dream_open": dream_open, "dream_used": dream_round == round_no,
		"color": colors[0], "targeting": targeting, "selected_card": selected[0], "opponent_tray": observed_tray(1),
		"observed_pick": observed_pick(0), "observed_picks": observed_picks(0), "die_available": not used_die, "note": note}

static func charge(base: int, percent: int) -> int:
	return roundi(float(base * percent) / 100.0)
