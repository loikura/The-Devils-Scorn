extends RefCounted
## Built in the same local coordinates as the paved trails. No background plates.
const Clay := preload("res://paper_kiln.gd")
const Trail := preload("res://core/trail.gd")
const Mourner := preload("res://night_mourner.gd")
const GILT := "d29155"
const FIRE := "ffbc59"
const IRON := "201d2a"
const LIMESTONE := "867c7d"

static func verge(m: Clay, host: Node3D, chapter: String, mode: String, length: float) -> void:
	var net = Trail.for_region(chapter,mode=="fork")
	if chapter=="预葬墓园" and mode=="road":
		for spot in Mourner.graves():
			m.save(spot,1.,m.r(-.48,.48),m.r(-.13,.11))
			tablet(m,true)
			m.restore()
		m.flush(host,"LostNames")
	# Space the perimeter irregularly. Casts are batched by cell so distant
	# sections can be culled as the player rounds a bend.
	for cell in range(-1,ceili(length/10.)+1):
		for side in [-1.,1.]:
			var x := cell*10.+m.r(2.3,6.4)
			var z: float = side*m.r(13.75,15.3)
			m.shade(x+.56,z-.52,10.74,5.38,.47,.03)
			var scale_ := m.r(.87,1.12)
			if side>0. and x<10.:
				# From the entrance, a tall foreground beam can hide the first booth.
				scale_ *= .37
			elif side>0. and not net.clear_of_sites(x,z,6.3):
				scale_ *= .53
			m.save(Vector3(x,-.17,z),scale_,PI if side>0 else .0)
			silhouette(m,chapter,cell)
			m.restore()
			if chapter=="预葬墓园":
				for k in 3:
					var pt := Vector3(x-4.+3.*k,-.09,side*m.r(10.3,13.6))
					if not net.clear_of_sites(pt.x,pt.z,2.35) or net.clearance(pt.x,pt.z)<3.6: continue
					m.save(pt,m.r(.57,1.16),m.r(-.77,.77))
					if k==1: thorn(m)
					else: tablet(m,false)
					m.restore()
		# Each gap gets a small, local clue to the character of this district.
		var accepted := PackedVector2Array()
		for i in 7:
			var x := cell*10.+m.r(.0,10.)
			var z := m.r(-10.7,10.7)
			if net.clearance(x,z) < 3.04 or not net.clear_of_sites(x,z,2.): continue
			var crowded := false
			for other in accepted:
				if other.distance_squared_to(Vector2(x,z))<6.25: crowded=true
			if crowded: continue
			accepted.append(Vector2(x,z))
			if chapter=="预葬墓园":
				var overlap := false
				for spot in Mourner.graves():
					if spot.distance_squared_to(Vector3(x,0,z))<3.: overlap = true
				if overlap: continue
			m.shade(x+.24,z-.06,2.5,1.41,.54,.28)
			m.save(Vector3(x,0,z),m.r(.62,.93),m.r(-.62,.62))
			match chapter:
				"预葬墓园":
					if i%4==1: thorn(m)
					else: tablet(m,false)
				"昨日法庭": docket(m)
				"借火驿道": warmer(m)
				"明日总装厂": pipe(m,0.,m.r(.79,1.55),true)
				"身后戏院":
					for j in 3: seat(m,j*.57,0.)
				"天王星·倒悬王庭":
					var at := m.vertices.size()
					m.drum(0,.94,0,.76,1.2,.76,"7798ae",.042,5,-.26)
					m.drum(-.155,.16,0,.77,.4,.78,"4b5268",.3,5,PI-.26)
					m.animate(at,3)
				"枕下海":
					var at := m.vertices.size()
					m.bar(Vector3(0,.04,0),Vector3(.47,1.52,0),.034,"d9a3a7")
					m.arc(.5,1.61,0,.16,.24,.027,"e3b883")
					m.animate(at,3,.53)
				"第零行": terminal(m,.96)
				"照常镇":
					m.ball(0,.22,0,1.7,1.41,1.43,"665253",.25,8)
					m.box(.24,.8,.0,.23,.17,.77,GILT)
			m.restore()
		m.flush(host,"Gloaming"+str(cell))

