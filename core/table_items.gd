extends RefCounted

const Odds = preload("res://core/item_odds.gd")
const SCOPE := "小型古典望远镜"
const GLOVE := "魔术师手套"
# Temporary catalog entries are visibly identified as blanks in the playtest.
const POOLS := {
	"common": [SCOPE,"通用样品乙","通用样品丙","通用样品丁"],
	"fraud": [GLOVE,"欺诈样品乙","欺诈样品丙","欺诈样品丁"],
	"theft": ["偷窃样品甲","偷窃样品乙","偷窃样品丙","偷窃样品丁"],
	"lust": ["色欲样品甲","色欲样品乙","色欲样品丙","色欲样品丁"]
}

static func offer(dist: Dictionary, rng: RandomNumberGenerator) -> Array:
	var used := {}
	var shown := []
	for i in 4:
		var kind := Odds.roll_category(dist, rng)
		if not used.has(kind):
			used[kind] = POOLS[kind].duplicate()
		var pool: Array = used[kind]
		var j := rng.randi_range(0, pool.size() - 1)
		shown.append(pool[j])
		pool[j] = pool.back()
		pool.pop_back()
	return shown

static func disguise(real: Array, rng: RandomNumberGenerator) -> Array:
	var pool := []
	for group in POOLS.values():
		for id in group:
			if not real.has(id):
				pool.append(id)
	var fake := []
	for i in 4:
		var j := rng.randi_range(0, pool.size() - 1)
		fake.append(pool[j])
		pool[j] = pool.back()
		pool.pop_back()
	return fake
