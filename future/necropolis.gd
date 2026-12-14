extends RefCounted
## One connected burial ground. The two ends of the old cortege road are
## marked by matching votive lamps. The rose and the stele share a sun motif.
const Clay=preload("res://paper_kiln.gd")
const Thorn=preload("res://future/blackthorn.gd")
const Lace=preload("res://future/vestry.gd")
const INK="211c30"
const ASH="858092"
const STONE="5e5b73"
const GOLD="bc8052"
const FIRE="ffcb70"
const RUST="793847"

static func block(b:Array,x:float,z:float,w:float,d:float)->void:
	b.append(Rect2(x-w*.5,z-d*.5,w,d))

static func lantern(m:Clay,x:float,y:float,z:float)->void:
	m.drum(x,y,z,.38,.54,.38,FIRE,.91,6)
	for i in [-1,1]:m.box(x+i*.132,y,z+.119,.035,.55,.035,INK)
	m.drum(x,y+.36,z,.59,.23,.59,INK,.22,6)
	m.drum(x,y-.31,z,.43,.11,.43,GOLD,.9,6)
	m.drum(x,y+.54,z,.13,.19,.13,GOLD,.01,6)
	m.shade(x,z,4.,4.,.41,.0,true)

static func lamp(m:Clay,b:Array,x:float,z:float)->void:
	block(b,x,z,.35,.35)
	m.drum(x,.32,z,.59,.64,.59,STONE,.57,6)
	m.drum(x,1.6,z,.18,2.26,.18,INK,.62,6)
	for y in [.67,2.]:m.drum(x,y,z,.25,.1,.25,GOLD,.9,6)
	m.curve(Vector3(x,2.56,z),Vector3(x+.52,2.55,z),-.29,.046,INK,6)
	lantern(m,x+.52,2.13,z)
	m.box(x-.16,1.87,z,.24,.75,.06,RUST,.15)

static func lancet(m:Clay,x:float,y:float,z:float,lit:bool)->void:
	m.save(Vector3(x,y,z))
	m.box(0,.81,0,1.06,1.66,.11,INK)
	m.tri(Vector3(-.53,1.64,.056),Vector3(.53,1.64,.056),Vector3(0,2.36,.056),INK)
	for j in range(-2,3):
		var h:=2.12-absf(j)*.265
		var c:String=["ae5952","da8956","ffcb72","dd8660","ca674c"][j+2] if lit else ["41465b","616779","77829c","536781","544563"][j+2]
		m.box(.178*j,h*.5,.068,.15,h,.048,c)
	for side in [-1.,1.]:
		m.box(.565*side,.81,.11,.13,1.72,.237,ASH)
		m.beam(Vector3(.565*side,1.605,.11),Vector3(0.,2.41,.11),.135,.24,ASH)
	for s in [.51,1.42]:m.box(0,s,.116,.97,.068,.068,INK)
	m.box(0,0,.081,1.42,.165,.43,"aaa0a2")
	m.restore()

static func roof(m:Clay,w:float,d:float,y:float,rise:float,tone:String)->void:
	var length:=Vector2(w*.5+.27,rise).length()
	var angle:=atan2(rise,w*.5+.27)
	for s in [-1.,1.]:
		m.box(s*(w*.25+.135),y+rise*.5,0,length+.25,.21,d+.72,tone,-s*angle)
		m.box(s*(w*.25+.135),y+rise*.5,d*.5+.36,length+.33,.204,.18,ASH,-s*angle)
		for j in 7:
			var t:float=(j+.53)/7.
			m.box(s*(w*.5+.27)*t,y+rise*(1.-t)+.165,0,.11,.12,d+.53,"443349",-s*angle)
	for s in [-1.,1.]:
		var face:float=d*.5*s
		m.tri(Vector3(-w*.5,y,face),Vector3(w*.5,y,face),Vector3(0,y+rise,face),STONE)
	m.box(0,y+rise+.14,0,.28,.25,d+.9,"675369")

