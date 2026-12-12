extends RefCounted
const Clay = preload("res://paper_kiln.gd")
const Town = preload("res://paper_town.gd")
const Show = preload("res://paper_apparitions.gd")
const C = ["b27b4f","91624a","73636a","a68067"]
const EARTH = ["d6b284","ebca9b","e4c492","caa173"]

static func make(m:Clay,host:Node3D,pal:Array,length:float,chapter:String) -> void:
	var tone := Color(pal[4])
	var lawn := Color(pal[5])
	m.box(length*.5,-.676,0,length+14,1.27,17.69,pal[5])
	for edge in [-5.5,length+5.5]:
		m.drum(edge,-.729,0,14.12,1.36,17.73,pal[5],1.,22)
		for side in [-1.,1.]:
			m.shade(edge+.38,side*4.814-.167,3.47,2.12,.31)
			m.save(Vector3(edge,0,side*4.814),.92,side*.57)
			watchtower(m,chapter)
			m.restore()
	m.etching = chapter=="明日总装厂"
	m.flush(host,"Causeway")
	for i in range(-4,int(length*.5)+5):
		var x := float(i)*2.
		for sign_z in [-1.,1.]:
			var edge: float = sign_z*(8.89+sin(i*.57+sign_z)*.58)
			m.drum(x,-.61,edge,3.63,1.17,m.r(2.9,4.34),pal[5],.88,9)
			m.drum(x,-.86,edge+sign_z*.54,2.74,1.27,m.r(3.51,4.04),m.pick(C),.81,8)
			m.drum(x,-.838,edge+sign_z*.3,4.88,.064,m.r(5.21,6.),Color(pal[2]).lightened(.22).to_html(false),1.,12)
			var chip := tone.lightened(m.r(.05,.20)).to_html()
			if i%5 in [0,1,3]:
				m.drum(x,.016,sign_z*m.r(3.62,4.17),m.r(.4,1.2),.104,.493,chip,.76,7)
			for k in 3:
				var p := Vector3(x+m.r(-1,1),.009,m.r(2.88,4.33)*sign_z)
				var color := tone.darkened(m.r(-.06,.10)).to_html()
				m.drum(p.x,p.y,p.z,m.r(.24,.84),.012,m.r(.17,.38),color,1.,6)
			if i%4 in [1,2] and sign_z>0:
				m.box(x,.41,sign_z*4.98,.15,.85,.16,Town.WOOD,m.r(-.086,.086))
				m.box(x,.842,sign_z*4.98,.18,.07,.185,Town.WALL)
				if i%4==1:
					for h in [.32,.63]:
						m.box(x+1.,h,sign_z*4.98,2.,.126,.082,Town.WOOD,m.r(-.045,.045))
			if i%7==(3 if sign_z>0 else 0):
				Town.lamp(m,x,0,sign_z*4.78,1.64)
				if not m.etching: m.shade(x,sign_z*4.78,3.9,2.81,.47,.0,true)
				m.shade(x+.62,sign_z*4.78-.29,1.81,.266,.25)
			var cluster := Vector3(x+m.r(-.74,.74),.08,sign_z*m.r(6.76,9.07))
			m.shade(cluster.x+.73,cluster.z-.19,2.89,1.67,.284)
			for j in 3:
				var w := m.r(.64,1.48)
				m.ball(cluster.x+j*.52,w*.19,cluster.z+m.r(-.46,.46),w,w*.79,w,lawn.darkened(m.r(-.2,.31)).to_html(),0.,7)
				if (i+j)%3==0:
					for k in 5:
						m.ball(cluster.x+j*.52+m.r(-.31,.31),w*.528,cluster.z+m.r(-.13,.55),.16,.18,.17,[Town.SILK,Town.SUN,Town.MELON][i%3],0.,5)
			if i%4==0 and not (i==0 and sign_z<0):
				var xx := x+m.r(-1.26,1.16)
				if i==4 and sign_z>0: xx=11.16
				m.shade(xx+.76,edge*.849,3.43,1.745,.327)
				m.save(Vector3(xx,.0,edge*.914),m.r(.63,1.27),m.r(-2.,2.))
				tree(m,pal[5],chapter=="预葬墓园")
				m.restore()
			for j in 3:
				var a := Vector3(x+m.r(-.85,.85),.02,sign_z*m.r(4.96,5.32))
				var y := m.r(.09,.231)
				m.tri(a-Vector3(.062,0,0),a+Vector3(.041,0,0),a+Vector3(m.r(-.17,.18),y,.074),lawn.darkened(.24).to_html())
				if j==0: m.ball(a.x,y,a.z,.114,.108,.119,m.pick([Town.SUN,Town.SILK,Town.MELON]),0.,5)
		if i%6==0: m.flush(host,"Coast"+str(i))
	m.flush(host,"OuterCliffs")
	verge(m,host,length,lawn,chapter)
	for i in 38:
		var x := m.r(-3,length+3.)
		for side in [-1.,1.]:
			var z: float = side*m.r(11.4,19.4)
			m.ball(x,-.94,z,m.r(.31,1.56),m.r(.42,1.39),1.2,m.pick(C),0.,7)
	m.flush(host,"Reef")
	for i in (3 if length>40 else 1):
		var at_x := .53+i*39.
		var scale_ := .84 if chapter=="借火驿道" else .997
		m.save(Vector3(at_x,.0,-9.456),scale_,.14 if i%2 else -.122)
		m.drum(.0,-.569,0.,5.,1.08,4.,lawn.lightened(.055).to_html(),.874,14)
		Show.landmark(m,chapter)
		m.restore()
		m.flush(host,"Horizon"+str(i))
	# Far-shore silhouettes remain visible when the orbit swings around the player.
	for i in (6 if length>40 else 3):
		var at := Vector3(4.28+i*14.4,-.24,14.215 if i%2==0 else -13.26)
		m.save(at,m.r(.68,1.07),m.r(-.42,.46))
		m.drum(0,-.41,0,6.6,1.03,4.68,lawn.darkened(.12).to_html(),.82,10)
		m.ball(1.58,.037,0,2.265,.936,2.24,pal[5],0.,8)
		if chapter=="预葬墓园": grave(m)
		elif chapter=="第零行":
			for j in 7: m.box(j*.5-1.5,.249,0,.239,m.r(1.,4.),.268,"326b79")
		elif i%3==2: Town.house(m,m.pick([Town.SEA,Town.WALL,Town.SILK]),Town.RED)
		else: Town.tower(m,Town.SILK,m.pick([Town.RED,Town.TEAL,Town.SLATE]))
		m.restore()
		m.flush(host,"Island"+str(i))
	for i in int(length*1.5):
		m.ball(m.r(-2,length+2.),m.r(.2,1.15),m.r(4.9,8.5)*(-1. if i%2 else 1.),.081,.081,.081,pal[3],0.,5)
	m.flush(host,"Fireflies",2)

