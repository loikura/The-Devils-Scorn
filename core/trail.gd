extends RefCounted
## A single hand-authored network for paving, click travel, free movement and the map.
## X remains the chapter's recorded progress coordinate. Z is the view's second axis.
const STEP := .036
const RADIUS := 54.0
const DEPTH_UNIT := 360.
const STOPS := {"cabinet":145., "watch":735., "ash":970., "imp":1290., "toll":2175., "bell_warden":2265., "post":400., "court":1540., "grave":1860., "cache": 230., "cart": 570., "dealer":840., "pawn":2010., "gate": 1100., "inn":1380., "altar": 1710., "boss": 2350.}
const FORK := {"fork_shrine":230.,"fork_rest":490.,"fork_out":800.}
const NEAR := ["cache","dealer","ash","imp","court","pawn","bell_warden"]
# The first polyline visits every address. Each further line connects two of
# its junctions. The routes work in both directions. Overpasses
# are deliberately absent. Every intersection is a shared vertex.
const LAYOUTS := {
	"借火驿道":[
		[30,0, 100,0, 240,72, 400,-65, 498,-32, 570,-42, 675,-44, 750,-223, 888,-234, 1000,-96, 1100,0, 1210,13, 1300,159, 1460,207, 1610,178, 1750,-45, 1890,-144, 2010,-74, 2115,10, 2175,15, 2265,78, 2350,12, 2385,0],
		[100,0, 162,-151, 310,-197, 400,-65],
		[675,-44, 785,108, 928,89, 1000,-96],
		[1210,13, 1322,-120, 1467,-69, 1530,17, 1750,-45],
		[1750,-45, 1844,137, 1995,150, 2115,10]
	],
	"昨日法庭":[
		[30,0, 95,0, 178,-65, 287,-65, 333,84, 421,84, 498,9, 570,0, 633,0, 665,-201, 879,-201, 920,0, 1100,0, 1170,0, 1255,-166, 1370,-166, 1450,157, 1610,157, 1710,0, 1780,-165, 2000,-165, 2100,4, 2175,4, 2265,-58, 2350,17, 2385,17],
		[178,-65, 245,-229, 402,-229, 498,9],
		[633,0, 670,158, 893,158, 920,0],
		[1170,0, 1230,157, 1450,157],
		[1370,-166, 1603,-166, 1710,0],
		[1710,0, 1780,164, 2010,164, 2100,4]
	],
	"预葬墓园":[
		[30,0, 110,0, 170,-42, 260,-150, 368,-163, 498,-39, 570,-18, 634,-2, 743,180, 843,214, 970,147, 1045,28, 1100,0, 1195,-24, 1285,149, 1415,229, 1540,160, 1630,41, 1720,-129, 1860,-231, 1990,-181, 2070,-51, 2175,30, 2265,-9, 2350,-97, 2385,-97],
		[110,0, 206,130, 375,139, 498,-39],
		[634,-2, 713,-162, 871,-239, 972,-161, 1045,28],
		[1195,-24, 1280,-192, 1456,-160, 1505,-40, 1630,41],
		[1630,41, 1740,190, 1897,176, 1950,36, 2070,-51]
	],
	"明日总装厂":[
		[30,0, 130,0, 195,92, 338,92, 410,-35, 498,-35, 570,-35, 667,-35, 772,-201, 955,-201, 1100,0, 1180,0, 1330,-195, 1568,-195, 1670,0, 1740,0, 1850,176, 2040,176, 2175,0, 2265,0, 2350,-88, 2385,-88],
		[130,0, 216,-156, 361,-156, 410,-35],
		[667,-35, 762,159, 1006,159, 1100,0],
		[1180,0, 1240,150, 1580,150, 1670,0],
		[1740,0, 1850,-195, 2040,-195, 2175,0]
	],
	"天王星·倒悬王庭":[
		[30,0, 119,0, 212,119, 350,149, 498,0, 570,-25, 682,-180, 817,-232, 965,-172, 1100,0, 1208,172, 1360,244, 1558,213, 1687,38, 1788,-166, 1919,-228, 2050,-165, 2175,0, 2265,76, 2350,154, 2385,154],
		[119,0, 210,-164, 340,-189, 498,0],
		[570,-25, 675,153, 827,210, 999,143, 1100,0],
		[1100,0, 1226,-172, 1380,-248, 1577,-186, 1687,38],
		[1687,38, 1816,188, 1950,226, 2093,147, 2175,0]
	],
	"身后戏院":[
		[30,0, 100,0, 212,-106, 386,-82, 498,0, 570,0, 710,203, 824,166, 947,210, 1100,0, 1238,-210, 1389,-139, 1516,-217, 1660,7, 1805,174, 1944,98, 2080,191, 2175,0, 2265,-58, 2350,0, 2385,0],
		[100,0, 211,152, 320,179, 498,0],
		[570,0, 748,-163, 953,-139, 1100,0],
		[1100,0, 1318,176, 1501,143, 1660,7],
		[1660,7, 1777,-164, 1952,-194, 2175,0]
	],
	"第零行":[
		[30,0, 140,0, 197,-72, 308,-72, 370,61, 465,61, 498,18, 570,18, 646,18, 684,-188, 888,-188, 921,18, 1100,18, 1221,18, 1262,218, 1430,218, 1496,-106, 1706,-106, 1739,100, 1938,100, 1975,-157, 2102,-157, 2175,-8, 2265,87, 2350,87, 2385,87],
		[140,0, 177,216, 420,216, 465,61],
		[646,18, 686,222, 997,222, 1100,18],
		[1221,18, 1260,-222, 1460,-222, 1496,-106],
		[1706,-106, 1742,-256, 1925,-256, 1975,-157]
	],
	"照常镇":[
		[30,0, 92,0, 236,156, 366,114, 498,-5, 570,-20, 690,82, 782,-29, 879,-201, 1016,-147, 1100,-32, 1220,3, 1325,128, 1425,144, 1540,-85, 1660,-206, 1810,-172, 1944,35, 2066,68, 2175,16, 2265,-45, 2350,-131, 2385,-131],
		[92,0, 216,-132, 349,-95, 498,-5],
		[570,-20, 660,-155, 782,-29],
		[782,-29, 907,153, 1010,124, 1100,-32],
		[1220,3, 1320,-205, 1540,-85],
		[1540,-85, 1649,180, 1778,222, 1944,35]
	],
	"枕下海":[
		[30,0, 137,0, 227,-177, 333,-187, 416,-95, 498,13, 570,39, 729,153, 892,128, 991,-36, 1100,-97, 1233,-188, 1357,-173, 1470,3, 1592,211, 1740,231, 1878,104, 1969,-65, 2090,-126, 2175,-83, 2265,11, 2350,98, 2385,109],
		[137,0, 231,112, 352,147, 498,13],
		[570,39, 666,-132, 803,-188, 991,-36],
		[1100,-97, 1170,122, 1308,174, 1470,3],
		[1470,3, 1545,-124, 1721,-181, 1878,104]
	],
	"fork":[
		[30,0, 120,0, 230,-134, 386,-155, 490,-136, 674,18, 800,6, 845,6],
		[120,0, 240,103, 483,111, 674,18]
	]
}