static func chapel(m:Clay,b:Array)->void:
	block(b,0,-18.6,12.25,7.)
	m.save(Vector3(0,0,-18.9))
	m.box(0,4.2,0,7.1,8.4,6.8,STONE)
	roof(m,7.1,6.8,8.4,4.9,INK)
	m.box(0,1.41,3.46,2.92,2.83,.36,INK)
	m.coin(0,2.6,3.5,2.94,2.94,.32,INK)
	for s in [-1.,1.]:
		# The church doors are ajar, with warm light coming from the nave.
		m.box(s*.71,1.47,3.74,1.19,2.94,.18,"592e38",0.,s*.31)
		m.box(s*.36,1.29,3.96,.089,.34,.09,GOLD)
		m.box(s*1.52,1.18,3.55,.37,2.36,.88,ASH)
		m.box(s*1.54,2.51,3.63,.62,.27,.92,"a69ca2")
		m.box(s*2.89,4.,3.46,.47,8.,.7,"726b82")
		lantern(m,2.08*s,1.87,3.92)
		# Tower, slit windows and steep copper roofs.
		var h:=10.7 if s<0. else 8.8
		m.box(4.68*s,h*.5,-.55,2.89,h,6.8,"4f5069")
		for y in [.32,4.,7.63,h]:
			m.box(4.68*s,y,-.55,3.16,.28,7.08,ASH)
		lancet(m,4.68*s,.98,2.93,false)
		lancet(m,4.68*s,4.63,2.93,true)
		for k in [-1,1]:m.box(4.68*s+1.15*k,h*.5,2.96,.36,h,.49,STONE)
		m.drum(4.68*s,h+2.55,.12,4.2,5.1,4.2,INK,.015,8)
		m.bar(Vector3(4.68*s,h+4.,.12),Vector3(4.68*s,h+6.,.12),.078,GOLD)
		m.box(4.68*s,h+5.49,.12,.9,.105,.105,GOLD)
		for i in 5:
			m.box(1.78*s,.23+i*.37,3.86,.23,.319,.26,"847381")
	m.box(0,1.38,3.71,.213,2.76,.11,FIRE)
	m.arc(0,2.52,3.71,1.51,1.73,.174,ASH,0.,PI,16)
	m.shade(0,4.35,5.6,5.,.6,.0,true)
	Lace.portal(m)
	Lace.rose(m)
	for s:float in [-1.,1.]:
		Lace.ivy(m,4.01*s,7.56,3.133,2.26,.08*s)
		Lace.ivy(m,5.52*s,3.961,3.194,1.84,.116*s,1)
		Lace.ivy(m,5.141*s,3.961,3.208,.91,.173*s,3)
		Lace.ivy(m,2.61*s,8.11,3.875,2.5,.08*s)
		Lace.ivy(m,4.3*s,7.57,3.149,.94,.27*s,3)
		Lace.ivy(m,2.916*s,8.27,3.894,1.36,.189*s,1)
		for k in [-1,1]:
			var x:float=4.68*s+1.15*k
			m.box(x,1.96,3.191,.092,3.8,.085,"9f8c97")
			m.box(x,5.837,3.191,.092,3.5,.085,"9f8c97")
			for y in [1.,3.42,4.55,7.1]:m.box(x,y,3.11,.47,.153,.378,ASH)
		for j in 4:
			var x:float=s*(1.4+.18*j)
			var h:=.185+.126*sin(j*2.+s)
			m.drum(x,h*.5,4.087,.141,h,.141,"dba974",.97,6)
			m.drum(x,h+.09,4.087,.081,.18,.081,"fff3b5",.031,4)
	m.box(0,13.89,0,.17,2.56,.19,GOLD)
	m.box(0,14.34,0,1.54,.17,.19,GOLD)
	m.restore()

