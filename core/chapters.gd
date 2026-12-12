extends RefCounted
## Seeded chapter choices and one visit's persistent world state.
const REGIONS := ["借火驿道","昨日法庭","预葬墓园"]
const FINALS := {"明日总装厂":"零号总工","天王星·倒悬王庭":"执轨天王","身后戏院":"借胆人","第零行":"你好，世界！","照常镇":"西西弗斯","枕下海":"听针人"}
const WATCH := "昨日遗落的怀表"
const ASH := "旧章余灰·悔笔"
const REGULAR_COUNT := 2
var visited: Array[String] = []
var offered: Array = []
var prior_all_killed := true
var prior_kills := 0
var seed_value: int

func _init(run_seed: int) -> void:
	seed_value = run_seed

func names_for_next() -> Array:
	var pool: Array = FINALS.keys() if visited.size() >= REGULAR_COUNT else REGIONS.duplicate()
	for past in visited: pool.erase(past)
	var roller := RandomNumberGenerator.new()
	roller.seed = chapter_seed()
	var result := []
	for i in mini(2,pool.size()):
		result.append(pool.pop_at(roller.randi_range(0,pool.size()-1)))
	return result

func chapter_seed() -> int:
	return seed_value ^ ("|".join(visited)).hash()

func final_chapter() -> bool:
	return visited.size() > REGULAR_COUNT

func heading() -> String:
	if visited.is_empty(): return REGIONS[0]
	return ("最终章" if final_chapter() else "第 %d 章" % visited.size()) + "　" + visited.back()