static func silhouette(m: Clay, chapter: String, cell: int) -> void:
	match chapter:
		"预葬墓园":
			for x in [-3.2,2.7]:
				m.save(Vector3(x,.0,.0),m.r(.99,1.46),m.r(-.36,.57))
				thorn(m)
				m.restore()
			fence(m)
			if cell%2==0:
				m.box(0,1.29,-1.,2.67,2.64,2.35,"455363")
				m.drum(0,3.14,-1.,4.44,1.62,4.44,IRON,0.,4)
				m.box(0,1.11,.244,1.17,2.29,.17,"10111f")
				m.arc(0,1.83,.283,.54,.83,.07,LIMESTONE,0.,PI,10)
				for side in [-1.,1.]: m.drum(side*.64,.93,.296,.21,1.88,.235,LIMESTONE,.9,6)
				m.box(.0,4.01,-1.,.172,1.14,.158,IRON)
				m.box(.0,4.13,-1.,.73,.149,.151,IRON)
		"昨日法庭":
			for i in 4:
				var x := i*2.25-3.375
				var h := 4.51 if i!=posmod(cell,4) else 2.28
				m.drum(x,h*.5,0,.82,h,.82,"b09388",.82,10)
				for y in [.16,h-.21]: m.box(x,y,0,1.07,.41,1.02,"725561")
				m.box(x,h-.39,0,.934,.086,.935,GILT)
				if h>3.:
					m.box(x,2.8,.46,.924,2.24,.095,"762131")
					m.tri(Vector3(x-.46,1.68,.48),Vector3(x,1.18,.48),Vector3(x+.46,1.68,.48),"762131")
					m.box(x,2.45,.53,.48,.48,.047,GILT,.785)
			m.box(0,4.71,0,9.13,.47,1.13,"594452",.018)
			m.curve(Vector3(-3.3,4.41,0),Vector3(3.37,4.53,0),1.27,.029,GILT)
		"借火驿道":
			for i in 3: pipe(m,i*1.53-1.56,m.r(2.55,6.62),false)
			m.box(.0,.91,.0,6.,1.96,1.91,"40313a")
			for j in 9:
				m.box(-2.43+j*.615,1.18,1.,.295,.642,.084,FIRE if j%3==1 else "a34d37")
			for y in [3.5,3.95]:
				m.curve(Vector3(-5.,y,.34),Vector3(5.,y-.15,.34),m.r(.56,1.16),.041,IRON)
		"明日总装厂":
			for i in 4: pipe(m,i*1.65-2.36,m.r(1.72,6.97),true)
			for y in [2.87,3.52]: m.box(0,y,.74,10.3,.112,.37,"19191d")
			for i in 20: m.box(i*.5-4.75,3.2,.73,.065,.84,.17,"25252a",.68 if i%2 else -.68)
		"第零行":
			for i in 8:
				m.save(Vector3(i*1.2-4.2,0,.39*sin(i)),.95)
				terminal(m,m.r(2.81,6.23))
				m.restore()
		"身后戏院":
			for row in 3:
				m.box(.0,row*.39,-row*.8,8.6,.71,.81,"451e37")
				for i in 10: seat(m,i*.81-3.7,-row*.8,row*.39+.35)
			for x in [-4.3,4.3]:
				for i in 3: m.ball(x+.42*i,2.41,.0,.784,7.,.77,"a62639" if i!=1 else "5c1b30",.052,7)
		"天王星·倒悬王庭":
			var body := m.vertices.size()
			m.ball(0,3.,.0,3.36,3.36,3.36,"59859b",0.,15)
			m.arc(0,3.,1.6,3.02,.41,.052,"dfc183",0.,TAU,36,-.39)
			m.animate(body,3)
		"照常镇":
			for i in 3:
				var x := i*2.88-2.88
				m.box(x,1.69,0,2.77,3.42,2.41,"896456")
				m.drum(x,3.81,0,4.,1.35,4.,IRON,.0,4)
				for side in [-1.,1.]: m.box(x+side*.56,2.,1.24,.51,.81,.12,FIRE if i==1 else IRON)
			m.box(0,.918,1.25,.83,1.98,.168,IRON)
		"枕下海":
			for i in 4:
				var h := m.r(1.27,3.91)
				var x := i*2.3-3.55
				var start := m.vertices.size()
				m.arc(x,h,0,.48,.48,.067,"e1b490",0.,TAU,19)
				m.box(x,h,0,.31,.31,.31,FIRE,.785)
				m.animate(start,3)
				m.bar(Vector3(x,h+.46,0),Vector3(x,9.,0),.017,"ba899d")

static func tablet(m: Clay, marked: bool) -> void:
	m.shade(.21,0.,2.46,1.389,.55)
	m.box(0,.082,0,1.04,.17,.59,"384452")
	var c := "9bb0ae" if marked else m.pick(["637487","505d69","556576"])
	if marked:
		m.box(0,.57,0,.787,.93,.31,c)
		m.coin(0,1.035,0,.79,.71,.31,c,13)
		for z in [-.162,.162]:
			m.arc(0,1.,z,.299,.292,.023,"546571",0.,PI,11)
			m.box(.0,.952,z,.066,.412,.037,"425165")
			m.box(.0,1.01,z,.266,.068,.04,"425165")
			for j in 3: m.box(.0,.654-j*.127,z,.47-.072*j,.034,.025,"4a5166")
		m.drum(-.42,.217,.37,.118,.424,.118,"c8bfab")
		m.ball(-.42,.518,.37,.086,.192,.085,FIRE,.084,6)
	else:
		m.box(.0,.857,.0,.242,1.63,.217,c,.089)
		m.box(-.047,1.127,.0,.931,.231,.216,c,.089)
		m.box(.0,.289,.0,.59,.29,.38,c)