static func watchtower(m:Clay,chapter:String) -> void:
	match chapter:
		"第零行":
			for i in 3:
				m.box((i-1)*.62,1.24,0,.526,4.78 if i==1 else 2.93,.78,"152534")
				for j in 9:
					m.box((i-1)*.62,.33+j*.243,.397,.281,.051,.029,"50edcd" if (j+i)%2 else "33908f")
			m.box(0,3.55,0,.712,.716,.757,"8beadc",.77)
		"预葬墓园":
			m.save(Vector3.ZERO,1.731)
			grave(m)
			m.restore()
			for x in [-1.,1.]:
				m.save(Vector3(x,0,.544),.77,-x*.51,-x*.16)
				grave(m)
				m.restore()
		"明日总装厂":
			for i in 3:
				var h := 2.93+cos(i*.738)
				m.drum(i*.69-.69,h*.5,0,.528,h,.53,"e1ddd9",.812)
				for y in [h-1.33,h-.062]: m.drum(i*.69-.69,y,0,.593,.129,.598,"292933")
				m.drum(i*.69-.69,h,0,.32,.097,.32,"1e1e24")
		"天王星·倒悬王庭","枕下海":
			Town.tower(m,"d5ceea","574775")
			m.arc(.0,3.05,0,1.884,.538,.057,Town.GOLD,0,TAU,25,.37)
		"身后戏院":
			Town.tower(m,"873a52",Town.INK)
			m.arc(.0,2.51,1.166,.34,.557,.056,Town.GOLD)
		_: Town.tower(m,Town.WALL,Town.RED)

