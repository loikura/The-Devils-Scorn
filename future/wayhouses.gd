extends RefCounted
## Wayside dioramas. All points are metres. The camera looks down the -Z axis.
## Only solids are registered. Pavers, rugs, ground inlays, ropes and hanging
## fittings stay clear of the movement plane. Keep each mesh in the host batch.
const INK:="241f2b"
const COAL:="403849"
const DUSK:="655664"
const GLINT:="ada0a1"
const SLATE:="625f74"
const SAND:="c7b89c"
const PAPER:="f0e0c4"
const STEEL:="514f63"
const BRASS:="b27a42"
const GOLD:="ebbc69"
const LIT:="ffe199"
const ROSE:="ac4851"
const OXBLOOD:="6e293f"
const LEATHER:="523339"
const PLANK:="814c3b"
const OAK:="aa6d48"
const PINE:="31535a"
const GLASS:="629398"
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
var m
var blocks:Array

static func build(id:String, mason, barriers:Array)->void:
	var maker:=new()
	maker.m=mason
	maker.blocks=barriers
	match id:
		"岔路": maker._crossroads()
		"回头路": maker._backwards()
		"极乐世界": maker._elysium()
		"灰烬公证所": maker._notary()
		"渡鸦邮局": maker._post()
		"无名渡口": maker._ferry()
		"借火驿": maker._hearth()
		"耳语酒屋": maker._wine()
		"当铺": maker._pawn()
		"奸商摊位": maker._dealer()
		_: push_error("Unknown wayside scene "+id)

func block(x:float,z:float,w:float,d:float)->void:
	blocks.append(Rect2(x-w*.5,z-d*.5,w,d))

func wall(x:float,z:float,w:float,d:float,h:float,c:String)->void:
	block(x,z,w,d)
	m.box(x,h*.5,z,w,h,d,c)

func path(points:Array,width:=2.0,c:=SLATE)->void:
	# Stagger pavers so a change of direction reads even without lighting.
	var lift:=.012
	for i in range(1,points.size()):
		var a:Vector2=points[i-1]
		var b:Vector2=points[i]
		var yaw:=atan2(b.x-a.x,b.y-a.y)
		var count:=ceili(a.distance_to(b)/.62)
		var tile:=a.distance_to(b)/count
		for j in count:
			var p:=a.lerp(b,(j+.5)/count)
			m.save(Vector3(p.x,lift,p.y),1.,yaw)
			m.box(0,0,0,width,.012,tile+.014,COAL)
			var n:float=m.r(-.24,.24)
			for s in [-1.,1.]:
				m.box((width*.25*s+n*.5),.012,0,width*.5-n*s-.03,.012,tile-.033,c if (j+i)%5 else DUSK)
				m.box((width*.5+.04)*s,.012,0,.11,.024,tile-.037,BRASS if j%6==0 else GLINT)
			m.restore()
		lift+=.0011

func textile(x:float,z:float,w:float,d:float,c:String)->void:
	m.box(x,.037,z,w,.009,d,c)
	for s in [-1.,1.]:
		for o in [.087,.16]:
			m.box(x+s*(w*.5-o),.044,z,.018,.008,d-.12,SAND if o<.1 else BRASS)
			m.box(x,.044,z+s*(d*.5-o),w-.12,.008,.018,SAND if o<.1 else BRASS)
		for i in int(w/.147):
			m.box(x-w*.5+.071+i*.147,.034,z+s*d*.5,.043,.012,.21,BRASS)
	for j in 3:
		m.box(x,.048,z+d*(.234*j-.234),.174,.005,.174,GOLD,0.,PI*.25)

func ring(x:float,z:float,w:float,d:float,c:String,r:=.019,y:=.038)->void:
	for i in 40:
		var a:=TAU*i/40.
		var b:=TAU*(i+1)/40.
		m.bar(Vector3(x+w*cos(a),y,z+d*sin(a)),Vector3(x+w*cos(b),y,z+d*sin(b)),r,c,4)

func flame(x:float,y:float,z:float,s:=1.)->void:
	m.drum(x,y+.16*s,z,.24*s,.36*s,.22*s,"e7673c",.52,7)
	m.drum(x+.017*s,y+.364*s,z,.177*s,.32*s,.168*s,LIT,.014,7,-.15)

func lantern(x:float,z:float,h:=2.13)->void:
	block(x,z,.46,.46)
	m.drum(x,h*.5,z,.144,h,.144,INK,.77,8)
	for k in [.098,.21,h-.28,h+.24]:
		m.drum(x,k,z,.38,.135,.38,BRASS,.85,8)
	m.drum(x,h,z,.36,.447,.36,LIT,.81,6)
	for i in 6:
		var a:=i*TAU/6
		m.drum(x+.165*cos(a),h,z+.165*sin(a),.037,.484,.037,LEATHER)
	m.drum(x,h+.396,z,.609,.301,.609,STEEL,.12,6)
	m.ball(x,h+.565,z,.106,.118,.106,GOLD)

