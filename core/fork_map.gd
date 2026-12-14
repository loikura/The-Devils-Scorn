extends RefCounted
## A walkable transit scene. Every stop is optional, including the shrine.
const Trail = preload("res://core/trail.gd")
const STOPS := Trail.FORK
var trail:
	get: return Trail.for_region("",true)
var NAMES := {"fork_shrine":"岔路祭坛","fork_rest":"休整","fork_out":"离开岔路，前往终点路段"}
var depth := 0.0
var heading := 0.0
var x := 45.
var rest := ""
var spent := {}

func _init(branch: String) -> void:
	if branch in ["rest_inn","rest_tavern"]:
		rest = branch
		NAMES.fork_rest = "驿站" if rest == "rest_inn" else "酒馆"

func stop_name(stop: String) -> String: return NAMES[stop]
func limit() -> float: return STOPS.fork_out+45.
func crossed_blocker(_before: float,_after: float) -> String: return ""
func visible_on_map(stop: String) -> bool: return stop in STOPS and (stop != "fork_rest" or rest != "")
func accessible(stop: String) -> bool: return visible_on_map(stop) and not spent.has(stop)

func world_point() -> Vector2:
	return Vector2(x,trail.datum(x)+depth*Trail.DEPTH_UNIT)

func set_point(p: Vector2) -> void:
	x = p.x
	depth = (p.y-trail.datum(p.x))/Trail.DEPTH_UNIT

func site(stop: String) -> Vector2:
	return trail.addresses[stop]

func nearby() -> String:
	var here := world_point()
	var nearest := ""
	var best := 72. * 72.
	for id in STOPS:
		if absf(x-STOPS[id]) > 72. or not accessible(id): continue
		var gap := here.distance_squared_to(site(id))
		if gap <= best:
			best = gap
			nearest = id
	return nearest

func choices() -> Dictionary:
	var place := nearby()
	if place == "": return {}
	var out := {}
	out["visit:"+place] = NAMES[place]
	return out
