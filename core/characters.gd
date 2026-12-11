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
const ACCESSORIES := {"磨刀石":"武器伤害 +1","铁扣腕带":"防御护盾 +1","苦艾药膏":"止血包回复 +2"}
const RANDOM_POOL := ["纸","笔",LESSON,"干粮","磨刀石","铁扣腕带","苦艾药膏","备用止血包","匕首","刀剑","盗贼手套","职业骗子手册",BELL]

static func make(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var base: Array = STATS[id]
	var person := {"origin":id,"name":str(ORIGINS[id][0]) if ORIGINS.has(id) else "走私犯","fear":base[0],"pride":base[1],"luck":base[2],"theft":base[3],"fraud":base[4],"lust":0,
		"hp":28,"max_hp":28,"skills":[],"items":[],"gear":{"weapon":"","accessory":""},"burdens":[]}
	if id == "scavenger":
		var count := rng.randi_range(1,3)
		var pool := RANDOM_POOL.duplicate()
		if rng.randi_range(1,100) <= DEMON_GIFT_PERCENT:
			person.items.append(Items.GIFTS[rng.randi_range(0,Items.GIFTS.size()-1)])
		while person.items.size() < count:
			person.items.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	else:
		person.items.assign(KITS[id])
	for item in person.items:
		if WEAPONS.has(item) and person.gear.weapon == "": person.gear.weapon = item
	learn(person)
	return person

static func learn(person: Dictionary) -> void:
	if person.get("origin","") != "patient" and LESSON in person.items and "sign" not in person.skills:
		person.skills.append("sign")

static func slot(item: String) -> String:
	if WEAPONS.has(item): return "weapon"
	if ACCESSORIES.has(item): return "accessory"
	return ""

static func weapon(person: Dictionary) -> String:
	return WEAPONS.get(person.gear.weapon,"unarmed")

static func equipment_actions(members: Dictionary, owner: String) -> Array[String]:
	var actions: Array[String] = []
	if not members.has(owner) or not members[owner].has("gear"): return actions
	var gear: Dictionary = members[owner].gear
	for kind in gear:
		if gear[kind] != "": actions.append("remove:%s:%s" % [owner,kind])
	for source in members:
		var seen := {}
		for item in members[source].items:
			var kind := slot(item)
			if kind.is_empty() or seen.has(item): continue
			seen[item] = true
			if gear[kind] == item: continue
			if source != owner and members[source].gear[kind] == item and members[source].items.count(item) == 1: continue
			actions.append("wear:%s:%s:%s" % [owner,source,item])
	return actions

static func equip(action: String, members: Dictionary) -> bool:
	var args := action.split(":")
	if args.size() < 3 or action not in equipment_actions(members,args[1]): return false
	var person: Dictionary = members[args[1]]
	if args[0] == "remove":
		person.gear[args[2]] = ""
	else:
		var item := args[3]
		if args[1] != args[2]:
			members[args[2]].items.erase(item)
			person.items.append(item)
		person.gear[slot(item)] = item
	return true
