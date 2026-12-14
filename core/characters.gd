extends RefCounted

const Items = preload("res://core/table_items.gd")
const LESSON := "手语基础教学"
const BELL := "驿站铜铃"
const DEMON_GIFT_PERCENT := 2 # One roll per scavenger start, independent of the number of items.
const ORIGINS := {
	"scavenger":["拾荒者","Scavenger","带 1–3 件随机道具独行。运气特别好时，其中一件会是恶魔的礼物。","Start alone with 1–3 random items. Rarely, one is a devil’s gift."],
	"sheriff":["傲慢的警长","Proud sheriff","傲慢很高。把警徽放上走私犯的货箱，就能逮捕他、没收货物。","High pride. Present your badge to arrest a smuggler and confiscate the cargo."],
	"thief":["扒手","Pickpocket","带盗贼手套。偷东西被抓免于枪决，罚款和其他代价照付。","Carry thief’s gloves. Getting caught stealing cannot lead to execution. Other penalties still apply."],
	"pacifist":["和平主义者","Pacifist","怯懦较高，较少遇到负面事件。极乐世界的陷阱对你较为少见。","High fear, fewer adverse encounters. Paradise is less likely to be a trap."],
	"judge":["法官","Judge","不能行骗或偷窃。擅长诉讼与政治交锋。","Cannot steal or deceive. Excels in litigation and politics."],
	"patient":["精神病人","Silent loner","无法说话、学习手语或招募队友。怯懦和傲慢不会增加。试试看岗哨守卫会不会被铜铃引开。","Cannot speak, learn signing or recruit. Fear and pride never rise. A bell might lure the watchman away."],
	"swindler":["欺诈师","Swindler","诈骗值高，但更容易引起怀疑。第一次可以骗得恶魔礼物，此后再骗，失败风险递增。","High fraud, distrusted in trade and theft. Trick the devil for a first gift; repeated attempts get riskier."],
	"plague":["瘟疫使者","Plague bearer","驿站与酒馆能治愈全队。攻击会波及敌我，出手前先看看同伴的血量。","Heals the party at inns and taverns. Attacks hit enemies and allies alike."]
}
# Fear, pride, luck, theft, fraud. Provisional starting stats for this playtest.
const STATS := {
	"scavenger":[15,15,70,15,10], "sheriff":[10,90,40,5,5], "thief":[60,30,55,80,20],
	"pacifist":[65,10,55,5,5], "judge":[15,55,45,0,0], "patient":[20,15,50,15,0],
	"swindler":[25,45,50,15,90], "plague":[20,35,45,10,10], "smuggler":[35,50,40,45,35]
}
const KITS := {
	"sheriff":["枪械","警徽"], "thief":["匕首","盗贼手套"], "pacifist":["盾牌","备用止血包"],
	"judge":["锤钝","纸","笔"], "patient":["匕首"], "swindler":["匕首","职业骗子手册"],
	"plague":["毒药","苦艾药膏"], "smuggler":["刀剑"]
}
const WEAPONS := {"刀剑":"sword","锤钝":"hammer","匕首":"dagger","弓弩":"bow","钩爪":"hook","毒药":"poison","长柄":"spear","枪械":"gun","盾牌":"shield","乐器·丧钟":"bell"}
const ACCESSORIES := {"亡者哀嚎":"行动结束时有 30% 概率自动防御","镜背银扣":"防御时按敌方存活人数额外加盾","锈迹斑斑的袖剑":"每次主动攻击后补刺一次","愚者的盾牌":"防御额外加盾，有时替队友挡刀或装死转移攻击","磨刀石":"武器伤害 +1","铁扣腕带":"防御护盾 +1","苦艾药膏":"止血包回复 +2"}
const RANDOM_POOL := ["纸","笔",LESSON,"干粮","磨刀石","铁扣腕带","苦艾药膏","备用止血包","匕首","刀剑","盗贼手套","职业骗子手册",BELL]

const COMMON := ["落井下石","屏息待机","虚晃一招"]
const FIXED := {"scavenger":"碎石","sheriff":"枪械","thief":"匕首","pacifist":"盾牌","judge":"锤钝","patient":"匕首","swindler":"匕首","plague":"毒药","smuggler":"刀剑"}
const SKILL_ITEMS := {"悲恸":"悲恸","昨日遗落的怀表":"此刻归你","止摆销":"封门","退件戳":"撤销处分","送葬钩":"勾回末席","守门人的门闩":"封门"}
const STAMP := "错印勘误章"
const NEW_POOL := ["纸","笔",LESSON,"干粮","锈迹斑斑的袖剑","愚者的盾牌","苦艾药膏","备用止血包","送葬钩",STAMP,"盗贼手套","职业骗子手册",BELL]