static var cache := {}
var segments: Array[PackedVector2Array] = []
var spine := PackedVector2Array()
var addresses := {}
var offsets := {}
var side_paths := {}
var stops: Dictionary

static func for_region(chapter: String, fork: bool = false):
	var key := "fork" if fork else (chapter if LAYOUTS.has(chapter) else "借火驿道")
	if not cache.has(key): cache[key] = new(key)
	return cache[key]

func _init(key: String) -> void:
	for line in LAYOUTS[key]:
		var previous := Vector2(line[0],line[1])
		for i in range(2,line.size(),2):
			var current := Vector2(line[i],line[i+1])
			segments.append(PackedVector2Array([previous,current]))
			previous = current
		if spine.is_empty():
			for i in range(0,line.size(),2): spine.append(Vector2(line[i],line[i+1]))
	stops = FORK if key=="fork" else STOPS
	for id in stops:
		var x: float = stops[id]
		var point := Vector2(x,center(x))
		# An optional prize is on the other bank, not on the shortest line
		# to every compulsory encounter. A missed side path can be revisited.
		if id in ["watch","imp","cache","pawn","fork_rest"]:
			for segment in segments:
				var a := segment[0]
				var b := segment[1]
				if x<a.x or x>b.x: continue
				var z := lerpf(a.y,b.y,inverse_lerp(a.x,b.x,x))
				if absf(point.y-z)>128.:
					side_paths[x] = z-point.y
					point.y = z
					break
		addresses[id] = point
		var offset := 5.74 if id in NEAR else -6.27
		# Put houses behind the route, never in the parallel lane at a loop.
		var best := -INF
		var selected := offset
		for candidate in [offset,-offset,offset*.73,-offset*.73]:
			var z: float = point.y*STEP+candidate
			var score := minf(clearance(x*STEP,z),4.25) - maxf(0.,absf(z)-14.) - (.18 if candidate*offset<0 else .0)
			if score>best:
				selected = candidate
				best = score
		offsets[id] = selected

