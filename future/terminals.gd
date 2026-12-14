extends RefCounted
## The shared visitor builds materials, ground and characters. These six
## layouts add solid forms in metres. Positive Z faces the entrance.
const BONE := "eadcc2"
const INK := "201b2b"
const BRASS := "b4804a"
const GILT := "e7bc72"
const OAK := "57353a"
const RED := "9d3042"
const S := Vector3.BACK
const U := Vector3.UP
const X := Vector3.RIGHT

static func build(id:String, m, blocks:Array)->void:
	match id:
		"天王星·倒悬王庭": _orrery(m,blocks)
		"身后戏院": _opera(m,blocks)
		"第零行": _first_line(m,blocks)
		"照常镇": _market(m,blocks)
		"枕下海": _dream(m,blocks)
		"镜像队伍": _mirror(m,blocks)
		_: push_error("Missing terminal "+id)

static func _solid(blocks:Array,x:float,z:float,w:float,d:float)->void:
	blocks.append(Rect2(x-w*.5,z-d*.5,w,d))

static func _disk(blocks:Array,x:float,z:float,r:float)->void:
	# Three strips so a walk around a round pedestal follows its profile.
	_solid(blocks,x,z,r*2.,r*.94)
	for s in [-1.,1.]: _solid(blocks,x,z+s*r*.735,r*1.756,r*.53)

static func _road(m,p:Array,w:float,y:float,c:String)->void:
	var last:=Vector3.ZERO
	var h:=Vector3.ZERO
	var prev:=Vector3.ZERO
	for i in p.size():
		var next:=Vector3(p[i].x,y,p[i].y)
		var toward:Vector2=(p[mini(i+1,p.size()-1)]-p[i]).normalized()
		var side:=Vector3(-toward.y,0,toward.x)
		var v:Vector3=(prev+side).normalized()
		if i==p.size()-1: side=prev
		var width:=v*w*.5/maxf(.4,side.dot(v))
		if i>0:m.quad(last-h,last+h,next+width,next-width,c)
		last=next
		h=width
		prev=side

static func _band(m,center:Vector3,a:Vector3,b:Vector3,r:float,w:float,c:String,start:=0.,sweep:=TAU,count:=64)->void:
	var u:=a*cos(start)+b*sin(start)
	for i in range(1,count+1):
		var theta:float=start+sweep*i/count
		var v:=a*cos(theta)+b*sin(theta)
		m.quad(center+u*r,center+v*r,center+v*(r+w),center+u*(r+w),c)
		u=v

static func _line(m,x:float,z:float,r:float,w:float,col:String,y:=.034,start:=0.,sweep:=TAU)->void:
	_band(m,Vector3(x,y,z),X,S,r,w,col,start,sweep,56)

static func _gem(m,p:Vector3,r:float,h:float,c:String)->void:
	var last:=X*r
	for i in range(1,7):
		var next:=last.rotated(U,TAU/6.)
		m.tri(p+last,p+next,p+U*h,c)
		m.tri(p+next,p+last,p-U*h,c)
		last=next

static func _lantern(m,p:Vector3,r:float,color:String)->void:
	m.drum(p.x,p.y,p.z,r,1.3*r,r,color,.93,6)
	for d in [-1.,1.]:
		m.drum(p.x,p.y+r*d*.71,p.z,r*1.29,r*.22,r*1.29,BRASS,.88,6)
		m.bar(p+X*(r*d*.41)-U*r*.61+S*r*.205,p+X*(r*d*.41)+U*r*.62+S*r*.2,.039*r,INK,4)
	m.drum(p.x,p.y+r*.99,p.z,r*1.22,r*.47,r*1.22,INK,.22,6)

static func _court_tower(m,at:Vector3,k:float)->void:
	# Inverted castle. The roof's narrow tip points toward the floor.
	m.save(at,k)
	m.drum(0.,0.,0.,2.1,.31,2.1,"44587c",.94,8)
	m.drum(0.,-.23,0.,1.78,.16,1.78,GILT,1.,8)
	m.drum(0.,-1.55,0.,1.4,2.65,1.4,"7e99b5",1.1,8)
	for i in 8:
		m.save(Vector3.ZERO,1.,TAU*(float(i)+.5)/8.)
		m.box(0.,-1.57,.696,.31,1.97,.066,"213952")
		m.box(0.,-1.34,.746,.072,1.46,.045,"a1eff1")
		m.box(.275,-1.55,.68,.08,2.62,.181,"425776")
		m.restore()
	for j in 3:m.drum(0.,-2.87-j*.13,0.,1.85,.133,1.85,GILT if j==1 else "394462",1.,8)
	m.drum(0.,-4.52,0.,.058,2.677,.058,"476a91",31.,8)
	for j in 8:
		m.bar(Vector3(0.,-5.91,.0),Vector3(.91*cos(j*PI*.25),-3.19,.91*sin(j*PI*.25)),.038,BRASS)
	_gem(m,Vector3(0.,-6.138,0.),.16,.36,"d4faff")
	m.restore()