static func make(id: String, rng: RandomNumberGenerator, modern := true) -> Dictionary:
	var base: Array = STATS[id]
	var person := {"origin":id,"name":str(ORIGINS[id][0]) if ORIGINS.has(id) else "走私犯","fear":base[0],"pride":base[1],"luck":base[2],"theft":base[3],"fraud":base[4],"lust":0,
		"hp":28,"max_hp":28,"skills":[],"items":[],"gear":{"weapon":"","accessory":""},"burdens":[]}
	if id == "scavenger":
		var count := rng.randi_range(1,3)
		var pool := NEW_POOL.duplicate() if modern else RANDOM_POOL.duplicate()
		if rng.randi_range(1,100) <= DEMON_GIFT_PERCENT:
			person.items.append(Items.GIFTS[rng.randi_range(0,Items.GIFTS.size()-1)])
		while person.items.size() < count:
			person.items.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	else:
		person.items.assign(KITS[id])
	for item in person.items:
		if WEAPONS.has(item) and person.gear.weapon == "": person.gear.weapon = item
	if modern:
		person.gear = {"weapon":FIXED[id],"accessory":"","accessory2":"","skill_item":""}
		person.items.erase(FIXED[id])
		person.common = COMMON[rng.randi_range(0,COMMON.size()-1)]
	learn(person)
	return person

static func learn(person: Dictionary) -> void:
	if person.get("origin","") != "patient" and LESSON in person.items and "sign" not in person.skills:
		person.skills.append("sign")

static func grow(person: Dictionary, attribute: String, base: int) -> int:
	if person.get("origin","") == "patient" and attribute in ["pride","fear"]: return 0
	var before := int(person.get(attribute,0))
	var gain := maxi(1,ceili(base * (100-before) / 100.0))
	person[attribute] = mini(100,before+gain)
	return int(person[attribute])-before

static func base_item(item: String) -> String:
	return item.trim_prefix("精制·")

static func slot(item: String) -> String:
	if SKILL_ITEMS.has(item): return "skill_item"
	if WEAPONS.has(item): return "weapon"
	if ACCESSORIES.has(base_item(item)): return "accessory"
	return ""

static func weapon(person: Dictionary) -> String:
	if person.gear.weapon == "碎石": return "stone"
	return WEAPONS.get(person.gear.weapon,"unarmed")

static func loose_count(person: Dictionary,item: String) -> int:
	var count: int = person.items.count(item)
	if not person.has("common") and person.gear.weapon == item: count -= 1
	for kind in ["accessory","accessory2","skill_item"]:
		if person.gear.get(kind,"") == item: count -= 1
	return count

static func equipment_actions(members: Dictionary, owner: String) -> Array[String]:
	var actions: Array[String] = []
	if not members.has(owner) or not members[owner].has("gear"): return actions
	var gear: Dictionary = members[owner].gear
	var modern := gear.has("accessory2")
	if modern and STAMP in members[owner].items:
		for skill in COMMON:
			if members[owner].common != skill: actions.append("revise:%s:%s" % [owner,skill])
	for kind in gear:
		if modern and kind == "weapon": continue
		if gear[kind] != "": actions.append("remove:%s:%s" % [owner,kind])
	for source in members:
		var seen := {}
		for item in members[source].items:
			var kind := slot(item)
			if kind.is_empty() or seen.has(item): continue
			seen[item] = true
			if not gear.has(kind) or (modern and kind == "weapon"): continue
			if modern and kind == "accessory":
				if loose_count(members[source],item) < 1: continue
				if gear.accessory != "" and gear.accessory2 != "": continue
			if gear[kind] == item and (not modern or kind != "accessory"): continue
			if source != owner and loose_count(members[source],item) <= 0: continue
			actions.append("wear:%s:%s:%s" % [owner,source,item])
	return actions

static func equip(action: String, members: Dictionary) -> bool:
	var args := action.split(":")
	if args.size() < 3 or action not in equipment_actions(members,args[1]): return false
	var person: Dictionary = members[args[1]]
	if args[0] == "revise":
		person.items.erase(STAMP)
		person.common = args[2]
	elif args[0] == "remove":
		person.gear[args[2]] = ""
	else:
		var item := args[3]
		if args[1] != args[2]:
			members[args[2]].items.erase(item)
			person.items.append(item)
		var kind := slot(item)
		if kind == "accessory" and person.gear.has("accessory2") and person.gear.accessory != "": kind = "accessory2"
		person.gear[kind] = item
	return true
