extends RefCounted
## The graveyard is one seeded visit. Independent draws protect the streets,
## grave loot and key roll from menus, animations, reroutes and revisits.
const REGION:="预葬墓园"
const ROOM:="闹鬼公寓"
const SHOVEL:="掘墓者的铲子"
const TONGUE:="鲜红的舌头"
const SUIT:=preload("res://core/table_items.gd").WEEPING
const Relics:=preload("res://core/combat_relics.gd")
const KEY:="墓园钥匙"
const DESCRIPTIONS={
	KEY:"东边铁门的钥匙。队伍共用，回访时仍有效。",
	SHOVEL:"可挖开松动的墓土。碑前还有一处新土。",
	TONGUE:"商人收购。缝嘴的老妇人也在找它。",
	"白色悼花":"据说有人找不到自己的墓碑。",
	"婚宴账页":"旧公寓里找出的婚期，墨迹还没干。",
	"口信·新郎的名字":"新郎名叫禾生。南门的小鬼打听过他。",
	"悲恸":"装备后花 2 行动点，免疫下一次直接攻击。"
}
const ICONS={"hound":"守墓犬","lost":"找不到墓碑的死人","shade":"无主的影子","crow":"送葬鸦","imp":"无心小鬼","widow":"缝嘴的老妇人","ghoul":"食尸鬼","bride":"昨日的新娘","digger":"掘墓者","baby":"死寂宝宝"}
const HEIGHT={"imp":1.25,"hound":.88,"lost":1.74,"crow":.81,"widow":1.65,"bride":1.89,"shade":1.8,"ghoul":1.34,"baby":1.39,"digger":3.25}
const BASE={"enter_chapel":Vector2(0,-14),"flat":Vector2(-15,-9),"stele":Vector2(15,-9),"gate_out":Vector2(21,1),"lodge":Vector2(11,9),"flower":Vector2(-14,10),"coffin":Vector2(14.8,10.4),"grave":Vector2(5,-12),"cart":Vector2(-19,5),"cabinet":Vector2(-9,12),"pawn":Vector2(-11,-6),"dealer":Vector2(17,6),"ash":Vector2(-7,12),"door":Vector2(0,5.6),"diary":Vector2(-3.6,-2.8),"dresser":Vector2(4.4,1)}
const COMMON=["笔","干粮","备用止血包","纸","铁扣腕带","饿鬼的饭盒","盛哭声的药瓶","余烬火柴","手语基础教学"]
const QUESTS={
	"lost":"我的碑上该有朵白花。替我去西南的花摊挑一朵，好吗？",
	"bride":"花轿一直没来。西北那幢公寓里，还有一本写着婚期的旧账。",
	"widow":"她在掌心比出一张嘴，手指跑了几步，又比了一把铲子。",
	"imp":"它在手里来回抛着一枚铜币。",
	"shade":"它学着你的动作。只有脚下的影子，指向了另一块碑。",
	"crow":"它把一小截红线缠在爪上，警觉地打量着你。",
	"hound":"一只耳朵竖了起来。它守着墓道，没有追你的意思。",
	"ghoul":"它嘴里嚼着什么，从齿间漏出一声模糊的晚安。"
}
var seed_value:int
var inside:=false
var names:Dictionary={}
var people:Dictionary={}
var positions:Dictionary={}
var sites:Dictionary={}
var loot:Dictionary={}
var indoor:Dictionary={}
var taken:Dictionary={}
var answered:Dictionary={}
var active:=""
var page:=""
var line:=""
var reward_count:=0
var key_at:=3
var unlocked:=false
var discovered:=false
var dreaming:=true
var caught:=false
var rising:=false
var rng:=RandomNumberGenerator.new()
var attack_id:=""
var assigned:=""
var rumor:=false


func pick(items:Array):
	return items[rng.randi_range(0,items.size()-1)]

func draw(items:Array):
	return items.pop_at(rng.randi_range(0,items.size()-1))

func add(id:String,title:String,p:Vector2,items:=[],room:=false)->void:
	names[id]=title
	positions[id]=p
	if not items.is_empty():loot[id]=items
	if room:indoor[id]=true

func actor(id:String,kind:String,p:Vector2,room:=false)->void:
	add(id,ICONS[kind],p,[pick(COMMON)],room)
	people[id]=kind
	if rng.randi_range(1,100)<=17:loot[id].append(SHOVEL)