func arch(x:float,z:float,r:float,h:float,c:String,edge:String)->void:
	for side in [-1.,1.]:
		var u:float=x+r*side
		block(u,z,.78,.78)
		m.drum(u,h*.5,z,.471,h,.471,c,.8,9)
		for v in [.13,.33,h-.24,h-.073]:
			m.drum(u,v,z,.752,.156,.752,edge if v==.33 or v==h-.24 else c,.93,8)
	for o in [-.08,.10]:
		m.arc(x,h,z,r+o,r*.84+o,.114,c if o<0. else edge,0.,PI,22)
	for i in 9:
		var a:float=i*PI/8.
		m.box(x+cos(a)*r,h+sin(a)*r*.84,z,.51,.198,.39,c,a)
	m.box(x,h+r*.84+.08,z,.358,.358,.427,edge,PI*.25)

func pointer(x:float,z:float,tall:=true)->void:
	var h:float=3.97 if tall else 3.164
	block(x,z,.512,.512)
	m.drum(x,h*.5,z,.212,h,.2,LEATHER,.76,7)
	m.drum(x,.22,z,.55,.423,.56,SLATE,.69)
	m.ball(x,h+.041,z,.245,.252,.245,BRASS)
	for j in (5 if tall else 3):
		var side:=1. if j%2==0 else -1.
		m.save(Vector3(x,h-.30-j*.374,z+.12),1.,sin(j*3.8)*.391,sin(j*7.27)*.133)
		var tint:String=[PINE,PLANK,OXBLOOD,STEEL,LEATHER][j]
		m.box(.428*side,0.,0.,1.56,.359,.139,tint)
		m.tri(Vector3(1.203*side,-.245,.07),Vector3(1.203*side,.245,.07),Vector3(1.482*side,0,.07),tint)
		m.box(.717*side,0,.076,.775,.035,.021,BRASS)
		m.coin(.032,0,.096,.105,.105,.039,GOLD,8)
		m.box(.987*side,0,.094,.133,.133,.029,PAPER,PI*.25)
		m.restore()

func tree(x:float,z:float,s:=1.)->void:
	var first:=blocks.size()
	block(x,z,s*.78,s*.79)
	m.save(Vector3(x,0,z),s,m.r(-.44,.44))
	var p:=Vector3(-.174,1.24,.041)
	m.bar(Vector3.ZERO,p,.292,LEATHER,7,.657)
	for i in 5:
		var q:=Vector3(cos(i*2.4),.047,sin(i*2.4))
		m.bar(Vector3(0,.42,0),q,.113,LEATHER,6,.12)
	branch(p,Vector3(.291,1.198,.155),.20,4)
	branch(p,Vector3(-.866,.866,-.05),.132,3)
	m.restore()
	# Merge the low fork of this trunk, ignoring the canopy above head height.
	while blocks.size()>first+1:
		var low:Rect2=blocks.pop_back()
		blocks[first]=blocks[first].merge(low)

func branch(a:Vector3,step:Vector3,width:float,depth:int)->void:
	var b:=a+step
	for i in [1,2,3]:
		var anchor:Vector3=m.pose*(a+step*(i/3.))
		if anchor.y<1.91:block(anchor.x,anchor.z,width*2.31,width*2.31)
	m.bar(a,b,width,LEATHER if depth>1 else COAL,6,.571)
	if depth<=0:return
	for j in [-1.,1.]:
		var v:=Vector3(m.r(.23,.83)*j+step.x*.63,m.r(.19,1.03),m.r(-.62,.62))
		branch(b,v.normalized()*step.length()*m.r(.61,.85),width*.607,depth-1)

func _crossroads()->void:
	var hub:=Vector2(-.82,1.0)
	path([Vector2(0,10),Vector2(1.21,5.),hub],2.45)
	var points:=[Vector2(-11.,-.25),Vector2(-6.93,-7.88),Vector2(1.84,-8.47),Vector2(8.51,-6.59),Vector2(11.,3.84)]
	for i in points.size():
		var p:Vector2=points[i]
		path([hub,p],1.75)
		if i in [1,2,3]:
			arch(p.x,p.y,1.61,2.26,[SLATE,PINE,OXBLOOD][i-1],BRASS)
			m.coin(p.x,3.46,p.y+.224,.451,.451,.064,GOLD,8)
		else: pointer(p.x*.88,p.y+1.45,false)
	for i in range(3):
		ring(hub.x,hub.y,1.51+.254*i,1.51+.254*i,BRASS if i!=1 else GOLD,.024,.046)
	pointer(-.82,1.)
	for p in [Vector2(-4.25,-5.33),Vector2(4.58,-3.03),Vector2(-6.45,4.89),Vector2(6.62,5.72)]:
		lantern(p.x,p.y)
	for p in [Vector2(-10,5.),Vector2(9.4,-1.64),Vector2(-9.61,-3.4),Vector2(-2.8,-7.7)]:
		tree(p.x,p.y,1.06)

