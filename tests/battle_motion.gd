extends SceneTree
const Motion = preload("res://battle_motion.gd")
const Ink = preload("res://battle_ink.gd")
const Battle = preload("res://core/battle.gd")
const Actors = preload("res://core/characters.gd")
var failures:=0

func verify(test:bool,label:String) -> void:
	if test:return
	failures+=1
	push_error(label)

func _initialize()->void:
	var state := RandomNumberGenerator.new()
	state.seed=381
	var team:={}
	for id:String in ["scavenger","plague","thief"]:
		team[id]=Actors.make(id,state,true)
	var b:=Battle.new(team,"scavenger",false,state)
	b.rules_version=16
	b.formation=team.keys()
	b.start()
	var history:=[]
	var old:=Motion.snapshot(b,history)
	var strike:="skill0:boss"
	verify(b.choose(strike),"stone")
	history.append(strike)
	var clip:=Motion.track(b,old,history)
	verify(clip.size()==1 and clip[0].source=="scavenger" and clip[0].style=="stone" and clip[0].aims.boss.loss==0,"absorbed stone")
	var count:=0
	for sample in 60:count+=scrimmage(sample)
	print("Motion tests: ",failures," failures across ",count," commands")
	quit(failures)

func scrimmage(seed_id:int)->int:
	var state:=RandomNumberGenerator.new()
	state.seed=seed_id+2181
	var driver:=RandomNumberGenerator.new()
	driver.seed=seed_id+577
	var team:={}
	for i in 3:
		var key:String=Actors.ORIGINS.keys()[(seed_id+3*i)%8]
		team[key]=Actors.make(key,state,true)
		team[key].gear.accessory="锈迹斑斑的袖剑" if i==1 else "愚者的盾牌"
		team[key].gear.accessory2="镜背银扣"
		team[key].items.append("新寡妇的面纱")
		team[key].items.append("屠夫的眼球")
		team[key].items.append("备用止血包")
		team[key].hp=23
	var b:=Battle.new(team,team.keys()[0],false,state)
	b.rules_version=16
	b.formation=b.formations()[0]
	match seed_id%12:
		0: b.mirror=true
		1: b.cart_fight=true
		2: b.creature="bell_warden"
		3: b.merchant="dealer"
		4: b.trial=true
		5: b.merchant="pawn"
		_: b.finale=b.Finale.ENTOURAGE.keys()[seed_id%6]
	b.start()
	var history:=[]
	for step in 30:
		if b.phase!=Battle.Phase.ACTIVE:break
		var choices:=b.options().keys()
		choices.erase("escape")
		var cmd:String=choices[driver.randi_range(0,choices.size()-1)]
		var before:=Motion.snapshot(b,history)
		verify(b.choose(cmd),cmd)
		history.append(cmd)
		var old_rng:=state.state
		var old_log:=b.journal.duplicate()
		var actions:=Motion.track(b,before,history)
		verify(old_rng==state.state and old_log==b.journal,"motion leaves game untouched")
		var film:=Motion.edit(actions,before.rows)
		film.clock=.137
		Motion.pulse(film)
		var received:={}
		var pair:={}
		for piece in actions:
			verify(piece.source.is_empty() or b.units.has(piece.source),"source ID")
			for victim in piece.aims:
				var data:Dictionary=piece.aims[victim]
				verify(b.units.has(victim),"target ID")
				received[victim]=int(received.get(victim,0))+data.heal-data.loss
				if data.hits:
					var hit_key:String=b.units[piece.source].name+" → "+b.units[victim].name
					pair[hit_key]=int(pair.get(hit_key,0))+data.hits
		for line:String in b.journal.slice(before.journal):
			if not line.contains(" → ") or not line.contains("　−"):continue
			var name_pair:=line.get_slice("　−",0)
			pair[name_pair]=int(pair.get(name_pair,0))-1
		for name_pair in pair:verify(pair[name_pair]==0,"wrong strike "+name_pair)
		for id in b.units:
			verify(int(received.get(id,0))==b.units[id].hp-before.values[id].x,"HP difference "+id)
			verify(film.fell.has(id)==(b.units[id].hp<=0 and before.values[id].x>0),"who fell "+id)
	return history.size()
