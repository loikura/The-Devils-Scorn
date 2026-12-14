extends SceneTree
## Real Run.choose and screen refreshes with short demonstration setups.
## SCORN_FX_DIR is optional. No files or player settings are needed headlessly.
const Run = preload("res://core/run.gd")
const Motion=preload("res://battle_motion.gd")
const Battle=preload("res://core/battle.gd")
const Stage=preload("res://battle_stage.gd")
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

func assert_cost(b,action:String,ap:int)->void:
	var old:=Motion.snapshot(b,[])
	if not check(b.choose(action),"actual action accepted "+action):return
	var rng_state:int=b.rng.state
	var pieces:=Motion.track(b,old,[action])
	if not check(not pieces.is_empty() and pieces[0].ap==ap,"shot charged "+str(ap)+" points"):return
	var clip:=Motion.edit(pieces,old.rows)
	clip.clock=.181
	var state:=Motion.pulse(clip)
	check(state.strike>0.,"motion at every cost")
	check((state.focus>0.)==(ap>=3),"only strong actions punch in")
	if ap<3:check(is_zero_approx(state.jump),"no camera shake")
	check(b.rng.state==rng_state,"read only animation")

func tiers()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=124
	var alone:=Run.Characters.make("scavenger",rng)
	var b:=Battle.new({"scavenger":alone},"scavenger",false,rng)
	b.formation=["scavenger"]
	b.start()
	assert_cost(b,"basic:guard",1)
	assert_cost(b,"skill0:boss",2)
	var swindler:=Run.Characters.make("swindler",rng)
	b=Battle.new({"swindler":swindler},"swindler",false,rng)
	b.formation=["swindler"]
	b.start()
	assert_cost(b,"skill0:boss",3)
	var thief:=Run.Characters.make("thief",rng)
	thief.gear.skill_item="昨日遗落的怀表"
	thief.initiative=-1
	b=Battle.new({"swindler":swindler,"thief":thief},"swindler",false,rng)
	b.formation=["swindler","thief"]
	b.start()
	assert_cost(b,"skill3:swindler",5)
	check(b.borrowed_turn and b.turn=="swindler","watch grants ally their turn")
	for identity in [b.Finale.ENGINEER,b.Finale.KING,b.Finale.PROGRAM,b.Finale.DREAMER,b.Finale.BORROWER]:
		b=Battle.new({"swindler":swindler,"thief":thief},"swindler",false,rng)
		b.formation=["swindler","thief"]
		b.finale=identity
		b.start()
		b.turn="boss"
		b.ap=5
		var old:=Motion.snapshot(b,[])
		b.Finale.take_turn(b)
		var pieces:=Motion.track(b,old,[])
		if not check(not pieces.is_empty(),"signature resolved "+identity): continue
		check(pieces.front().ap==4,"signature spends four points "+identity)
		if identity!=b.Finale.BORROWER: check(pieces.size()>1 and pieces[1].ap==1,"follow-up returns to ordinary VFX "+identity)
		for bounds in [Vector2(1280,540),Vector2(1280,720),Vector2(1810,540)]:
			var cells:=Stage.formation_layout(b,old.rows,bounds)
			check(cells.boss.height>1.41*cells.thief.height,"boss dominates "+identity)
			for key in cells:
				var c:Dictionary=cells[key]
				check(c.x-c.width*.5>0 and c.x+c.width*.5<bounds.x,"slot fits "+key)

func watch()->void:
	var g:=Run.new(411,"",true)
	g.choose("pick_origin")
	g.choose("origin:swindler")
	g.begin_chapter(g.chapters.offered.front())
	g.begin_chapter("枕下海")
	g.members.thief=Run.Characters.make("thief",g.rng,true)
	g.members.thief.gear.skill_item="昨日遗落的怀表"
	g.members.thief.initiative=-1
	g.stage=Run.Stage.BOSS
	g.road.npc="boss"
	g.start_battle(false)
	check(g.choose("line:swindler,thief") and g.choose("begin"),"watch formation")
	current_scene.game=g
	current_scene.draw_screen()
	await pause(4)
	await execute(g,"skill3:swindler",14,"19-此刻归你")
	await pause(37)
	await execute(g,"skill0:boss",12,"20-栽赃")

func signatures()->void:
	for place in ["明日总装厂","天王星·倒悬王庭","第零行","枕下海","身后戏院"]:
		var g=await start("sheriff",false,place)
		var b=g.battle
		# Isolate the real boss turn, so the captured beat is repeatable.
		b.queue=["boss","sheriff"]
		await execute(g,"end_turn",13,"终章招式-"+place)
		await pause(64)

func run()->void:
	tiers()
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
	await watch()
	await signatures()
	print("Cinematic encounter tests: ",errors," failures")
	quit(1 if errors else 0)

func _initialize()->void:call_deferred("run")
