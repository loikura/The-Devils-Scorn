extends SceneTree
## Real Run.choose and screen refreshes with short demonstration setups.
## SCORN_FX_DIR is optional. No files or player settings are needed headlessly.
const Run = preload("res://core/run.gd")
var errors:=0
var folder:=""
var display:=false

func check(ok:bool,label:String)->bool:
	if not ok:
		push_error(label)
		errors+=1
	return ok

func pause(n:int)->void:
	for i in n:await process_frame

func shot(label:String)->void:
	if not display or folder=="":return
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	check(frame.save_png(folder.path_join(label+".png"))==OK,label)

func start(id:String,cart:=true,final:=""):
	var g:=Run.new(937,"",true)
	g.choose("pick_origin")
	g.choose("origin:"+id)
	g.begin_chapter(g.chapters.offered.front())
	if final!="": g.begin_chapter(final)
	g.stage=Run.Stage.CART if cart else Run.Stage.BOSS
	g.road.npc="cart" if cart else "boss"
	g.start_battle(false)
	var b=g.battle
	b.cart_fight=cart
	g.members[id].items.append("备用止血包")
	g.members[id].items.append("新寡妇的面纱")
	g.members[id].hp=19
	b.formation=[id]
	check(g.choose("begin"),id+" setup")
	current_scene.game=g
	current_scene.combat_category=""
	current_scene.draw_screen()
	await pause(3)
	return g

func execute(game,action:String,frame:int,label:String)->void:
	if not check(game.choose(action),"valid "+action):return
	current_scene.draw_screen()
	await pause(frame)
	await shot(label)

func crowd()->void:
	var g:=Run.new(411,"",true)
	g.choose("pick_origin")
	g.choose("origin:sheriff")
	g.begin_chapter(g.chapters.offered.front())
	g.begin_chapter("天王星·倒悬王庭")
	g.members.scavenger=Run.Characters.make("scavenger",g.rng,true)
	g.members.thief=Run.Characters.make("thief",g.rng,true)
	g.stage=Run.Stage.BOSS
	g.road.npc="boss"
	g.start_battle(false)
	check(g.choose("line:sheriff,scavenger,thief") and g.choose("begin"),"crowd setup")
	current_scene.game=g
	current_scene.draw_screen()
	await pause(3)
	await shot("15-倒悬王庭")
	await execute(g,"skill0:boss",24,"16-传唤令")
	check(g.battle.living(1).front()=="boss","formation changed")
	await execute(g,"basic:archer",13,"17-精准攻击")
	await execute(g,"end_turn",18,"18-王庭还击")
	await pause(60)

func run()->void:
	display=DisplayServer.get_name()!="headless"
	folder=OS.get_environment("SCORN_FX_DIR")
	if display:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
		DisplayServer.window_set_size(Vector2i(1440,810))
		DisplayServer.window_set_position(Vector2i(-8500,-8500))
		await pause(2)
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	var g=await start("thief")
	await execute(g,"basic:boss",13,"01-正面交锋")
	await execute(g,"defend",17,"02-防御")
	await execute(g,"heal",17,"03-止血")
	await execute(g,"end_turn",33,"04-敌方连击")
	await pause(36)
	var b=g.battle
	b.units.boss.hp=2
	b.units.boss.guard=0
	await execute(g,"basic:boss",13,"05-最后一击")
	if display: check(current_scene.world.has_node("LastStroke"),"terminal strike")
	await pause(35)
	check(not current_scene.world.has_node("LastStroke"),"terminal frame released")
	g=await start("scavenger")
	await execute(g,"skill0:boss",4,"06-抛石")
	await pause(9)
	await shot("07-全力石击")
	g=await start("sheriff")
	await execute(g,"skill1:boss",16,"08-当庭缴械")
	await execute(g,"basic:boss",11,"09-警长")
	g=await start("swindler")
	await execute(g,"skill1:boss",15,"10-虚报悬赏")
	g=await start("plague",false)
	await execute(g,"skill0:all",14,"11-瘟云")
	g=await start("sheriff",false,"明日总装厂")
	g.battle.units.guard.hp=1
	g.battle.units.guard.guard=0
	await execute(g,"basic:guard",13,"12-终章")
	await pause(40)
	check(not g.battle.living(1).has("guard"),"follower down")
	if display:
		var board=current_scene.world.get_child(0)
		check(not board.stage.cast.guard.visible,"fallen actor hidden")
		check(not board.hit_areas.has("basic:guard|guard"),"fallen target disabled")
	await shot("13-随从离场")
	await execute(g,"end_turn",24,"14-自动还击")
	await pause(99)
	await crowd()
	print("Cinematic encounter tests: ",errors," failures")
	quit(1 if errors else 0)

func _initialize()->void:call_deferred("run")