static func house(m:Clay,b:Array,x:float,z:float,flat:bool)->void:
	var h:=6.51 if flat else 3.17
	var w:=7.4 if flat else 5.6
	block(b,x,z-2.96,w,4.45)
	m.save(Vector3(x,0,z-3.18))
	m.box(0,h*.5,0,w,h,4.54,"615868" if flat else "644943")
	for side in [-1.,1.]:
		m.box((w*.5-.115)*side,h*.5,2.36,.28,h,.39,INK)
		m.box(1.01*side,1.46,2.35,.19,2.94,.29,INK)
		m.box(1.78*side,2.76,2.39,1.94,.16,.23,INK,.36*side)
		if flat:
			lancet(m,side*2.32,.54,2.37,side>0)
			lancet(m,side*2.32,3.77,2.37,side<0)
			m.box(side*1.18,4.85,2.32,.18,3.2,.34,INK)
		else:
			m.box(side*1.83,1.66,2.33,1.07,1.53,.14,INK)
			for j in [-1,1]:m.box(side*1.83+j*.209,1.71,2.4,.333,1.27,.06,FIRE)
			m.box(side*1.83,1.7,2.49,1.11,.096,.13,INK)
			m.box(side*1.83,1.37,2.55,1.24,.24,.08,"70544e",-.38)
	for level in [0.,3.21,h]:m.box(0,level,2.37,w+.16,.25,.33,INK)
	if flat:
		lancet(m,0,3.67,2.4,false)
		m.box(0,3.24,2.68,3.21,.21,1.06,STONE)
		m.box(0,4.1,3.16,3.24,.115,.11,INK)
		for j in range(-6,7):m.box(j*.25,3.67,3.14,.055,.82,.065,INK)
		m.curve(Vector3(-3.7,6.25,2.71),Vector3(3.7,6.25,2.71),1.1,.05,INK)
	for side in [-1,1]:
		m.box((w*.5+.01)*side,.24,0,.22,.47,4.78,STONE)
		for j in [-1,1]:
			m.box(w*.5*side,1.59,j*1.79,.22,3.15,.25,INK)
		m.box(w*.5*side,2.92,0,.19,.17,4.78,INK)
	if not flat:
		m.box(-2.24,2.7,2.59,1.31,.25,.19,INK)
		m.box(-2.36,2.16,2.67,1.,.63,.089,INK,-.09)
		for j in [-1,1]:m.box(-2.36+j*.34,2.56,2.68,.049,.29,.044,GOLD)
		m.box(-2.36,2.16,2.76,.66,.07,.063,FIRE,.54)
		m.box(-2.58,2.04,2.76,.25,.26,.056,FIRE,.54)
		for j in 3:
			m.box(-1.4-j*.15,.77,2.77,.08,1.54,.08,"966145",.34+j*.09)
			m.box(-1.06-j*.1,.22,2.77,.285,.34,.085,STONE,.34+j*.09)
	else:
		m.box(0,7.46,2.42,1.07,1.46,.22,INK)
		m.coin(0,8.18,2.42,1.08,1.08,.22,INK)
		for k in [-1,1]:
			m.box(k*.198,7.54,2.51,.331,1.42,.16,"b95547")
			m.box(k*.208,7.44,2.62,.591,.14,.173,"51373e",k*.54)
	for s:float in [-1.,1.]:
		Lace.ivy(m,w*.472*s,h-.08,2.593,1.513,-s*.159,2)
		Lace.ivy(m,w*.392*s,h-.075,2.62,.739,s*.254,1)
		for j in 3:
			m.box(w*.5*s,1.318,j*.514-.526,.066,1.27,.466,INK)
			m.box((w*.5+.046)*s,1.318,j*.514-.526,.036,1.143,.398,"5e5f77" if flat else "ed9862")
		m.box((w*.5+.106)*s,1.205,0,.163,.131,1.689,INK)
		m.box((w*.5+.106)*s,.645,0,.213,.131,1.71,STONE)
		if flat:
			m.box((w*.5+.033)*s,4.89,0,.187,3.16,.244,INK)
			for j in [-1,1]:
				m.box((w*.5+.021)*s,4.823,j*1.31,.224,3.3,.35,INK,-.33*j,1.57)
			Lace.ivy(m,1.32*s,3.26,3.265,1.21,-.143*s)
	m.box(0,1.41,2.36,1.83,2.81,.24,INK)
	for i in 6:m.box((i-2.5)*.249,1.32,2.5,.233,2.57,.09,"553545")
	for h0 in [.31,1.971]:
		m.box(0,h0,2.581,1.52,.115,.136,"321f34")
		for dx in [-.572,0.,.572]:m.coin(dx,h0,2.672,.061,.061,.042,GOLD,6)
	if flat:Lace.hung_wreath(m,0,1.579,2.677,.302)
	else:m.box(0,1.113,2.607,1.86,.097,.082,"281c2b",.747)
	m.box(.48,1.12,2.62,.16,.18,.16,GOLD)
	m.box(0,2.48,2.56,1.38,.25,.071,FIRE)
	lantern(m,-.94,2.34,2.81)
	roof(m,w,4.56,h,4.7 if flat else 3.41,"362336" if flat else "513241")
	m.box(-1.85,h+1.74,-.73,.85,3.97,.83,STONE)
	m.box(-1.85,h+3.76,-.73,1.,.33,1.,INK)
	m.restore()