static func _orrery(m,b:Array)->void:
	const SEA := "81dbe5"
	const NIGHT := "383f64"
	var center:=Vector3(0.,6.77,-10.45)
	var a:=Vector3(.949,.315,0.).normalized()
	var b_axis:=Vector3(0.,0.,1.)
	# Annulus through the planet, with a lit leading edge and cubic markers.
	m.ball(center.x,center.y,center.z,6.15,6.15,6.15,"4aa2bc",0.,36)
	for lat in [-1.58,-1.42,.23,.43,1.55]:
		var size:=sqrt(3.083*3.083-float(lat)*lat)
		m.drum(0.,center.y+lat,center.z,size*2.,.074,size*2.,SEA,1.,48)
	_band(m,center,a,b_axis,4.2,1.61,"526588",0.,TAU,96)
	for r in [4.17,4.33,4.88,5.67,5.96,6.89]:
		_band(m,center+U*.046,a,b_axis,r,.045 if r<5. else .074,GILT if r==5.96 else SEA,0.,TAU,96)
	for i in 48:
		var t:=TAU*i/48.
		var p:=a*cos(t)+b_axis*sin(t)
		m.bar(center+p*4.6+U*.06,center+p*(5.58 if i%4==0 else 5.11)+U*.06,.022,BRASS,4)
		if i%7==0:
			var rad:float=.49+.06*(i%5)
			var sat:=center+6.89*p
			m.ball(sat.x,sat.y,sat.z,rad,rad,rad,BONE if i%2 else "6786ac",.0,9)
			m.arc(sat.x,sat.y,sat.z,rad*.83,rad*.27,.022,GILT,.0,TAU,18,.48)
	for side in [-1.,1.]:
		_court_tower(m,Vector3(side*8.14,8.5,-10.9),1.19 if side<0 else 1.02)
		_court_tower(m,Vector3(side*10.57,7.9,-11.96),.76)
		m.curve(Vector3(side*7.97,7.77,-10.91),Vector3(side*10.42,7.72,-11.77),1.6,.05,GILT)
		for j in 9:
			var v:=Vector3(side*(.75+j*.185),1.68,-8.88)
			var h:float=1.69+.69*cos(j*.68)
			m.drum(v.x,v.y+h*.5,v.z,.172,h,.172,"455881",.86,8)
			_gem(m,v+U*h,.126,.245,GILT)
	# Low terraces wrap a throne with an empty seat.
	for i in 3:
		m.box(0.,i*.18+.09,-8.17,6.46-i*.62,.18,3.57-i*.59,NIGHT if i!=1 else "687e9f")
		m.box(0.,i*.18+.15,-6.395-i*.295,6.42-i*.62,.033,.03,BRASS)
	_solid(b,0.,-8.17,6.46,3.57)
	m.box(0.,.865,-8.13,2.71,.65,1.71,"374565")
	m.box(0.,1.27,-8.13,2.45,.22,1.54,"588596")
	m.box(0.,2.08,-8.83,2.16,2.97,.217,NIGHT)
	m.coin(0.,3.48,-8.84,2.206,2.206,.273,NIGHT,32)
	m.arc(0,3.34,-8.616,1.06,1.06,.067,GILT,0.,PI,24)
	_gem(m,Vector3(0,3.14,-8.535),.36,.81,SEA)
	for s in [-1.,1.]:
		m.box(s*1.21,1.52,-8.13,.26,.94,1.73,"748bb1")
		m.box(s*1.21,2.02,-8.13,.34,.09,1.87,GILT)
		m.ball(s*1.21,2.217,-7.37,.39,.39,.39,SEA,0.,10)
		for j in 4:
			var v:=Vector2(s*(5.83+j*.48),-5.02+3.47*j)
			var h:=.67+(.6 if j<2 else .0)
			_solid(b,v.x,v.y,.94,.94)
			m.drum(v.x,h*.5,v.y,.92,h,.92,NIGHT,.65,8)
			m.drum(v.x,h,v.y,.85,.15,.85,GILT,1.,8)
			_gem(m,Vector3(v.x,h+.41,v.y),.19,.31,SEA)
		var route:=[Vector2(0,10),Vector2(s,6.2),Vector2(s*3.66,3.7),Vector2(s*5.04,.56),Vector2(s*4.34,-2.42),Vector2(s*2.15,-5.02),Vector2(0.,-6.48)]
		_road(m,route,1.72,.015 if s<0 else .019,"455079")
		_road(m,route,.046,.030 if s<0 else .037,GILT)
	for j in 3: _line(m,-.97,1.31,3.37+j*1.85,.039,"7698b5",.039+j*.002,.3+j,4.59)
	# Orrery puzzle in the fork, low enough not to occlude the rear lane.
	_disk(b,-.97,1.31,1.72)
	m.drum(-.97,.36,1.31,3.44,.72,3.44,NIGHT,.81,32)
	m.drum(-.97,.78,1.31,3.04,.12,3.04,GILT,1.,36)
	m.drum(-.97,.862,1.31,2.88,.07,2.88,"192c45",1.,36)
	for r in [.48,.87,1.32]:_line(m,-.97,1.31,r,.025,GILT,.911)
	m.ball(-.97,1.1,1.31,.51,.51,.51,SEA,0.,12)
	for j in 3:
		var t:=j*2.67
		m.ball(-.97+cos(t)*(.48+j*.42),.986,1.31+sin(t)*(.48+j*.42),.133,.133,.133,BONE)

