extends SceneTree
## Reproducible walkthrough for QA. Uses a staged hand and full party for later shots.
const Run = preload("res://core/run.gd")
const Cast = preload("res://ink_actor.gd")
var output := ""
var errors := 0
var index := 0
var ui
var seen := {}

func check(test: bool, message: String) -> void:
	if test: return
	errors += 1
	push_error(message)

func frames(count: int) -> void:
	for i in count:
		await process_frame
		if output.is_empty(): continue
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		check(frame.get_size()==Vector2i(1280,720),"native pixels")
		check(frame.save_jpg(output.path_join("%05d.jpg"%index),.97)==OK,"write frame")
		index += 1

func latest(g) -> void:
	ui.game = g
	ui.combat_category = ""
	ui.draw_screen()

func click(button: Button) -> void:
	var position := button.get_global_rect().get_center()
	var cursor := InputEventMouseMotion.new()
	cursor.position = position
	root.push_input(cursor,true)
	for pressed in [true,false]:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		input.pressed = pressed
		input.position = position
		root.push_input(input,true)

func move(action: String) -> void:
	check(ui.game.can_choose(action),"valid "+action)
	ui.act(action)

func tour() -> void:
	var prefs = root.get_node("Preferences")
	prefs.set_language("zh")
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
		DisplayServer.window_set_size(Vector2i(1280,720))
		DisplayServer.window_set_position(Vector2i(-8200,-8200))
		await process_frame
		await process_frame
		output = OS.get_environment("SCORN_MOVIE")
	change_scene_to_file("res://Start.tscn")
	await scene_changed
	await frames(44)
	click(current_scene.get_node("Menu/StartGame"))
	await scene_changed
	ui = current_scene
	for i in 180:
		if not prefs.album.is_processing(): break
		await process_frame
	var picker = ui.box.get_child(0)
	await frames(29)
	click(picker.rows.sheriff)
	await frames(37)
	click(picker.rows.thief)
	await frames(47)
	click(picker.commit)
	await frames(9)
	var road = ui.world.get_child(0)
	var actor: Node3D = road.stage.cast.ally0
	check(actor.get_meta("key")=="thief","same character as selection")
	var before: Array = ui.game.history.duplicate()
	var rng_before: int = ui.game.rng.state
	road.destination = 498.
	road.set_process(true)
	for i in 48:
		await frames(1)
		seen[actor.get_meta("cel")]=true
	check(seen.has(1) and seen.has(2) and seen.has(3),"three distinct contact drawings")
	for i in 90:
		if not road.walking: break
		await frames(1)
	check(absf(road.road.x-498.)<.1,"walk ends at the requested point")
	var start_heading: float = road.road.heading
	for i in 96:
		road.orbit(TAU/96.)
		await frames(1)
		var target := Vector2(road.road.x+42.,23.)
		var projected: Vector2 = road.project_ground(target)
		check(road.ground_at(projected).distance_to(target)<.002,"mouse inverse during orbit")
		if not output.is_empty():
			var anchor: Vector3 = Vector3(target.x,0,target.y)*road.stage.STEP
			var pixel: Vector2 = road.stage.camera.unproject_position(anchor)
			check(pixel.distance_to(projected)<1.,"hardware and click target coincide")
	check(absf(road.road.heading-start_heading)<.0001,"same heading after a complete orbit")
	check(ui.game.history==before and ui.game.rng.state==rng_before,"orbit and motion do not resolve actions")
	road.walk_to("cart")
	await frames(20)
	check(ui.game.stage==Run.Stage.CART,"walk into parley")
	await frames(23)
	# Fixed decision fixtures, not the random hand of the preceding run.
	var g := Run.new(23,"",true)
	g.choose("pick_origin")
	g.choose("origin:thief")
	g.road.x = g.road.STOPS.cart
	g.choose("visit:cart")
	g.choose("cart_wager")
	g.choose("thief")
	var t = g.table
	t.trays[0]=[g.Items.STAMP,g.Items.HOOK,g.Items.GLOVE,g.Items.KISS]
	t.passes[1]=0
	t.hands[0]=[25,39,42,45,52,53]
	t.hands[1]=[26,0,1,2,3,4]
	latest(g)
	await frames(29)
	move("take_0")
	t.trays[1][t.choices[1]]=Run.Items.SCOPE
	await frames(23)
	move("cards")
	await frames(28)
	ui.world.get_child(0).focus_object("play_25|0")
	await frames(12)
	move("play_25")
	await frames(20)
	move("reveal:"+Run.Items.STAMP)
	await frames(15)
	check(t.last_reveal.is_empty(),"no advance reveal")
	move("compare")
	check(t.last_reveal==[27,26],"transformed faces revealed")
	await frames(48)
	g = Run.new(937,"",true)
	g.choose("pick_origin")
	g.choose("origin:thief")
	g.begin_chapter("借火驿道")
	g.stage=Run.Stage.CART
	g.road.npc="cart"
	g.start_battle(false)
	g.battle.cart_fight = true
	g.battle.formation=["thief"]
	check(g.choose("begin"),"board ready")
	latest(g)
	await frames(24)
	for action in ["basic:boss","defend","end_turn"]:
		move(action)
		await frames(54 if action=="end_turn" else 25)
	for place in ["第零行","明日总装厂","身后戏院","照常镇","枕下海","天王星·倒悬王庭"]:
		g=Run.new(411,"",true)
		g.choose("pick_origin")
		g.choose("origin:sheriff")
		g.begin_chapter(g.chapters.offered.front())
		g.begin_chapter(place)
		g.members.scavenger=Run.Characters.make("scavenger",g.rng,true)
		g.members.thief=Run.Characters.make("thief",g.rng,true)
		g.stage=Run.Stage.BOSS
		g.road.npc="boss"
		g.start_battle(false)
		check(g.choose("line:sheriff,scavenger,thief") and g.choose("begin"),"three against three")
		latest(g)
		await frames(44)
		var canvas = ui.world.get_child(0)
		check(canvas.stage.mono==(place=="明日总装厂"),"monochrome by scene")
		check(canvas.stage.cast.size()>=6,"all actors present")
		if place=="天王星·倒悬王庭":
			move("skill0:boss")
			await frames(25)
			move("basic:archer")
			await frames(23)
			move("end_turn")
			await frames(58)
	print("Paper stage, orbit, walk and six finales: ",errors," failures. Frames: ",index)
	quit(1 if errors>0 else 0)

func _initialize() -> void:
	call_deferred("tour")
