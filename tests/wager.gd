extends SceneTree

const Table = preload("res://core/wager_table.gd")
const Cards = preload("res://core/table_cards.gd")
const Items = preload("res://core/table_items.gd")
const Run = preload("res://core/run.gd")

func table_for(target: int, fixed: bool = false) -> Table:
	var rng := RandomNumberGenerator.new()
	rng.seed = 406
	return Table.new(rng,target,{}, {}, fixed)

func verify() -> String:
	# The same two printed ranks must settle by suit, whichever seat has the higher suit.
	var kings := ["♣K", "♦K", "♥K", "♠K"]
	for lower in range(3):
		for higher in range(lower + 1, 4):
			for player_has_higher in [false, true]:
				var pair := [44 + lower, 44 + higher]
				if Cards.label(pair[0]) != kings[lower] or Cards.label(pair[1]) != kings[higher]:
					return "king suit label mismatch"
				if player_has_higher:
					pair.reverse()
				var duel := table_for(1)
				duel.hands = [[pair[0]], [pair[1]]]
				duel.choose("take_0")
				duel.choose("cards")
				duel.choose("play_%d" % pair[0])
				if not duel.choose("compare") or duel.won != player_has_higher or duel.scores.max() != 1:
					return "same-rank suit order"
	for target in [1,2,3]:
		var g := table_for(target)
		var seen := {}
		for h in g.hands:
			if h.size() != [6,12,20][target-1]:
				return "hand size"
			for c in h:
				if seen.has(c): return "duplicate physical card"
				seen[c] = true
		# A legal maximal schedule: all passes separated, then split all points until match point.
		for i in 4*target-1:
			if not g.choose("take_0") or not g.choose("cards"): return "draft stopped early"
			if not g.choose("play_%d" % g.hands[0][0]): return "could not play"
			g.npc_pass = i >= target and i < 2*target
			if i >= 2*target:
				g.selected = [53,0] if i%2 == 0 else [0,53]
			if not g.choose("skip" if i<target else "compare"): return "pass incorrectly refused"
		if g.phase != Table.Phase.DONE or not g.won or g.round_no != 4*target-1: return "wrong terminal round"
	var t := table_for(2)
	t.bags[0] = {Items.SCOPE:2,Items.GLOVE:1}
	t.bags[1] = {Items.GLOVE:1}
	t.choose("glove")
	t.choose("take_0")
	if t.observed_pick(0) != "" or t.masks[1].size()!=4: return "information leak"
	t.choose("scope")
	var f := t.observed_tray(1)
	for item in f:
		if t.trays[1].has(item) or f.count(item)!=1: return "disguise overlap"
	if not f.has(t.observed_pick(0)) or t.observed_pick(0)==t.trays[1][t.choices[1]]: return "false selected item"
	var before := t.rng.state
	t.visible()
	if before!=t.rng.state: return "render consumed randomness"
	t.hidden_tray = true
	if not t.observed_tray(1).is_empty(): return "hidden tray visible"
	t.choose("cards")
	if t.bags[0][Items.SCOPE]<1: return "unused stock lost"
	var n := table_for(1)
	n.trays[0][0] = Items.SCOPE
	n.choose("take_0")
	if n.choose("scope"): return "using new scope retroactively"
	n.choose("cards")
	n.choose("play_%d"%n.hands[0][0])
	n.choose("skip")
	if not n.choose("scope"): return "scope missing next round"
	var retry := table_for(3,true)
	retry.phase = Table.Phase.APPEAL
	retry.scores = [1,3]
	retry.round_no = 7
	if not retry.choose("die") or retry.round_no!=1 or retry.scores!=[0,0] or retry.passes!=[3,3] or retry.hands[0].size()!=20: return "whole match retry"
	retry._loss()
	if retry.phase!=Table.Phase.DONE or retry.choose("die"): return "second retry"
	var run = Run.new(5)
	run.choose("wager_1")
	run.table.phase = Table.Phase.APPEAL
	run.table.rng.seed = 0
	while true:
		var snapshot: int = run.rng.state
		if run.rng.randi_range(1,6)!=6:
			run.rng.state = snapshot
			break
	if not run.choose("die") or run.coins!=70 or run.members.scavenger.fear!=21 or run.members.scavenger.pride!=9: return "penalty must apply once at 120%"
	if run.choose("die"): return "duplicate penalty"
	var replayed = preload("res://core/replay.gd")
	var live = Run.new(1709)
	live.choose("wager_1")
	live.choose("take_2")
	live.choose("cards")
	live.choose("play_%d"%live.table.hands[0][0])
	live.choose("skip")
	var copy = replayed.restore(live.replay_record()).get("run")
	if copy == null or copy.table.visible()!=live.table.visible() or copy.table.trays!=live.table.trays or copy.rng.state!=live.rng.state:
		return "table replay diverged"
	return ""

func _initialize() -> void:
	var error := verify()
	if error.is_empty():
		print("PASS: 3/7/11 limits, 54-card identity, selection secrecy, observability, rolls and signed penalties")
	else:
		push_error(error)
	quit(0 if error.is_empty() else 1)
