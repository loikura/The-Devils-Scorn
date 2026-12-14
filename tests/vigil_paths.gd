extends SceneTree
## Exercise real atlas placement, including optional shop reservations, for
## both states of the stele. No profile, campaign or graphics device needed.
const World=preload("res://future/atlas_world.gd")
const Burial=preload("res://core/burial.gd")
const SEEDS=[0,1,2,4,7,10,19,64,83,127,313,777,1943,2771,66536,917131]
var failures:=0
var routes:=0
var segments:=0
var blocked:=0
var room_routes:=0
var visits:=0
var arrived:=""

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	if ok:return
	failures+=1
	push_error(msg)

func check_occlusion(w:World,tag:String)->void:
	# Put a probe pair either side of a real collision corner. Both ends
	# must be walkable and under normal interaction range. The segment's
	# midpoint lies strictly inside the obstacle, independent of clear().
	for r:Rect2 in w.paths.solids:
		for side in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
			var p:Vector2=r.get_center()+r.size*side*.5
			var left:Vector2=p+Vector2(.13,-.41)*side
			var right:Vector2=p+Vector2(-.41,.13)*side
			if not r.has_point((left+right)*.5):continue
			if not w.paths.free_at(left) or not w.paths.free_at(right):continue
			w.at=left
			w.targets["probe"]=right
			arrived=""
			check(not w.paths.clear(left,right) and not w.close_to("probe"),tag+" sees through "+str(r))
			w.arrive("probe")
			check(arrived.is_empty(),tag+" emitted a cross-wall interaction")
			w.targets.erase("probe")
			blocked+=1
			return
	check(false,tag+" no suitable obstruction")

func visit(yard:Burial)->Dictionary:
	var w:=World.new()
	w.yard=yard
	w.place=Burial.ROOM if yard.inside else Burial.REGION
	w.spawn=Vector2(0,4.5) if yard.inside else Vector2(0,16)
	w.size=Vector2(1280,540)
	w.stops=yard.visible_sites()
	if not yard.inside:
		for id in ["enter_chapel","cart","cabinet","watch","grave","cache","pawn","dealer","ash"]:
			w.stops[id]=id
	var tag:="%d %s "%[yard.seed_value,w.place]
	w.entered.connect(func(id):arrived=id)
	w.set_process(false)
	root.add_child(w)
	visits+=1
	check(w.at==w.spawn and w.paths.free_at(w.spawn),tag+"spawn")
	check(w.targets.size()==w.stops.size(),tag+"missing targets")
	var used:Array[Vector2]=[]
	for id in w.stops:
		if not w.targets.has(id):
			check(false,tag+id)
			continue
		var dest:Vector2=w.targets[id]
		var context:String=tag+id+" "+str(dest)
		for other in used:check(dest.distance_squared_to(other)>=3.24,context+" overlaps "+str(other))
		used.append(dest)
		check(w.paths.free_at(dest),context+" blocked")
		var steps:=w.paths.route(w.spawn,dest)
		w.at=w.spawn
		for step in steps:
			check(w.paths.clear(w.at,step),context+" blocked segment "+str(w.at)+" -> "+str(step))
			w.at=step
			segments+=1
		check(w.at.is_equal_approx(dest) and w.close_to(id),context+" unreachable")
		arrived=""
		w.arrive(id)
		check(arrived==id,context+" interaction missing")
		routes+=1
		if yard.inside:room_routes+=1
	check_occlusion(w,tag)
	var positions:=w.homes.duplicate()
	w.free()
	return positions

func run()->void:
	var layouts:={}
	for value in SEEDS:
		var yard:=Burial.new(value)
		var before:=visit(yard)
		layouts[before.hash()]=true
		yard.inside=true
		visit(yard)
		yard.inside=false
		yard.taken["box_0"]=true
		yard.discovered=true
		check(yard.visible_sites().has("digger") and not yard.visible_sites().has("stele"),"summon")
		var after:=visit(yard)
		for id in before:
			if yard.visible_sites().has(id):check(after.get(id)==before[id],"moved on return "+id)
		await process_frame
	check(layouts.size()>1,"uniform layout")
	check(visits==SEEDS.size()*3 and blocked==visits and room_routes>0,"incomplete coverage")
	print("VIGIL PATHS seeds=",SEEDS.size()," unique=",layouts.size()," maps=",visits," routes=",routes," indoor=",room_routes," segments=",segments," blocked interactions=",blocked," failures=",failures)
	quit(1 if failures else 0)
