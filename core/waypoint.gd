extends RefCounted
## A visit rolls once. UI reads title, text and options without advancing the RNG.
const Items = preload("res://core/table_items.gd")
enum Phase { DOOR, REWARD, TRAP, NOTARY, DONE }
const REWARDS := {
	"磨刀石":"持有者直接攻击伤害 +1", "备用止血包":"持有者可在战斗中使用止血包回复生命",
	"铁扣腕带":"持有者每次普通防御多得 1 盾", "苦艾药膏":"持有者使用止血包多回复 2 血"
}
# Prototype penalties of the false paradise. Bound to the signer.
const SINS := {
	"傲慢":"傲慢 +30", "嫉妒":"偷窃值 −20，生命 −3", "暴怒":"生命 −8",
	"怠惰":"首轮行动点 −1", "贪婪":"幸运 −20", "暴食":"最大生命 −6",
	"色欲":"怯懦 +25"
}
const ASH_OFFERS := [
	[Items.DIE, "致命赌约"], [Items.GLASS, "怠惰"], [Items.GLASS, "暴食"]
]
const Curses = preload("res://core/curses.gd")
var paired_curses := false
var phase: Phase
var title: String
var fake := false
var omen := false
var inspected := false
var choices: Array = []
var rng: RandomNumberGenerator

static func sample(pool: Array, count: int, random: RandomNumberGenerator) -> Array:
	var deck := pool.duplicate()
	for i in count:
		var j := random.randi_range(i, deck.size() - 1)
		var old = deck[i]
		deck[i] = deck[j]
		deck[j] = old
	deck.resize(count)
	return deck

func _init(notary: bool, random: RandomNumberGenerator, belongings: Array, trap_percent := 40, paired := false) -> void:
	rng = random
	paired_curses = paired
	if notary:
		title = "灰烬公证所"
		phase = Phase.NOTARY
		var available := []
		for offer in ASH_OFFERS:
			if not Items.owns(belongings, offer[0]): available.append(offer)
		if not available.is_empty():
			choices = sample(available, rng.randi_range(1, available.size()), rng)
	else:
		title = "极乐世界"
		phase = Phase.DOOR
		fake = rng.randi_range(0, 99) < trap_percent
		omen = rng.randi_range(0, 99) < (60 if fake else 20)

func description() -> String:
	match phase:
		Phase.DOOR:
			var promise := "让同行的每一个人痊愈，再从三件礼物里挑走一件。"
			if inspected:
				return promise + ("\n倒影比接待者先一步合掌。" if omen else "\n你注视水面，倒影随接待者一起合掌。")
			return promise
		Phase.REWARD: return "伤口已经愈合。取一件普通赠礼，继续前行。"
		Phase.TRAP: return "门在身后合拢。恶魔展开三张七宗罪条款，必须签下一张。"
		Phase.NOTARY:
			return "签约者亲领礼物，也亲自承担所列代价。" if not choices.is_empty() else "你已持有这里的全部礼物。"
	return ""

func options() -> Dictionary:
	var out := {}
	match phase:
		Phase.DOOR:
			if not inspected: out["inspect"] = "查看水中倒影"
			out["consent"] = "接受疗愈与赠礼"
			out["decline"] = "离开"
		Phase.REWARD, Phase.TRAP, Phase.NOTARY:
			for i in choices.size():
				var label: String
				match phase:
					Phase.REWARD: label = "%s（%s）" % [choices[i], REWARDS[choices[i]]]
					Phase.TRAP: label = "%s（%s）" % [choices[i], (Curses.DESCRIPTIONS if paired_curses else SINS)[choices[i]]]
					Phase.NOTARY:
						var offer: Array = choices[i]
						var price: String = (Curses.DESCRIPTIONS if paired_curses else SINS).get(offer[1], "赌局最终判负则旅程结束")
						label = "%s · %s（%s）" % [offer[0], offer[1], price]
				out["pick_%d" % i] = label
			if phase == Phase.NOTARY: out["decline"] = "拒绝签约，继续前行"
	return out

func choose(action: String, game) -> bool:
	if not options().has(action): return false
	match action:
		"inspect":
			inspected = true
			return true
		"consent":
			if fake:
				phase = Phase.TRAP
				choices = sample(SINS.keys(), 3, rng)
			else:
				for person in game.members.values():
					person.hp = person.max_hp
				phase = Phase.REWARD
				choices = sample(REWARDS.keys(), 3, rng)
			return true
		"decline":
			game.events.append("你离开了%s。" % title)
		_:
			var pick = choices[int(action.trim_prefix("pick_"))]
			var person: Dictionary = game.members[game.leader]
			match phase:
				Phase.REWARD:
					person.items.append(pick)
					game.events.append("全队痊愈，%s带走了%s。" % [person.name, pick])
				Phase.TRAP:
					if paired_curses: Curses.bind(game,game.leader,pick)
					else: _bind(person,pick)
					game.events.append("%s签下%s：%s。" % [person.name, pick, (Curses.DESCRIPTIONS if paired_curses else SINS)[pick]])
				Phase.NOTARY:
					game.give_gift(game.leader, pick[0])
					if paired_curses and Curses.DESCRIPTIONS.has(pick[1]): Curses.bind(game,game.leader,pick[1])
					else: _bind(person, pick[1])
					game.events.append("%s取得%s，签下%s。" % [person.name, pick[0], pick[1]])
	phase = Phase.DONE
	return true

func _bind(person: Dictionary, clause: String) -> void:
	if not person.has("burdens"): person.burdens = []
	person.burdens.append(clause)
	match clause:
		"致命赌约": person.fatal_pact = true
		"傲慢":
			if person.get("origin","") != "patient": person.pride = mini(100, person.pride + 30)
		"嫉妒":
			person.theft = maxi(0, int(person.get("theft", 0)) - 20)
			person.hp = maxi(1, person.hp - 3)
		"暴怒": person.hp = maxi(1, person.hp - 8)
		"贪婪": person.luck = maxi(0, person.luck - 20)
		"暴食":
			person.max_hp = maxi(1, person.max_hp - 6)
			person.hp = mini(person.hp, person.max_hp)
		"色欲":
			if person.get("origin","") != "patient": person.fear = mini(100, person.fear + 25)