static func yew(m:Clay,x:float,z:float,h:float)->void:
	m.save(Vector3(x,0,z),h,m.r(-PI,PI),.19*sin(x+z))
	var p:=Vector3(.42*cos(x),1.94+.68*sin(z),.32*sin(x))
	var detailed:=absf(x)<23. and z> -19.
	if detailed:Thorn.stump(m,p,x-z)
	else:m.bar(Vector3.ZERO,p,.42,"2a2333",6,.69)
	for j in 5:
		var a:=j*2.38
		var n:=Vector3(cos(a),0,sin(a))
		var q:=p+n*m.r(.61,1.32)+Vector3.UP*m.r(.64,2.24)
		var tip:=q+n*m.r(.39,1.25)+Vector3.UP*m.r(.34,1.48)
		if detailed:Thorn.crown(m,p,q,tip,n,x+z+float(j)*1.311)
		else:
			m.bar(p,q,.216,INK,5,.55)
			m.bar(q,tip,.12,INK,5,.25)
			m.bar(q,q+Vector3.UP*1.56-n*.28,.074,"332b3d",4,.06)
			m.bar(tip,tip+Vector3.UP*.82+n*.29,.052,INK,4,.08)
			m.bar(q,q+n*1.26+Vector3.UP*.23,.061,"332b3d",4,.05)
		if abs(x)<23. and z>-19. and j%2==0:
			Lace.twig(m,q+n*.666,n*.431,j)
			Lace.twig(m,tip,-n*.514,j+2)
		if j%2==0 and x>-23. and x<23. and z>-19.:
			var branch:=q.lerp(tip,.76)
			m.curve(branch,branch+Vector3(.14,-.96,.21),.021,.021,INK,3)
			m.box(branch.x+.14,branch.y-1.1,branch.z+.21,.153,.337,.048,"b69a7b",.146)
		if not detailed:m.bar(Vector3(0,.7,0),n*.84,.185,INK,5,.21)
		if j%2==0:
			m.box(q.x,q.y-.37,q.z,.105,.74,.039,RUST,.05)
	m.shade(0,0,3.6,2.6,.51)
	m.restore()

static func grave(m:Clay,b:Array,x:float,z:float)->void:
	block(b,x,z,1.07,.56)
	m.save(Vector3(x,0,z),m.r(.86,1.1),m.r(-.3,.3))
	m.box(0,.094,0,1.22,.184,.64,STONE)
	var h:=m.r(.78,1.42)
	var c:=m.pick(["77788a","928b94","63677c","777b85"])
	m.save(Vector3(0,.122,0),1.,0.,m.r(-.158,.158))
	if m.r(0,1)<.3:
		m.box(0,h*.59,0,.332,h*1.18,.27,c)
		m.box(0,h*.86,0,.92,.28,.28,c)
	else:
		m.box(0,h*.5,0,.82,h,.28,c)
		m.coin(0,h,0,.82,.82,.27,c,12)
		m.box(0,h-.04,.153,.066,.377,.035,"463e51")
		m.box(0,h,.153,.297,.056,.036,"463e51")
		for j in 3:m.box(0,.189+j*.102,.159,.48-j*.071,.042,.03,"423b4c")
		m.arc(0,h,.164,.32,.32,.023,"a49997",0.,PI,7)
		for s:float in [-1.,1.]:m.box(.335*s,h*.5,.168,.044,h,.042,"9c9698")
	m.restore()
	for j in 5:
		var px:=m.r(-.63,.63)
		m.box(px,.143,.31,.08,m.r(.19,.56),.075,m.pick(["405354","415549","5d4445"]),m.r(-.67,.78))
	if int(absf(x*17.+z*7.))%5==1:Lace.hung_wreath(m,0,h*.54+.17,.271,.22)
	if m.r(0,1)<.33:
		m.box(.54,.24,.36,.118,.34,.124,"d6b484")
		m.drum(.54,.51,.36,.134,.219,.122,FIRE,.05,4)
		m.shade(.54,.36,2.,2.,.42,0.,true)
	m.restore()

