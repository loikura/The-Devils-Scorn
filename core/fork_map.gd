extends RefCounted
## A walkable transit scene. Every stop is optional, including the shrine.
const STOPS := {"fork_shrine":230.,"fork_rest":490.,"fork_out":800.}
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

func nearby() -> String:
	for place in STOPS:
		if accessible(place) and Vector2(x-float(STOPS[place]),depth*60.).length() <= 72.: return place
	return ""

func choices() -> Dictionary:
	var place := nearby()
	if place == "": return {}
	var out := {}
	out["visit:"+place] = NAMES[place]
	return out
