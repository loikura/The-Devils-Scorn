extends RefCounted

const EYE := "屠夫的眼球"
const TOOTH := "哑童的乳牙"
const COUPON := "棺材铺的欠条"
const THREAD := "缝影人的黑线"
const VEIL := "新寡妇的面纱"
const JAR := "盛哭声的药瓶"
const BONE := "食盾蛾的蛹"
const WAX := "守灵人的蜡手"
const DESCRIPTIONS := {
	EYE:"在列车交易桌上找出夹层里的货；也可在战斗中取走敌人一半护盾。",
	TOOTH:"在列车交易时把乳牙放进收音筒，换一份交班暗号。",
	COUPON:"列车交易时抵掉一半整箱货款，向上取整。每箱限一张。",
	THREAD:"战斗中缝住一名敌人的影子，使其下次行动遭到缴械。",
	VEIL:"战斗中覆盖一名队友，让其得到场上存活敌人数 × 3 的护盾。",
	JAR:"战斗中收走一名队友的全部毒素，每收一点，给他两点护盾。",
	BONE:"战斗中吃光一名敌人的护盾，每两点盾换一点伤害，最多 8 点。",
	WAX:"在列车交流时隔着蜡手照抄桌角钥匙。原钥匙仍归走私犯。"
}
const VALUE := {EYE:32,TOOTH:11,COUPON:18,THREAD:23,VEIL:14,JAR:16,BONE:22,WAX:19}
const TABLE_ACTIONS := {"find_seam":EYE,"pay_tooth":TOOTH,"redeem_note":COUPON,"cast_key":WAX}
const COMBAT := [EYE,THREAD,VEIL,JAR,BONE]
const CASES := {
	"借火驿道":["无人的肉铺","肉铺的门早已钉死。橱窗里那颗眼球还会跟着客人转。","把干粮放上绞盘"],
	"昨日法庭":["失物认领庭","抽屉里伸出三只小手。书记员已经死了，它们还在递交失物。","替死人登一笔账"],
	"预葬墓园":["未亡人的嫁妆","棺盖上摆着三件嫁妆。新娘还在里面，一下一下替你数零钱。","替新娘守夜"]
}
var offers: Array = []
var taken := false
var found_seam := false
var discounted := false

func _init(seed_value: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value ^ 0x62C4B
	var talk := [TOOTH,COUPON,WAX]
	var fight := [THREAD,VEIL,JAR,BONE]
	offers = [EYE,talk[r.randi_range(0,talk.size()-1)],fight[r.randi_range(0,fight.size()-1)]]

static func price(item: String) -> int:
	return ceili(VALUE[item] * 0.75)

func side_offer(game) -> Dictionary:
	var actor: Dictionary = game.members[game.road.speaker]
	match game.road.chapter:
		"借火驿道":
			return {"item":EYE,"cost":"一份干粮","ready":"干粮" in actor.items}
		"昨日法庭":
			var judge: bool = actor.origin == "judge"
			return {"item":COUPON,"cost":"法官落印" if judge else "需纸和笔，耗一张纸","ready":judge or ("纸" in actor.items and "笔" in actor.items)}
		"预葬墓园":
			return {"item":VEIL,"cost":"3 生命","ready":actor.hp > 3}
	return {}

func choices(game) -> Dictionary:
	var out := {}
	if not taken:
		var deal := side_offer(game)
		if deal.get("ready",false): out["keep_vigil"] = CASES[game.road.chapter][2]
		for item in offers:
			if game.coins >= price(item): out["claim:"+item] = item
	out["shut_case"] = "合上橱窗"
	return out

func choose(game, action: String) -> void:
	if action == "keep_vigil":
		var actor: Dictionary = game.members[game.road.speaker]
		var item: String = side_offer(game).item
		match game.road.chapter:
			"借火驿道": actor.items.erase("干粮")
			"昨日法庭":
				if actor.origin != "judge": actor.items.erase("纸")
			"预葬墓园": actor.hp -= 3
		game.receive(game.road.speaker,[item])
		taken = true
		game.events.append({"借火驿道":"绞盘嚼完干粮，屠夫的眼球自己滚进你手里。","昨日法庭":"原告一栏的死人终于有了签名。书记员的手递出一张棺材铺的欠条。","预葬墓园":"天快亮时，你少了 3 点生命。新娘把面纱从棺缝里塞给你。"}[game.road.chapter])
	elif action.begins_with("claim:"):
		var item := action.trim_prefix("claim:")
		game.coins -= price(item)
		game.receive(game.road.speaker,[item])
		taken = true
		game.events.append("你留下 %d 枚棺钱。橱窗吞下另外两件，只把%s递给你。" % [price(item),item])
	game.stage = game.Stage.ROAD

func table_options(road, person: Dictionary) -> Dictionary:
	var actions := {}
	var bag: Array = person.items
	if road.tab == "trade":
		if EYE in bag and not found_seam: actions.find_seam = "让眼球看货箱夹层"
		if TOOTH in bag and road.TIP not in bag: actions.pay_tooth = "把乳牙放进收音筒"
		if COUPON in bag and not discounted and road.stock.size() >= 2: actions.redeem_note = "把欠条压到账本下"
	if road.tab == "talk" and WAX in bag and person.origin != "judge" and road.KEY in road.stock and road.KEY not in bag:
		actions.cast_key = "让蜡手按下钥匙齿痕"
	return actions

func use_on_table(game, action: String) -> void:
	var road = game.road
	game.members[road.speaker].items.erase(TABLE_ACTIONS[action])
	match action:
		"find_seam":
			found_seam = true
			road.stock.append(BONE)
			game.events.append("眼球停在一颗假铆钉上。走私犯抠出一枚食盾蛾的蛹，摆进待售货箱。")
		"pay_tooth":
			game.receive(road.speaker,[road.TIP])
			game.events.append("收音筒咬碎乳牙，吐出写着交班暗号的纸条。")
		"redeem_note":
			discounted = true
			game.events.append("账本认得死人的字。这箱货只收半价。")
		"cast_key":
			game.receive(road.speaker,[road.KEY])
			game.events.append("蜡手凝成一把侧门钥匙。桌上那把原封未动。")
	road.spend_patience(game)

static func battle_actions(battle) -> Dictionary:
	var out := {}
	for item in COMBAT:
		if item not in battle.roster[battle.turn].items: continue
		var ally: bool = item in [JAR,VEIL]
		for id in battle.living(0 if ally else 1):
			var u: Dictionary = battle.units[id]
			if item in [EYE,BONE] and u.guard <= 0: continue
			if item == JAR and u.toxin <= 0: continue
			if item == THREAD and u.has("disarmed"): continue
			out["relic:%s:%s"%[item,id]] = "%s → %s（1 点）" % [item,u.name]
	return out

static func use_in_battle(battle, item: String, target: String) -> void:
	var unit: Dictionary = battle.units[target]
	var actor: Dictionary = battle.units[battle.turn]
	battle.roster[battle.turn].items.erase(item)
	battle.ap -= 1
	match item:
		EYE:
			var guard := ceili(unit.guard / 2.0)
			unit.guard -= guard
			actor.guard += guard
		THREAD: unit.disarmed = true
		VEIL: unit.guard += 3*battle.living(1).size()
		JAR:
			unit.guard += 2*unit.toxin
			unit.toxin = 0
		BONE:
			var damage := mini(8,floori(unit.guard/2.0))
			unit.guard = 0
			battle._hit(target,damage)
	battle.journal.append("%s对%s用掉了%s。" % [actor.name,unit.name,item])
