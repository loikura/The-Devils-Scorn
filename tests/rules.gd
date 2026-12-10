extends SceneTree

const Run = preload("res://core/run.gd")
var failures := 0
var checks := 0

func prepare_loot_rolls(game, count: int, intact: bool) -> void:
	for candidate in 1000:
		game.rng.seed = candidate
		var ok := true
		for i in count:
			if (game.rng.randi_range(0, 99) >= Run.ITEM_BREAK_PERCENT) != intact:
				ok = false
		if ok:
			game.rng.seed = candidate
			return

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var g = Run.new(8)
	check(g.choose("sign") and g.choose("sign_pact"), "Direct skill and contract")
	check(g.choose("fight") and g.choose(g.leader), "Leader fights directly")
	g.table.phase = g.Table.Phase.APPEAL
	g.choose("accept")
	check(g.stage == Run.Stage.END and g.ending.contains("契约"), "Pact overrides succession")
	g = Run.new(8)
	g.choose("fight")
	for id in ["sheriff","thief"]:
		g.members[id].fear = 100
		g.choose(id)
	check(g.challenger == g.leader and g.stage == Run.Stage.TABLE, "All refuse")
	prepare_loot_rolls(g, 2, true)
	g.table.phase = g.Table.Phase.APPEAL
	g.choose("accept")
	check(g.options().size() == 2 and not g.has_skill("sign"), "Loss of sign and free succession")
	g.choose("sheriff")
	check(g.members.sheriff.items.has("笔") and g.members.sheriff.items.has("纸"), "Intact items inherited")
	g.choose("leave")
	check(g.choose("scorn") and g.stage == Run.Stage.END, "New leader resolves boss directly")
	g = Run.new(23)
	g.choose("write")
	g.choose("sign_pact")
	g.choose("demon")
	g.table.won = true
	g.settle_wager()
	check(not g.fatal_wager and g.dice_gift and g.choose("roll"), "Win release and keep gift")
	g = Run.new(2)
	g.choose("sign")
	g.choose("demon")
	g.table.phase = g.Table.Phase.APPEAL
	g.choose("accept")
	check(g.stage == Run.Stage.END and g.ending.contains("灵魂"), "Lose soul wager")
	g = Run.new(11)
	g.members.thief.fear = 0
	g.choose("fight")
	g.choose("thief")
	prepare_loot_rolls(g, 1, false)
	g.table.phase = g.Table.Phase.APPEAL
	g.choose("accept")
	check(g.stage == Run.Stage.ALTAR and not g.members.scavenger.items.has("旧钥匙"), "Ally death and item damage")
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
