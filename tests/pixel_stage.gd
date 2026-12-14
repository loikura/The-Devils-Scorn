extends "res://tests/bell_stage.gd"
const Cast=preload("res://future/pixel_cast.gd")
const District=preload("res://battle_district.gd")
const Figure=preload("res://battle_figure.gd")

func run()->void:
	folder=OS.get_environment("BELL_STAGE_SHOTS")
	var visual:=DisplayServer.get_name()!="headless"
	if visual:
		root.content_scale_size=Vector2i(1280,540)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_position(Vector2i(-8500,-8500))
		DisplayServer.window_set_size(Vector2i(1280,540))
	var host:=Control.new()
	host.size=Vector2(1280,540)
	root.add_child(host)
	world=Control.new()
	world.name="World"
	world.size=host.size
	host.add_child(world)
	var index:=0
	for id in Run.Chapters.REGIONS:
		var role:String=Cast.TONES.keys()[index%8]
		var g=state([role],id)
		g.stage=Run.Stage.CREATURE
		g.road.npc="bell_warden"
		g.road.creatures.chapter_guardian=Run.Chapters.GUARDIANS[id]
		g.start_battle(false)
		g.battle.creature="bell_warden"
		check(g.choose("line:"+role) and g.choose("begin"),"guardian opens "+id)
		g.chapel=null
		var saved_rng:int=g.rng.state
		await present(g,"stage"+str(index))
		if District.FRAMES.has(id):check(current.stage.model.has_node("Landmark"),"local backdrop "+id)
		check(g.rng.state==saved_rng,"scene RNG "+id)
		if visual:
			var pawn=current.stage.cast[role]
			check(pawn.facing_index==2,"faces right "+id)
			# Each pawn idles on a role-specific clock. Check the exact expected
			# frame, matching shadow, current direction, and a whole gesture cycle.
			var seconds:float=pawn.walk_cycle+float(posmod(pawn.key.hash(),15))*.047
			var expected:=Cast.idle(role,2,seconds)
			check(pawn.ink.get_shader_parameter("drawing")==expected,"animated portrait "+role)
			check(pawn.penumbra.get_shader_parameter("drawing")==expected,"breathing shadow "+role)
			for gesture in [1,2,5,4,3]:
				var motion={"gesture":{role:gesture}}
				Figure.place(current.stage,role,role,Vector2(352,451),165.,1.,0.,false,false,0.,.8,motion)
				check(pawn.ink.get_shader_parameter("drawing")==Cast.combat(role,2,gesture),"gesture "+role)
				check(pawn.penumbra.get_shader_parameter("drawing")==Cast.combat(role,2,gesture),"gesture shadow "+role)
			Figure.place(current.stage,role,role,Vector2(352,451),165.,1.,0.,false,false,0.,.8)
			check(pawn.ink.get_shader_parameter("drawing")==Cast.frame(role,2,1),"attack "+role)
			check(pawn.penumbra.get_shader_parameter("drawing")==Cast.frame(role,2,1),"shadow "+role)
			var enemy=Figure.place(current.stage,"mirror_"+role,role,Vector2(852,351),165.,-1.,0.,false,false,.8,0.)
			check(enemy.ink.get_shader_parameter("drawing")==Cast.frame(role,3,3),"mirror recoil "+role)
		index+=1
	var wager=state(["sheriff"])
	check(wager.choose("chapel_wager") and wager.choose("sheriff"),"wager fixture")
	wager.table.trays[0]=[wager.Items.GLOVE,wager.Items.SCOPE,wager.Items.DANCE,wager.Items.COAT]
	await present(wager,"draft",28)
	check(wager.choose("take_0") and wager.choose("cards"),"deal")
	wager.table.hands[0]=[53,51,46,38,17,10]
	await present(wager,"cards",28)
	print("Pixel stages: ",errors," failures across ",index," districts")
	quit(1 if errors else 0)
