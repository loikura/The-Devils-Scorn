extends RefCounted

const EXCLUSIVE := {
	"scavenger":["全力石击","翻找掩体"], "sheriff":["传唤令","当庭缴械"],
	"thief":["顺手牵羊","借位脱身"], "judge":["宣读判词","封存证物"],
	"pacifist":["劝退前锋","为人挡刀"], "patient":["突然失踪","模仿姿势"],
	"swindler":["栽赃","虚报悬赏"], "plague":["瘟云","收回疫气"],
	"smuggler":["货箱掩护","偷梁换柱"], "guard":["架盾","推开前锋"],
	"archer":["点灯","呼叫支援"]
}
# Cost, target rule, player-facing effect.
const DATA := {
	"悲恸":[2,"self","免疫下一次直接攻击，不能叠加"],
	"此刻归你":[5,"ally","交给同伴一个额外行动回合"],
	"撤销处分":[1,"penalized","解除一名队友的待宣判、缴械、栽赃和判词"],
	"全力石击":[2,"foe","末位三倍威力，可能误伤身前同伴"],
	"翻找掩体":[1,"self","收手前每剩一点行动，多获一盾"],
	"传唤令":[1,"pull","把敌人拉到最前排"], "当庭缴械":[2,"disarm","目标下次少两点行动"],
	"顺手牵羊":[2,"steal","取走敌人全部护盾"], "借位脱身":[1,"swap","与相邻同伴换位"],
	"宣读判词":[2,"foe","目标下次主动攻击后承受三点伤害"], "封存证物":[2,"steal","把目标护盾封存为自己的盾"],
	"劝退前锋":[2,"front","将前排推到最后"],"为人挡刀":[1,"ally","代替队友承受下一次单体攻击"],
	"突然失踪":[2,"self","将自己移到末位并获得三盾"],"模仿姿势":[1,"foe","护盾提高至与目标相同"],
	"栽赃":[3,"frame","让目标的下一次单体普攻打中身前队友"],"虚报悬赏":[1,"foe","下一位击中目标的队友额外造成两点伤害"],
	"瘟云":[2,"all","向场上所有其他人散布毒雾"],"收回疫气":[1,"any","清除目标毒素，转为自己的护盾"],
	"货箱掩护":[1,"ally_self","给目标三盾并把自己推到前排"],"偷梁换柱":[1,"swap","与相邻同伴交换站位"],
	"架盾":[1,"self","获得三盾"],"推开前锋":[2,"front","将前排推到最后"],
	"点灯":[2,"ally","给同伴四盾"],"呼叫支援":[2,"pull","把敌人拉到最前排"],
	"落井下石":[2,"foe","本场己方每用过一次，伤害加一"], "屏息待机":[1,"self","结束行动，以剩余行动点换取护盾"],
	"虚晃一招":[1,"foe","移除目标两盾，若无盾则造成两点伤害"],
	"封门":[2,"disarm","封住对手去路，使其下次少两点行动并退至末位"],
	"勾回末席":[2,"rear","击中敌方末位并将其拉到前排"]
}
const OFFENSIVE := ["全力石击","落井下石","虚晃一招","勾回末席","瘟云"]
static func names(unit: Dictionary) -> Array:
	var result: Array = EXCLUSIVE[unit.role].duplicate()
	result.append(unit.common)
	if unit.item_skill != "": result.append(unit.item_skill)
	return result

static func targets(b, skill: String) -> Array:
	var side: int = b.units[b.turn].side
	var foes: Array = b.living(1-side)
	var allies: Array = b.living(side)
	match DATA[skill][1]:
		"self": return [b.turn]
		"ally": allies.erase(b.turn); return allies
		"ally_self": return allies
		"penalized": return allies.filter(func(id): return b.court_evidence.has(id) or b.units[id].has("disarmed") or b.units[id].has("framed") or b.units[id].has("sentence"))
		"any": return allies + foes
		"all": return ["all"]
		"rear": return [foes.back()]
		"front": return [foes.front()]
		"pull": foes.pop_front()
		"disarm": return foes.filter(func(id): return not b.units[id].has("disarmed"))
		"steal": return foes.filter(func(id): return b.units[id].guard > 0)
		"frame": return foes.filter(func(id): return b._ally_ahead(id) != "" and not b.units[id].has("framed"))
		"swap": return allies.filter(func(id): return absi(allies.find(id)-allies.find(b.turn)) == 1)
	return foes

static func use(b, skill: String, target: String) -> void:
	var actor: Dictionary = b.units[b.turn]
	var victim: Dictionary = b.units.get(target,{})
	var side: int = actor.side
	var own: Array = b.lines[side]
	var enemy: Array = b.lines[1-side]
	b.ap -= int(DATA[skill][0])
	b.journal.append("%s使用%s。" % [actor.name,skill])
	match skill:
		"悲恸":actor.grief=true
		"此刻归你":
			b.pending_borrow = target
			b.queue.push_front(target)
		"撤销处分":
			b.court_evidence.erase(target)
			for flag in ["disarmed","framed","sentence"]: victim.erase(flag)
		"全力石击":
			var power: int = b._stone_damage(target == b.living(1-side).back())
			var ahead: String = b._ally_ahead()
			if ahead != "" and b.rng.randi_range(0,99) < b.STONE_MISFIRE_PERCENT + (b.Curses.ENVY_STRAY_PERCENT if b.afflicted(b.turn,"嫉妒") else 0): target = ahead
			b._hit(target,power)
		"落井下石":
			b._hit(target,3 + int(b.common_uses[side]))
			b.common_uses[side] += 1
		"翻找掩体": actor.scrap = true
		"传唤令","呼叫支援","勾回末席":
			if skill == "勾回末席": b._hit(target,3)
			var row: Array = b.lines[victim.side]
			row.erase(target)
			row.push_front(target)
		"封门":
			victim.disarmed = true
			enemy.erase(target)
			enemy.append(target)
		"当庭缴械": victim.disarmed = true
		"封存证物","顺手牵羊": actor.guard += victim.guard; victim.guard = 0
		"借位脱身","偷梁换柱":
			var pos := own.find(target)
			own[own.find(b.turn)] = target
			own[pos] = b.turn
		"宣读判词": victim.sentence = true
		"虚报悬赏": victim.bounty = b.turn
		"劝退前锋","推开前锋": enemy.erase(target); enemy.append(target)
		"为人挡刀": victim.cover = b.turn
		"突然失踪": own.erase(b.turn); own.append(b.turn); actor.guard += 3
		"模仿姿势": actor.guard = maxi(actor.guard,victim.guard)
		"栽赃": victim.framed = true
		"瘟云":
			for id in b.living(1-side) + b.living(side):
				if id != b.turn and not (b.units[id].side == side and b.afflicted(id,"嫉妒")):
					b._hit(id,2)
					b.units[id].toxin += 1
					b.units[id].poison_by_party = side == 0
		"收回疫气": actor.guard += victim.toxin; victim.toxin = 0
		"货箱掩护": victim.guard += 3; own.erase(b.turn); own.push_front(b.turn)
		"架盾": actor.guard += 3
		"点灯": victim.guard += 4
		"屏息待机": actor.guard += b.ap * 2; b.ap = 0
		"虚晃一招":
			if victim.guard > 0: victim.guard = maxi(0,victim.guard-2)
			else: b._hit(target,2)