static func gate(m:Clay,x:float,z:float,yaw:float,open:bool)->void:
	m.save(Vector3(x,0,z),1.,yaw)
	Lace.finial(m)
	for side in [-1.,1.]:
		m.box(2.31*side,1.78,0,.72,3.56,.81,STONE)
		for y in [.3,2.94,3.54]:m.box(2.31*side,y,0,1.01,.18,.99,ASH)
		m.save(Vector3(1.93*side,0,0),1.,side*1.02 if open else 0.)
		Lace.iron(m,side)
		for j in 7:
			var h:=2.32+.028*j*j
			m.box(-side*(j+.5)*.274,h*.5,0,.089,h,.083,INK)
			m.drum(-side*(j+.5)*.274,h+.11,0,.2,.33,.2,GOLD,.01,4)
		for y in [.48,1.76]:m.box(-side*.963,y,0,1.97,.12,.104,INK)
		m.restore()
		lantern(m,2.33*side,2.49,-.53)
	m.restore()

static func memorial(m:Clay,b:Array)->void:
	block(b,15,-11.37,3.17,2.79)
	m.save(Vector3(15,0,-11.56))
	for j in 3:m.box(0,.14+j*.241,0,3.56-.56*j,.28,3.1-j*.48,STONE if j!=1 else ASH)
	m.box(0,2.09,0,1.76,2.72,.94,INK)
	m.coin(0,3.42,0,1.76,1.76,.94,INK)
	for j in 12:
		m.save(Vector3(0,3.12,.512),1.,0.,j*TAU/12.)
		Lace.diamond(m,.432,0,0,.142,.052,"f6b863")
		Lace.diamond(m,.685,0,0,.095,.036,"ab684d")
		m.restore()
	m.arc(0,3.12,.491,.56,.56,.04,GOLD,0.,TAU,15)
	m.coin(0,3.12,.498,.54,.54,.062,FIRE,12)
	for j in 6:m.box(0,1.18+.178*j,.48,.82+.34*sin(j),.048,.048,GOLD)
	for i in [-1,1]:
		m.box(i*.84,2.04,0,.105,2.77,1.,GOLD)
		lantern(m,i*1.18,1.,.69)
	m.restore()

static func market(m:Clay,b:Array)->void:
	block(b,-14,8.52,3.7,1.37)
	m.save(Vector3(-14,0,8.53))
	m.box(0,.447,0,3.7,.89,1.22,"5e3f42")
	for k in 13:
		m.box((k-6)*.274,.41,.619,.25,.81,.06,"754745" if k%3==0 else "623e42")
	m.box(0,.81,.62,3.79,.12,.17,"ab6f53")
	m.box(0,.129,.62,3.79,.143,.17,INK)
	for side in [-1,1]:
		m.box(side*1.71,1.54,0,.14,3.08,.161,INK)
	for j in range(-4,5):
		var c:=RUST if j%2==0 else "b08f79"
		m.box(j*.44,2.78,0,.439,.18,1.96,c,0,0,.32)
		m.box(j*.44,2.31,.93,.439,.33,.076,c)
	for k in 6:
		var x:=(k-2.5)*.53
		m.drum(x,1.13,0,.42,.44,.46,"885555",1.12,7)
		for i in 5:
			m.ball(x+m.r(-.23,.23),m.r(1.37,1.64),m.r(-.13,.23),.24,.24,.26,m.pick(["eee1c2","b9474d","cc6460","e9cbaf"]),0.,5)
	lantern(m,-1.76,2.,.55)
	m.restore()
	block(b,15.,9.1,1.34,1.96)
	m.save(Vector3(15,0,9.1),1.,.21)
	m.box(0,.16,0,1.22,.32,2.,INK)
	for s in [-1,1]:
		m.box(s*.59,.52,0,.13,.64,2.05,"754849")
		m.box(0,.51,s*.97,1.16,.64,.112,"754849")
		m.box(.83,.88,0,1.16,.114,2.1,"573a42",1.14)
		m.box(s*.59,.85,0,.145,.05,2.04,GOLD)
		m.box(0,.85,s*.97,1.24,.05,.132,GOLD)
	m.box(0,.58,.97,.17,.17,.17,GOLD)
	m.box(0,.329,0,.972,.073,1.713,"802e45")
	m.ball(0,.438,-.653,.776,.142,.417,"d0b294",.0,8)
	for j in [-1,1]:
		m.arc(-.662,.548,j*.511,.181,.097,.026,GOLD,0.,TAU,9)
	m.restore()