static func thorn(m: Clay) -> void:
	m.shade(.79,-.22,4.39,1.31,.46,.42)
	var trunk := Vector3(-.29,1.98,.04)
	var top := Vector3(.21,3.54,.01)
	m.bar(Vector3(0.,-.13,.0),trunk,.311,IRON,7,.51)
	m.bar(trunk,top,.18,IRON,7,.54)
	for i in 5:
		var a := float(i)*2.29
		var root := Vector3(0,.27,0)
		m.bar(root,Vector3(.91*cos(a),-.052,.91*sin(a)),.166,IRON,5,.03)
		var p := trunk.lerp(top,.18*i)
		var b := p+Vector3(m.r(1.12,1.72)*cos(a),m.r(.43,1.55),1.35*sin(a))
		var tip := b+Vector3(.51*cos(a+.56),.99,.5*sin(a+.56))
		m.bar(p,b,.093,IRON,5,.59)
		m.bar(b,tip,.067,IRON,5,.02)
		m.bar(b,b+Vector3(.56*cos(a-.91),.43,.63*sin(a-.91)),.053,IRON,5,.01)

static func fence(m: Clay) -> void:
	for j in 15:
		var x := j*.62-4.41
		m.box(x,.93,.76,.061,1.78,.065,IRON)
		m.drum(x,1.93,.76,.205,.419,.21,IRON,0.,4)
	for y in [.56,1.47]: m.box(0,y,.76,9.42,.077,.095,IRON)

static func warmer(m: Clay) -> void:
	m.shade(.0,.0,4.28,3.52,.48,0.,true)
	m.drum(0,.28,0,.67,.57,.67,IRON,.53,7)
	m.drum(0,.65,0,.67,.31,.66,"4e3b39",1.45,8)
	for i in 6:
		var start := m.vertices.size()
		m.ball(m.r(-.28,.27),.95,.19*cos(i),.21,m.r(.41,.84),.21,FIRE if i%2 else "eb6029",m.r(-.38,.23),6)
		m.animate(start,3,.26+i*.054)

static func pipe(m: Clay,x: float,h: float,white: bool) -> void:
	m.drum(x,h*.5,0,.943,h,.94,"cac5c3" if white else "594852",.68,9)
	for y in [.31,h-.19,h*.62]: m.drum(x,y,0,.993,.12,.99,IRON,1.,9)
	if not white: m.drum(x,h-.38,0,.77,.159,.76,FIRE,.9,8)

static func foundry(m: Clay) -> void:
	for i in 4: pipe(m,-2.35+i*1.44,2.21+sin(i*1.26),false)
	m.shade(0,.52,8.43,4.65,.62,0.)
	m.shade(0,1.44,6.15,4.19,.44,0.,true)
	m.box(0,.37,0,6.1,1.77,1.38,"372c36")
	m.box(0,1.31,0,6.34,.234,1.56,IRON)
	m.drum(0,.47,.0,2.59,2.28,2.49,"674038",.87,9)
	m.coin(0,.358,1.16,1.36,1.57,.18,FIRE,24)
	for i in range(-3,4): m.box(i*.19,.38,1.29,.064,1.48-.038*i*i,.125,IRON)
	for x in [-2.46,2.46]:
		for j in 3:
			m.box(x+j*.29-.28,.52,.75,.166,.56,.106,FIRE)
	m.curve(Vector3(-4.,3.39,0),Vector3(4.,3.36,0),1.309,.046,IRON)

static func docket(m: Clay) -> void:
	m.box(0,.42,0,1.23,.84,.92,"47303c")
	m.box(0,.839,0,1.33,.12,1.01,"9f7356")
	for i in 4: m.box(0,.93+.055*i,0,.58,.037,.73,"e7cfaa",0.,m.r(-.29,.21))
	m.drum(.137,1.069,.029,.154,.072,.149,"a2182f")
	m.drum(.49,1.161,.21,.091,.553,.083,"cfaf89")
	m.ball(.49,1.53,.21,.083,.188,.084,FIRE,.13,5)

static func seat(m: Clay,x: float,z: float,y:=0.) -> void:
	m.box(x,y+.541,z,.51,.911,.121,"751e32")
	m.box(x,y+.319,z+.22,.55,.26,.48,"3b172b")
	m.box(x,y+.842,z+.08,.378,.042,.046,GILT)

static func terminal(m: Clay,h: float) -> void:
	m.box(0,h*.5,0,.799,h,.77,"0b1929")
	for i in range(int(h*2.8)):
		m.box(.0,.18+i*.343,.39,.393 if i%2 else .58,.092,.038,"51e8c7" if i%3 else "20515e")

static func mirror(m: Clay) -> void:
	# No monumental stage here. A short line of empty picture frames closes in.
	for i in range(-2,3):
		var x := i*2.14
		var y := 1.356
		m.box(x,y,-3.1,1.86,3.01,.177,"111116")
		for s in [-1.,1.]:
			m.box(x+s*.96,y,-3.,.072,3.14,.208,LIMESTONE)
			m.box(x,y+s*1.56,-3.,1.97,.077,.208,LIMESTONE)
		m.beam(Vector3(x-.851,y-.56,-2.994),Vector3(x+.117,y+1.496,-2.994),.037,.04,"87818a")