static func verge(m:Clay,host:Node3D,length:float,lawn:Color,chapter:String) -> void:
	# Separate soft herbs and heads from the stonework so they can sway with the breeze.
	for i in range(-3,int(length)+5):
		for side in [-1.,1.]:
			var x := i+m.r(-.81,.81)
			var z:float = side*m.r(3.58,6.77)-.49*sin(x*.398)-.28*sin(x*.956+1.4)
			var dry := chapter in ["预葬墓园","身后戏院","照常镇"] or (i%6==0)
			var tone := m.pick(["c59359","f5c986","e49c50"]) if dry else lawn.lightened(m.r(.09,.37)).to_html()
			m.shade(x+.083,z,.91,.623,.238)
			for blade in 7:
				var p := Vector3(x+m.r(-.28,.28),.004,z+m.r(-.19,.19))
				var tip := Vector3(m.r(-.191,.191),m.r(.129,.498),m.r(-.148,.148))
				var right := Vector3(.055,0,.071).rotated(Vector3.UP,blade*1.937)
				m.tri(p-right,p+right,p+tip,tone if blade%2 else lawn.darkened(.19).to_html())
			if i%3==1:
				var dye := m.pick([Town.MELON,Town.SILK,Town.SUN,"fffad0"])
				for j in 3:
					var p := Vector3(x+m.r(-.375,.375),m.r(.26,.54),z+m.r(-.28,.28))
					m.bar(p,p-Vector3(.098,p.y,.0),.017,"59784d",4)
					for k in 4:
						var petal := p+Vector3(cos(k*PI*.5),sin(k*PI*.5),.0)*.067
						m.ball(petal.x,petal.y,petal.z,.132,.122,.138,dye,.0,5)
					m.ball(p.x,p.y,p.z+.066,.101,.089,.11,Town.GOLD,.0,5)
		if i%12==0: m.flush(host,"Wildflower"+str(i),3)
	m.flush(host,"Grass",3)

static func tree(m:Clay,tone:String,dry:=false) -> void:
	var color := Color(tone)
	m.bar(Vector3(0.,-.16,0),Vector3(.18,2.17,0),.204,Town.WOOD,7,.38)
	for i in 4:
		var angle := i*1.96
		var y := 1.56+i*.33
		var branch := Vector3(.73*cos(angle),y,.73*sin(angle))
		m.bar(Vector3(.11,y*.58,0),branch,.108,Town.WOOD,5,.33)
		if dry:
			m.bar(branch,branch+Vector3(.15,.59,.06),.056,Town.WOOD,5,.05)
		else:
			m.ball(branch.x,y+.37,branch.z,1.69,1.63,1.5,color.darkened(.28-i*.094).to_html(),angle,8)
	if not dry: m.ball(.23,3.11,0,1.81,1.59,1.65,color.lightened(.16).to_html(),.12,9)

static func arch(m:Clay) -> void:
	for side in [-1.,1.]:
		m.box(side*1.21,1.17,0,.51,2.34,.65,Town.WALL)
		m.box(side*1.21,.26,0,.72,.56,.86,Town.SLATE)
		m.box(side*1.21,2.33,0,.74,.19,.92,Town.WOOD)
		m.drum(side*1.21,2.82,0,1.16,.87,1.16,Town.RED,0.,4)
		m.ball(side*1.21,3.24,0,.19,.19,.19,Town.GOLD)
	for i in 11:
		var a := (i+.5)*PI/11.
		m.box(cos(a)*1.19,1.94+.83*sin(a),0,.35,.439,.54,Town.SILK if i%2 else Town.WALL,a-PI*.5)
	m.box(0,1.19,-.09,1.78,2.41,.18,Town.PINE)
	for i in 7: m.box(-.72+i*.24,1.19,.02,.217,2.35,.063,Town.TEAL)
	for y in [.46,1.7]: m.box(0,y,.063,1.9,.127,.085,Town.WOOD)
	Town.dial(m,0,2.72,.29,.411,true)

static func stall(m:Clay,color:String) -> void:
	m.box(0,.29,0,2.26,.57,1.51,Town.WOOD)
	m.box(0,.63,0,2.48,.144,1.76,Town.WALL)
	for side in [-1,1]: m.box(side*1.03,1.07,0,.111,2.1,.122,Town.WOOD)
	for i in 9:
		var x := (i-4)*.281
		var c := color if i%2==0 else Town.SILK
		m.box(x,2.08,0,.281,.107,2.24,c,0.,0.,.17)
		m.ball(x,1.885,1.09,.282,.325,.12,c)
		m.drum(x,.84,m.r(-.18,.35),.174,.348,.163,m.pick([Town.TEAL,Town.RED,Town.SUN]),.81,7)
	for side in [-1,1]: m.coin(side*.82,.311,.791,.74,.74,.164,Town.INK)

static func grave(m:Clay) -> void:
	m.box(0,.123,0,1.47,.31,.92,Town.SLATE)
	m.box(0,.812,0,1.08,1.433,.52,"948e84")
	m.coin(0,1.48,0,1.08,1.09,.52,"948e84")
	m.box(0,1.294,.269,.16,.87,.058,Town.SLATE)
	m.box(0,1.379,.269,.582,.144,.063,Town.SLATE)
	for i in 3: m.box(0,.713-i*.125,.281,.691-i*.086,.046,.062,Town.SLATE)