static func build(m:Clay,b:Array)->void:
	# Keep every road and building doorway independent of the visitor seed.
	m.box(0,-.52,0,258.,.98,258.,"303747")
	chapel(m,b)
	house(m,b,-15,-9,true)
	house(m,b,11,9,false)
	memorial(m,b)
	market(m,b)
	gate(m,22.58,1,PI*.5,false)
	gate(m,0,18.,0.,true)
	Lace.entry_castoffs(m)
	block(b,23.32,1,1.94,5.5)
	for s in [-1,1]:
		block(b,2.31*s,18.5,.8,2.)
		block(b,13.2*s,18.8,21.,.82)
		block(b,23.54*s,-10.,1.11,17.)
		block(b,23.54*s,11.,1.11,15.)
		m.box(13.26*s,.53,18.8,21.6,1.06,1.,STONE)
		m.box(13.26*s,1.1,18.8,21.6,.12,1.1,ASH)
		for j in 32:
			var z:=1.16*j-18.
			if s>0 and absf(z-1.)<2.59:continue
			m.box(23.54*s,.92,z,1.,1.84,1.159,STONE)
			m.box(23.54*s,1.89,z,1.14,.14,1.159,ASH)
			m.box(23.54*s,2.53,z,.1,1.32,.12,INK)
			m.box(23.54*s,2.53,z,.095,.092,1.16,INK)
		for j in 12:
			var x:float=(j*2.88+1.)*s
			var h:=m.r(6.,17.)
			m.box(x,h*.5,-29.,2.91,h,3.74,"37344b")
			m.drum(x,h+2.1,-29.,4.1,5.1,4.1,INK,.014,6)
			for k in 3:m.box(x+.54*k-.56,h-2.,-27.09,.21,1.56,.128,"b45752")
			yew(m,x,m.r(-24.,-21.),m.r(1.,1.8))
			yew(m,m.r(26.,30.)*s,j*3.4-20.,m.r(1.,2.))
	for p in [Vector2(4.9,13.8),Vector2(-4.9,13.8),Vector2(-2.8,5.5),Vector2(4,.4),Vector2(-3.5,-7),Vector2(17,2.7),Vector2(-19,1),Vector2(-8,-10)]:
		lamp(m,b,p.x,p.y)
	for p in [Vector2(-8,14),Vector2(7.6,12.),Vector2(-18,8),Vector2(-12,-3),Vector2(6.8,-5),Vector2(19,-7),Vector2(-6.5,-9),Vector2(11,-14),Vector2(18.8,9.6),Vector2(-6,3.9),Vector2(-21,-13)]:
		yew(m,p.x,p.y,m.r(.91,1.39))
		block(b,p.x,p.y,.62,.62)
	for row in [[-19.,-14.,4],[-21.,-5.,4],[-10.3,-3.6,4],[-10.,5.,3],[-20.,13.,6],[4.,15.8,10],[5.6,4.2,3],[7.,-7.7,3],[11.,-3.6,4],[16.,-14.7,4],[17.,4.3,3],[-12.,-15.,3],[-10.,-17.,2],[4.6,-2.2,2],[-20.,-8.2,4]]:
		for j in row[2]:
			grave(m,b,row[0]+j*1.73,row[1]+m.r(-.28,.28))
	# Walled perimeter and the broken ironwork at the old family lots.
	for s in [-1,1]:
		for k in 12:
			var x:float=s*(6.86+1.44*k)
			m.box(x,.9,-18.8,1.44,1.8,1.,STONE)
			m.box(x,1.83,-18.8,1.5,.16,1.22,ASH)
			m.box(x,2.4,-18.8,.113,1.22,.123,INK)
			m.box(x,2.46,-18.8,1.44,.09,.092,INK)
		block(b,s*14.82,-18.8,17.48,1.)
		for j in 7:
			var x:float=s*(4.3+3.*j)
			m.box(x,.79,18.8,.73,1.58,1.21,STONE)
			m.box(x,1.63,18.8,.883,.14,1.33,ASH)
			m.drum(x,1.87,18.8,.48,.43,.48,INK,.03,6)
			for k in range(1,8):
				m.box(x+.375*k*s,1.49,18.8,.06,.71,.06,INK)
			m.box(x+1.5*s,1.56,18.8,3.,.068,.071,INK)
	for p in [Vector2(14.6,15.46),Vector2(-15.44,12.79),Vector2(-7.7,-4.09),Vector2(13.,-4.11),Vector2(7.31,-8.21)]:
		m.box(p.x,.67,p.y,4.,.066,.07,INK)
		for j in range(-5,6):
			m.box(p.x+j*.39,.457,p.y,.054,.9,.054,INK)
			m.drum(p.x+j*.39,.972,p.y,.127,.204,.124,"695148",.01,4)
		block(b,p.x,p.y,4.,.093)
	# Clusters of dried red spider lilies, never extending into the walk surface.
	var plants_begin:=m.vertices.size()
	for i in 340:
		var x:=m.r(-23.,23.)
		var z:=m.r(-16.,17.)
		if absf(x-1.5*sin(z*.39))<2.14 or absf(z-1.-1.2*sin(x*.34))<1.82:continue
		for j in 4:
			var c:=m.pick(["524551","775252","535d63","314d4d","455856"])
			m.box(x+m.r(-.29,.29),.105,z+m.r(-.15,.14),.08,m.r(.19,.422),.066,c,m.r(-.66,.8))
		if i%2==0:Lace.verge(m,x+.134,z,i)
		if i%5==0:
			m.box(x,.17,z,.05,.34,.05,"5a685a")
			m.ball(x,.37,z,.228,.153,.188,"b12639",0.,5)
			for petal in [-1,1]:
				m.box(x+.105*petal,.406,z,.11,.139,.12,"e55649",-.68*petal)
				m.box(x+.17*petal,.23,z+.12,.135,.18,.12,"982638",-.35*petal)
	# Only the upper vertices of grasses and flowers bend. Never tag the masonry.
	# Low broken fern fronds along the road, with violet seed spikes. A
	# separate stream keeps all existing geometry and reachable sites stable.
	var botany:=RandomNumberGenerator.new()
	botany.seed=3721
	for i in 164:
		var bank:float=-1. if i%2 else 1.
		var z:=botany.randf_range(-12.8,16.4)
		var x:=1.5*sin(z*.39)+bank*botany.randf_range(2.54,5.42)
		if absf(z-1.-1.2*sin(x*.34))<2. or absf(z+9.5+.83*cos(x*.41))<1.38 or absf(z-11.2+.92*cos(x*.42))<1.24:continue
		var base:=Vector3(x,.008,z)
		var tall:=botany.randf_range(.115,.31)
		for j in 6:
			var a:=float(i)+j*2.4
			var span:=Vector3(cos(a),0,sin(a))*tall
			var blade:=Vector3(-span.z,0,span.x)*.25
			var k:=base+span*.53+Vector3.UP*tall*.71
			var tip:=base+span*(1.+.45*sin(a))+Vector3.UP*tall*(1.+.57*cos(a))
			m.tri(base,k-blade,tip,"243747")
			m.tri(base,k+blade,tip,"375359" if j%2 else "344658")
			m.tri(k+blade*.6,k+blade,tip,"667969")
		if i%4==1:
			var stem:=base+Vector3(tall*.18,tall*1.98,tall*.28)
			m.bar(base,stem,.018,"445044",3)
			for j in 4:
				var k:=stem+Vector3(.032*cos(j*2.),-.038*j,.035*sin(j*2.))
				m.tri(k+Vector3.UP*.079,k+Vector3(-.039,0,0),k+Vector3(.042,0,.018),"946b90" if j>0 else "d1b5b5")
	m.animate(plants_begin,8)
	# Pale bouquets and scarlet fallen leaves catch the lamplight in the grass.
	for j in 480:
		var x:=m.r(-22.6,22.6)
		var z:=m.r(-17.1,17.9)
		m.box(x,.023,z,m.r(.046,.139),.011,.055,m.pick(["6f3946","a54542","b26343","885f52","aa7750"]),0.,m.r(0.,PI))