func _backwards()->void:
	path([Vector2(.0,10.),Vector2(-.89,6.62),Vector2(-4.13,4.53),Vector2(-3.92,.97),Vector2(.28,-1.07),Vector2(3.12,-1.23),Vector2(4.12,-4.34),Vector2(2.38,-8.65)],2.12)
	arch(2.38,-8.56,2.04,2.72,DUSK,SLATE)
	m.curve(Vector3(.47,2.83,-8.25),Vector3(4.32,2.94,-8.26),.61,.024,INK)
	for j in 6:
		var u:float=.94+j*.56
		m.box(u,2.417+.39*pow((u-2.348)/1.52,2)-.24,-8.28,.188,.501,.033,SAND,.1*j-.21)
	pointer(-1.39,2.23,false)
	block(-.61,2.474,2.081,.16)
	m.box(-.61,.34,2.474,2.02,.218,.063,PLANK,-.28)
	for i in 12:
		var z:float=m.r(-9.4,7.5)
		tree(m.r(-11.6,-7.08),z,m.r(.67,1.54))
		tree(m.r(7.14,11.8),z,m.r(.72,1.61))
	for p in [Vector2(2.56,3.46),Vector2(-2.61,-4.92),Vector2(-6.3,-6.97)]:tree(p.x,p.y,1.16)
	for p in [Vector2(-5.61,1.),Vector2(2.18,-4.31)]:lantern(p.x,p.y,1.489)
	# Pale descending markers vanish towards the bend.
	for i in 8:
		var x:float=-1.75+.316*i
		m.box(x,.039,5.051+(i%2)*.163,.192,.027,.087,"cdbaa2",0.,.17*i)
	for i in 6:
		var h:float=2.-.24*i
		var x:float=5.71+i*.78
		var z:=-7.64+i*.79
		block(x,z,.5,.44)
		m.drum(x,h*.5,z,.446,h,.429,SLATE,.79,6)
		m.box(x,h,z,.55,.13,.49,DUSK,.04*i)

func _elysium()->void:
	var marble:="ebe5d8"
	var moss:="588880"
	var jade:="92cdbf"
	path([Vector2(0,10),Vector2(-2.36,5.23),Vector2(.05,.271),Vector2(0,-7.68)],2.39,marble)
	for i in [1.5,1.64,2.45,2.64,3.75]:
		ring(0.,.271,i,i,BRASS if i<2. else GOLD,.032,.051)
	for j in 12:
		var a:float=j*PI/6.
		m.box(cos(a)*3.12,.034,.271+sin(a)*3.12,.322,.015,.322,gold_or_paper(j),0.,PI*.25-a)
	arch(0,-8.68,2.56,3.74,marble,GOLD)
	for i in 3:
		m.arc(0,6.507,-8.729,1.42+.3*i,1.42+.3*i,.039,BRASS,0.,TAU,36)
	m.coin(0,6.49,-8.58,2.23,2.23,.165,LIT,24)
	for j in 18:
		var a:=TAU*j/18.
		var p:=Vector3(cos(a),sin(a),0.)
		m.bar(Vector3(0,6.49,-8.59)+p*1.35,Vector3(0,6.49,-8.59)+p*(2.08+.48*(j%2)),.073,GOLD,5,.01)
	for side in [-1.,1.]:
		for i in 8:
			var p:=Vector3(2.61*side,2.14+.231*i,-8.19)
			var b:=Vector3(side*(7.68-.22*i),3.16+.601*i,-8.5)
			var v:=(b-p).normalized().cross(Z)*.294
			m.quad(p,p.lerp(b,.44)+v,b,p.lerp(b,.44)-v,marble)
			m.bar(p,b,.042,GOLD,5,.14)
		for j in 3:
			var u:float=side*(8.96-.044*j)
			var z:=-6.31+j*5.11
			var h:float=4.11-.67*j
			block(u,z,1.05,1.05)
			m.drum(u,h*.5,z,.716,h,.716,marble,.802,10)
			for y in [.18,h-.132]:m.drum(u,y,z,1.071,.248,1.071,BRASS,.9,8)
			m.ball(u,h+.346,z,.859,.859,.859,LIT)
		var x:float=side*5.87
		for z in [-3.43,3.47]:
			block(x,z,2.396,3.594)
			m.drum(x,.124,z,2.42,.251,3.63,marble,1.,24)
			m.drum(x,.273,z,2.076,.058,3.27,moss,1.,24)
			for j in 4:
				var q:float=m.r(-.546,.546)
				m.drum(x+q,.313,z-.941+j*.54,.431,.026,.54,jade,.961,8)
				m.ball(x+q,.406,z-.941+j*.54,.185,.186,.185,PAPER)

func gold_or_paper(i:int)->String:return GOLD if i%2==0 else PAPER

func desk(x:float,z:float,w:float,c:=PLANK)->void:
	block(x,z,w,.875)
	m.box(x,.476,z,w-.12,.936,.765,c)
	m.box(x,.903,z,w,.087,.876,LEATHER)
	for y in [.099,.784]:m.box(x,y,z+.406,w-.107,.069,.113,BRASS)
	for i in range(1,6):
		m.box(x+(i/6.-.5)*w,.446,z+.387,.064,.696,.054,LEATHER)
	m.box(x,.986,z,w+.044,.102,.902,OAK)

