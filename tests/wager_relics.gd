extends SceneTree
## One-use gambling relics. Exercise the public action protocol, including duplicate
## faces, forced passes, an appeal and the actual run owner's inventory.
const Items = preload("res://core/table_items.gd")
const Table = preload("res://core/wager_table.gd")
const Run = preload("res://core/run.gd")
var checks := 0
var failures := 0

func check(ok:bool, message:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func draft(t:Table) -> void:
	t.trays[0][0] = Items.SCOPE
	check(t.choose("take_0"), "draft")
	t.trays[1][t.choices[1]] = Items.SCOPE
	check(t.choose("cards"), "enter pick")

func table(inventory:Array) -> Table:
	var rng := RandomNumberGenerator.new()
	rng.seed = 304
	var t := Table.new(rng, 3, {"items":inventory}, {}, false, true)
	t.indexed_duplicates = true
	t.hands = [[50,50,53,0,46],[33,2,48,47,9]]
	draft(t)
	return t

func joke() -> void:
	var bag := [Items.JOKE]
	var t := table(bag)
	check(t.choose("joke") and not t.choose("back_0") and t.choose("cancel") and bag.has(Items.JOKE), "cancel keeps relic")
	var old_hand: Array = t.hands[0].duplicate()
	check(t.choose("joke") and t.choose("own_1") and bag.is_empty() and t.hands[0]==old_hand, "mark one copy without changing the card")
	check(t.visible().joke_slot==1 and not t.choose("joke"), "one mark")
	check(t.choose("play_50") and not t.visible().playing_joke and t.choose("compare"), "unmarked lookalike wins a round")
	check(t.scores==[1,0] and t.joke_slot==0 and not t.won, "mark follows slot when a preceding card is removed")
	draft(t)
	check(t.choose("play_50") and t.visible().playing_joke and t.choose("compare"), "play marked slot")
	check(t.won and t.joke_finisher and t.phase==Table.Phase.DONE and t.scores==[3,0], "marked win bypasses remaining points")
	t = table([Items.JOKE])
	t.hands[1] = [50,1]
	check(t.choose("joke") and t.choose("own_0") and t.choose("play_50") and t.choose("compare"), "tie")
	check(not t.won and t.scores==[0,0] and t.joke_slot==-1 and t.ties==1, "tie consumes the joke but does not win")
	t = table([Items.JOKE])
	check(t.choose("joke") and t.choose("own_3") and t.choose("play_0") and t.choose("compare"), "lost marked round")
	check(not t.won and t.scores==[0,1] and t.joke_slot==-1, "defeat takes precedence")
	t = table([Items.JOKE])
	t.bags[0][Items.COFFIN] = 1
	check(t.choose("joke") and t.choose("own_1") and t.choose("play_50_1") and t.choose("reveal:"+Items.COFFIN) and t.choose("skip"), "pass and reclaim")
	check(t.scores==[0,0] and not t.won and t.joke_slot==4 and t.hands[0][4]==50, "a reclaimed joke returns to the back")
	draft(t)
	t.bags[0][Items.TICKET] = 1
	check(t.choose("ticket") and t.choose("own_4") and t.joke_slot==-1, "discarding a joke removes the mark")
	t = table([Items.JOKE])
	t.hands[1] = [4,2,1]
	t.bags[0][Items.WRIT] = 1
	check(t.choose("joke") and t.choose("own_0") and t.choose("play_50") and t.choose("writ") and t.choose("compare") and t.won, "forced comparison can win")

func dream() -> void:
	var bag := [Items.DREAM]
	var t := table(bag)
	check(not t.choose("dream") and t.choose("play_50") and t.choose("dream"), "only after lock")
	var before := t.options()
	check(before.keys()==["swap_0","swap_1","swap_2","swap_3","cancel"] and t.visible().forecast.is_empty(), "opaque alternatives")
	check(not t.choose("swap_4") and not t.choose("compare") and t.choose("cancel") and bag.has(Items.DREAM), "cancel keeps relic")
	var state := t.rng.state
	check(t.choose("dream") and t.choose("swap_2") and bag.is_empty(), "commit once")
	check(t.selected[1]==47 and t.visible().forecast.is_empty() and t.rng.state == state and not t.choose("dream"), "selected slot replaces old card without disclosing")
	check(t.choose("compare") and t.last_reveal==[50,47] and t.hands[1]==[33,2,48,9], "only substitute is spent")
	draft(t)
	check(t.choose("play_53") and t.choose("dream") and t.choose("swap_0") and t.selected[1]==33 and t.choose("compare"), "next round dream is free")
	check(t.scores==[2,0] and bag.is_empty(), "effect carries over")
	t = table([Items.DREAM,Items.FUTURE])
	check(t.choose("future") and t.choose("play_50") and t.visible().forecast.card==48, "bottled forecast")
	check(t.choose("dream") and t.choose("swap_1") and t.visible().forecast.card==2, "bottled forecast follows replacement")
	t = table([Items.DREAM])
	t.hands[1] = [53,0,50,46]
	check(t.choose("play_50") and t.choose("dream") and t.choose("swap_1") and t.choose("compare") and t.ties==1, "substitution can tie")
	draft(t)
	check(t.choose("play_50") and not t.choose("dream"), "tie redeal is still the same round")
	t = table([Items.DREAM])
	t.hands[1] = [48]
	check(t.choose("play_50") and not t.choose("dream") and Items.DREAM in t.relics, "no substitute, no charge")
	t = table([Items.DREAM,Items.DIE])
	t.hands[1] = [53,53,45]
	t.scores[1] = 2
	check(t.choose("play_0") and t.choose("dream") and t.choose("swap_0") and t.choose("compare") and t.choose("die"), "duplicate face and appeal")
	draft(t)
	check(t.choose(t.slot_action(0)) and t.choose("dream"), "dream remains open after full appeal")
	t = table([])
	check(not t.choose("joke") and t.choose("play_50") and not t.choose("dream") and not t.choose("swap_0"), "unavailable without relics")

func run_owner() -> void:
	var game := Run.new(10, "", true, 19)
	for action in ["pick_origin","origin:thief","yard:lost","yard_bet"]:
		check(game.choose(action),action)
	game.receive(game.leader,[Items.DREAM,Items.JOKE])
	check(game.choose(game.leader),"seat")
	var t := game.table
	if not t:return
	t.hands = [[51,49,0],[53,2,40]]
	t.trays[0][0] = Items.SCOPE
	check(game.choose("take_0"),"choose tray")
	if t.double_draft:
		t.trays[0][1] = Items.GLOVE
		check(game.choose("take_1"),"second pick")
		t.trays[1][t.first_choices[1]] = Items.GLOVE
	t.trays[1][t.choices[1]] = Items.SCOPE
	for action in ["cards","joke","own_0","play_51","dream","swap_0","compare"]:
		check(game.choose(action), action)
	var inventory: Array = game.members[game.leader].items
	check(Items.DREAM not in inventory and Items.JOKE not in inventory and game.stage==Run.Stage.ROAD, "one actual copy of each consumed on the seated character")

func _initialize() -> void:
	joke()
	dream()
	run_owner()
	print("Terminal wager relics / ",checks," checks / ",failures," failures")
	quit(int(failures > 0))