func center(x: float) -> float:
	for i in range(1,spine.size()):
		if x <= spine[i].x:
			var a := spine[i-1]
			var b := spine[i]
			return lerpf(a.y,b.y,clampf(inverse_lerp(a.x,b.x,x),0.,1.))
	return spine[-1].y

# Zero depth still designates the stop at this X in old replays and test
# fixtures. A smooth offset keeps the coordinate transform invertible.
func datum(x: float) -> float:
	var value := center(x)
	for station in side_paths:
		value += side_paths[station]*(1.-smoothstep(0.,70.,absf(x-station)))
	return value

func closest(p: Vector2) -> Vector2:
	var result := Vector2.ZERO
	var best := INF
	for edge in segments:
		var hit := Geometry2D.get_closest_point_to_segment(p,edge[0],edge[1])
		var score := hit.distance_squared_to(p)
		if score < best:
			result = hit
			best = score
	return result

func clearance(x: float,z: float) -> float:
	var p := Vector2(x,z)/STEP
	return p.distance_to(closest(p))*STEP

func clear_of_sites(x: float,z: float,margin: float) -> bool:
	for stop in addresses:
		var p: Vector2 = addresses[stop]*STEP + Vector2(0,offsets[stop])
		if p.distance_to(Vector2(x,z)) < margin + (1.6 if stop=="cart" else 0.): return false
	return true

# Free walking slides on either verge. The same graph that supplies the map
# is used for travel, with the hidden section cut off at the current encounter.
func constrain(p: Vector2,reach: float) -> Vector2:
	p.x = clampf(p.x,30.,reach)
	var anchor := closest(p)
	var result := anchor + (p-anchor).limit_length(RADIUS)
	result.x = clampf(result.x,30.,reach)
	return result

func route(origin: Vector2,goal: Vector2,reach: float) -> PackedVector2Array:
	var graph := AStar2D.new()
	var ids := {}
	var start := constrain(origin,reach)
	var finish := constrain(goal,reach)
	var endpoints := [start,finish]
	var distances := [INF,INF]
	var selected := [-1,-1]
	var touch := [Vector2.ZERO,Vector2.ZERO]
	var links := []
	for segment in segments:
		var a := segment[0]
		var b := segment[1]
		if a.x > b.x:
			a = segment[1]
			b = segment[0]
		if a.x >= reach: continue
		if b.x > reach: b = a.lerp(b,inverse_lerp(a.x,b.x,reach))
		for p in [a,b]:
			if not ids.has(p):
				ids[p] = ids.size()
				graph.add_point(ids[p],p)
		for i in 2:
			var snap := Geometry2D.get_closest_point_to_segment(endpoints[i],a,b)
			var distance := snap.distance_squared_to(endpoints[i])
			if distance < distances[i]:
				distances[i] = distance
				touch[i] = snap
				selected[i] = links.size()
		links.append([ids[a],ids[b]])
		graph.connect_points(ids[a],ids[b])
	if selected.has(-1): return PackedVector2Array()
	for i in 2:
		graph.add_point(ids.size()+i,touch[i])
		for node in links[selected[i]]: graph.connect_points(ids.size()+i,node)
	if selected[0]==selected[1]: graph.connect_points(ids.size(),ids.size()+1)
	var path := graph.get_point_path(ids.size(),ids.size()+1)
	if path.is_empty(): return path
	# The two off-axis points are already inside their first and last
	# capsules. Joining the next junction directly avoids a visible sidestep.
	path.remove_at(0)
	path[-1] = finish
	return path