func _notary()->void:
	path([Vector2(0,10),Vector2(-1.43,5.),Vector2(0,1.),Vector2(0,-3.41)],2.56,INK)
	textile(0,-.68,3.26,4.87,OXBLOOD)
	for r in [3.05,3.26,4.43]:ring(0,-2.76,r,r,ROSE,.026,.052)
	# Giant seal press. The negative space stays open above the wax.
	wall(0.,-8.02,8.3,2.64,.72,INK)
	for s in [-1.,1.]:
		var x:float=3.44*s
		m.drum(x,3.07,-8.02,.629,5.31,.661,STEEL,1.,8)
		for h in [.887,1.245,4.753,5.323]:m.drum(x,h,-8.02,.87,.217,.9,BRASS,.924,8)
		for j in 6:m.box(x,2.+.399*j,-7.67,.451,.095,.063,OXBLOOD,-.211*s)
	m.box(0.,5.563,-8.02,7.963,.511,1.477,LEATHER)
	m.drum(0.,4.614,-8.02,.718,4.115,.705,BRASS,1.,12)
	for i in 13:m.drum(.0,3.194+.227*i,-8.02,.95,.099,.958,GOLD,.94,8,.083)
	m.bar(Vector3(-2.1,6.581,-8.02),Vector3(2.1,6.581,-8.02),.114,STEEL)
	for x in [-2.1,2.1]:m.ball(x,6.581,-8.02,.45,.45,.45,ROSE)
	m.drum(0.,2.457,-8.02,2.728,.67,2.314,BRASS,.52,12)
	m.drum(0.,2.099,-8.02,2.893,.17,2.451,GOLD,.947,16)
	m.box(.0,.748,-8.02,4.624,.036,1.93,PAPER)
	m.drum(.0,.847,-8.02,2.752,.217,1.937,ROSE,.856,17)
	for s in [-1.,1.]:
		for j in 4:
			var x:float=s*(8.21-.51*j)
			var z:float=-7.+j*3.18
			var h:float=2.16-.492*j
			block(x,z,1.74,1.55)
			m.drum(x,h*.5,z,1.65,h,1.49,COAL,.79,7)
			m.drum(x,h,z,1.717,.224,1.556,BRASS,.914,9)
			m.drum(x,h+.167,z,1.496,.221,1.29,INK,.941,8)
			for f in 4:flame(x+m.r(-.32,.32),h+.28,z+m.r(-.24,.22),m.r(1.09,2.62))
		for i in range(6):
			var x:float=m.r(3.96,4.81)*s
			var z:float=m.r(-3.,5.)
			m.box(x,.022,z,.601,.026,.765,SAND,0.,m.r(-1.,1.))
			m.drum(x,.048,z,.218,.027,.213,ROSE)
	desk(.462,-3.736,4.79)
	m.box(.714,1.049,-3.73,.84,.029,.576,PAPER,0.,.23)
	m.drum(1.77,1.16,-3.78,.32,.311,.32,INK,.76)
	m.bar(Vector3(1.77,1.27,-3.78),Vector3(2.46,2.24,-3.78),.07,PAPER,5,.17)
	for i in 4:m.drum(-1.01,1.121+.167*i,-3.74,.157,.96,.157,SAND,.911,9,PI*.5)

func barrel(x:float,z:float,s:=1.,base:=0.)->void:
	if base<.02:block(x,z,.92*s,.92*s)
	m.save(Vector3(x,base,z),s)
	m.drum(0.,.286,0.,.724,.572,.724,PLANK,1.24,10)
	m.drum(0.,.858,.0,.898,.572,.898,PLANK,.81,10)
	m.drum(0.,1.146,.0,.699,.046,.699,OAK,1.,10)
	for y in [.118,.35,.83,1.05]:
		var w:float=.936-.29*absf(y-.571)
		m.drum(.0,y,.0,w,.067,w,STEEL,1.,10)
	m.restore()

