extends RefCounted
## Personal, automatic effects. They never occupy inventory or equipment slots.
const MEAL_INTERVAL := 3
const BLOOD_PRICE := 3
const GREED_COINS := 100
const ENVY_STRAY_PERCENT := 25
const SLOTH_MISS_PERCENT := 25
const DESCRIPTIONS := {
	"暴怒":"战斗中造成与受到的伤害均翻倍。",
	"贪婪":"签下时得 100 金币。每次遇到有货的 NPC 都必须买货，买不起则本人死亡。",
	"嫉妒":"免受队友的直接伤害，但自己的攻击更容易误中队友。",
	"怠惰":"逃跑不增怯懦。主动出招有 25% 概率落空，行动点照扣。",
	"傲慢":"获胜后额外获得两件道具。收到战斗邀请时必须应战。",
	"色欲":"牌桌只出色欲类道具。交流与成交以生命付账，免付金币；可被命中的时候更易遭敌人锁定。",
	"暴食":"主动进食回满生命。每经三个新地点须额外吃一份食物，定期进食无收益，缺粮即饿死。"
}
static func has(person: Dictionary, sin_name: String) -> bool:
	return sin_name in person.get("curses",[])

static func bind(game, id: String, sin_name: String) -> void:
	var person: Dictionary = game.members[id]
	if not DESCRIPTIONS.has(sin_name) or has(person,sin_name): return
	if not person.has("curses"): person.curses = []
	person.curses.append(sin_name)
	match sin_name:
		"嫉妒": person.envy_pact = true
		"暴食": person.meal_due = MEAL_INTERVAL
		"贪婪": game.coins += GREED_COINS
		"色欲": person.table_classes = ["lust"]