static func _mask(m,p:Vector3,k:float,s:float)->void:
	m.save(p,k,0.,s*.21)
	m.ball(0,.09,0,1.17,1.28,.46,BONE,.0,14)
	m.drum(0,-.38,0,.51,.74,.27,BONE,1.86,10)
	for side in [-1.,1.]:
		m.ball(side*.26,.192,.225,.312,.156,.061,INK,side*s*.31)
		m.box(side*.25,.423,.19,.348,.043,.079,BRASS,side*s*.223)
		m.ball(side*.369,-.038,.187,.127,.102,.057,RED)
	m.arc(0.,-.254,.208,.24,.146,.039,INK,0. if s<0. else PI,PI if s<0. else TAU,15)
	m.restore()

static func _stage_chair(m,x:float,z:float,k:=1.)->void:
	m.save(Vector3(x,0,z),k)
	m.box(0,.419,0,.84,.182,.69,RED)
	m.box(0,.77,.288,.81,.832,.165,"752237")
	m.coin(0,1.145,.288,.81,.535,.158,"752237",12)
	m.box(0,1.02,.38,.47,.205,.016,BRASS)
	m.box(0,1.02,.394,.40,.133,.019,BONE)
	for side in [-1.,1.]:
		m.box(side*.43,.68,0.,.079,.08,.819,GILT)
		for zz in [-.27,.27]:m.box(side*.416,.32,zz,.068,.65,.068,OAK)
	m.restore()

static func _opera(m,b:Array)->void:
	_solid(b,0.,-8.14,15.62,3.71)
	m.box(0,.259,-8.14,15.62,.522,3.71,OAK)
	m.box(0,4.41,-9.87,15.38,8.66,.234,"1b1526")
	for i in 37:
		var x:=.415*(i-18)
		m.box(x,.534,-8.213,.405,.032,3.46,"936149" if i%3==0 else "845646")
		if i%2==0:m.ball(x,.342,-6.269,.113,.133,.073,"ffd18b")
	for s in [-1.,1.]:
		m.box(7.34*s,4.2,-7.83,.842,8.39,1.238,"552137")
		for j in 7:
			var y:=.64+j*1.194
			m.box(7.34*s,y,-7.83,1.,.102,1.343,BRASS)
			_lantern(m,Vector3(7.34*s,y+.41,-7.157),.24,"ffbd81")
		# Gathered velvet with a tied waist, flaring on either side.
		for j in 14:
			var offset:float=sin(1.75*j)*.125
			var col:String=["8e203a","bb3440","771d39","651633"][j%4]
			var p:=Vector3(s*(5.76+j*.092),3.28,-7.69+offset)
			m.beam(p,Vector3(s*(3.317+.261*j),8.076,-7.711+offset),.31,.418,col)
			m.beam(p,Vector3(s*(4.371+.192*j),.556,-7.74+offset),.251,.357,col)
		m.box(s*6.38,3.27,-7.67,1.72,.202,.978,GILT)
		m.curve(Vector3(5.65*s,3.25,-7.119),Vector3(s*4.6,2.03,-7.043),.437,.037,GILT)
		_gem(m,Vector3(s*4.6,1.94,-7.043),.137,.284,BRASS)
	for j in 3:
		var x:float=(j-1)*4.812
		m.ball(x,8.32,-7.699,5.27,2.82,.787,"922034",0.,18)
		m.arc(x,8.23,-7.267,2.564,1.22,.078,GILT,PI,TAU,24)
		var h:float=[4.27,5.313,3.678][j]
		var offset:=Vector3(x*.652,h,-8.37)
		m.bar(offset,Vector3(offset.x,8.16,-8.37),.022,RED)
		_mask(m,offset,1.47 if j!=1 else 1.94,-1. if j==1 else 1.)
	m.save(Vector3(0.,.565,-7.541),1.43,PI)
	_stage_chair(m,0.,0.)
	m.restore()
	m.curve(Vector3(1.88,6.36,-8.0),Vector3(.619,1.55,-7.452),.44,.021,"e64854")
	m.curve(Vector3(-1.67,6.41,-8.),Vector3(-.619,1.55,-7.452),.63,.021,"e64854")
	for n in 3:
		m.box(0.,.094+n*.182,-5.53-n*.311,4.42-n*.179,.182,.338,"86334b")
		m.box(0.,.176+n*.182,-5.37-n*.311,4.42-n*.179,.036,.053,GILT)
	_solid(b,0.,-5.841,4.42,.96)
	for side in [-1.,1.]:
		m.box(10.23*side,1.98,-10.41,4.66,4.05,.52,"362338")
		for j in 7:
			m.box((8.39+j*.556)*side,1.92,-10.08,.328,3.84,.205,"642b45")
		for i in 3:
			var z:=5.8-i*3.96
			var x:float=side*(4.393+.992*i)
			_solid(b,x,z,4.317,.859)
			for j in 4:_stage_chair(m,x+1.073*(j-1.5),z)
			_solid(b,side*10.093,z,2.1,.859)
			for j in 2:_stage_chair(m,side*10.093+1.07*(j-.5),z)
		var route:=[Vector2(0.,10.),Vector2(0.,6.22),Vector2(side*2.47,3.29),Vector2(side*2.64,.52),Vector2(side*1.421,-3.26),Vector2(.0,-5.47)]
		_road(m,route,1.85,.013 if side<0 else .018,"7d2439")
		_road(m,route,.06,.028 if side<0 else .032,GILT)
	for i in 3:
		_stage_chair(m,(i-1)*1.02,2.123,1.023)
		_mask(m,Vector3((i-1)*1.02,.92,2.566),.513,1. if i==0 else -1.)
	_solid(b,0.,2.165,3.06,.924)
	for z in [4.,-.32,-4.68]:
		for s in [-1.,1.]:
			_solid(b,s*8.91,z,.68,.68)
			m.drum(s*8.91,.431,z,.51,.862,.51,BRASS,.34,8)
			_lantern(m,Vector3(s*8.91,1.07,z),.39,"ffbb73")