func _ferry()->void:
	# An island of stone reaches into a flooded basin, then a pair of piers.
	# Water is intentionally solid. Every edge corresponds to a visible plank.
	m.box(0,.009,-3.56,24.,.018,12.88,"35596c")
	for i in 120:
		var x:float=m.r(-11.4,11.4)
		var z:float=m.r(-9.9,2.64)
		m.box(x,.023,z,m.r(.17,1.09),.007,m.r(.027,.089),GLASS if i%3 else "a7cdd4")
	block(-8.023,-3.56,7.954,12.88)
	block(7.031,-3.56,9.938,12.88)
	for j in 24:
		var z:=-9.734+j*.536
		m.box(-1.,.029,z,6.12,.032,.513,OAK if j%3==0 else PLANK)
		for x in [-3.512,1.54]:m.drum(x,.045,z,.061,.012,.064,INK)
	path([Vector2(0.,10.),Vector2(-1.51,6.97),Vector2(-1.,3.)],3.08,OAK)
	for x in [-3.71,1.702]:
		block(x,-3.419,.193,12.2)
		for i in 5:
			var z:=-9.419+i*3.
			block(x,z,.504,.468)
			m.drum(x,.507,z,.417,1.024,.418,LEATHER,.91,9)
			for j in range(3):m.drum(x,.716+j*.1,z,.449,.073,.449,SAND,1.,9)
			if i<4: m.curve(Vector3(x,.896,z),Vector3(x,.896,z+3.),.297,.042,BRASS)
	# Abandoned clinker boat on the right with folded sail, tiller and mooring lines.
	m.save(Vector3(4.772,.016,-4.734),1.,-.113)
	for s in [-1.,1.]:
		for i in range(10):
			var a:=PI*i/10.
			var b:=PI*(i+1)/10.
			var p:=Vector3(s*1.43*sin(a),.813+.37*pow(cos(a),2.),3.591*cos(a))
			var q:=Vector3(s*1.43*sin(b),.813+.37*pow(cos(b),2.),3.591*cos(b))
			m.quad(Vector3(p.x*.721,.0,p.z*.832),Vector3(q.x*.721,.0,q.z*.832),q,p,PLANK)
			m.bar(p,q,.069,BRASS)
	m.drum(.0,.721,.0,2.58,.081,6.834,LEATHER,1.,20)
	for j in 4:m.box(0.,.84,-1.86+j*1.16,1.908,.124,.294,OAK)
	m.drum(.0,3.032,.0,.183,5.01,.183,LEATHER,.43)
	m.bar(Vector3(-1.63,4.779,-.04),Vector3(1.63,4.98,-.04),.078,OAK)
	m.tri(Vector3(-1.522,4.725,-.04),Vector3(-.1,4.821,-.04),Vector3(-.11,1.824,-.04),SAND)
	m.tri(Vector3(.121,4.782,-.04),Vector3(1.411,4.91,-.04),Vector3(.127,2.684,-.04),OXBLOOD)
	for s in [-1.,1.]:m.curve(Vector3(0.,5.12,0),Vector3(0.,1.128,s*3.48),.183,.026,INK)
	m.restore()
	for z in [-7.53,-1.74]:
		block(1.957,z+.414,.521,.127)
		m.curve(Vector3(1.69,.97,z+.41),Vector3(4.45,1.08,z),.31,.032,SAND)
	for p in [Vector2(-6.,3.97),Vector2(-5.21,4.744),Vector2(5.,4.56)]:barrel(p.x,p.y)
	lantern(-3.71,3.409,2.54)
	lantern(1.702,3.409,2.54)
	pointer(4.37,6.26,false)

# Open houses. Clockwise footprints are in absolute world coordinates.
# A high lintel and two leaves hinged against the walls mark a walk-through door.
func room(center:float,width:float,front:float,entry:float,wall_color:String,trim:String)->void:
	var left:=center-width*.5
	var right:=center+width*.5
	var depth:=front+9.61
	var back:=-9.736
	var n:=ceili(width/.62)
	for i in n:
		m.box(left+(i+.5)*width/n,.014,front-depth*.5,width/n-.016,.027,depth,PLANK if i%3 else "754638")
	wall(center,back,width+.34,.508,4.51,wall_color)
	m.box(center,4.51,back,width+.81,.304,.978,trim)
	m.box(center,4.711,back,width+.917,.123,1.728,INK)
	m.tri(Vector3(left,4.721,back),Vector3(right,4.721,back),Vector3(center,6.59,back),wall_color)
	for s in [-1.,1.]:
		var x:float=center+width*.5*s
		wall(x,front-depth*.5,.346,depth,1.012,trim)
		m.box(x,1.057,front-depth*.5,.481,.103,depth,BRASS)
		wall(x,back+.621,.647,.732,4.614,trim)
		m.beam(Vector3(center,6.59,back),Vector3(x,4.721,back),.258,.54,INK)
		m.beam(Vector3(x,2.831,back+.267),Vector3(x-1.59*s,4.417,back+.267),.158,.173,trim)
		var wing:=absf(x-entry)-1.208
		var u:float=x-s*wing*.5
		wall(u,front,wing,.341,.628,trim)
		m.box(u,.667,front,wing+.1,.103,.396,BRASS)
		var jamb:float=entry+1.365*s
		wall(jamb,front,.302,.488,2.736,trim)
		m.box(jamb,.261,front,.433,.412,.601,STEEL)
		m.box(jamb,2.627,front,.471,.181,.59,BRASS)
		m.box(entry+s*1.843,1.042,front+.202,.801,2.083,.111,PLANK)
		block(entry+s*1.843,front+.202,.801,.111)
		for y in [.23,.933,1.883]:m.box(entry+s*1.843,y,front+.276,.846,.113,.091,INK)
		m.ball(entry+s*2.103,1.04,front+.316,.121,.142,.121,GOLD)
	m.beam(Vector3(entry-1.56,2.771,front),Vector3(entry+1.56,2.771,front),.275,.414,trim)
	m.box(entry,2.884,front,3.531,.131,.551,BRASS)
	for i in 3:
		m.box(center,1.02+i*1.604,back+.264,width,.108,.109,trim)
	path([Vector2(0,10),Vector2(entry-.662,front+2.086),Vector2(entry,front+.3)],2.024,OAK)
	textile(entry,front-1.313,2.282,2.529,OXBLOOD)
	lantern(left-.8,front+.5,2.02)
	lantern(right+.8,front+.5,2.02)

