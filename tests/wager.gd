extends SceneTree

const Table = preload("res://core/wager_table.gd")
const Cards = preload("res://core/table_cards.gd")
const Items = preload("res://core/table_items.gd")
const Run = preload("res://core/run.gd")

func table_for(target: int, fixed: bool = false) -> Table:
	var rng := RandomNumberGenerator.new()
	rng.seed = 406
	return Table.new(rng,target,{}, {}, fixed)

func neutral_draft(t: Table) -> void:
	t.choose("take_0")
	for seat in 2:
		t.trays[seat][t.choices[seat]] = "通用样品丙"
	t.choose("cards")

func verify() -> String:
	var copies := table_for(2)
	copies.hands[0] = [12,45,12,7]
	neutral_draft(copies)
	if copies.can_choose("play_12_2"): return "legacy does not allow indexed duplicates"
	copies.indexed_duplicates = true
	if copies.options().keys().slice(0,4) != ["play_12","play_45","play_12_2","play_7"]: return "one action per copy in hand order"
	for bad in ["play_12_1","play_12_0","play_12_02","play_12_-1","play_12_2_3","play_45_1","play_12_12"]:
		if copies.can_choose(bad): return "out-of-bounds or noncanonical slot"
	copies.forced_prefix[0]=1
	if copies.can_choose("play_12_2") or copies.options().has("play_12_2"): return "golden left hand cannot spend a later copy"
	copies.forced_prefix[0]=0
	if not copies.choose("play_12_2") or not copies.choose("skip") or copies.hands[0] != [12,45,7]:
		return "remove the duplicate the player actually chose"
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
				neutral_draft(duel)
				duel.choose("play_%d" % pair[0])
				if not duel.choose("compare") or duel.won != player_has_higher or duel.scores.max() != 1:
					return "same-rank suit order"
	for target in [1,2,3]:
		var g := table_for(target)
		for h in g.hands:
			if h.size() != [6,12,20][target-1]:
				return "hand size"
			for c in h:
				if c < 0 or c >= Cards.COUNT: return "invalid card face"
		# A legal maximal schedule: all passes separated, then split all points until match point.
		for i in 4*target-1:
			neutral_draft(g)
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
	retry.hands = [[0], [53]]
	retry.scores = [0,2]
	neutral_draft(retry)
	retry.choose("play_0")
	retry.choose("compare")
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
		print("PASS: 3/7/11 counted rounds, suit order, selection secrecy, observability, rolls and signed penalties")
	else:
		push_error(error)
	quit(0 if error.is_empty() else 1)
