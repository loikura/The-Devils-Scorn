extends RefCounted
## Seeded chapter choices and one visit's persistent world state.
const LEGACY_REGIONS := ["借火驿道","昨日法庭","预葬墓园"]
const REGIONS := ["借火驿道","无针钟楼","昨日法庭","不散场马戏团","失页书库","赊命酒馆","断旗军营","黑蜡陈列馆","沉井铸币厂","预葬墓园"]
const GUARDIANS := {
	"借火驿道":"驿道收钟人", "无针钟楼":"报丧人", "昨日法庭":"先判官的回声", "不散场马戏团":"返场先生",
	"失页书库":"末页法师", "赊命酒馆":"笑面掌柜", "断旗军营":"狂战士", "黑蜡陈列馆":"塑像师",
	"沉井铸币厂":"铸币官", "预葬墓园":"留碑人"
}
const FINALS := {"明日总装厂":"零号总工","天王星·倒悬王庭":"执轨天王","身后戏院":"借胆人","第零行":"你好，世界！","照常镇":"西西弗斯","枕下海":"听针人"}
const WATCH := "昨日遗落的怀表"
const ASH := "旧章余灰·悔笔"
const REGULAR_COUNT := 2
var regular_count := REGULAR_COUNT
var visited: Array[String] = []
var offered: Array = []
var prior_all_killed := true
var prior_kills := 0
var seed_value: int

func _init(run_seed: int, version := 17) -> void:
	seed_value = run_seed
	# Independent of the encounter, loot and battle rollers. A replay must
	# agree on its length before the first choice is made.
	if version >= 18: regular_count = 3 + (("length|%d" % run_seed).hash() & 1)

func names_for_next() -> Array:
	var regular := LEGACY_REGIONS if regular_count == REGULAR_COUNT else REGIONS
	var pool: Array = FINALS.keys() if visited.size() >= regular_count else regular.duplicate()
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
	return visited.size() > regular_count

func heading() -> String:
	if visited.is_empty(): return REGIONS[0]
	return ("最终章" if final_chapter() else "第 %d 章" % visited.size()) + "　" + visited.back()
