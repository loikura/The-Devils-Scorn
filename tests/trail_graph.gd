extends SceneTree
## Exercise the authored routes without any RNG, art or UI prerequisites.
const Trail = preload("res://core/trail.gd")
const Chapters = preload("res://core/chapters.gd")
const Run = preload("res://core/run.gd")
const Replay = preload("res://core/replay.gd")
var failures := 0
var trips := 0

func verify(ok:bool,reason:String) -> void:
	if ok: return
	failures += 1
	if failures < 12: push_error(reason)

func trip(net,from:Vector2,to:Vector2,limit:float,region:String) -> void:
	var path: PackedVector2Array = net.route(from,to,limit)
	var context := "%s %s to %s" % [region, from, to]
	verify(not path.is_empty(),"Disconnected "+context)
	if path.is_empty(): return
	verify(path[-1].distance_to(to)<.01,"Missing endpoint "+context)
	var a := from
	for b in path:
		for i in 6:
			var point := a.lerp(b,i/5.)
			verify(point.x<=limit+.02,"Passed a locked checkpoint "+context)
			verify(net.closest(point).distance_to(point)<=Trail.RADIUS+.01,"Cut corner "+context)
		a = b
	trips += 1

func verify_region(region:String) -> void:
	var fork := region=="fork"
	var net = Trail.for_region(region,fork)
	var junctions := {}
	for segment in net.segments:
		for p in segment: junctions[p] = int(junctions.get(p,0))+1
	verify(net.segments.size()>=junctions.size(),"Needs a loop "+region)
	var alternate := false
	for id in net.addresses:
		var p: Vector2 = net.addresses[id]
		if absf(net.center(p.x)-p.y)>126.: alternate = true
		verify(absf(net.datum(p.x)-p.y)<.01,"Zero-depth arrival at "+id+" in "+region)
		verify(net.closest(p).distance_to(p)<.01,"Stop on road "+id+" in "+region)
		for id2 in net.addresses:
			if id!=id2: trip(net,p,net.addresses[id2],net.spine[-1].x,region)
	verify(alternate,"Second route without stops "+region)
	for reach in ([845.] if fork else [1135.,1745.,2200.,2290.,2385.]):
		for id in net.addresses:
			var p: Vector2 = net.addresses[id]
			if p.x<=reach: trip(net,p,net.spine[0],reach,region)
	var g = Run.new(71,"",true)
	g.choose("pick_origin")
	g.choose("origin:thief")
	if not fork: g.begin_chapter(region)
	var road = g.road.fork_map if fork else g.road
	for segment in net.segments:
		var point: Vector2 = segment[0].lerp(segment[1],.47)
		road.set_point(point)
		verify(absf(road.depth)<=2. and road.world_point().distance_to(point)<.01,"Reversible coordinates "+region)

func _initialize() -> void:
	for chapter in Chapters.REGIONS+Chapters.FINALS.keys()+["fork"]:
		verify_region(chapter)
	var game = Run.new(4064,"",true)
	game.choose("pick_origin")
	game.choose("origin:sheriff")
	game.road.set_point(game.road.site("watch"))
	# Ordinary depth, the opposite bank, and out-of-bounds legacy depth.
	game.road.set_point(Vector2(735.,game.road.trail.center(735.)))
	verify(game.road.nearby()!="watch","Cannot interact across a ravine")
	var legacy := game.replay_record()
	legacy.depth = 2.
	var old := Replay.restore(legacy)
	if old.has("run"):
		var actor = old.run.road
		var spot: Vector2 = actor.world_point()
		verify(actor.x==735. and spot.distance_to(actor.trail.closest(spot))<=Trail.RADIUS+.01,"Legacy saves cannot spawn off-map")
	else: verify(false,"Restore pre-network record")
	var replay := Replay.restore(game.replay_record())
	verify(replay.has("run") and replay.run.road.world_point().distance_to(game.road.world_point())<.01,"Branch replay")
	print("Trail graph: ",trips," complete journeys, ",failures," failures")
	quit(1 if failures>0 else 0)
