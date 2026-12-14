extends SceneTree
const Run=preload("res://core/run.gd")
const Replay=preload("res://core/replay.gd")
const B=Run.Burial
var count:=0
var failed:=0
func test(ok:bool,desc:String)->bool:
	count+=1
	if not ok:
		failed+=1
		if failed<14:push_error(desc)
	return ok

func game(key:int=10,role:="thief"):
	var g:=Run.new(key,"",true,19)
	g.choose("pick_origin")
	g.choose("origin:"+role)
	return g

func do_all(g,commands:Array)->bool:
	for cmd in commands:
		if not test(g.choose(cmd),"Rejected "+cmd+" at "+str(g.stage)):return false
	return true

func combat(g,finish:="execute")->void:
	if not do_all(g,["begin"]):return
	for n in 72:
		if g.stage!=Run.Stage.BATTLE:break
		if not g.choose("basic:boss"):g.choose("end_turn")
	if test(g.stage==Run.Stage.VERDICT,"expect victory "+str(g.history)):test(g.choose(finish),"settle "+finish)

func routes()->void:
	var locations:={}
	var key_at:={}
	var rolls:={}
	var seed_value:=0
	for j in 128:
		while Run.Chapters.new(seed_value,19).names_for_next().front()!=B.REGION:seed_value+=1
		var g=game(seed_value,Run.Characters.ORIGINS.keys()[j%8])
		var y=g.yard
		locations[str(y.positions.imp)]=true
		var same:=B.new(y.seed_value)
		test(y.positions==same.positions and y.loot==same.loot and y.people==same.people,"seed reproducible")
		test(y.people.size()>=12 and y.people.size()<=15,"population")
		test(not g.choose("visit:boss") and not g.choose("yard:bride") and not g.choose("yard:digger"),"no shortcuts")
		test(g.choose("yard:gate_out") and g.stage==Run.Stage.ROAD,"locked")
		test(g.choose("yard:stele") and not g.can_choose("unearth") and g.choose("walk_away"),"must have spade")
		key_at[y.key_at]=key_at.get(y.key_at,0)+1
		for k in 3:
			var id:="yard:box_"+str(k)
			test(g.choose(id) and not g.choose(id),"no duplicate chest")
			test(y.reward_count==mini(k+1,y.key_at) and y.unlocked==(y.key_at<=k+1),"one receipt per chest")
		test(g.choose("yard:gate_out") and g.stage==Run.Stage.FORK,"peaceful exit")
		test(g.advance_at("fork_out") and g.choose("return_chapter"),"return")
		test(g.yard==y and not g.choose("yard:box_0") and g.yard.unlocked,"return keeps chest state")
		var copy:=Replay.restore(g.replay_record())
		test(copy.has("run") and copy.run.yard.taken==y.taken and copy.run.yard.unlocked,"replay route")
		test(g.choose("yard:gate_out") and g.advance_at("fork_out") and g.choose("chapter:"+str(g.chapters.offered[0])) and g.yard==null,"chapter exit")
		g=game(seed_value)
		if not do_all(g,["yard:lodge","yard:stele","unearth","duel_yard"]):return
		combat(g,"mercy" if j%2 else "execute")
		test((g.yard.discovered and g.yard.taken.has("digger") and not g.choose("yard:digger")),"single boss")
		test(g.killed.has("digger")==bool(j%2==0),"kill rule")
		if j%2:
			var amount:=0
			for item in ["悲恸","亡者哀嚎",B.SUIT]:
				amount+=g.members.thief.items.count(item)
				if item in g.members.thief.items:rolls[item]=true
			test(amount==1,"mercy unique")
		seed_value+=1
	test(rolls.size()==3 and key_at.size()==3 and locations.size()>2,"all drops, key tiers and spawns sampled")
	print("128 seeded visits + 128 boss verdicts; key timing ",key_at,", imp spots ",locations.size(),", spares ",rolls.keys())

func quests()->void:
	var g=game()
	do_all(g,["yard:flower","yard:lost","inquire","return_flower","yard:lost","inquire","ask_name","walk_away","yard:imp","inquire","tell_name"])
	test(B.KEY not in g.members.thief.items and g.yard.unlocked,"team key not tradable")
	test("亡铃的舌头" in g.members.thief.items and g.yard.answered.imp,"independent errands")
	do_all(g,["yard:ghoul","duel_yard"])
	combat(g)
	do_all(g,["yard:local_0","inquire","report"])
	test(g.killed.has("ghoul") and "锈迹斑斑的袖剑" in g.members.thief.items,"bounty")
	g=game()
	do_all(g,["yard:baby"])
	combat(g)
	test(not g.yard.dreaming and not g.choose("yard:baby") and B.TONGUE in g.members.thief.items,"permanent silence")
	g.receive("thief",["手语基础教学"])
	do_all(g,["yard:widow","inquire","return_tongue"])
	test(B.TONGUE not in g.members.thief.items and B.SHOVEL in g.members.thief.items,"tongue errand")
	g=game(10,"patient")
	do_all(g,["yard:flat","yard:bride"])
	test(not g.can_choose("inquire"),"patient")
	g=game()
	g.yard.key_at=3
	test(g.advance_at("cart"),"trade visit")
	do_all(g,["talk","tip","trade","buy"])
	test(g.yard.reward_count==2,"talk and trade separate")
	do_all(g,["wear:thief:thief:磨刀石","yard:box_0"])
	test(g.yard.unlocked,"third source")
	g=game()
	do_all(g,["yard:local_0","duel_yard"])
	combat(g)
	test(g.killed.has("local_0") and not g.killed.has("imp"),"distinct IDs")
	g=game()
	do_all(g,["yard:ghoul","duel_yard","begin"])
	for j in 40:
		if g.stage!=Run.Stage.BATTLE:break
		g.choose("end_turn")
	test(g.stage==Run.Stage.END and not g.yard.unlocked,"defeat")
	g=game()
	do_all(g,["yard:lost","duel_yard","begin","basic:boss"])
	for i in 8:
		if g.stage!=Run.Stage.BATTLE:break
		g.choose("escape")
	test(g.stage==Run.Stage.ROAD and g.yard.attack_id=="" and g.members.thief.fear>0,"retreat")
	test(g.choose("yard:lost") and not g.can_choose("inquire") and not g.can_choose("yard_bet"),"no trade after assault")
	g=game()
	g.receive("thief",["悲恸"])
	do_all(g,["wear:thief:thief:悲恸","yard:ghoul","duel_yard","begin","skill3:thief"])
	if not g.battle:return
	var hp:int=g.battle.units.thief.hp
	test(not g.can_choose("skill3:thief") and g.choose("end_turn") and g.battle.units.thief.hp==hp,"shield once")
	test(g.choose("end_turn") and g.battle.units.thief.hp<hp,"next hit hurts")
func _initialize()->void:
	routes()
	quests()
	print("BURIAL ",count," checks, ",failed," failed")
	quit(1 if failed else 0)
