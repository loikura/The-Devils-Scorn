extends SceneTree
const Items = preload("res://core/table_items.gd")
const Table = preload("res://core/wager_table.gd")
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var failures := 0
var checks := 0

func expect(ok: bool, name_: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(name_)

func fixture(key: int, hidden := false) -> Table:
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	var t := Table.new(rng, 3, {}, {"hidden_tray":hidden}, false, true)
	t.double_draft = true
	return t

func draft() -> void:
	for i in 80:
		var t := fixture(i)
		var old := t.rng.state
		var first := "take_%d" % (i%4)
		expect(t.choose(first) and t.phase==Table.Phase.DRAFT and t.trays[1].is_empty(), "one player pick cannot reveal the NPC offer")
		expect(t.options().size()==3 and not t.options().has(first) and not t.choose(first) and not t.choose("cards"), "no duplicate pick or early advance")
		expect(t.rng.state==old and t.bags[0].is_empty(), "no RNG or bag changes before commitment")
		expect(t.choose("take_%d"%((i+1)%4)) and t.phase==Table.Phase.OBSERVE, "advance after two different picks")
		expect(t.first_choices[1]!=t.choices[1] and t.first_choices[1]>=0 and t.choices[1]>=0, "NPC picks two different items")
		expect(not t.choose("take_3") and t.observed_picks(0).is_empty(), "no third pick or information leak")
		var theirs: Array = [t.trays[1][t.first_choices[1]],t.trays[1][t.choices[1]]]
		var mine: Array = [t.trays[0][i%4],t.trays[0][(i+1)%4]]
		expect(t.choose("cards") and t.bags[0].keys()==mine, "both picks arrive in order")
		for gift in theirs:
			expect(t.bags[1].has(gift) or t.used_items[1].has(gift), "both opposing items were received")
		t.hands = [[53,2],[46,2]]
		t.colors = ["",""]
		expect(t.choose("play_53") and t.choose("compare") and t.phase==Table.Phase.DRAFT and t.first_choices==[-1,-1], "new draft clears the two reservations")

func old_tools() -> void:
	var t := fixture(8,true)
	t.bags[0][Items.SCOPE] = 1
	t.bags[1][Items.GLOVE] = 1
	expect(t.choose("take_0") and t.choose("scope") and t.choose("take_1"), "stored scope still works during the second pick")
	var seen := t.observed_picks(0)
	expect(seen.size()==2 and seen[0]!=seen[1] and t.visible().opponent_tray.is_empty(), "two inspected picks do not disclose the hidden tray")
	for fake in seen: expect(fake in t.masks[1] and fake not in t.trays[1], "gloves mask both choices")
	t = fixture(1)
	t.bags[0][Items.COAT] = 1
	t.trays[0] = [Items.SCOPE,Items.PURSE,Items.GLOVE,Items.COAT]
	expect(t.choose("coat") and t.choose("take_3") and t.choose("take_1"), "reserve two for exchange")
	var gifts: Array = [t.trays[1][t.first_choices[1]],t.trays[1][t.choices[1]]]
	expect(t.choose("cards") and t.bags[0].keys()==gifts and t.bags[1].keys()==[Items.COAT,Items.PURSE], "exchange transfers both picks")

func versions() -> void:
	var g := Run.new(10,"",true,19)
	for action in ["pick_origin","origin:thief","yard:lost","yard_bet","thief","take_3"]:
		expect(g.choose(action),action)
	expect(g.table and g.table.double_draft and g.table.phase==Table.Phase.DRAFT,"v19 is four choose two")
	for action in ["take_2","cards"]:
		expect(g.choose(action),action)
	var record := g.replay_record()
	var restored := Replay.restore(record)
	expect(restored.has("run") and restored.run.table.visible()==g.table.visible() and restored.run.rng.state==g.rng.state, "v19 replay")
	var old := Run.new(10,"",true,18)
	old.choose("pick_origin")
	old.choose("origin:thief")
	old.start_table("cart_prize",1,old.leader)
	expect(not old.table.double_draft and old.table.choose("take_1") and old.table.phase==Table.Phase.OBSERVE and old.table.choose("cards") and old.table.bags[0].size()==1,"v18 stays four choose one")

func _initialize() -> void:
	draft()
	old_tools()
	versions()
	print("Dual draft / ",checks," checks / ",failures," failures")
	quit(int(failures>0))