static func landmark(m:Clay,host:Node3D,id:String,chapter:String) -> void:
	var side := 1. if id in ["cache","dealer","ash","imp","court","pawn","bell_warden"] else -1.
	var yaw := 0. if side<0 else .22
	# Façades face +Z, including the few foreground props placed low beside the road.
	m.save(Vector3(0,0,side*(6.27 if side<0 else 5.74)),1.,yaw)
	m.shade(.808,-.31,7.64 if id=="cart" else 4.52,3.51,.372,.149)
	m.shade(.0,.04,6.78 if id=="cart" else 3.37,2.53,.27,.0)
	match id:
		"inn","fork_rest","post","pawn","court":
			m.save(Vector3.ZERO,.77 if side>0 else 1.,-.16)
			Town.house(m,Town.SEA if id in ["post","inn"] else Town.WALL,Town.RED,id!="court",id in ["court","pawn"])
			if id=="post":
				m.save(Vector3(-1.21,.51,-1.35),1.12)
				Town.bird(m)
				m.restore()
			Town.lamp(m,1.57,0,.95)
			m.flush(host,"Steeple")
			Town.smoke(m,-.81,4.03,-.36,.71)
			m.flush(host,"Hearth",4)
			m.restore()
		"cart":
			m.save(Vector3.ZERO,1.08,-.07)
			Town.locomotive(m)
			m.flush(host,"SteamEngine")
			Town.smoke(m,1.9,2.81,0,1.)
			m.flush(host,"Steam",4)
			m.restore()
		"gate": arch(m)
		"boss":
			m.save(Vector3.ZERO,1.26)
			arch(m)
			m.restore()
			for x in [-2.231,2.231]:
				Town.lamp(m,x,.0,1.12,2.491)
				m.box(x,1.43,0,.488,2.866,.435,Town.SLATE)
				m.drum(x,3.34,0,.79,.94,.786,Town.GOLD,0.,5)
		"fork_out":
			m.drum(0,1.31,0,.221,2.674,.221,Town.WOOD)
			for arm in [-1.,1.]:
				m.box(arm*.294,1.84+arm*.304,.1,1.772,.512,.203,Town.TEAL if arm<0 else Town.RED,arm*.039)
				m.tri(Vector3(arm*.96,2.013+arm*.31,.24),Vector3(arm*1.13,1.838+arm*.31,.24),Vector3(arm*.96,1.655+arm*.31,.24),Town.SILK)
			Town.flag(m,0.,2.541,0.)
		"ash":
			for i in 8:
				m.ball(m.r(-.61,.558),.144,m.r(-.352,.388),m.r(.18,.574),.315,.376,Town.SLATE)
			m.bar(Vector3(.0,.173,.0),Vector3(.44,1.21,.04),.041,Town.GOLD)
			m.ball(.397,1.183,.04,.225,1.013,.084,Town.SILK,-.451)
		"imp":
			for i in 3:
				m.box(i*.562-.48,.299,.0,.511,.607,.62,Town.WOOD)
				m.box(i*.562-.48,.481,.0,.531,.064,.636,Town.GOLD)
			m.ball(.02,.737,.0,.681,.24,.52,Town.WALL)
			for x in [-.71,.672]:
				m.drum(x,.866,.07,.114,.51,.131,Town.SILK)
				m.ball(x,1.217,.07,.143,.26,.123,Town.GOLD)
		"dealer","cabinet": stall(m,Town.RED if id=="cabinet" else Town.TEAL)
		"grave","altar","fork_shrine":
			grave(m)
			for i in range(-1,2): m.drum(i*.34,.38,.65,.16,.59,.16,Town.SILK)
			for i in range(-1,2): m.ball(i*.34,.81,.65,.145,.318,.141,Town.SUN)
		"watch":
			m.box(0,.67,0,.534,1.35,.54,Town.WOOD)
			Town.dial(m,0,1.622,.11,.71,true)
		"bell_warden":
			m.box(0,1.6,0,1.79,.158,.173,Town.WOOD)
			for x in [-.76,.76]: m.box(x,.811,0,.147,1.63,.157,Town.WOOD)
			m.drum(0,1.067,0,1.025,.88,1.025,Town.GOLD,.48,14)
			m.ball(0,.584,0,.284,.28,.28,Town.INK)
		"toll":
			Town.lamp(m,-.73,0,.11)
			for i in 7: m.box(i*.31-.69,1.+i*.076,.05,.322,.126,.16,Town.RED if i%2 else Town.SILK,.24)
		_:
			m.box(0,.316,0,1.29,.63,.81,Town.WOOD if id=="cache" else Town.TEAL)
			m.box(0,.711,0,1.38,.18,.89,Town.RED if id!="ash" else Town.SLATE)
			m.box(0,.562,.464,.24,.24,.08,Town.GOLD)
			for x in [-.44,.44]: m.box(x,.372,.443,.093,.742,.054,Town.GOLD)
	m.restore()