func window(x:float,w:=1.57)->void:
	block(x,-9.198,w+.437,.588)
	m.box(x,2.562,-9.408,w+.29,2.571,.231,LEATHER)
	m.box(x,2.568,-9.267,w,2.272,.089,GLASS)
	for i in 3:m.box(x-w*.25+i*w*.25,2.57,-9.167,.066,2.273,.091,BRASS)
	for y in [1.433,2.239,2.956,3.718]:m.box(x,y,-9.141,w+.08,.084,.144,PINE)
	m.box(x,1.32,-9.113,w+.41,.146,.441,BRASS)

func stack(x:float,z:float,w:float,h:float,c:String)->void:
	wall(x,z,w,.69,h,c)
	block(x,z+.434,w+.096,.534)
	for i in range(4):
		m.box(x,.13+i*(h-.16)/3.,z+.132,w+.143,.137,.756,OAK)
	for s in [-1.,1.]:m.box(x+s*w*.486,h*.5,z+.386,.091,h,.092,BRASS)

func bird(x:float,y:float,z:float,turn:float)->void:
	m.save(Vector3(x,y,z),1.,turn)
	m.ball(0.,.341,0.,.27,.531,.31,INK,.295,9)
	m.ball(.091,.546,.014,.261,.243,.236,COAL,0.,9)
	m.bar(Vector3(.142,.536,.014),Vector3(.324,.492,.014),.066,INK,6,.042)
	m.bar(Vector3(-.106,.271,.024),Vector3(-.31,.108,.024),.064,COAL,6,.348)
	for s in [-1.,1.]:
		m.ball(.141,.575,.109*s,.037,.035,.039,GOLD,0.,6)
		m.bar(Vector3(.076,.168,s*.046),Vector3(.087,.0,s*.078),.018,INK)
	m.restore()

func _post()->void:
	room(-1.29,13.4,.132,1.194,PINE,LEATHER)
	window(2.51,2.17)
	desk(-1.346,-3.953,6.739)
	stack(-3.27,-8.942,7.492,3.677,LEATHER)
	for i in 8:
		for j in 4:
			var x:float=-6.393+.891*i
			var y:=.543+j*.844
			m.box(x,y,-8.459,.813,.787,.153,INK if (i+j)%3==1 else PINE)
			m.box(x,y+.117,-8.36,.372,.056,.049,BRASS)
			if (i+j)%4==2:
				m.box(x,y-.142,-8.317,.486,.273,.041,PAPER,.04*i)
				m.coin(x,y-.12,-8.278,.109,.101,.022,ROSE,8)
	for i in 10:
		var p:Vector3=Vector3(m.r(-4.316,1.413),1.052+.014*i,-3.92+m.r(-.201,.21))
		m.box(p.x,p.y,p.z,.528,.016,.312,PAPER,0.,m.r(-.24,.24))
		m.drum(p.x,p.y+.018,p.z,.091,.022,.09,ROSE,1.,7)
	bird(1.57,1.041,-4.07,-.3)
	bird(-4.298,1.076,-3.84,PI+.46)
	bird(2.21,2.957,.138,.11)
	for j in 3:
		var x:float=8.+j*1.393
		var z:=-4.2+j*3.22
		wall(x,z,.35,.34,1.487,LEATHER)
		block(x,z,1.12,.744)
		m.box(x,1.566,z,1.11,.641,.692,OXBLOOD)
		m.box(x,1.602,z+.366,.647,.07,.084,INK)
		m.box(x,1.836,z,1.29,.127,.85,BRASS)
		bird(x,1.91,z,PI+.375*j)
	tree(-9.481,2.832)
	pointer(-5.216,4.339,false)

func _hearth()->void:
	room(1.219,13.001,1.46,-2.042,"9a6850",LEATHER)
	window(-2.783)
	window(5.716)
	# Arched black hearth. The logs and visible flames sit inside its mouth.
	wall(1.635,-8.38,3.641,2.13,3.357,SLATE)
	m.box(1.635,4.57,-8.93,1.679,3.734,1.306,COAL)
	m.box(1.635,6.317,-8.93,1.96,.31,1.536,STEEL)
	m.box(1.635,1.153,-7.288,2.517,2.304,.115,INK)
	m.coin(1.635,2.3,-7.274,2.521,1.075,.122,INK)
	m.arc(1.635,2.302,-7.149,1.343,.62,.146,GLINT,.0,PI,16)
	for s in [-1.,1.]:
		m.box(1.635+s*1.334,1.147,-7.21,.251,2.328,.259,GLINT)
	wall(1.635,-6.956,3.672,.951,.218,DUSK)
	for i in 5:
		var a:=1.635-.946+i*.453
		m.bar(Vector3(a,.31,-6.596),Vector3(a+.241,.407,-7.172),.132,LEATHER)
		flame(a,.375,-6.903,1.58+sin(i*.71)*1.52)
	for i in 6:m.drum(.61+i*.412,.638,-6.591,.072,.711,.072,INK)
	desk(-1.47,-3.647,4.598)
	m.drum(-2.8,1.212,-3.63,.491,.34,.471,INK,.822)
	m.arc(-2.8,1.273,-3.63,.214,.331,.026,BRASS,0,PI)
	for i in range(2):
		var z:=-5.19+i*3.989
		var x:float=5.76
		wall(x,z,2.132,2.903,.379,LEATHER)
		m.box(x,.479,z,2.04,.218,2.86,PAPER)
		m.box(x,.589,z+.466,2.114,.168,1.926,PINE)
		m.ball(x,.684,z-.906,1.534,.341,.68,SAND)
		for s in [-1.,1.]:
			m.box(x+.924*s,.57,z-1.385,.17,1.134,.18,PLANK)
	for i in 3:barrel(-8.137+i*.473,-2.316-i*1.306,1.)
	tree(9.511,3.534,.91)
	pointer(5.103,4.71,false)