static func _bit(m,x:float,y:float,z:float,k:float,one:bool,tint:String)->void:
	if one:
		m.box(x,y,z,k*.17,k,k*.072,tint)
		m.box(x-.094*k,y+.349*k,z,k*.34,k*.16,k*.069,tint,.68)
	else:
		for side in [-1.,1.]:
			m.box(x+.226*k*side,y,z,k*.14,k,k*.072,tint)
			m.box(x,y+.43*k*side,z,k*.36,k*.14,k*.072,tint)

static func _strokes(m,text_rows:Array,c:String)->void:
	for i in text_rows.size():
		var u:=i*1.17-2.96
		for row in text_rows[i]:
			var last:=Vector3.ZERO
			for j in range(0,row.size(),2):
				var v:=Vector3(u+row[j]*.106,5.56-row[j+1]*.106,-8.287)
				if j>0:m.beam(last,v,.081,.036,c)
				last=v

static func _computer(m,b:Array,x:float,z:float,output:bool)->void:
	var signal_color:="ffb885" if output else "90f5da"
	_solid(b,x,z,2.404,1.64)
	m.box(x,.498,z,2.35,.996,1.589,"30405a")
	m.box(x,1.096,z,2.411,.222,1.629,"465675")
	m.box(x,1.22,z+.013,2.24,.089,1.45,"101827")
	m.box(x,1.28,z+.047,1.75,.112,1.04,signal_color)
	m.box(x,1.349,z+.047,1.394,.058,.72,"102939")
	_bit(m,x,.521,z+.812,.513,output,signal_color)
	for i in 5:m.box(x+(.676 if output else -.676),.241+i*.118,z+.808,.416,.041,.049,"8995ac")

