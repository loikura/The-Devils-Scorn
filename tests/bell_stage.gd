extends SceneTree
## Read-only staging tests. Optional BELL_STAGE_SHOTS points to an existing
## capture folder. Only the test scene's own viewport is read.
const Run = preload("res://core/run.gd")
const Motion = preload("res://battle_motion.gd")
const Stage = preload("res://battle_stage.gd")
const Board = preload("res://encounter_view.gd")
var errors := 0
var current
var world:Control
var folder := ""

func check(ok:bool,label:String) -> void:
	if not ok:
		errors+=1
		push_error(label)

func state(party:Array,place:="预葬墓园"):
	var g:=Run.new(411,"",true)
	g.choose("pick_origin")
	g.choose("origin:"+party.front())
	g.begin_chapter(place)
	for i in range(1,party.size()):
		g.members[party[i]]=Run.Characters.make(party[i],g.rng,true)
	if g.chapel:
		g.stage=Run.Stage.CHAPEL
		check(g.choose("see:warden"),"meet bell keeper")
	else:
		g.stage=Run.Stage.BOSS
		g.road.npc="boss"
	return g

func start(party:Array,place:="预葬墓园"):
	var g=state(party,place)
	if g.chapel: check(g.choose("chapel_fight"),"start bell keeper encounter")
	else: g.start_battle(false)
	check(g.choose("line:"+",".join(party)) and g.choose("begin"),"choose formation")
	return g

func inspect(b) -> void:
	for frame in [Vector2(1280,540),Vector2(1280,720),Vector2(1810,540),Vector2(1280,600)]:
		var cells:=Stage.formation_layout(b,b.lines,frame)
		var party:Array=b.lines[0]
		for i in range(1,party.size()):
			var front:Dictionary=cells[party[i-1]]
			var rear:Dictionary=cells[party[i]]
			check(front.x>rear.x and front.y<rear.y,"party approaches the centre diagonally")
		for id in cells:
			var c:Dictionary=cells[id]
			check(c.y+80<frame.y and c.y-c.height>=82.,"header and labels clear "+id)
			var ally:bool=id in party
			check((c.x<frame.x*.5 and c.y>cells.boss.y) if ally else c.x>frame.x*.5,"opposite sides "+id)
			for other in cells:
				if other==id: continue
				var adjacent:Dictionary=cells[other]
				check(absf(c.x-adjacent.x)>.484*(adjacent.width+c.width),"distinct targets "+id)
		check(cells.boss.height>cells[party[0]].height*1.47,"boss presence")

func bells(party:Array,kind:String) -> void:
	var g=start(party)
	var b=g.battle
	if kind=="rebound": b.units[party[0]].guard=1
	elif kind=="disarm": b.units.boss.disarmed=true
	elif kind=="fallen": b.units[party[0]].hp=2
	var snapshot:=Motion.snapshot(b,g.history)
	check(g.choose("end_turn"),"play keeper turn")
	var beats:=Motion.track(b,snapshot,g.history)
	var clip:=Motion.edit(beats,snapshot.rows)
	check(beats.size()==4,"four beats with "+kind)
	if beats.size()!=4: return
	check(beats[3].start-beats[2].start>.27,"long pause before fourth")
	if kind=="rebound":
		check(beats[3].aims.keys()==["boss"] and beats[3].aims.boss.loss==6,"reflected bell")
	elif kind=="disarm":
		check(beats[3].style=="silence" and beats[3].aims.boss.hits==0,"interrupted bell")
	elif kind=="fallen":
		check(clip.fell.has(party[0]) and not beats[3].aims.has(party[0]),"no strikes on downed allies")
	else: check(beats[3].aims.size()==party.size(),"bell affects all")
	for id in b.units:
		var loss:=0
		for beat in beats: loss+=beat.aims.get(id,{}).get("loss",0)
		check(loss==snapshot.values[id].x-b.units[id].hp,"matches actual damage")

func present(g,label:String,frames:=5) -> void:
	if is_instance_valid(current):
		world.remove_child(current)
		current.queue_free()
	current=Board.new()
	current.game=g
	if g.stage==g.Stage.BATTLE: current.set_targets(g.options(),"basic")
	world.add_child(current)
	current.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in frames: await process_frame
	var chamber:bool=g.chapel!=null
	check(current.stage.in_nave()==chamber,"location persists "+label)
	check(current.stage.camera.projection==(Camera3D.PROJECTION_PERSPECTIVE if chamber else Camera3D.PROJECTION_ORTHOGONAL),"projection "+label)
	if chamber:
		check(current.stage.model.hall.battle,"fighting nave")
		check(current.stage.model.hall.t>0.,"animated candles")
	if folder!="" and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,"screenshot "+label)
		if chamber: check(current.stage.cast.get("host",current.stage.cast.get("boss")).key=="watchman","correct opponent")

func run() -> void:
	folder=OS.get_environment("BELL_STAGE_SHOTS")
	if DisplayServer.get_name()!="headless":
		root.content_scale_size=Vector2i(1280,540)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_position(Vector2i(-8500,-8500))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
		DisplayServer.window_set_size(Vector2i(1920,810))
		await process_frame
		await process_frame
	var host:=Control.new()
	host.size=Vector2(1280,540)
	root.add_child(host)
	world=Control.new()
	world.name="World"
	world.size=host.size
	host.add_child(world)
	var trio:=["sheriff","scavenger","thief"]
	for kind in ["rebound","normal","disarm","fallen"]:
		bells(trio,kind)
		if kind!="fallen": bells(["scavenger"],kind)
	var g=state(["scavenger"])
	check(g.choose("chapel_wager"),"wager entry")
	await present(g,"chairs")
	check(g.choose("scavenger"),"seated")
	await present(g,"offer")
	g=start(["scavenger"])
	inspect(g.battle)
	await present(g,"solo")
	check(g.choose("defend"),"shield")
	await present(g,"shield",10)
	check(g.choose("end_turn"),"ring")
	await present(g,"ringer",15)
	await present(g,"rebound",37)
	g=start(trio)
	g.chapel.pixel=false
	inspect(g.battle)
	await present(g,"trio")
	g=start(trio,"天王星·倒悬王庭")
	inspect(g.battle)
	await present(g,"king")
	print("Bell stage checks: ",errors," failures")
	quit(1 if errors else 0)

func _initialize() -> void:
	call_deferred("run")
