extends SceneTree
const Run=preload("res://core/run.gd")
const Battle=preload("res://core/battle.gd")
const Relics=preload("res://core/combat_relics.gd")
const Cast=preload("res://core/characters.gd")
var checks:=0
var failures:=0

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func sample(items:Array,single:=false)->Battle:
	var rng:=RandomNumberGenerator.new()
	rng.seed=4
	var party:={}
	for id in ["scavenger","sheriff","thief"]:
		party[id]=Cast.make(id,rng)
		party[id].items=items.duplicate() if id=="scavenger" else []
	var b:=Battle.new(party,"scavenger",false,rng)
	if single:
		b.creature="digger"
		b.burial_actor=true
	b.rules_version=19
	b.formation=["scavenger","sheriff","thief"]
	check(b.choose("begin"),"enter combat")
	return b

func _initialize()->void:
	var b:=sample([Relics.MAIN])
	check(b.choose("relic:main:scavenger") and b.ap==2,"main costs one")
	check(b.queue==["sheriff","thief","guard","archer","boss"],"stable side order")
	check(not b.choose("relic:main:scavenger"),"no reuse")
	for i in 3:b.choose("end_turn")
	check(b.relics.priority==0 and b.turn=="scavenger" and b.queue.front()=="guard","interleave again")
	b=sample([Relics.MAIN],true)
	b.choose("relic:main:scavenger")
	for i in 3:b.choose("end_turn")
	check(b.relics.priority==1 and b.queue==["sheriff","thief","boss"],"main spans rounds with one enemy")
	for i in 3:b.choose("end_turn")
	check(b.relics.priority==0 and b.queue==["boss","sheriff","thief"],"exactly two enemy turns")
	b=sample([Relics.FUTURE])
	check(b.choose("relic:未来:scavenger"),"guard trio")
	b.turn="guard"
	b.units.guard.weapon="bell"
	b._attack("basic","all")
	check(b.relics.future==2 and b.units.thief.hp==28 and b.units.sheriff.hp==28 and b.units.scavenger.hp==28,"one dodge per sweep")
	b.units.guard.weapon="poison"
	b._attack("basic","scavenger")
	check(b.relics.future==1 and b.units.scavenger.toxin==0,"no poison on dodge")
	b.units.guard.role="plague"
	b.units.guard.common="屏息待机"
	b.ap=5
	b.play_skill("skill0:all")
	check(b.relics.future==0 and b.units.scavenger.toxin==0 and b.units.thief.toxin==0,"third dodge protects team from cloud")
	b._hit("thief",3)
	check(b.units.thief.hp==25,"fourth hit lands")
	b=sample([Relics.MATTER])
	b.units.boss.dodge_per_mille=1000
	check(b.choose("relic:暗物质:boss") and b.units.boss.hp==b.units.boss.max_hp,"matter can miss")
	check(Relics.MATTER not in b.roster.scavenger.items,"miss still consumes")
	b=sample([Relics.MATTER])
	b.units.boss.grief=true
	b.choose("relic:暗物质:boss")
	check(not b.units.boss.has("grief") and b.phase==Battle.Phase.ACTIVE,"special defenses apply")
	b=sample([Relics.MATTER])
	b.units.boss.hp=12000
	b.units.boss.wrath=true
	b.choose("relic:暗物质:boss")
	check(b.units.boss.hp==12000-9999+6,"fixed 9999 less shield")
	b=sample([Relics.GUITAR])
	check(not b.choose("relic:小吉他:sheriff"),"do not spend on living ally")
	b.units.sheriff.hp=0
	check(b.choose("relic:小吉他:sheriff") and b.units.sheriff.hp==14 and b.living(0).size()==3,"revive at half")
	b=sample(Relics.ALL + Cast.Items.GIFTS + ["沙漏","精制·亡者哀嚎","备用止血包"])
	for item in Relics.ALL + Cast.Items.GIFTS + ["沙漏"]:
		check(not b.choose("relic:自己的织布玩偶:"+item),"no forbidden copies: "+item)
	check(b.choose("relic:自己的织布玩偶:精制·亡者哀嚎"),"copy accessory")
	check(b.roster.scavenger.items.count("精制·亡者哀嚎")==2 and Relics.DOLL not in b.roster.scavenger.items,"retain refinement")
	b=sample([Relics.DOLL,"备用止血包"])
	b.choose("relic:自己的织布玩偶:备用止血包")
	check(b.units.scavenger.supplies==2,"copy usable in same battle")
	b=sample([Relics.MATTER])
	b.rules_version=18
	check(not b.choose("relic:暗物质:boss"),"preserve earlier rules")
	var g:=Run.new(10,"",true,19)
	for key in ["pick_origin","origin:scavenger","yard:lodge","yard:stele","unearth","duel_yard","begin"]:
		check(g.choose(key),"vigil route "+key)
	g.receive("scavenger",[Relics.MATTER])
	check(g.choose("relic:暗物质:boss") and g.stage==Run.Stage.VERDICT,"digger verdict")
	check(Relics.MATTER not in g.members.scavenger.items,"no carry after victory")
	print("%d combat relic checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