static func _first_line(m,b:Array)->void:
	const MINT:="87f5d8"
	const VIOLET:="817dad"
	const BASE:="263453"
	# A punched-card city behind a through arch, with the greeting modelled as strokes.
	for i in 25:
		var x:float=i-12.
		var n:int=m.rng.randi_range(4,13)
		m.box(x,n*.36,-10.68,.886,n*.72,.973,"1e2940")
		for j in n:
			_bit(m,x,.39+j*.71,-10.15,.48,(i*5+j*7+j*i*3)%7<3,MINT if (i+j)%6==0 else "477d88")
	for side in [-1.,1.]:
		var x:float=side*4.47
		_solid(b,x,-8.916,1.479,2.047)
		m.box(x,3.12,-8.916,1.394,6.24,1.996,BASE)
		m.box(x,3.12,-7.898,.832,5.87,.074,"111626")
		for j in 8:_bit(m,x,.641+j*.71,-7.795,.474,(j%3==1)==(side>0),MINT if j%2 else VIOLET)
		for j in [-.615,.615]:m.box(x+j,3.14,-7.853,.062,6.123,.112,MINT)
		for i in 3:
			var z:float=-6.92+5.37*i
			_solid(b,side*9.631,z,1.428,1.61)
			var h:float=4.34-i*1.641
			m.box(side*9.631,h*.5,z,1.417,h,1.6,BASE)
			m.box(side*9.631,h+.04,z,1.49,.077,1.62,MINT)
			for j in int(h/.48):_bit(m,side*9.631,.31+j*.468,z+.818,.34,j%3==2,MINT)
	m.box(0.,5.171,-8.89,8.56,2.86,1.02,"111829")
	for y in [3.773,6.571]:m.box(0.,y,-8.347,8.52,.117,.133,MINT)
	_strokes(m,[
		[[3,0,0,5],[2,3,2,9],[5,0,4,3],[5,2,9,2,8,4],[6,3,6,9,5,8],[5,5,3,8],[8,5,9,8]],
		[[2,0,0,6,4,8],[0,3,4,3,3,7,0,9],[5,1,9,1,7,4,7,9,6,8],[4,5,9,5]],
		[[2,7,2,8,1,9]],
		[[0,3,9,3],[2,1,2,9,9,9],[4,0,4,6,7,6,7,0]],
		[[1,0,1,4,8,4,8,0,1,0],[1,2,8,2],[4.5,0,4.5,4],[4,4,0,7],[5,4,9,7],[3,5,3,7,2,9],[6,5,6,9]],
		[[5,0,5,6],[5,8,5,9]]
	],MINT)
	for i in 8:m.box(-3.423+i*.989,4.031,-8.315,.935,.108,.093,"e56679" if i<6 else BASE)
	# Two terminals and offset switchbanks with visible gold and turquoise traces.
	_computer(m,b,-5.94,-3.48,false)
	_computer(m,b,5.941,3.422,true)
	for i in 5:
		var x:float=-2.9+i*1.41
		var z:float=2.71 if i in [0,1,2] else -.49
		_solid(b,x,z,1.37,1.428)
		m.box(x,.47,z,1.35,.94,1.4,BASE)
		m.box(x,.947,z,1.214,.022,1.328,VIOLET)
		m.box(x,.984,z,1.014,.052,1.049,INK)
		_bit(m,x,.469,z+.719,.51,i%2==0,MINT)
		for j in 3:m.box(x-.32+.32*j,1.03,z,.138,.041,.38,MINT)
	for i in 2:
		var c:=MINT if i==0 else "ffb885"
		var side:=1. if i==0 else -1.
		var route:=[Vector2(side*.98,9.98),Vector2(side*.98,7.23),Vector2(-5.94*side,7.23),Vector2(-5.94*side,-3.48*side),Vector2(-7.83*side,-3.48*side),Vector2(-7.83*side,-6.08),Vector2(-4.47*side,-6.08),Vector2(-4.47*side,-8.29)]
		_road(m,route,.68,.018+i*.002,BASE)
		_road(m,route,.068,.027+i*.002,c)
		for point in route:
			m.drum(point.x,.039,point.y,.273,.022,.273,c,1.,8)
	for i in 17:
		if i in [0,2,9,13]:continue
		m.box(0.,.019,-4.8-i*.26,4.71,.012,.07,VIOLET)

static func _house(m,p:Vector3,k:float,h:float,roof:String)->void:
	m.save(p,k)
	m.box(0,h*.5,0,3.32,h,3.11,"caac80")
	for s in [-1.,1.]:
		m.box(s*.873,h+.681,0.,2.32,.169,3.48,roof,-s*.68)
		for i in 7:m.box(s*(.136+i*.26),h+1.353-.208*i,0.,.106,.131,3.478,roof,-s*.68)
		m.box(s*1.59,h*.5,1.577,.164,h,.139,OAK)
		m.box(s*.889,1.363,1.59,.657,1.186,.11,OAK)
		m.box(s*.889,1.363,1.657,.532,1.052,.053,"e2c078")
		m.box(s*.889,1.363,1.693,.06,1.052,.041,OAK)
		m.box(s*.889,1.363,1.693,.541,.081,.041,OAK)
	m.tri(Vector3(-1.651,h,1.532),Vector3(1.651,h,1.532),Vector3(0,h+1.336,1.532),"af8463")
	m.box(0.,h,1.564,3.48,.16,.156,OAK)
	m.box(0.,h+.602,1.559,.134,1.247,.134,OAK)
	m.box(.96,h+.842,-.57,.598,2.18,.612,"79504a")
	m.box(.96,h+1.877,-.57,.721,.221,.78,OAK)
	m.box(0.,.955,1.6,.97,1.91,.13,"694438")
	if h>3.7:
		for i in [-1.,0.,1.]:
			m.box(i*.914,h-.993,1.59,.548,1.12,.086,OAK)
			m.box(i*.914,h-.993,1.65,.415,.954,.044,"dfc887")
		m.box(0.,h-1.692,1.77,3.103,.139,.705,OAK)
		for i in 11:m.box(-1.43+i*.286,h-1.37,2.03,.077,.584,.076,OAK)
		m.box(0,h-1.06,2.03,3.12,.093,.096,OAK)
	m.restore()