func _init(run_seed:int)->void:
	seed_value=run_seed
	rng.seed=run_seed^0x5BA347
	key_at=1 if rng.randi_range(1,100)<=20 else (2 if rng.randi_range(0,1)==0 else 3)
	for id in BASE:positions[id]=BASE[id]
	for id in ["gate_out","flat","stele","lodge","flower","coffin","door","diary","dresser"]:
		add(id,{"gate_out":"墓园后门","flat":"闹鬼公寓","stele":"奇怪的石碑","lodge":"掘墓者的小屋","flower":"废弃花摊","coffin":"掩身的空棺","door":"回到墓园","diary":"婚宴账簿","dresser":"歪斜的衣柜"}[id],BASE[id],[],id in ["door","diary","dresser"])
	loot.lodge=[SHOVEL]
	loot.flower=["白色悼花"]
	loot.diary=["婚宴账页"]
	loot.dresser=[pick(COMMON)]
	var western:=[Vector2(-18,10),Vector2(-16,3),Vector2(-19,-2),Vector2(-9,2),Vector2(-12,6)]
	var memorial:=[Vector2(-3.5,-12),Vector2(-8,-6),Vector2(3,-9),Vector2(2,-3)]
	var south:=[Vector2(-3.,12.9),Vector2(3,12),Vector2(-6,9),Vector2(6,13),Vector2(-2,6)]
	var east:=[Vector2(19,-13),Vector2(9,-2),Vector2(18,-4),Vector2(13,-6),Vector2(10,3),Vector2(20,6),Vector2(6,6),Vector2(10,-12)]
	var flat:=[Vector2(-4.5,2.4),Vector2(2.1,-2.6),Vector2(-1,0.)]
	actor("lost","lost",draw(memorial))
	actor("imp","imp",draw(south))
	actor("bride","bride",draw(flat),true)
	if rng.randi_range(0,3)>0:actor("widow","widow",draw(western))
	actor("ghoul","ghoul",draw(east))
	actor("crow","crow",draw(western))
	actor("hound","hound",draw(east))
	actor("shade","shade",draw(flat),true)
	assigned="ghoul"
	for j in rng.randi_range(3,5):
		var pool:Array=[south,east,western,east,memorial][j]
		var kind:String=pick([["imp"],["ghoul","hound"],["shade","crow"],["crow","hound"],["crow","shade"]][j])
		var id:="local_"+str(j)
		actor(id,kind,draw(pool))
		names[id]=["丢了影子的小鬼","跛脚的"+ICONS[kind],"守丧的"+ICONS[kind],"白瞳"+ICONS[kind],"戴孝的"+ICONS[kind]][j]
	positions.watch=draw(south)
	for j in 4:
		var pool:Array=[south,western,east,memorial][j]
		var contents:=[pick(COMMON)]
		if j%2==0:contents.append(pick(["干粮","食盾蛾的蛹","备用止血包","棺材铺的欠条"]))
		add("box_"+str(j),["送葬人的包裹","朽木匣","生锈的铁箱","遗落的花篮"][j],draw(pool),contents)
	for j in 2:add("soil_"+str(j),"松动的墓土",draw(east),[pick(["纸新郎","磨刀石","干粮","亡铃的舌头"])])
	actor("digger","digger",Vector2(13.5,-8.7))
	actor("baby","baby",Vector2(-3,9))
	loot.baby=[TONGUE]
	loot.digger=[]
	positions.cache=Vector2(-7.,8.)

func visible_sites()->Dictionary:
	var out:={}
	for id in names:
		if taken.has(id) or indoor.has(id)!=inside:continue
		if id=="digger" and not discovered:continue
		if id=="baby":continue
		if id=="stele" and discovered:continue
		out[id]=names[id]
	return out

func goals(game)->Array:
	var out:Array=people.keys()
	out.append_array(["cart","watchman"]+game.road.shops)
	return out

func bag_snapshot(game)->Dictionary:
	var all:={}
	for actor_id in game.members:
		for item in game.members[actor_id].items:all[item]=all.get(item,0)+1
	return all

func check_gain(game,was:Dictionary,action:String,old_stage:int)->void:
	if unlocked or old_stage==game.Stage.ORIGIN or old_stage==game.Stage.FORK or old_stage==game.Stage.CHAPTER_CHOICE:return
	if action.get_slice(":",0) in ["revise","wear","remove","improve","burn_ash","pledge","speak"]:return
	if old_stage==game.Stage.BATTLE:return
	# Battle rewards are counted once when the outcome is accepted, including boss loot.
	if game.stage==game.Stage.VERDICT or (game.stage==game.Stage.SPOILS and game.spared):return
	var now:=bag_snapshot(game)
	for item in now:
		if now[item]>int(was.get(item,0)):
			reward_count+=1
			if reward_count>=key_at:
				unlocked=true
				game.events[-1]=str(game.events[-1])+"　还找到了一把墓园钥匙。"
			return

func take(game,items:Array,gold:=0)->void:
	game.receive(game.road.speaker,items)
	game.coins+=gold
	game.events.append("得到"+"、".join(items)+("，另有 %d 枚金币。"%gold if gold else "。"))

