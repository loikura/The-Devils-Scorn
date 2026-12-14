extends RefCounted
## One exploration area's patrol, passive encounter and finite inventories.
const BLOCKERS := ["gate","toll","bell_warden","boss"]
const BONUS_PER_THOUSAND := {"imp":1,"gate":20,"toll":70}
const PREMIUM := ["愚者的盾牌","送葬钩","错印勘误章"]
const ENEMIES := {"hound":["守墓犬","sword",13],"shade":["无主的影子","stone",14],"ghoul":["食尸鬼","hammer",17],"crow":["送葬鸦","bow",8],"widow":["缝嘴的老妇人","stone",12],"bride":["昨日的新娘","bell",16],"lost":["找不到墓碑的死人","stone",13],"digger":["掘墓者","hammer",36],"baby":["死寂宝宝","bell",19],"watchman":["守夜人","bell",30],"imp":["无心小鬼","stone",12],"toll":["截票差役","hammer",32],"bell_warden":["驿道收钟人","bell",44]}
var lots := {"imp":["纸","笔","干粮"],"gate":["干粮","备用止血包"],"toll":["铁扣腕带","备用止血包"]}
var imp_dead := false
var shared_bread := false
var toll_clear := false
var bell_clear := false
var streak := 0
var resolved := {}
var swift := {}
var chapter_guardian := ""

func must_defeat(place: String) -> bool:
	return chapter_guardian != "" and place in ["gate","toll","bell_warden"]

func may_flee(place: String) -> bool:
	return place != "boss" and not swift.has(place)

func fear_cost(person: Dictionary, place: String) -> int:
	if person.get("origin","") == "patient" or "怠惰" in person.get("curses",[]): return 0
	var base := 15 if place in ["court","bell_warden","pawn","dealer","digger"] else 5
	return mini(100-person.fear,base + 8*mini(streak,2))

func attempt(person: Dictionary, place: String) -> int:
	var gain := fear_cost(person,place)
	person.fear += gain
	streak += 1
	return gain

func resolve(place: String, fled: bool) -> void:
	if place == "": return
	if not fled and not resolved.has(place): streak = 0
	resolved[place] = true
	if place == "toll": toll_clear = true
	if place == "bell_warden": bell_clear = true

func _init(run_seed: int) -> void:
	var loot := RandomNumberGenerator.new()
	loot.seed = run_seed ^ 0x4AE3B7
	if loot.randi_range(1,100) <= 8: swift.toll = true
	for place in BONUS_PER_THOUSAND:
		if loot.randi_range(1,1000) <= BONUS_PER_THOUSAND[place]:
			lots[place].append(PREMIUM[loot.randi_range(0,PREMIUM.size()-1)])
	if loot.randi_range(1,100) <= 3: swift.bell_warden = true

func choices(game) -> Dictionary:
	var place: String = game.road.npc
	var out := {"creature_fight":"动手","road_leave":"退回驿道"}
	if must_defeat(place): return out
	if place == "imp":
		out.road_leave = "让它继续数东西，离开"
		if game.rules_version>=16 and game.chapters and game.road.finale=="" and not shared_bread and "干粮" in game.members[game.road.speaker].items:
			out.share_bread = "分它半块面包（耗一份干粮）"
		if not lots.imp.is_empty() and game.Road.Goods.LUNCHBOX in game.members[game.road.speaker].items:
			out.feed_imp = "拿饭盒换小鬼的余物（%s）" % "、".join(lots.imp)
		return out
	if may_flee(place): out.slip_past = game.flight_caption(place)
	if game.road.assaulted.has(place): return out
	if place == "bell_warden":
		if game.Characters.BELL in game.members[game.road.speaker].items: out.return_bell = "把刻有驿站印记的失铃还给收钟人"
		return out
	var person: Dictionary = game.members[game.road.speaker]
	if game.Road.TIP in person.items: out.toll_password = "出示岗哨交班暗号，让差役验票放行"
	return out