static func _stall(m,b:Array,x:float,z:float,cloth:String)->void:
	_solid(b,x,z,3.24,1.79)
	m.save(Vector3(x,0.,z))
	m.box(0.,.421,.056,3.225,.842,1.46,OAK)
	for s in [-1.,1.]:
		m.box(1.477*s,1.181,-.689,.106,2.36,.119,BRASS)
		m.bar(Vector3(1.477*s,1.591,-.681),Vector3(1.477*s,2.012,.855),.047,OAK)
	for j in 11:
		var c:=cloth if j%2==0 else BONE
		var u:float=-1.5+.3*j
		m.box(u,2.188,.0,.301,.059,1.87,c,0.,0.,.221)
		m.coin(u,1.987,.914,.301,.369,.055,c,10)
	for j in 3:
		var v:float=-1.06+1.06*j
		m.box(v,.884,.089,.953,.127,1.178,BRASS)
		for i in 8:
			var u:=v-.29+.19*(i%4)
			var w:float=.38 if i>3 else -.126
			if j==2:
				m.drum(u,1.16,w,.16,.43,.16,"405950",.85,7)
				m.drum(u,1.44,w,.08,.164,.08,"526d59",.8,6)
			else:m.ball(u,1.054,w,.258,.252,.236,"bf4a39" if j==0 else "ded284",0.,8)
	m.restore()

static func _market(m,b:Array)->void:
	const CLAY:="b85341"
	for j in 9:
		var h:float=5.2+3.3*sin(j*1.91)
		m.drum(-16.+j*4.,h*.5,-18.37,12.,h,8.,"534759",.08,7)
	for s in [-1.,1.]:
		_house(m,Vector3(8.394*s,0.,-8.39),.91,4.91 if s<0 else 4.44,CLAY)
		_solid(b,8.394*s,-8.31,3.063,3.011)
		_house(m,Vector3(5.675*s,0.,-9.754),.628,2.96,"54405a")
		_solid(b,5.675*s,-9.369,2.111,1.262)
		for i in 3:
			var v:=Vector2(s*9.883,1.71+i*1.337)
			_solid(b,v.x,v.y,.883,.883)
			m.drum(v.x,.505,v.y,.882,1.01,.882,"855242",1.,12)
			for h in [.21,.79]:m.drum(v.x,h,v.y,.923,.113,.923,"423846",1.,12)
	# A switchback frozen one step before the stone falls. No sloped collider
	# is implied; the navigable foot of the hill and stalls are on the square.
	_solid(b,-.15,-7.37,8.6,4.74)
	for i in 17:
		var x:float=-4.144+i*.502
		var h:float=.133+i*.235
		m.box(x,h*.5,-7.29,.507,h,4.49,"756056" if i%3 else "816b61")
		m.box(x,h+.06,-7.274,.507,.121,4.517,"b19472")
		for j in [-1.,1.]:
			m.box(x,h+.153,-7.284+1.99*j,.411,.193,.244,"bca88d")
			if i%4==0:
				m.box(x,h*.5,-5.02,.208,h,.237,"4d4243")
				m.box(x,h-.079,-5.02,.29,.23,.33,"baa181")
	for v in [-.94,.944]:
		m.beam(Vector3(-4.34,.288,-7.291+v),Vector3(4.,4.202,-7.291+v),.122,.087,"3e3736")
	m.ball(1.527,4.951,-7.153,4.046,4.11,4.121,"514952",.5,9)
	for j in 3:
		m.save(Vector3(1.527,4.951,-7.153),1.,.324+j*1.08)
		m.arc(0,0,0,2.039,2.041,.026,"918575",0.,TAU,20)
		m.restore()
	for s in [-1.,1.]:
		var z:float=2.41 if s<0 else -.73
		_stall(m,b,6.728*s,z,CLAY if s<0 else "386365")
		m.curve(Vector3(s*6.7,2.292,z-.8),Vector3(s*8.736,3.889,-6.902),.718,.037,OAK)
		for i in 8:
			var a:=Vector3(s*6.7,2.292,z-.8).lerp(Vector3(s*8.736,3.889,-6.902),.11*i)
			a.y-=.718*4.*.11*i*(1.-.11*i)
			m.tri(a+S*.19,a-S*.19,a-U*.41,BONE if i%2 else CLAY)
	# The wheelbarrow has tipped. Apples track the stone across the square.
	_solid(b,-.79,2.821,2.982,1.462)
	m.save(Vector3(-.79,.391,2.821),1.,0.,-.116)
	m.box(0.,.12,0.,2.641,.572,1.076,"9c724d")
	for s in [-1.,1.]:
		m.arc(.73,-.061,.587*s,.436,.436,.061,OAK)
		for i in 4:m.box(.73,-.061,.587*s,.822,.036,.045,BRASS,i*.788)
		m.box(-.89,-.12,.329*s,1.285,.066,.064,BRASS)
	for i in 13:m.ball(m.r(-1.1,1.1),.446,m.r(-.451,.45),.358,.317,.331,CLAY)
	m.restore()
	var route:=[Vector2(0.,10.),Vector2(2.13,6.6),Vector2(1.94,2.14),Vector2(-1.08,-.42),Vector2(-3.73,-1.72),Vector2(-4.1,-5.14)]
	_road(m,route,2.062,.021,"9a8069")
	_road(m,[Vector2(0.,9.2),Vector2(-3.43,6.04),Vector2(-3.87,1.66),Vector2(-1.1,-.548),Vector2(3.11,-2.88),Vector2(5.23,-5.04),Vector2(5.558,-8.437)],1.731,.023,"94795f")
	for i in 7:
		var t:float=i*.541
		m.ball(.65+.44*i,.116,2.839+sin(t)*.66,.253,.259,.268,CLAY,0.,7)

