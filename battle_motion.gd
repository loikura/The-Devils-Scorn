extends RefCounted
## Read-only combat presentation. The authoritative journal records *actual*
## attacker, victim and HP lost, including cover, stray hits and reprisals.
## Never replay commands, inspect RNG or resolve a new target from a slot.
const SKINS := {
	"全力石击":"stone","落井下石":"stone","瘟云":"poison","收回疫气":"poison",
	"屏息待机":"ward","翻找掩体":"ward","架盾":"ward","点灯":"ward","货箱掩护":"ward",
	"顺手牵羊":"steal","封存证物":"steal","虚晃一招":"slice","勾回末席":"chain",
	"借位脱身":"gust","偷梁换柱":"gust","推开前锋":"gust","突然失踪":"gust","模仿姿势":"gust",
	"传唤令":"chain","当庭缴械":"seal","封门":"seal","呼叫支援":"chain","宣读判词":"seal",
	"撤销处分":"feather","为人挡刀":"feather","劝退前锋":"feather","此刻归你":"clock",
	"栽赃":"card","虚报悬赏":"card","余烬火柴":"ember","食盾蛾的蛹":"ember",
	"新寡妇的面纱":"ward","盛哭声的药瓶":"ward","屠夫的眼球":"steal","借来的时针":"clock",
	"缝影人的黑线":"seal","纸新郎":"feather"
}
const STRIKES := {
	"stone":"stone","gun":"ray","bow":"ray","poison":"poison","hammer":"hammer",
	"hook":"chain","bell":"bell","shield":"hammer","dagger":"twin","spear":"ray"
}

static func snapshot(b, history: Array) -> Dictionary:
	var values := {}
	for id in b.units:
		var who: Dictionary = b.units[id]
		values[id] = Vector2i(who.hp,who.guard)
	return {"instance":b.get_instance_id(),"journal":b.journal.size(),"history":history.size(),
		"actor":b.turn,"values":values,"rows":[b.living(0),b.living(1)],"poses":{}}

static func entry(source: String, style: String, title := "", cost := 1) -> Dictionary:
	return {"source":source,"style":style,"title":title,"aims":{},"start":0.,"ap":cost}

static func aim(shot: Dictionary, id: String) -> Dictionary:
	if not shot.aims.has(id):
		shot.aims[id] = {"loss":0,"hits":0,"heal":0,"guard":0,"fell":false,"miss":false}
	return shot.aims[id]

