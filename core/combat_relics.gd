extends RefCounted
## One instance per fight. The owner's inventory is authoritative. These
## effects survive a change of acting character but never a change of battle.
const Items = preload("res://core/table_items.gd")
const Characters = preload("res://core/characters.gd")
const FUTURE := "未来"
const MATTER := "暗物质"
const GUITAR := "小吉他"
const MAIN := "main"
const DOLL := "自己的织布玩偶"
const ALL := [FUTURE,MATTER,GUITAR,MAIN,DOLL,"荒谬笑话","尤利乌斯的梦境"]
const DESCRIPTIONS := {
	FUTURE:"全队闪避接下来三次敌方攻击。群攻只算一次。",
	MATTER:"对一个敌人造成 9999 点伤害。可被闪避或抵挡。",
	GUITAR:"让一名本场倒下的同伴以一半生命复活。",
	MAIN:"我方剩余角色先行动，敌方第二次行动结束后恢复原顺序。",
	DOLL:"复制自己持有的一件普通物品，保留加固。无法复制终焉遗物和恶魔的礼物。"
}
var future:=0
var priority:=0
var _group:=false
var _avoided:=false
var _poison_before:={}

static func copyable(item:String)->bool:
	var name_:=Characters.base_item(item)
	return not name_.is_empty() and not name_.contains(":") and name_ not in ALL and name_ not in Items.GIFTS and name_!="沙漏"

func actions(b)->Dictionary:
	var result:={}
	var bag:Array=b.roster[b.turn].items
	if FUTURE in bag and future==0:result["relic:"+FUTURE+":"+b.turn]="未来 · 全队闪避三次（1 点）"
	if MAIN in bag and priority==0:result["relic:"+MAIN+":"+b.turn]="main · 全队先行（1 点）"
	if MATTER in bag:
		for id in b.living(1):
			result["relic:"+MATTER+":"+id]="暗物质 → %s（1 点）"%b.units[id].name
	if GUITAR in bag:
		for id in b.lines[0]:
			if b.units[id].hp<=0:
				result["relic:"+GUITAR+":"+id]="小吉他 · 复活%s（1 点）"%b.units[id].name
	if DOLL in bag:
		for item:String in bag:
			if copyable(item):result["relic:"+DOLL+":"+item]="玩偶 · 复制%s（1 点）"%item
	return result

func use(b,item:String,target:String)->void:
	# Battle.choose accepts only keys from actions(). Discharge even if a
	# target dodges, and never on a refused or invalid selection.
	var bag:Array=b.roster[b.turn].items
	bag.erase(item)
	b.ap-=1
	b.journal.append("%s用掉了%s。"%[b.units[b.turn].name,item])
	match item:
		FUTURE:future=3
		MAIN:
			priority=2
			reorder(b)
		MATTER:
			var victim:String=b.intercept(target)
			var u:Dictionary=b.units[victim]
			# Mirror opponents inherit the original owner's fear. A future
			# chapter can also supply a phase-specific evasion in thousandths.
			var chance:=clampi(int(u.get("dodge_per_mille",0)),0,1000)
			if b.mirror and victim.begins_with("mirror_"):
				chance=maxi(chance,clampi(int(b.roster[victim.trim_prefix("mirror_")].fear),0,100))
			if chance>0 and b.rng.randi_range(0,999)<chance:
				b.journal.append("%s闪过攻击。"%u.name)
			else:b._hit(victim,9999,true)
		GUITAR:
			var ally:Dictionary=b.units[target]
			ally.hp=ceili(ally.max_hp*.5)
			ally.guard=0
			ally.toxin=0
			b.journal.append("%s听见了自己的名字，恢复 %d 点生命。"%[ally.name,ally.hp])
		DOLL:
			bag.append(target)
			if target=="备用止血包":b.units[b.turn].supplies+=1
			b.journal.append("玩偶缝出了%s。"%target)

func reorder(b)->void:
	# Stable partition the remaining queue, without replaying turns or
	# dropping an additional turn granted by the watch.
	var first:=[]
	var last:=[]
	for id in b.queue:
		if b.units[id].side==0:first.append(id)
		else:last.append(id)
	b.queue=first+last

func enemy_finished(b)->void:
	priority-=1
	if priority==0:b.journal.append("main 运行结束。")

func begin_attack(b)->void:
	# A basic follow-up can interrupt the outer signature attack.
	if _group:end_attack(b)
	_group=future>0

func end_attack(b)->void:
	# Cloud poison is attached by the skill after direct damage resolves.
	# Keep pre-existing toxin, but do not apply a new stack on a dodge.
	for id in _poison_before:
		var u:Dictionary=b.units[id]
		var before:Dictionary=_poison_before[id]
		u.toxin=before.toxin
		if before.has("source"):u.poison_by_party=before.source
		else:u.erase("poison_by_party")
	_poison_before.clear()
	_group=false
	_avoided=false

func evade(b,id:String)->bool:
	if not _avoided and future<=0:return false
	if b.units[b.turn].side!=1 or b.units[id].side!=0:return false
	if not _avoided:
		future-=1
		b.journal.append("未来。全队闪过攻击，剩余 %d 次。"%future)
		_avoided=_group
	if _group and not _poison_before.has(id):
		var u:Dictionary=b.units[id]
		_poison_before[id]={"toxin":u.toxin}
		if u.has("poison_by_party"):_poison_before[id].source=u.poison_by_party
	return true