static func _whale(m,p:Vector3,k:float)->void:
	const INDIGO:="475483"
	m.save(p,k,0.,.18)
	var profile:=[[ -3.81,.11,.07],[-3.54,.03,.82],[-2.66,0.,1.13],[-1.,-.069,1.26],[.713,-.082,.89],[2.35,.14,.389],[3.31,.725,.224],[3.851,1.131,.127]]
	for i in range(1,profile.size()):
		var a:Array=profile[i-1]
		var c:Array=profile[i]
		for j in 16:
			var t:=TAU*j/16.
			var p1:=Vector3(0.,cos(t),sin(t))
			var p2:=Vector3(0.,cos(t+PI/8.),sin(t+PI/8.))
			var p0:=Vector3(a[0],a[1],0.)
			var p3:=Vector3(c[0],c[1],0.)
			m.quad(p0+p1*a[2],p3+p1*c[2],p3+p2*c[2],p0+p2*a[2],INDIGO if j<5 or j>10 else "afa9ce")
	for s in [-1.,1.]:
		m.ball(-2.46,.235,s*1.116,.163,.145,.1,INK)
		m.ball(-2.48,.255,s*1.172,.039,.041,.029,BONE)
		m.tri(Vector3(.32,-.56,s*.876),Vector3(-1.68,-.207,s*1.19),Vector3(1.461,-1.411,s*1.69),"687cad")
		m.tri(Vector3(3.37,.721,0.),Vector3(4.143,1.219,0.),Vector3(4.48,.973+s*1.245,s*1.201),"778cbd")
		m.tri(Vector3(3.38,.681,0.),Vector3(2.623,.963+s*.936,s*.868),Vector3(4.48,.973+s*1.245,s*1.201),INDIGO)
	m.restore()

static func _button(m,x:float,z:float,r:float,paint:String)->void:
	m.drum(x,.073,z,2.*r,.157,2.*r,paint,1.,28)
	_line(m,x,z,.82*r,.047,BRASS,.16)
	for s in [-1.,1.]:
		for k in [-1.,1.]:m.drum(x+s*r*.226,.159,z+k*r*.226,.151*r,.028,.151*r,INK,1.,10)
		m.bar(Vector3(x+s*r*.226,.203,z-r*.226),Vector3(x-s*r*.226,.203,z+r*.226),.039,RED)

static func _dream(m,b:Array)->void:
	const DEEP:="495184"
	const ICE:="9acede"
	const PINK:="c282a8"
	# Beds float outside the walking patch. A needle threads all three scenes
	# in silhouette, with a second stitch picked out along the tide line.
	m.coin(5.04,5.53,-12.811,6.44,6.44,.621,"ead9ad",48)
	m.arc(5.04,5.53,-12.431,3.37,3.37,.047,GILT,.0,TAU,48)
	for i in 32:m.ball(m.r(-15.,15.),m.r(.32,2.85),m.r(-14.28,-11.943),m.r(3.21,6.77),m.r(.689,1.833),1.93,"686595" if i%3 else "8988b5")
	_whale(m,Vector3(-5.47,5.071,-10.76),1.28)
	for s in [-1.,1.]:
		for j in 3:
			var x:float=s*(8.997+.87*j)
			var z:float=-6.9+5.6*j
			_solid(b,x,z,1.77,2.26)
			m.box(x,.455,z,1.74,.91,2.209,DEEP)
			m.ball(x,1.073,z,1.806,.482,2.296,"a0b0ca")
			m.ball(x,1.28,z-.74,1.545,.346,.88,"d3cfdb")
			for t in [-1.,1.]:
				m.drum(x+.769*t,.884,z-.971,.107,1.776,.107,BRASS,1.,7)
				m.ball(x+.769*t,1.798,z-.971,.246,.243,.237,GILT)
	# The point of the top meets the centre of the innermost ripple.
	var focus:=Vector3(1.374,.0,-7.07)
	_disk(b,focus.x,focus.z,2.611)
	for i in range(1,7):_line(m,focus.x,focus.z,.62*i,.054,ICE if i<4 else DEEP,.028)
	m.save(focus,1.,.0,-.064)
	m.drum(0.,1.496,0.,.068,2.988,.068,DEEP,74.6,40)
	for j in 7:
		var h:float=.47+.391*j
		var d:float=.142+h*1.686
		m.drum(0.,h,0.,d,.092,d,BRASS if j%2==0 else PINK,(d+.151)/d,40)
	m.drum(0.,3.017,0.,5.338,.241,5.338,GILT,.976,40)
	m.drum(0.,3.53,0.,5.149,.904,5.149,"996e9d",.207,40)
	m.drum(0.,4.681,0.,.826,1.417,.826,GILT,.659,16)
	m.ball(0.,5.508,0.,.872,.457,.872,BONE)
	for i in 16:
		m.save(Vector3.ZERO,1.,i*PI/8.)
		m.bar(Vector3(0.,3.084,2.60),Vector3(0.,3.919,.75),.035,GILT)
		m.ball(0.,2.77,2.318,.171,.181,.143,BONE)
		m.restore()
	m.restore()
	_solid(b,-4.576,-5.208,1.929,1.929)
	m.save(Vector3(-4.576,0.,-5.208),1.,0.,.284)
	m.drum(0.,2.98,0.,.029,5.96,.029,"c8dce3",7.31,8)
	m.arc(0.,6.379,0.,.201,.586,.067,BONE)
	m.restore()
	m.ball(-4.576,.571,-5.208,1.934,1.139,1.937,RED)
	m.curve(Vector3(-6.302,6.116,-5.215),Vector3(-4.576,.376,-5.213),1.21,.043,"df7183")
	for i in 4:
		var x:float=[-5.54,.623,5.484,-1.763][i]
		var z:float=[3.06,2.236,-.87,-1.438][i]
		var r:float=[.834,1.456,.891,.558][i]
		_button(m,x,z,r,PINK if i%2 else ICE)
		_disk(b,x,z,r)
	for k in 2:
		var s:=1. if k==0 else -1.
		var route:=[Vector2(0.,9.78),Vector2(s*2.47,6.1),Vector2(s*3.572,2.88),Vector2(s*3.33,.33),Vector2(.193,-2.617),Vector2(.6,-4.961)]
		_road(m,route,1.46,.014+k*.003,"3e5e78")
		for j in range(1,route.size()):
			for h in 7:
				var a:Vector2=route[j-1].lerp(route[j],h/7.)
				var q:Vector2=route[j-1].lerp(route[j],(h+.58)/7.)
				_road(m,[a,q],.04,.033+.002*k,ICE)