func bottle(x:float,h:float,z:float,c:String,s:=1.)->void:
	m.drum(x,h+.157*s,z,.171*s,.31*s,.171*s,c,.899,8)
	m.drum(x,h+.351*s,z,.157*s,.084*s,.157*s,c,.389,8)
	m.drum(x,h+.438*s,z,.069*s,.137*s,.069*s,c,1.,8)
	m.drum(x,h+.507*s,z,.08*s,.045*s,.08*s,GOLD)
	m.drum(x,h+.151*s,z,.177*s,.121*s,.177*s,SAND,1.,8)

func roundtable(x:float,z:float)->void:
	block(x,z,1.826,1.826)
	m.drum(x,.404,z,.275,.813,.275,LEATHER,.913,9)
	m.drum(x,.846,z,1.823,.15,1.825,OAK,1.,16)
	m.drum(x,.894,z,1.748,.079,1.746,PLANK,1.,16)
	bottle(x+.274,.941,z,PINE)
	for side in [-1.,1.]:
		var p:=Vector2(x+1.324*side,z+.34*side)
		block(p.x,p.y,.61,.61)
		m.drum(p.x,.23,p.y,.36,.46,.364,LEATHER,.752,8)
		m.drum(p.x,.486,p.y,.614,.152,.604,OXBLOOD,1.,9)
		m.drum(x+side*.413,1.021,z+.313*side,.187,.17,.19,BRASS,1.123,8)

func _wine()->void:
	room(-.483,17.28,2.634,2.223,OXBLOOD,LEATHER)
	desk(-1.845,-4.682,8.46)
	wall(-5.72,-6.188,.763,2.256,1.039,PLANK)
	window(-.986)
	for x in [-5.197,3.259]:
		stack(x,-8.891,5.074,3.409,LEATHER)
		for j in 3:
			for i in range(10):
				if (i+j)%7==1:continue
				bottle(x-1.901+i*.407,.211+j*1.082,-8.501,[PINE,GLASS,ROSE,STEEL][(j+i)%4],m.r(.94,1.367))
	for i in 4:
		var x:float=-5.237+i*2.07
		bottle(x,1.051,-4.62,PINE)
		block(x,-3.651,.71,.74)
		m.drum(x,.261,-3.651,.149,.51,.149,BRASS)
		m.drum(x,.546,-3.651,.613,.119,.613,OXBLOOD)
	roundtable(-5.391,-.723)
	roundtable(5.346,-1.784)
	barrel(6.861,-7.59,1.327)
	barrel(6.135,-6.397,1.116)
	barrel(-7.646,5.146)
	barrel(-6.841,4.35)
	m.curve(Vector3(-8.039,4.13,-8.79),Vector3(7.234,4.13,-8.79),.617,.023,BRASS)
	for j in 13:
		var k:=float(j)/12.
		var x:float=lerpf(-8.039,7.234,k)
		var y:=4.13-4.*k*(1.-k)*.617
		m.tri(Vector3(x-.213,y,-8.76),Vector3(x+.212,y,-8.76),Vector3(x,y-.359,-8.76),PAPER if j%3 else ROSE)

func balance(x:float,y:float,z:float,s:float)->void:
	m.save(Vector3(x,y,z),s)
	m.drum(0.,.636,.0,.105,1.27,.107,BRASS,.67,8)
	m.drum(.0,.074,.0,.53,.143,.53,LEATHER,.71,10)
	m.box(.0,1.295,.0,2.326,.092,.099,GOLD,.115)
	m.ball(.0,1.432,.0,.235,.237,.226,BRASS)
	for side in [-1.,1.]:
		var h:float=.466+.119*side
		m.drum(side,h,.0,.592,.112,.58,BRASS,1.235,12)
		for j in [-1.,1.]:
			m.bar(Vector3(side,1.29+.119*side,0.),Vector3(side+.326*j,h,.0),.014,GOLD,5)
	m.restore()

