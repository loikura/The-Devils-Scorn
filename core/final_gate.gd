extends RefCounted
## The six strangers share the existing gate, wager, guard and verdict flow.
## Inspecting a gate never consumes a roll. Only a committed move may use run RNG.
const CHAPTERS = preload("res://core/chapters.gd")
const ENGINEER := "零号总工"
const KING := "执轨天王"
const BORROWER := "借胆人"
const PROGRAM := "你好，世界！"
const SISYPHUS := "西西弗斯"
const DREAMER := "听针人"
# Same two rule slots. Their appearance and name belong to this stranger.
const ENTOURAGE := {
	ENGINEER:["crane","铆钉起重机","点灯吊车","Rivet Crane","Lamp Crane"],
	KING:["moonlet","环带小行星","燃灯小行星","Ring Asteroid","Sunlit Asteroid"],
	BORROWER:["shade","借来的影子","吹灯影","Borrowed Shade","Candle Shade"],
	PROGRAM:["bit","零号进程","一号进程","Process 0","Process 1"],
	SISYPHUS:["pebble","上山石","下山石","Uphill Stone","Downhill Stone"],
	DREAMER:["pillow","守夜枕","梦灯枕","Night Pillow","Dream Pillow"]
}
static func follower(boss: String, id: String) -> String:
	if ENTOURAGE.has(boss): return ENTOURAGE[boss][1 if id=="guard" else 2]
	return "持盾侍卫" if id=="guard" else "提灯弩手"

const NOTE := "寄语·活在当下"
const TOP := "停止的不朽陀螺"
const STRANGERS := {
	ENGINEER:{
		"line":"修钟匠一路替你拧紧发条。「等明天装好，咱们再歇。」他胸腔里还躺着昨天的你。",
		"hint":"有人把今天写在了半块面包的包装纸上。",
		"answer":"展开小鬼的字条",
		"ending":"零号总工读完「活在当下」，第一次把手停了下来。你们一起看完了今天的日落。",
		"skill":"赶工：每轮砸向前排，伤害从 2 逐轮增加至 8。"
	},
	KING:{
		"line":"同行的孩子把星星穿在一根线上。「哪颗是你住的？」他倒过手，连大地也垂了下来。",
		"hint":"把走动的怀表贴在驿站铜铃上，听一颗比尘埃还小的星。",
		"answer":"以表作星，以铃作天",
		"ending":"执轨天王捧着那粒滴答作响的尘埃。你们走得很远，他还是没找着自己的王国。",
		"skill":"倒悬：前后排互换，再压向新前排。已有护盾跟人走。"
	},
	BORROWER:{
		"line":"一路挽着你的小个子忽然松了手。「你替我死一次好不好？」台下，满座都是你的脸。",
		"hint":"有底气的人，敢拿着碑上的名字叫住他。",
		"answer":"喝出他的死名",
		"ending":"借胆人认出了碑上的名字。你还没喊第二遍，连他的影子都逃出了剧院。",
		"skill":"借胆：让末位打向同伴。若你独行，借护卫之手。孤身时无计可施。"
	},
	PROGRAM:{
		"line":"抄写员坐在门槛上。「你好，世界！」他把你擦掉，又写了一遍。「你好，世界！」",
		"hint":"纸笔可以抄下交班暗号。永远相同的六点也能卡住这一行。",
		"answer":"改写第一行",
		"ending":"你在第一行留下了不变的答案。世界问候过自己，终于不再从头开始。",
		"skill":"零检验：逐人检查护盾。无盾受 4 点伤害，有盾只扣 1 盾。"
	},
	SISYPHUS:{
		"line":"赶路人请你搭把手。山顶只剩一步，他却笑了。「咱们昨天是不是也在这里见过？」",
		"hint":"回过头的人，才有机会捡到能划掉最后一步的灰。",
		"answer":"划去山顶那一步",
		"ending":"悔笔在山顶断了。西西弗斯自己走下山去。明早，他仍会来推他的石头。",
		"skill":"照常：从全部技能中抽一招合法招式。缴械能令他错过这次模仿。"
	},
	DREAMER:{
		"line":"补衣人低头替你缝好袖口。「轻一点。」针落在枕上，海底的鲸群全被震醒了。",
		"hint":"这里的玩具不会停。除非你从醒着的地方带来一件。",
		"answer":"放下停转的陀螺",
		"ending":"陀螺纹丝不动。听针人在海底睁开了眼睛。这一次，醒来的是做梦的人。",
		"skill":"针落成雷：所有 1～2 点直接伤害变三倍，双方都受影响。每次各送一针。"
	}
}

static func story(name: String) -> Dictionary:
	var row: Dictionary = STRANGERS[name]
	return {"name":name,"line":row.line,"hint":row.hint}