static func track(b, old: Dictionary, history: Array) -> Array:
	var pieces := []
	if old.get("instance") != b.get_instance_id(): return pieces
	var names := {}
	for id in b.units:
		var label: String = b.units[id].name
		names[label] = id if not names.has(label) else ""
	var first: String = old.actor
	var move: String = history.back() if old.history+1 == history.size() else ""
	var family := move.get_slice(":",0)
	var via := move.get_slice(":",1)
	var target := move.get_slice(":",2) if family=="relic" else via
	var used := false
	var loss := {}
	var last := {}
	var marker := ""
	var ringing := 0
	var active := {}
	var lines: Array = b.journal.slice(old.journal)
	var skip := not lines.is_empty() and (str(lines.front()).contains("因怠惰") or str(lines.front()).contains("被镜像识破"))
	if not skip and b.units.has(first):
		var mode: String = {"defend":"ward","heal":"heal","eat":"heal","reload":"reload","bolt_door":"seal"}.get(family,"")
		if family=="relic": mode=SKINS.get(via,"card")
		if not mode.is_empty():
			active=entry(first,mode,via if family=="relic" else "",2 if family=="bolt_door" else 1)
			if family!="relic" or via not in ["余烬火柴","食盾蛾的蛹"]:
				aim(active,target if family=="relic" and b.units.has(target) else first)
			pieces.append(active)
	for row: String in lines:
		if b.creature=="watchman" and row.begins_with("第四声"):
			# The rules report the outcome *after* applying the last hit.
			# A disarmed keeper produces no hit at all.
			if row.begins_with("第四声被缴械"):
				active=entry("boss","silence","第四声中断",0)
				pieces.append(active)
			elif active.get("toll",0)==4:
				active.ap=2
				active.title="第四声折返" if row.begins_with("第四声折返") else "第四声"
			ringing=0
			active={}
			continue
		if row.contains("使用") and row.ends_with("。"):
			var source: String = names.get(row.get_slice("使用",0),"")
			var skill := row.get_slice("使用",1).trim_suffix("。")
			if not source.is_empty() and b.Skills.DATA.has(skill):
				active=entry(source,SKINS.get(skill,"seal"),skill,b.Skills.DATA[skill][0])
				pieces.append(active)
				# Enemy support skills do not log a target. Never infer a victim by position.
				if source==first and family.begins_with("skill") and not used:
					used=true
					if not (skill in b.Skills.OFFENSIVE) and b.units.has(target): aim(active,target)
			continue
		if row.ends_with("闪过攻击。") or row.contains("嫉妒契约免除") or row.contains("因怠惰") or row.contains("被镜像识破"):
			var who: String = first if row.contains("被镜像识破") else names.get(row.get_slice("闪过攻击。",0).get_slice("的嫉妒契约",0).get_slice("因怠惰",0),"")
			if not who.is_empty():
				var miss:=entry("","miss","怠惰" if row.contains("因怠惰") else ("免伤" if row.contains("嫉妒契约") else ("落空" if row.contains("被镜像识破") else "闪避")))
				aim(miss,who).miss=true
				pieces.append(miss)
			active={}
			continue
		if row.begins_with("第五响"): marker="bell"
		elif row.begins_with("赶工。"): marker="hammer"
		elif row.begins_with("王庭倒悬。"): marker="clock"
		elif row.begins_with("听针人落下"): marker="ray"
		elif row.begins_with("零检验。"): marker="digits"
		elif row.begins_with("借胆人扯动"): marker="chain"
		if not row.contains(" → ") or not row.contains("　−"): continue
		var source: String=names.get(row.get_slice(" → ",0),"")
		var right := row.get_slice(" → ",1)
		var victim: String=names.get(right.get_slice("　−",0),"")
		if source=="" or victim=="": continue
		var amount := right.get_slice("　−",1).to_int()
		# A support skill may be immediately followed by several ordinary
		# enemy attacks. A single-target attack is also finished after its
		# first impact. Handle splash and multi-target toxins as one gesture.
		var separate:=false
		var keeper:bool=b.creature=="watchman" and source=="boss"
		if keeper and active.has("toll"):
			# Each toll touches every living target once. A duplicate target
			# opens the next beat. A rebound strikes the keeper alone.
			separate=active.aims.has(victim) or victim=="boss"
		if not active.is_empty() and active.title!="" and b.Skills.DATA.has(active.title):
			separate=active.title not in b.Skills.OFFENSIVE or (not active.aims.is_empty() and active.title!="瘟云" and b.units[source].get("role")!="plague")
		# Four-point finales have one hit per victim, followed by a possible
		# ordinary one-point attack. Keep those two gestures separate.
		if active.get("signature",false) and (active.style not in ["digits","ray"] or active.aims.has(victim)):
			separate=true
		if active.is_empty() or active.source!=source or marker!="" or separate:
			var skin: String = marker if marker!="" else STRIKES.get(b.units[source].weapon,"slice")
			if marker=="" and b.units[source].get("role",source)=="plague": skin="poison"
			var signature:=marker!="" and marker!="bell"
			active=entry(source,skin,"",4 if signature else 1)
			if keeper:
				ringing+=1
				active.toll=ringing
			if signature: active.signature=true
			pieces.append(active)
		marker=""
		var struck:=aim(active,victim)
		struck.loss+=amount
		struck.hits+=1
		loss[victim]=int(loss.get(victim,0))+amount
		last[victim]=active
	# A journal line contains the HP component only. Show unlogged toxin,
	# sentence and healing as separate numbers, never as damage by the last striker.
	for id in b.units:
		if not old.values.has(id): continue
		var after:=Vector2i(b.units[id].hp,b.units[id].guard)
		var diff:Vector2i=after-old.values[id]
		var residual:=int(loss.get(id,0))+diff.x
		if residual<0:
			var pulse:=entry("","decay")
			aim(pulse,id).loss=-residual
			pieces.append(pulse)
			last[id]=pulse
		if residual>0 or diff.y>0 or (diff.y<0 and id==target and family in ["relic","skill0","skill1","skill2","skill3"] and not last.has(id)):
			var assigned:=false
			for shot in pieces:
				if shot.style=="miss" or shot.source=="": continue
				if (residual>0 and shot.style=="heal" and shot.source==id) or (residual==0 and (shot.aims.has(id) or shot.source==id) and shot.style in ["steal","ward","gust","poison","slice","ember"]):
					var note:=aim(shot,id)
					note.heal=maxi(0,residual)
					note.guard=diff.y
					assigned=true
					break
			if not assigned:
				var gain:=entry("","heal" if residual>0 else "ward")
				var note:=aim(gain,id)
				note.heal=maxi(0,residual)
				note.guard=diff.y
				pieces.append(gain)
		if last.has(id) and after.x<=0 and old.values[id].x>0:
			aim(last[id],id).fell=true
	# Multiple rapid impacts by the same source share a beat. The number is
	# the sum of the reported losses, never multiplied by the combo label.
	for shot in pieces:
		# If a supporting move doesn't name an ally, show a casting sign
		# only at the source. Do not guess who received the status.
		if shot.aims.is_empty() and shot.source!="": aim(shot,shot.source)
	return pieces