func _pawn()->void:
	room(.549,14.947,.786,.152,PINE,COAL)
	desk(2.239,-4.75,6.547)
	balance(.772,1.063,-4.736,1.017)
	stack(3.847,-8.885,5.267,3.95,INK)
	for j in 4:
		for i in 3:
			var x:float=1.961+j*1.229
			var y:=.25+i*1.246
			m.box(x,y+.329,-8.483,.965,.641,.308,PLANK)
			m.box(x,y+.432,-8.282,.945,.042,.074,BRASS)
			m.coin(x,y+.344,-8.239,.167,.173,.064,GOLD,8)
	for i in range(5):
		var x:float=-5.151+i*1.22
		var h:float=2.886+.422*sin(i*2.2)
		m.drum(x,h+(4.281-h)*.5,-8.904,.044,4.281-h,.057,BRASS)
		m.coin(x,h,-8.904,1.053,1.053,.253,BRASS,24)
		m.coin(x,h,-8.766,.886,.887,.074,PAPER,24)
		for j in 12:
			var a:=j*PI/6.
			m.box(x+cos(a)*.356,h+sin(a)*.356,-8.71,.095,.029,.041,INK,a)
		for a in [i*1.28+.46,i*.61+.19]:m.bar(Vector3(x,h,-8.63),Vector3(x+cos(a)*.296,h+sin(a)*.296,-8.63),.023,INK,5)
		m.coin(x,h,-8.591,.095,.095,.049,ROSE,8)
	for i in 3:
		var x:float=-4.922+i*.892
		wall(x,-3.414,.651,.676,1.113+i*.191,LEATHER)
		m.drum(x,1.123+i*.191,-3.414,.612,.071,.608,BRASS)
		m.drum(x,1.321+i*.191,-3.414,.309,.332,.331,[GLASS,ROSE,GOLD][i],.057,6)
	for i in 3:
		m.ball(.152+float(i-1)*.35,3.363+absf(i-1)*.192,.78,.389,.39,.393,GOLD)
		m.bar(Vector3(.152,2.85,.781),Vector3(.152+float(i-1)*.35,3.25+absf(i-1)*.192,.78),.037,BRASS)
	tree(-9.345,-2.653)
	pointer(5.737,5.18,false)

func _dealer()->void:
	path([Vector2(.0,10.),Vector2(3.24,5.12),Vector2(-.62,1.47),Vector2(-.618,-2.983)],2.316,SAND)
	var x:float=-1.619
	for side in [-1.,1.]:
		for z in [-8.66,-4.499]:
			wall(x+side*3.94,z,.218,.216,3.447,LEATHER)
			m.ball(x+side*3.94,3.461,z,.351,.391,.35,BRASS)
	m.box(x,3.481,-8.66,8.393,.179,.181,INK)
	m.box(x,3.185,-4.499,8.393,.18,.181,INK)
	for i in 12:
		var u:float=x-3.852+.701*i
		var c:String="64416a" if i%2 else SAND
		m.box(u,3.574,-7.615,.706,.091,2.311,c,0.,0.,-.136)
		m.box(u,3.429,-5.298,.706,.092,2.503,c,0.,0.,.236)
		m.box(u,3.041,-4.112,.706,.269,.089,c)
		m.tri(Vector3(u-.358,2.917,-4.063),Vector3(u+.358,2.917,-4.063),Vector3(u,2.543,-4.063),c)
		m.ball(u,2.559,-4.077,.094,.127,.097,BRASS,0.,6)
	desk(x,-3.928,7.735)
	balance(x+1.768,1.056,-3.896,.803)
	for i in 5:
		var x1:=x-3.317+i*.573
		bottle(x1,1.043,-3.98,[GLASS,PINE,OXBLOOD,ROSE,COAL][i],1.26-i*.074)
		m.box(x1+.16,1.064,-3.616,.193,.039,.124,PAPER)
	for i in 8:
		var a:=x+3.13+.31*sin(i*.82)
		m.drum(a,1.061+.044*i,-3.984,.271,.053,.231,GOLD,.93,9)
	# A stack of dubious reliquaries. Hinged clamshell lids make the stock visible.
	for j in 3:
		var p:=Vector2(5.95+1.27*j,-3.87+1.871*j)
		wall(p.x,p.y,2.152,1.286,.71,PLANK)
		m.box(p.x,.74,p.y,2.051,.057,1.171,INK)
		m.box(p.x,1.261,p.y-.663,2.168,1.187,.094,OAK,.0,.0,-.212)
		for s in [-1.,1.]:
			m.box(p.x+.783*s,.366,p.y,.124,.744,1.313,BRASS)
		for i in 6:
			m.drum(p.x-.747+.298*i,.845,p.y,.26,.203,.289,[BRASS,ROSE,GLASS,GOLD][(i+j)%4],.541,6)
	barrel(-7.781,-3.554,1.1)
	barrel(-8.901,-3.542,1.1)
	barrel(-8.253,-4.602,1.13)
	tree(-9.43,2.133,1.371)
	tree(9.51,-7.691,1.19)
	lantern(-5.992,-2.316)
	lantern(2.752,-2.343)
	pointer(-3.513,4.765,false)
