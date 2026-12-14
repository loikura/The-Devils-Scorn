extends SceneTree
## Run with Godot --headless --path . --script res://tests/weeping_ace.gd
const Run = preload("res://core/run.gd")
const Table = preload("res://core/wager_table.gd")
const Cards = preload("res://core/table_cards.gd")
const Items = preload("res://core/table_items.gd")
const ACE := Items.WEEPING
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func make(seed_value: int, items: Array, locks := [], live := true) -> Table:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var t := Table.new(rng, 2, {"items":items, "table_classes":locks}, {}, false, live)
	t.indexed_duplicates = true
	return t

func distribution() -> void:
	var hits := 0
	for i in 128:
		var t := make(i,[ACE])
		var original := make(i,[])
		check(ACE not in original.trays[0] and ACE not in make(i,[ACE],[],false).trays[0], "no collectible in default or old drafts")
		check(ACE not in make(i,[ACE],["lust"]).trays[0], "special-only contract")
		check(ACE not in t.bags[0] and ACE not in t.starting_tools[0], "not an opening gift")
		check(t.distributions == original.distributions and t.trays[0].count(ACE)<=1, "unchanged categories, unique offers")
		check(t.trays[0] == make(i,[ACE,ACE]).trays[0], "duplicate collection does not inflate odds")
		if ACE in t.trays[0]: hits += 1
		t.choose("take_0")
		check(ACE not in t.trays[1], "opponent does not inherit the pool")
	check(hits>0 and hits<128, "unlock draws sometimes")
	check(ACE not in Items.LIVE_POOLS.common, "shared pool unchanged")

func normal_play() -> void:
	var game := Run.new(10, "", true, 19)
	check(game.choose("pick_origin") and game.choose("origin:thief") and game.yard!=null, "graveyard opening")
	if not game.yard: return
	check(game.Burial.SUIT==ACE, "reward id")
	game.receive(game.leader, [game.Burial.SUIT])
	check(game.choose("yard:lost") and game.choose("yard_bet") and game.choose(game.leader), "ordinary bet after receipt")
	var t := game.table
	if not t: return
	check(t.weeping_unlocked == [true,false], "only the seated holder")
	# Prepare a specific draw. The remaining actions run through the public Run API.
	t.trays[0][0] = ACE
	check(not game.choose("weeping") and game.choose("take_0"), "must choose it first")
	if t.double_draft:
		t.trays[0][1] = Items.GLOVE
		check(game.choose("take_1"), "second item")
		t.trays[1][t.first_choices[1]] = Items.GLOVE
	t.trays[1][t.choices[1]] = Items.SCOPE
	check(game.choose("cards") and game.choose("weeping"), "activate while picking")
	t.hands = [[0,0,48,53],[47,45,33,22]]
	check(not game.choose("back_0") and not game.choose("own_4") and not game.choose("play_0"), "own slot only")
	check(game.choose("cancel") and t.bags[0].has(ACE), "cancel keeps item")
	check(game.choose("weeping") and t.options()["own_1"]=="♣2 → ♣A", "target preview")
	var state := game.rng.state
	check(game.choose("own_1") and t.hands==[[0,48,48,53],[47,45,33,22]], "change exactly one duplicate")
	check(game.rng.state == state and not game.choose("weeping") and not t.bags[0].has(ACE), "deterministic and spent")
	check(game.choose("play_48_2") and game.choose("compare") and t.won, "normal comparison beats a king")
	check(game.stage==game.Stage.ROAD and ACE in game.members[game.leader].items, "permanent collectible remains")

func counters() -> void:
	var t := make(74,[ACE])
	t.trays[0][0] = ACE
	t.choose("take_0")
	t.trays[1][t.choices[1]] = Items.OBIT
	t.choose("cards")
	t.hands = [[53,0],[42,21]]
	t.choose("weeping")
	t.choose("own_0")
	check(t.hands[0][0] == Cards.ACE_CLUBS and Cards.label(Cards.ACE_CLUBS)=="♣A", "even a joker can be converted")
	check(t.choose("play_48") and t.choose("compare") and t.scores == [0,1], "obituary type still lowers the ace")
	t = make(21,[ACE,Items.FUTURE])
	t.trays[0][0] = ACE
	t.bags[0][Items.COAT] = 1
	t.choose("coat")
	t.choose("take_0")
	t.trays[1][t.choices[1]] = Items.SCOPE
	t.hands[1] = [2,6,45]
	t.choose("cards")
	t.choose("future")
	var forecast: Dictionary = t.visible().forecast
	check(t.hands[1]==[48,6,45] and ACE in forecast.tools and forecast.card==48, "swapped item is usable by NPC and visible to forecast")
	check(ACE not in t.bags[0] and not t.weeping_unlocked[1], "swapping does not transfer the unlock")

func _initialize() -> void:
	distribution()
	normal_play()
	counters()
	print("Weeping Ace / ",checks," checks / ",failures," failures")
	quit(int(failures>0))