static func edit(pieces:Array, from_rows:Array) -> Dictionary:
	var stride := minf(.32,.88/maxi(1,pieces.size()-1))
	var at := 0.
	var fell := {}
	for shot in pieces:
		if shot.get("toll",0)==4 or shot.style=="silence": at+=.124
		shot.start=at
		for id in shot.aims:
			if shot.aims[id].fell: fell[id]=at+.19
		at+=.176 if shot.has("toll") else stride
	return {"shots":pieces,"length":pieces.back().start+.66 if not pieces.is_empty() else 0.,"clock":0.,"fell":fell,"from_rows":from_rows}

## Distances in actor heights. A giant commits its weight over a smaller
## fraction of its own span than an advancing hero. The target remains
## fixed even during a formation change or overlapping enemy actions.
static func advance(frame:Dictionary,slot:String,height:float,chief:bool,recoil:float)->float:
	var steps:Dictionary=frame.get("steps",{})
	var stride:=float(steps.get(slot,0.))*minf(height*(.31 if chief else .61),95.)
	var push:=minf(height*(.052 if chief else .18),27.)*recoil
	return stride-push

static func pulse(clip:Dictionary) -> Dictionary:
	var frame := {"source":"","strike":0.,"hurt":{},"steps":{},"cel":{},"gesture":{},"jump":0.,"index":0,"focus":0.,"visible":[]}
	if clip.is_empty() or clip.clock>=clip.length: return frame
	var i:=0
	for shot in clip.shots:
		i+=1
		var t:float=clip.clock-shot.start
		if t<0.: continue
		if t>.66: continue
		frame.visible.append(shot)
		if shot.style=="silence": continue
		var ap:int=shot.ap
		var emphasis:=clampf((ap-2.)/3.,0.,1.)
		# One beat, three poses. Hold contact for two frames before
		# stepping back. All timing follows the journal's existing clock.
		var support:bool=shot.style in ["heal","ward","reload","feather"]
		var wind:=smoothstep(0.,.057,t)-smoothstep(.057,.106,t)
		var drive:=smoothstep(.052,.122,t)-smoothstep(.176,.362,t)
		var weight:=(drive+wind*.31)*minf(.42+.16*ap,1.)*(.29 if support else 1.)
		if shot.source!="" and t<.362:
			var reach:=1. if shot.style in ["twin","hammer","slice","steal"] else .46
			if support:reach=.12
			var step:=(drive-wind*.22)*reach*(.78+.22*emphasis)
			if absf(step)>absf(frame.steps.get(shot.source,0.)):
				frame.steps[shot.source]=step
				frame.gesture[shot.source]=4 if support else (1 if t<.086 else (2 if t<.211 else 5))
				if not support:frame.cel[shot.source]=3 if t<.069 or t>.255 else 1
		if weight>frame.strike:
			frame.source=shot.source
			frame.strike=weight
			frame.index=i
		if ap>=3:
			frame.focus=maxf(frame.focus,sin(clampf(t/.486,0.,1.)*PI)*emphasis)
		if shot.style=="miss" and shot.title=="闪避" and t<.345:
			for id in shot.aims:
				frame.steps[id]=-.34*(smoothstep(.03,.121,t)-smoothstep(.17,.345,t))
				frame.cel[id]=3
		if support or shot.style=="miss": continue
		var hard:=false
		for id in shot.aims:
			var info:Dictionary=shot.aims[id]
			if info.hits==0 and info.loss==0: continue
			hard=true
			# Lead with a sharp recoil on actual contact. Sleeve-blade
			# follow-ups match the extra impacts drawn by battle_ink.
			for n in mini(3,maxi(1,info.hits)):
				var age:=t-.118-n*(.055 if ap<=1 else .071)
				var kick:=smoothstep(0.,.032,age)-smoothstep(.039,.224,age)
				var force:=(.72+.28*emphasis if info.loss>0 else .22)
				frame.hurt[id]=maxf(frame.hurt.get(id,0.),kick*force)
		if hard and ap>=3:
			var r:=clampf((t-.122)/.141,0.,1.)
			frame.jump+=sin(r*PI*3.)*pow(1.-r,1.9)*emphasis
	return frame
