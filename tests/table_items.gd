extends SceneTree
const Table = preload("res://core/wager_table.gd")
const Cards = preload("res://core/table_cards.gd")
const Items = preload("res://core/table_items.gd")
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func table(actor_items: Array = [], rival_items: Array = []) -> Table:
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	return Table.new(rng, 2, {"items": actor_items}, {"items": rival_items})

# Drive normal draft actions but control which tools both seats receive.
func draft(t: Table, ours: String = "通用样品丙", theirs: String = "通用样品丙") -> void:
	t.trays[0][0] = ours
	t.choose("take_0")
	t.trays[1][t.choices[1]] = theirs
	t.choose("cards")

func check_glass() -> void:
	for face in Cards.COUNT:
		check(Cards.mirror(face) == 53 - face and Cards.mirror(Cards.mirror(face)) == face, "54-face mirror")
	var t := table([Items.GLASS, Items.DIE])
	check(not t.choose("glass"), "no draft-time hourglass")
	draft(t)
	t.hands = [[0, 0, 53], [0, 1, 1, 53]]
	t.choose("glass")
	var initial := t.options()
	check(initial["back_0"] == "对手牌背 1" and not initial.has("flip"), "no peek or empty confirmation")
	t.hands[1].reverse()
	check(initial == t.options(), "blind targeting menu independent of face")
	t.hands[1].reverse()
	t.choose("own_0")
	t.choose("back_0")
	t.choose("cancel")
	check(t.hands[0] == [0,0,53] and t.options().has("glass"), "target cancellation")
	t.choose("glass")
	t.choose("own_0")
	t.choose("own_1")
	for i in 4:
		t.choose("back_%d" % i)
	t.choose("back_2")
	check(not t.choose("back_4") and not t.choose("play_0"), "invalid target and phase rejected")
	check(t.choose("flip") and t.hands == [[0,53,53],[53,52,1,0]], "one own slot, multiple blind slots, duplicates independent")
	check(not t.choose("glass") and not t.choose("flip"), "spent hourglass")
	t.phase = Table.Phase.APPEAL
	check(t.choose("die") and t.bags[0].get(Items.GLASS) == 1 and t.used_die, "fresh charge on full replay only")
	for own_only in [true, false]:
		var one := table([Items.GLASS])
		draft(one)
		one.choose("glass")
		one.choose("own_0" if own_only else "back_0")
		check(one.choose("flip"), "independent source / target selection")
	var npc := table([], [Items.GLASS])
	npc.hands[1] = [0, 5]
	draft(npc)
	check(npc.hands[1][0] == 53 and not npc.bags[1].has(Items.GLASS), "NPC owns and spends personal charge")

func check_ties() -> void:
	var t := table([Items.GLASS])
	t.round_no = 7
	t.scores = [1, 1]
	t.passes = [0, 0]
	for face in [0, 20, 52, 53]:
		t.hands = [[face, face], [face, face]]
		draft(t)
		t.bags[0].erase(Items.GLASS)
		t.choose("play_%d" % face)
		t.choose("compare")
		check(t.phase == Table.Phase.DRAFT and t.round_no == 7 and t.scores == [1,1], "final counted round can tie again")
		check(t.hands[0].size() == 2 and t.hands[1].size() == 2 and t.hands[0][0] == face and t.hands[1][0] == face, "both replace exactly one copy")
		check(t.passes == [0,0] and not t.bags[0].has(Items.GLASS) and t.trays[0].size() == 4, "no resource reset on tie")
	check(t.ties == 4, "consecutive ties")
	t.hands = [[53], [52]]
	draft(t)
	t.choose("play_53")
	t.choose("compare")
	check(t.won and t.phase == Table.Phase.DONE and t.round_no == 7 and t.scores == [2,1], "finish after overtime")
	var rng := RandomNumberGenerator.new()
	rng.seed = 710
	var dealt := Cards.deal(200, 0, 0, rng)
	var faces := {}
	for face in dealt[0]:
		faces[face] = true
	check(dealt[0].size() == 200 and faces.size() < 200, "replacement within a hand")
	var across := false
	for face in dealt[1]:
		across = across or faces.has(face)
	check(across, "replacement across seats")