func bag_owner(game,item:String)->String:
	for id in game.members:
		if item in game.members[id].items:return id
	return ""

func enter(game,id:String)->void:
	active=id
	page=""
	game.blood_lock=false
	if id in ["flat","door"]:
		inside=id=="flat"
		game.events.append("公寓里没有风。桌上的纸却在自己翻页。" if inside else "墓园的雾又合拢了。")
		return
	if id=="gate_out":
		if not unlocked:
			game.events.append("东门锁着。四下找找，钥匙常和遗物收在一起。")
			return
		game.road.watch_available=false
		game.road.fork_map.x=45.
		game.road.fork_map.depth=0.
		game.stage=game.Stage.FORK
		return
	if id=="coffin":
		game.events.append("你藏进空棺里，听着啼哭渐渐远去。")
		return
	if id.begins_with("soil_") and bag_owner(game,SHOVEL)=="":
		game.events.append("这里的土刚被翻动过。得找把铲子。")
		return
	if id in loot and not people.has(id):
		take(game,loot[id])
		taken[id]=true
		return
	game.stage=game.Stage.YARD
	if id=="stele":
		line="碑上刻着一行小字。『借铲者，请在此处归还。』"
		if bag_owner(game,SHOVEL)=="":line+=" 南边的小屋也许还有一把。"
		return
	if id=="baby":
		caught=true
		fight(game)
		return
	if id=="digger":
		line="「挖错了。你的那块，在旁边。」"
		return
	line=QUESTS[people[id]]
	if id=="imp":line="小鬼用一枚缺角的硬币，反复猜自己的生死。"
	if id=="local_0":line="它蹲在灯下。你有影子，它却没有。"
	if game.road.assaulted.has(id):line="它没忘记上次挨的那一下，连看都不愿再看你。"
	if game.killed.size()+game.chapters.prior_kills>game.BLOOD_THRESHOLD:
		if not game.hostile.has(id):game.hostile[id]=game.rng.randi_range(1,100)<=game.BLOOD_FORCE_PERCENT
		game.blood_lock=game.hostile[id]
	if game.blood_lock:line="对方闻到了血腥味。"

func can_talk(game,id:String)->bool:
	var p:Dictionary=game.members[game.road.speaker]
	if game.road.assaulted.has(id) or p.origin=="patient":return false
	return people[id] in ["bride","lost","imp"] or (people[id]=="widow" and "sign" in p.skills)

func choices(game)->Dictionary:
	var out:={}
	if active=="stele":
		if bag_owner(game,SHOVEL)!="":out.unearth="挖开碑前的土"
		out.walk_away="离开"
		return out
	var kind:String=people[active]
	if page=="":
		out.duel_yard="战斗"
		if game.blood_lock:return out
		if can_talk(game,active):out.inquire="交流"
		if not game.road.assaulted.has(active) and not loot[active].is_empty() and kind in ["bride","lost","widow","imp"]:out.yard_bet="赌博"
		if kind=="imp" and not game.road.assaulted.has(active) and not answered.has("bread") and bag_owner(game,"干粮")!="":out.bread="分给它干粮"
		if kind=="widow" and not can_talk(game,active) and not game.road.assaulted.has(active):out.gesture="观察手势"
	elif not answered.has(active) or (kind=="lost" and not rumor):
		if kind=="lost":
			if not answered.has(active) and bag_owner(game,"白色悼花")!="":out.return_flower="把白花放上碑"
			if not rumor:out.ask_name="问起新郎"
		elif kind=="bride":
			if bag_owner(game,"婚宴账页")!="":out.return_book="递上婚宴账页"
		elif kind=="widow":
			if bag_owner(game,TONGUE)!="":out.return_tongue="交出鲜红的舌头"
		elif kind=="imp":
			if active=="imp":
				if rumor:out.tell_name="告诉它新郎的名字"
			elif game.killed.has(assigned) and not answered.has("hunt"):out.report="告诉它食尸鬼已死"
	out.walk_away="离开"
	return out

func fight(game)->void:
	attack_id=active
	game.blood_lock=false
	game.start_battle(false)
	game.battle.creature=people[active]
	game.battle.burial_actor=true
	game.battle.contact=active

