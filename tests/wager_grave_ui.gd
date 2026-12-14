extends SceneTree
## Exercise the live scene, not just options(). The desktop and headless modes
## both dispatch actions through Main; on a GPU we also verify click boundaries.
const Run = preload("res://core/run.gd")
const Items = preload("res://core/table_items.gd")
var ui
var checks := 0
var failures := 0

func check(ok:bool,label_:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label_)

func act(action:String) -> void:
	check(ui.game.can_choose(action),"available "+action)
	ui.act(action)

func shown() -> Dictionary:
	await process_frame
	if DisplayServer.get_name()=="headless": return {}
	await RenderingServer.frame_post_draw
	var board = ui.world.get_child(0)
	return board.hit_areas

func verify() -> void:
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	ui = current_scene
	var game := Run.new(10,"",true,19)
	for action in ["pick_origin","origin:thief","yard:flat","yard:bride","yard_bet"]:
		check(game.choose(action),action)
	game.receive(game.leader,[Items.WEEPING,Items.JOKE,Items.DREAM])
	game.wager_difficulty=3
	ui.game = game
	ui.draw_screen()
	await process_frame
	act("thief")
	var t := game.table
	t.trays[0] = [Items.WEEPING,Items.SCOPE,Items.HOOK,Items.TICKET]
	ui.draw_screen()
	await process_frame
	act("take_0")
	var hits := await shown()
	if DisplayServer.get_name()!="headless":
		check(not hits.has("take_0") and hits.has("take_1"),"reserved item cannot be clicked twice")
	act("take_1")
	t.trays[1][t.first_choices[1]]=Items.SCOPE
	t.trays[1][t.choices[1]]=Items.GLOVE
	t.hands[0][4] = 0
	t.hands[1][0] = 53
	t.hands[1][1] = 2
	act("cards")
	hits = await shown()
	if DisplayServer.get_name()!="headless":check(hits.has("joke") and hits.has("weeping"),"both direct tools")
	act("weeping")
	act("own_4")
	check(ui.world.get_child(0).changing_slots.keys()==[4],"single transformed card")
	act("joke")
	act("own_4")
	check(t.visible().joke_slot==4 and t.hands[0][4]==48,"mark exactly the converted card")
	await shown()
	act(t.slot_action(4))
	act("dream")
	hits = await shown()
	if DisplayServer.get_name()!="headless":
		check(hits.has("cancel") and hits.has("swap_18") and not hits.has("compare"),"all nineteen hidden substitutes, no early reveal")
	act("swap_0")
	check(t.visible().forecast.is_empty(),"dream stays blind")
	await shown()
	act("compare")
	var fx = ui.get_node("WagerEffects").get_child(0)
	check(t.won and game.stage==Run.Stage.ROAD and fx.receipt.get("joke",false),"single marked round settles the game and displays the receipt")
	await process_frame
	print("Graveyard table UI / ",checks," checks / ",failures," failures")
	quit(int(failures>0))

func _initialize() -> void:
	call_deferred("verify")