func check_tools() -> void:
	var t := table()
	draft(t, Items.TICKET)
	t.hands = [[0, 0, 4], [33]]
	var copy_rng := RandomNumberGenerator.new()
	copy_rng.state = t.rng.state
	var expected := Cards.draw(0, copy_rng)
	t.choose("ticket")
	t.choose("own_1")
	check(t.hands == [[0,expected,4],[33]] and t.rng.state == copy_rng.state, "ticket targets one copy, draws once")
	t.bags[0][Items.HOOK] = 1
	t.choose("hook")
	t.choose("own_0")
	check(t.hands == [[33,expected,4],[0]], "hook swaps one original card per hand")
	var pouch := table([], [Items.GLASS, Items.DIE])
	pouch.bags[0][Items.PURSE] = 2
	pouch.bags[1][Items.DIE] = 1
	pouch.bags[1][Items.WRIT] = 1
	pouch.choose("purse")
	check(pouch.bags[1] == {Items.GLASS:1, Items.DIE:1} and pouch.deferred_loot[0] == [Items.WRIT], "purse excludes all gifts")
	check(not pouch.choose("purse") and not pouch.bags[0].has(Items.WRIT), "stolen tools delayed")
	draft(pouch)
	pouch.choose("play_%d" % pouch.playable(0)[0])
	pouch.choose("skip")
	check(pouch.bags[0].get(Items.WRIT) == 1, "delayed theft arrives on next draft")
	var empty := table([], [Items.GLASS])
	empty.bags[0][Items.PURSE] = 1
	empty.choose("purse")
	check(empty.deferred_loot[0].is_empty() and not empty.bags[0].has(Items.PURSE) and empty.bags[1].has(Items.GLASS), "empty eligible inventory still costs purse")
	var dance := table()
	draft(dance, Items.DANCE)
	dance.hands = [[45], [0, 1, 2, 53]]
	dance.choose("red")
	check(dance.playable(1) == [1,2], "red excludes black and jokers")
	dance.choose("play_45")
	check(dance.selected[1] in [1,2], "NPC follows invitation")
	var other := table()
	draft(other, "通用样品丙", Items.DANCE)
	other.hands[0] = [0,1,52,53]
	var required := str(other.colors[0])
	var legal := 1 if required == "red" else 0
	check(required in ["red","black"] and other.playable(0) == [legal] and not other.choose("play_53"), "player follows invitation")
	other.hands[0] = [52,53]
	check(other.playable(0) == [52,53] and other.choose("play_53"), "no matching suit leaves free choice")
	for both_skip in [false,true]:
		var writ := table()
		draft(writ, Items.WRIT)
		writ.hands = [[53],[0]]
		writ.choose("play_53")
		check(writ.npc_pass and writ.choose("writ"), "commit writ before compare")
		writ.choose("skip" if both_skip else "compare")
		check(writ.scores == ([0,0] if both_skip else [1,0]), "writ only defeats a unilateral skip")
		check(writ.passes == ([1,1] if both_skip else [2,1]), "skip charge preserved")
	var rival := table()
	draft(rival, "通用样品丙", Items.WRIT)
	rival.hands = [[0],[53]]
	rival.choose("play_0")
	rival.choose("skip")
	check(rival.passes == [1,2] and rival.scores == [0,1], "NPC writ defeats player's unilateral skip")

func check_owners() -> void:
	var r := Run.new(8)
	r.choose("sign")
	r.choose("take_glass")
	r.give_gift(r.leader, Items.DIE)
	r.give_gift(r.leader, Items.GLASS)
	check(r.members[r.leader].items.count(Items.GLASS) == 1, "gift grant is idempotent")
	r.choose("wager_3")
	check(r.table.bags[0] == {Items.GLASS:1} and r.table.fixed_die, "owner charges in boss encounter")
	r.table = null
	r.lose_member(r.leader, Run.Stage.BOSS)
	r.choose("sheriff")
	check(not r.dice_gift and not r.members.sheriff.items.has(Items.GLASS) and not r.choose("roll"), "gifts do not pass to successor")
	r.give_gift("thief", Items.GLASS)
	r.members.thief.fear = 0
	r.choose("fight")
	r.choose("thief")
	check(r.table.bags[0] == {Items.GLASS:1}, "duel uses actual fighter inventory")
	r.table.phase = Table.Phase.APPEAL
	r.choose("accept")
	check(not r.members.has("thief") and not r.members.sheriff.items.has(Items.GLASS), "fallen ally gifts do not transfer")
	var replay := Run.new(819)
	for action in ["sign","take_glass","wager_3","take_0","cards","glass","own_1","back_0","back_3","flip"]:
		check(replay.choose(action), "action on replay route " + action)
	var restored := Replay.restore(replay.replay_record())
	check(restored.has("run") and restored.run.table.hands == replay.table.hands and restored.run.rng.state == replay.rng.state, "replay reproduces hidden target flips")

