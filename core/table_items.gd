extends RefCounted

const Odds = preload("res://core/item_odds.gd")
const SCOPE := "小型古典望远镜"
const GLOVE := "魔术师手套"
const TICKET := "褪色的车票"
const HOOK := "袖口银钩"
const PURSE := "夹层钱袋"
const WRIT := "伪造的弃权书"
const DANCE := "最后一支舞"
const GLASS := "天秤"
const LEFT_HAND := "贪婪的左手"
const FUTURE := "简易的瓶中未来"
const DIE := "恒六骰子"
const GIFTS := [GLASS, DIE, LEFT_HAND, FUTURE]
const TABLE_GIFTS := [GLASS, LEFT_HAND, FUTURE]

static func owns(items: Array, gift: String) -> bool:
	return gift in items or (gift == GLASS and "沙漏" in items)
const SHORT := {
	SCOPE: "下次选物时，偷看对手选了哪件。魔术师手套能骗过它。",
	TICKET: "选牌时，弃一张手牌，再抽一张。",
	HOOK: "选牌时，用你的一张手牌换对手一张随机暗牌。",
	PURSE: "下次选物时，从对手的旧道具里随机偷一件。",
	GLOVE: "下次选物时，让对手看到四件假货。望远镜也会看错。",
	WRIT: "扣牌后暗用。若只有对手跳过，照扣次数，照常比牌。",
	DANCE: "指定红或黑。对手手里有这个颜色，就必须出这个颜色。"
}
const HELP := {
	SCOPE: "留到下次选物时使用，查看对手选中的道具。手套可以伪造结果。",
	GLOVE: "留到下次选物时使用，把自己的候选和选中结果显示为四件不同的假道具。",
	TICKET: "选牌时弃自己一张牌，再从完整牌池补一张。",
	HOOK: "选牌时用自己一张牌，交换对手随机一张暗牌。",
	PURSE: "留到下次选物时使用，随机偷一件旧库存，下小轮可用。扑空也会消耗。",
	WRIT: "扣牌后暗用。若只有对手跳过，照扣对手次数并强制亮牌。",
	DANCE: "选牌时指定红色或黑色。若对手手里有该颜色，只能从中出牌。"
}
# Temporary catalog entries are visibly identified as blanks in the playtest.
const POOLS := {
	"common": [SCOPE,TICKET,"通用样品丙","通用样品丁"],
	"fraud": [GLOVE,WRIT,"欺诈样品丙","欺诈样品丁"],
	"theft": [HOOK,PURSE,"偷窃样品丙","偷窃样品丁"],
	"lust": [DANCE,"色欲样品乙","色欲样品丙","色欲样品丁"]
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