static func knows_name(game) -> bool:
	var person: Dictionary = game.members[game.road.speaker]
	return person.origin!="patient" and person.pride>=80 and (game.Letter.RUBBING in person.items or (game.Road.TIP in person.items and "无主碑拓" in person.items))

static func has_answer(game) -> bool:
	var items: Array = game.members[game.road.speaker].items
	match game.road.finale:
		ENGINEER: return NOTE in items
		KING: return CHAPTERS.WATCH in items and game.Characters.BELL in items
		BORROWER: return knows_name(game)
		PROGRAM: return game.Items.DIE in items or ("纸" in items and "笔" in items and game.Road.TIP in items)
		SISYPHUS: return CHAPTERS.ASH in items
		DREAMER: return TOP in items
	return false

static func answer(game) -> void:
	var name: String = game.road.finale
	var bag: Array = game.members[game.road.speaker].items
	if name==BORROWER and not game.pay_blood(game.road.speaker): return
	if name==SISYPHUS: bag.erase(CHAPTERS.ASH)
	if name==PROGRAM and game.Items.DIE not in bag: bag.erase("纸")
	game.finish(STRANGERS[name].ending)

static func has_top(chapter_seed: int) -> bool:
	var draw := RandomNumberGenerator.new()
	draw.seed = chapter_seed ^ 0x1754BA
	return draw.randi_range(1,256)==1

static func share_bread(game) -> void:
	var actor: String = game.road.speaker
	game.road.creatures.shared_bread = true
	game.members[actor].items.erase("干粮")
	game.receive(actor,[NOTE])
	game.events.append("小鬼咽下半块面包，在油纸上歪歪扭扭地写下「活在当下」。另一半留给了它昨天的影子。")
	if has_top(game.chapters.chapter_seed()):
		game.receive(actor,[TOP])
		game.events.append("一件旧玩具从油纸里滚了出来。你得到了「停止的不朽陀螺」。")
	game.stage = game.Stage.ROAD

static func borrowed_hands(b, allies: Array) -> void:
	var source: String = ""
	if allies.size()>1: source = allies.back()
	elif b.living(1).size()>1:
		for id in b.living(1):
			if id!="boss":
				source = id
				break
	if source=="":
		b.journal.append("借胆人伸出两只空手。台下没有人应声。")
		return
	# Preserve friendly fire, Envy and Wrath by resolving damage as the unwilling actor.
	b.turn = source
	b.journal.append("借胆人扯动了%s的提线。" % b.units[source].name)
	b._hit(allies.front(),b._weapon_power()*2)
	b.turn = "boss"

static func push_stone(b) -> void:
	var possible := {}
	for skill in b.Skills.DATA:
		if b.Skills.DATA[skill][0]>b.ap: continue
		var aims: Array = b.Skills.targets(b,skill)
		if not aims.is_empty(): possible[skill] = aims
	var move: String = possible.keys()[b.rng.randi_range(0,possible.size()-1)]
	var targets: Array = possible[move]
	var target: String = targets[b.rng.randi_range(0,targets.size()-1)]
	if move in b.Skills.OFFENSIVE and target!="all": target = b.intercept(target)
	b.Skills.use(b,move,target)
	if move in b.Skills.OFFENSIVE: b.after_attack(target)

static func take_turn(b) -> void:
	var allies: Array = b.living(0)
	var actor: Dictionary = b.units.boss
	if b.ap<4 or ((b.silenced_opening or (b.stolen and b.finale==BORROWER)) and b.round_no==1):
		b.journal.append("%s的招牌技被打断。" % b.finale)
	elif b.finale==SISYPHUS:
		push_stone(b)
	else:
		b.ap -= 4
		match b.finale:
			ENGINEER:
				var power := mini(8,2*b.round_no)
				b.journal.append("赶工。前排承受 %d 点冲击。" % power)
				b._hit(allies.front(),power)
			KING:
				var line: Array = b.lines[0]
				var i := line.find(allies.front())
				var j := line.find(allies.back())
				line[i] = allies.back()
				line[j] = allies.front()
				b.journal.append("王庭倒悬。前后排对调。")
				b._hit(allies.back(),4)
			BORROWER: borrowed_hands(b,allies)
			PROGRAM:
				b.journal.append("零检验。无盾者重写四格生命。")
				for id in allies:
					if b.units[id].guard>0: b.units[id].guard -= 1
					else: b._hit(id,4)
			DREAMER:
				b.journal.append("听针人落下一根针。")
				for id in allies: b._hit(id,1)
	# One follow-up at most. The borrower never strikes; taking the hook removes the follow-up.
	if not b._finished() and b.ap>0 and b.finale!=BORROWER and not b.stolen:
		b.basic_action(b.targets("boss",b.WEAPONS[actor.weapon][1]).front())
		b._finished()
	b.ap = 0
