extends RefCounted

const Odds = preload("res://core/item_odds.gd")
const SCOPE := "小型古典望远镜"
const GLOVE := "魔术师手套"
const TICKET := "褪色的车票"
const HOOK := "袖口银钩"
const PURSE := "夹层钱袋"
const WRIT := "伪造的弃权书"
const DANCE := "最后一支舞"
const STAMP := "黑桃印章"
const FILE := "缺齿锉刀"
const COIN := "垫底铜板"
const COFFIN := "小纸棺"
const WEEPING := "哭泣的梅花A"
const JOKE := "荒谬笑话"
const DREAM := "尤利乌斯的梦境"
const CLAIM := "殡仪馆认领牌"
const COAT := "错号衣帽牌"
const CROWN := "替身的纸王冠"
const OBIT := "讣告铅字"
const VEIL := "送嫁黑纱"
const KISS := "沾泪的唇印"
const SHOE := "寡妇的舞鞋"
const REVEAL := [STAMP,FILE,COIN,COFFIN,CLAIM,CROWN,OBIT,VEIL,KISS,SHOE]
const LIVE_POOLS := {
	"common":[SCOPE,TICKET,STAMP,FILE,COIN,COFFIN],
	"theft":[HOOK,PURSE,CLAIM,COAT],
	"fraud":[GLOVE,WRIT,CROWN,OBIT],
	"lust":[DANCE,VEIL,KISS,SHOE]
}
const GLASS := "天秤"
const LEFT_HAND := "贪婪的左手"
const FUTURE := "简易的瓶中未来"
const DIE := "恒六骰子"
const GIFTS := [GLASS, DIE, LEFT_HAND, FUTURE]
const TABLE_GIFTS := [GLASS, LEFT_HAND, FUTURE]

static func owns(items: Array, gift: String) -> bool:
	return gift in items or (gift == GLASS and "沙漏" in items)
const SHORT := {
	JOKE:"标记一张手牌，花色点数不变。用它赢一轮，直接赢下整场。",
	DREAM:"双方扣牌后，盲选对手的一张余牌替换其出牌。整场每轮一次。",
	STAMP:"亮牌时把自己的方片印成黑桃。",
	FILE:"亮牌时，对手的 J、Q、K 降 1 点。",
	COIN:"亮牌时，自己的 2～6 加 2 点。",
	COFFIN:"你跳过成功，把自己的牌公开收回。对方先认领则归他。",
	WEEPING:"持有时加入通用池。选牌时，把自己一张手牌变成梅花 A。",
	CLAIM:"对手跳过成功，他打出的牌归你。",
	COAT:"下次选物前使用，交换双方刚选中的道具。",
	CROWN:"亮牌时，把自己打出的 J 戴成黑桃 A。",
	OBIT:"亮牌时，把对手打出的 A 改写成 10。",
	VEIL:"亮牌时，把对手的红桃改成梅花并降 1 点。",
	KISS:"双方都出红牌时，你的牌升 3 点，最高 A。",
	SHOE:"双方都出黑牌时，对手的牌降 3 点，最低 2。",
	SCOPE: "下次选物时，偷看对手选了哪件。魔术师手套能骗过它。",
	TICKET: "选牌时，弃一张手牌，再抽一张。",
	HOOK: "选牌时，用你的一张手牌换对手一张随机暗牌。",
	PURSE: "下次选物时，从对手的旧道具里随机偷一件。",
	GLOVE: "下次选物时，让对手看到四件假货。望远镜也会看错。",
	WRIT: "扣牌后暗用。若只有对手跳过，照扣次数，照常比牌。",
	DANCE: "指定红或黑。对手手里有这个颜色，就必须出这个颜色。"
}
const HELP := {
	WEEPING: "上桌者带着这件遗物，才有机会抽到它。选牌时指定自己的任意一张牌，变为梅花 A。",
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

static func offer(dist: Dictionary, rng: RandomNumberGenerator, live := false, weeping := false) -> Array:
	var used := {}
	var shown := []
	for i in 4:
		var kind := Odds.roll_category(dist, rng)
		if not used.has(kind):
			used[kind] = (LIVE_POOLS if live else POOLS)[kind].duplicate()
			# Only extend this seat's draft. Never change category weights or a shared pool.
			if live and weeping and kind == "common":
				used[kind].append(WEEPING)
		var pool: Array = used[kind]
		var j := rng.randi_range(0, pool.size() - 1)
		shown.append(pool[j])
		pool[j] = pool.back()
		pool.pop_back()
	return shown

static func disguise(real: Array, rng: RandomNumberGenerator, live := false) -> Array:
	var pool := []
	for group in (LIVE_POOLS if live else POOLS).values():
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