func check_left_hand() -> void:
	var t := table([Items.LEFT_HAND, Items.DIE])
	draft(t)
	t.hands = [[7,8,12,53], [53,0,0,0]]
	check(t.choose("left_hand") and not t.choose("own_1") and not t.choose("gild_0") and not t.choose("gild_5"), "prefix length validated")
	check(t.choose("cancel") and t.hands[0] == [7,8,12,53], "cancel keeps gift and hand")
	t.choose("left_hand")
	check(t.choose("gild_2") and t.hands[0] == [53,53,12,53], "only the leftmost two become high jokers")
	t.colors[0] = "black"
	check(t.playable(0) == [53] and not t.choose("play_12"), "mandatory left card overrides color and other slots")
	t.choose("play_53")
	check(not t.choose("skip") and t.passes[0] == 2, "first forced round cannot skip")
	t.choose("compare")
	check(t.ties == 1 and t.forced_prefix[0] == 1 and t.hands[0][0] == 53, "tie discards first slot and advances queue")
	draft(t)
	t.hands[1] = [0,0]
	t.choose("play_53")
	check(t.npc_pass and not t.can_pass(0), "rival may skip independently")
	t.choose("compare")
	check(t.forced_prefix[0] == 0 and t.hands[0][0] == 12 and t.can_pass(0), "rival skip consumes last forced slot and restores choice")
	check(not t.bags[0].has(Items.LEFT_HAND), "no new charge between rounds")
	t.phase = Table.Phase.APPEAL
	check(t.choose("die") and t.bags[0].get(Items.LEFT_HAND) == 1 and t.forced_prefix == [0,0], "restart resets hand and grants a fresh charge")
	var npc := table([], [Items.LEFT_HAND])
	draft(npc)
	check(npc.forced_prefix[1] == 2 and npc.playable(1) == [53] and not npc.can_pass(1), "rival follows the same forced play rule")

func check_future() -> void:
	var t := table([Items.FUTURE, Items.GLASS, Items.DIE])
	check(t.visible().forecast.is_empty() and not t.choose("future"), "future unavailable before picking a card")
	draft(t, Items.DANCE, Items.TICKET)
	t.hands = [[4,46,53], [0,1,49,51]]
	t.bags[1][Items.WRIT] = 1
	check(t.choose("future") and not t.choose("future"), "one use per match")
	var state := t.rng.state
	var view: Dictionary = t.visible().forecast
	check(view.card == 51 and view.tools == [Items.TICKET, Items.WRIT], "reveals actual pick tool and planned writ")
	check(t.visible().forecast == view and t.rng.state == state, "viewing does not reroll the opponent")
	t.choose("red")
	check(t.visible().forecast.card == 49, "new color requirement updates prediction")
	t.choose("glass")
	t.choose("back_2")
	t.choose("flip")
	view = t.visible().forecast
	check(view.card == 1 and view.tools == [Items.TICKET], "changed hand updates both card and planned tools")
	t.choose("play_46")
	check(t.selected[1] == view.card and t.visible().forecast == view, "forecast agrees with actual lock")
	t.choose("skip")
	check(t.visible().forecast.is_empty() and not t.bags[0].has(Items.FUTURE), "no ongoing vision or recharge after a skip")
	t.phase = Table.Phase.APPEAL
	check(t.choose("die") and t.bags[0].get(Items.FUTURE) == 1, "bottle returns on a full rematch")
	var guarded := table([], [Items.LEFT_HAND, Items.FUTURE])
	guarded.bags[0][Items.PURSE] = 1
	guarded.choose("purse")
	check(guarded.deferred_loot[0].is_empty() and guarded.bags[1].size() == 2, "both new gifts are theft-proof")
	for pickup in ["take_left_hand", "take_future"]:
		var r := Run.new(37)
		for action in ["sign", pickup, "wager_3", "take_0", "cards"]:
			check(r.choose(action), "playable gift route: " + action)
		var actions: Array = ["left_hand", "gild_2"] if pickup == "take_left_hand" else ["future"]
		for action in actions: check(r.choose(action), "gift action: " + action)
		var restored := Replay.restore(r.replay_record())
		check(restored.has("run") and restored.run.table.visible() == r.table.visible(), "new gift replays exactly")
		var gift := Items.LEFT_HAND if pickup == "take_left_hand" else Items.FUTURE
		r.lose_member(r.leader, Run.Stage.BOSS)
		r.choose("sheriff")
		check(not r.members.sheriff.items.has(gift), "new gift stays with fallen owner")
	var legacy := table(["沙漏"])
	check(legacy.bags[0] == {Items.GLASS:1} and Items.GLASS == "天秤", "old item name receives the renamed scale")

func _initialize() -> void:
	check_left_hand()
	check_future()
	check_glass()
	check_ties()
	check_tools()
	check_owners()
	print("%d item, gift, ownership and tie checks; %d failures" % [checks, failures])
	quit(1 if failures else 0)