static func _mirror(m,b:Array)->void:
	# Normal-scale paving and no oversized monument. Keep a strip for the
	# three reflected travellers and a clear line of sight from the entrance.
	for s in [-1.,1.]:
		for i in 4:
			var z:float=7.651-i*5.123
			var x:float=s*(9.62-.58*(i%2))
			_solid(b,x,z,.901,.901)
			m.box(x,.335,z,.89,.674,.89,"514b55")
			m.box(x,.708,z,.79,.117,.79,"8f7c72")
			m.drum(x,1.41,z,.18,1.41,.18,INK,.69,8)
			_lantern(m,Vector3(x,2.197,z),.369,"d2a674")
			if i<3:m.curve(Vector3(x,.741,z),Vector3(s*(9.62-.58*((i+1)%2)),.741,z-5.123),.447,.037,INK)
		var p:=[Vector2(0.,9.941),Vector2(s*2.296,6.818),Vector2(s*3.427,3.626),Vector2(s*3.018,.956),Vector2(s*1.053,-1.86),Vector2(s*2.883,-5.711),Vector2(.0,-9.974)]
		_road(m,p,1.813,.014 if s>0. else .021,"736568")
		for i in 2:
			var z:float=5.589-i*8.411
			var x:float=s*6.427
			_solid(b,x,z,1.27,2.721)
			m.save(Vector3(x,0.,z),1.,-PI*.5*s)
			for h in [-1.,1.]:
				m.box(h*1.13,.354,0.,.128,.696,.768,INK)
				m.box(h*1.13,.619,-.384,.135,1.141,.129,INK)
			for h in 4:m.box(0.,.541,-.323+h*.192,2.687,.094,.18,OAK)
			m.box(0.,1.024,-.392,2.669,.321,.117,OAK)
			m.restore()
	# Facing shoe marks stop just short of the paired, empty place settings.
	for i in 7:
		for s in [-1.,1.]:
			var z:float=5.423-i*.893
			var x:float=s*(2.223+.138*(i%2)+1.063*sin(.442*i))
			m.box(x,.036,z,.147,.015,.337,INK,0.,.245*s)
	for i in 3:
		var x:float=1.6*(i-1)
		m.box(x,.032,-2.98,1.291,.027,1.32,"6d6466")
		m.box(x,.051,-2.342,.608,.009,.047,"ab8174")
	_solid(b,.0,3.389,3.184,2.022)
	m.box(0.,.122,3.389,3.184,.244,2.022,"29242d")
	m.box(0.,.247,3.389,3.038,.031,1.88,"687384")
	for j in 3:
		var x:float=j-1.
		m.box(x,.282,3.361,.641,.031,.846,"c7c0ae",0.,.126*(j-1))
		for i in 3:m.box(x,.307,3.148+.12*i,.359-i*.036,.017,.033,"736365")
	m.box(.0,.107,-9.962,24.,.214,.067,"817176")