func act(game,action:String)->void:
	if action=="duel_yard":fight(game);return
	if action=="yard_bet":
		game.enter_wager("grave_prize",1,game.road.speaker)
		return
	if action=="inquire":
		page="talk"
		line=QUESTS[people[active]]
		if active=="imp":line="死人认得昨日的新郎。帮我问问他叫什么，回来给你一件宝贝。"
		elif people[active]=="imp":line="东边那只食尸鬼，昨天吃了我的影子。杀了它，我跟你平分家当。" if not game.killed.has(assigned) else "它的脚边又有了影子。那道影子朝你鞠了一躬。"
		if answered.has(active):line="「欠你的已经还清了。谢谢你。」"
		return
	if action=="gesture":
		line="她不会说话。要是懂得手语就好了。"
		return
	if action=="ask_name":
		line="「新郎叫禾生。我死了两次，都赶上了他的喜宴。」"
		rumor=true
		take(game,["口信·新郎的名字"])
		return
	game.stage=game.Stage.ROAD
	if action=="walk_away":
		game.blood_lock=false
		return
	if action=="unearth":
		discovered=true
		rising=true
		game.events.append("铲刃撞上了另一把铲子。掘墓者在碑后站了起来。")
		enter(game,"digger")
		return
	if action=="bread":
		answered.bread=true
		var old:String=game.road.speaker
		game.road.speaker=bag_owner(game,"干粮")
		game.Finale.share_bread(game)
		game.road.speaker=old
		return
	var gifts:={
		"return_flower":["白色悼花","亡铃的舌头",13],"return_book":["婚宴账页","纸新郎",18],
		"return_tongue":[TONGUE,SHOVEL,45],"tell_name":["","铁扣腕带",12],"report":["","锈迹斑斑的袖剑",17]
	}
	var grant:Array=gifts[action]
	if grant[0]!="":game.members[bag_owner(game,grant[0])].items.erase(grant[0])
	if action=="report":answered.hunt=true
	answered[active]=true
	take(game,[grant[1]],grant[2])

func settle_bet(game)->void:
	if game.table.won:
		if loot[active].is_empty():return
		var gift:String=loot[active].pop_front()
		take(game,[gift])
	else:game.pay_theft_penalty()
	game.stage=game.Stage.ROAD

func verdict()->Dictionary:
	var id:=attack_id
	if id=="digger":return {"mercy":"饶恕，取一件专属遗物","execute":"处决，搜走陪葬品"}
	if id=="baby":return {"mercy":"让它睡回去","execute":"结束啼哭"}
	return {"mercy":"饶恕，带走一件","execute":"处决，拿走余物"}

func resolve(game,action:String)->void:
	var id:=attack_id
	var kind:String=people[id]
	var kill:=action=="execute"
	if kill:game.record_kill(id)
	var drops:Array=loot[id].duplicate()
	if kind=="digger":
		var treasure:=["悲恸","亡者哀嚎",SUIT]
		if not kill:drops=[pick(treasure)]
		else:
			drops=["备用止血包","愚者的盾牌"]
			if rng.randi_range(0,1)==1:drops.append("错印勘误章")
			for t in treasure:
				if rng.randi_range(1,100)<=15:drops.append(t)
			if rng.randi_range(1,1000)<=5:drops.append(pick(Relics.ALL))
	elif kind=="baby":
		dreaming=not kill
		if not kill:drops=["干粮"] if not answered.has("baby") else []
		answered.baby=true
		caught=false
	elif drops.is_empty():drops=["干粮"]
	elif not kill:drops=[drops[0]]
	if kind!="baby" or kill:taken[id]=true
	if kind=="baby" and not kill:game.road.assaulted.erase(id)
	game.receive(game.leader,drops)
	game.events.append("获得"+"、".join(drops)+("。墓园重归寂静。" if kind=="baby" and kill else "。") if not drops.is_empty() else "你轻轻把它哄睡了。")
	attack_id=""
	game.blood_lock=false
	game.stage=game.Stage.ROAD

static func enemy_turn(b)->void:
	var target:String=b.living(0).front()
	var boss:Dictionary=b.units.boss
	var cost:int=b.ap
	b.ap=0
	var power:int=2+b.chapter_depth
	match b.creature:
		"digger":
			if b.round_no%2==1:
				boss.guard+=3
				b.journal.append("他把铲子高高举起。下轮重击末位，防御或缴械能挡住。")
				b._hit(target,power)
			elif cost>=4:
				var last:String=b.living(0).back()
				b._hit(last,3 if b.units[last].guard>0 else 10+b.chapter_depth)
			else:b.journal.append("失手的铲子砸进泥里。")
		"baby":
			for member in b.living(0):b._hit(member,1 if b.units[member].guard>0 else 4)
		"ghoul":
			b._hit(target,power+1)
			boss.hp=mini(boss.max_hp,boss.hp+2)
		"shade":
			boss.guard=mini(8,b.units[target].guard)
			b._hit(target,power)
		"imp":
			if b.hit_by_party:b._hit(target,1)
		"crow":b._hit(b.living(0).back(),power)
		"bride":
			if b.round_no%2==1:boss.guard+=3
			b._hit(target,power)
		_:b._hit(target,power if cost>=4 else 1)
	b._finished()
