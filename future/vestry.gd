extends RefCounted
## Inlaid lead, mosaics, hammered iron and pressed leaves. Flat shapes on
## masonry share one mesh with the carved stone. No views or texture assets.
const Clay=preload("res://paper_kiln.gd")
const INK="231a31"
const IRON="372d41"
const BRASS="ba7851"
const STONE="75667a"
const SUN="ffe593"

static func point(a:float,r:float,z:float)->Vector3:
	return Vector3(cos(a)*r,sin(a)*r,z)

static func ring(m:Clay,r:float,width:float,z:float,c:String,n:int=36,a:float=0.,b:float=TAU)->void:
	for i in n:
		var lo:=lerpf(a,b,float(i)/n)
		var hi:=lerpf(a,b,float(i+1)/n)
		m.quad(point(lo,r-width,z),point(lo,r,z),point(hi,r,z),point(hi,r-width,z),c)

static func diamond(m:Clay,x:float,y:float,z:float,w:float,h:float,c:String)->void:
	m.quad(Vector3(x-w,y,z),Vector3(x,y-h,z),Vector3(x+w,y,z),Vector3(x,y+h,z),c)

static func rose(m:Clay)->void:
	# Jewel panes carry four concentric rhythms. The hollow cusps are
	# negative space, with the ledge and the outer rim casting relief.
	m.save(Vector3(0,7,3.52))
	m.coin(0,0,0,4.65,4.65,.31,INK,48)
	ring(m,2.305,.156,.176,STONE,48)
	ring(m,2.17,.035,.18,BRASS,48)
	ring(m,2.016,.037,.18,BRASS,48)
	m.arc(0,0,.219,2.104,2.104,.073,"594d63",0,TAU,36)
	for i in 12:
		m.save(Vector3.ZERO,1.,0.,TAU*i/12.+PI/12.)
		var pale:=i%2==0
		# Twin rays meet a teardrop and rounded outer medallion.
		for s:float in [-1.,1.]:
			m.quad(Vector3(.53,s*.016,.173),Vector3(1.13,s*.018,.173),Vector3(1.31,s*.276,.173),Vector3(.89,s*.155,.173),"ed5b66" if pale else "5fbad7")
			m.tri(Vector3(1.19,s*.031,.178),Vector3(1.39,s*.048,.178),Vector3(1.34,s*.243,.178),SUN if pale else "9a83cc")
			m.tri(Vector3(.69,s*.156,.18),Vector3(1.24,s*.304,.18),Vector3(1.43,s*.337,.18),"d59869")
			m.quad(Vector3(1.39,s*.345,.182),Vector3(1.555,s*.263,.182),Vector3(1.935,s*.306,.182),Vector3(1.91,s*.478,.182),"675da0" if pale else "c65069")
		m.save(Vector3(1.674,0,.18))
		ring(m,.316,.055,.012,"9c7d76",16)
		ring(m,.235,.217,.011,"ffc873" if pale else "ed5b66",12)
		diamond(m,0,0,.02,.116,.156,"ffeec1")
		m.restore()
		diamond(m,.522,0,.18,.178,.09,SUN)
		diamond(m,2.252,0,.201,.059,.114,"c09e8d")
		m.restore()
	ring(m,.47,.068,.194,BRASS,24)
	ring(m,.329,.31,.196,SUN,20)
	for i in 8:
		m.save(Vector3.ZERO,1.,0.,i*PI*.25)
		diamond(m,.205,0,.205,.201,.06,"ffb377")
		m.restore()
	m.coin(0,0,.224,.211,.211,.06,"fff3b5",14)
	m.restore()

static func portal(m:Clay)->void:
	m.save(Vector3(0,2.656,3.72))
	# Radial fan over the doors, separated by blackened lead.
	for j in 10:
		var a:=PI*j/10.+.017
		var b:=PI*(j+1)/10.-.017
		m.quad(point(a,.51,.053),point(a,1.265,.053),point(b,1.265,.053),point(b,.51,.053),["ce6164","f4a15f","ffe593","e66952","994665"][j%5])
		if j>0:m.bar(point(a-.017,.28,.064),point(a-.017,1.35,.064),.025,IRON,4)
	ring(m,.456,.38,.067,SUN,12,0.,PI)
	ring(m,1.38,.064,.08,BRASS,24,0.,PI)
	m.box(0,.27,.19,2.883,.185,.317,IRON)
	m.box(0,.286,.356,2.831,.034,.041,BRASS)
	for j in 19:
		var a:=PI*(j+.5)/19.
		var v:=Vector3(1.676*cos(a),1.831*sin(a)-.11,.072)
		m.box(v.x,v.y,v.z,.324 if j==9 else .22,.246,.34,"938598" if j%3==0 else "796a79",a)
	m.arc(0,-.122,.246,1.812,1.98,.048,"b69c95",0.,PI,20)
	m.restore()
	for s:float in [-1.,1.]:
		m.save(Vector3(s*.71,1.47,3.74),1.,s*.31)
		for k in 6:
			m.box((k-2.5)*.195,0,.105,.178,2.77,.046,["68353f","773f45","593043"][k%3])
		for y:float in [-1.34,-.51,.64,1.271]:
			m.box(0,y,.161,1.177,.126,.082,"402430")
			m.box(0,y+.038,.211,1.077,.024,.027,"9b5b4d")
		for y:float in [-.76,.84]:
			m.box(.09*s,y,.165,.975,.11,.086,INK)
			for i in [-1,0,1]:m.coin(.34*i+.09*s,y,.23,.067,.067,.045,BRASS,6)
			for j:float in [-1.,1.]:
				m.arc(.088*s,y+j*.136,.197,.134,.136,.026,INK,PI*.5*j,PI*1.5*j,6)
		diamond(m,-.318*s,-.158,.222,.149,.256,INK)
		m.arc(-.318*s,-.225,.286,.109,.14,.029,BRASS,0.,TAU,10)
		m.restore()
		# Vertical relief and inset sun standards flank the lintel.
		m.box(2.893*s,4.28,3.799,.091,8.48,.136,"9a8393")
		for y in [1.14,4.3,7.6]:
			m.box(2.88*s,y,3.752,.71,.23,.721,"786b7a")
			m.box(2.88*s,y+.109,3.74,.759,.075,.808,"a29191")
		m.box(2.156*s,3.625,3.57,.614,2.125,.044,"612338")
		m.tri(Vector3(2.156*s-.307,2.57,3.57),Vector3(2.156*s,2.08,3.57),Vector3(2.156*s+.307,2.57,3.57),"612338")
		for j:float in [-1.,1.]:m.box(2.156*s+.258*j,3.626,3.601,.028,2.112,.024,BRASS)
		m.box(2.156*s,4.73,3.64,.823,.069,.078,BRASS)
		diamond(m,2.156*s,3.885,3.613,.19,.53,"d49a63")
		diamond(m,2.156*s,3.885,3.626,.112,.312,INK)
		diamond(m,2.156*s,3.885,3.634,.06,.129,SUN)
		m.box(2.156*s,3.115,3.609,.042,.664,.042,BRASS)

static func ivy(m:Clay,x:float,y:float,z:float,size:float,lean:float,shade:int=0)->void:
	# Hand-sized clumps along a weighted bezier, with a serrated outer edge.
	var head:=Vector3(x,y,z)
	for i in 7:
		var t:=i/7.
		var s:=1. if i%2==0 else -1.
		var c:=Vector3(x+size*(t*lean+.093*sin(5.*t+x*2.)),y-size*t,z+.028*cos(i*2.))
		var w:=size*(.167-.089*t)
		var v:=c+Vector3(w*s,-.61*w,.04)
		var l:=v+Vector3(-.72*w,.23*w,.0)
		var r:=v+Vector3(.86*w,.24*w,.0)
		var tip:=v+Vector3(.19*s*w,-1.21*w,.016)
		m.quad(head,head+Vector3(.017,0,0),c+Vector3(.017,0,0),c,"343244")
		m.tri(c,l,tip,["28514c","364953","37464c","4b5551","295150"][(i+shade)%5])
		m.tri(c,tip,r,["4a6960","52635c","4b6b62","5a6960"][(i+shade)%4])
		head=c

static func twig(m:Clay,base:Vector3,v:Vector3,n:int)->void:
	var stem:=Vector3(0,.85,0)+v
	var a:=base+stem*.3
	var b:=base+stem*.8
	var length:=Vector3(.073,0,.04)
	m.tri(base-length,a+length,b,"281d31")
	m.tri(base-length,base+length,a+length,"281d31")
	for j in 4:
		var s:=1. if j%2 else -1.
		var root:=base.lerp(b,j*.21)
		var k:=root+Vector3(s*.338,.236,s*.22)
		var top:=k+Vector3(.147*s,.217,-.065)
		m.tri(root,root+length*.4,k,IRON)
		var hue:String=["98674a","c47443","974147","6b3141","8e374c","b7504a"][(n+j)%6]
		var far:=k+Vector3(.169*s,.066,.037)
		var near:=k+Vector3(-.031*s,.131,-.018)
		m.tri(k,far,top,hue)
		m.tri(k,top,near,"bd7548" if j%2==0 else "91313a")
		var tail:=k+Vector3(.182*s,-.14,.046)
		m.tri(k,far,tail,"7b3c45")
		m.tri(k,tail,k+Vector3(.056*s,-.137,.041),"9d5646")

static func finial(m:Clay)->void:
	# The sun seal is repeated in the lantern housing and entrance piers.
	for s:float in [-1.,1.]:
		m.save(Vector3(s*2.31,0,0))
		m.drum(0,3.76,0,.816,.33,.812,IRON,.64,8)
		m.drum(0,3.91,0,.664,.076,.664,BRASS,1.,8)
		m.drum(0,4.169,0,.457,.47,.457,"ffa94b",1.23,6)
		m.drum(0,4.489,0,.76,.264,.76,INK,.55,6)
		m.drum(0,4.778,0,.364,.338,.364,IRON,.024,6)
		for i in 6:
			var a:=i*TAU/6.
			m.bar(point3(a,.232,3.948),point3(a,.277,4.41),.028,IRON,4)
		for y:float in [.18,.789,2.97,3.15,3.478]:
			m.box(0,y,0,.866,.069,.891,BRASS if y>2.99 else IRON)
		for j in [-1,1]:
			m.box(.33*j,1.75,-.414,.077,2.66,.077,IRON)
		m.box(0,1.82,-.418,.49,1.85,.023,"463852")
		diamond(m,0,1.685,-.454,.2,.638,BRASS)
		diamond(m,0,1.685,-.474,.157,.52,"463852")
		m.coin(0,1.685,-.49,.162,.162,.059,"e4b36c",8)
		m.restore()
		ivy(m,2.49*s,3.38,.466,1.29,.145*s)
		ivy(m,2.16*s,3.42,.457,.65,-.19*s)
		m.save(Vector3(2.49*s,3.41,-.531),.81)
		ivy(m,0,0,0,1.08,.12*s,2)
		m.restore()

static func point3(a:float,r:float,y:float)->Vector3:
	return Vector3(r*cos(a),y,r*sin(a))

static func iron(m:Clay,side:float)->void:
	var u:=-side
	var prev:=Vector3.ZERO
	for j in 7:
		var h:=2.32+.028*j*j
		var x:=u*(j+.5)*.274
		var q:=Vector3(x,h-.291,0)
		if j>0:m.beam(prev,q,.07,.068,INK)
		m.box(x,h-.056,0,.122,.044,.112,BRASS)
		prev=q
	for i in [1,3,5]:
		var x:float=u*(i+.5)*.274
		m.arc(x,1.143,0,.219,.423,.032,INK,0,TAU,10)
		diamond(m,x,1.143,.058,.085,.179,BRASS)
		diamond(m,x,1.143,-.058,.085,.179,BRASS)
	m.box(.966*u,.144,0,1.924,.115,.12,INK)

static func hung_wreath(m:Clay,x:float,y:float,z:float,r:float)->void:
	m.arc(x,y,z,r,r,.064,"214543",0.,TAU,12)
	for j in 11:
		var a:=j*TAU/11.
		var p:=Vector3(x,y,z)+point(a,r,.057)
		diamond(m,p.x,p.y,p.z,.091,.115,["395c4f","657757","596658","356653"][j%4])
	for j in 3:
		var q:=Vector3(x,y,z)+point(-1.09-j*.41,r,.112)
		m.coin(q.x,q.y,q.z,.127,.155,.065,["8b1e35","e44643","aa2231"][j],6)
		diamond(m,q.x,q.y,q.z+.04,.043,.037,"f99f73")
	for s:float in [-1.,1.]:
		m.box(x+s*.064,y-r-.175,z+.077,.085,.316,.043,"a4293a",s*.24)

static func entry_castoffs(m:Clay)->void:
	# Wax stubs, little prayer slips, broken stone chips at the foot of the gate.
	for s:float in [-1.,1.]:
		for j in 5:
			var x:float=s*(2.61+.138*j)
			var z:=17.3+.175*sin(j*4.+s)
			var h:=.28+.123*sin(3.9*j+s)
			m.drum(x,h*.5,z,.132,h,.126,"d6b085",.9,6)
			if j%2==0:m.drum(x,h+.082,z,.078,.156,.078,"fff3b5",.01,4)
			m.shade(x,z,.68,.68,.53,0.,true)
		for j in 21:
			var x:float=s*(1.4+fposmod(j*.941,4.1))
			var z:float=16.58+sin(j*2.7+s)*1.01
			m.tri(Vector3(x,.035,z),Vector3(x+.054,.041,z+.112),Vector3(x+.107,.082,z-.055),["4b5159","884a4b","a15c3d","993f41"][j%4])
		m.save(Vector3(s*3.65,.03,16.16),1.,s*.416)
		m.box(0,0,0,.257,.009,.37,"c4b191")
		for j in 3:m.box(0,.01,j*.041,.169,.009,.016,"81504c")
		m.drum(.03,.017,-.086,.087,.027,.085,"9d3446",1.,6)
		m.restore()

static func verge(m:Clay,x:float,z:float,i:int)->void:
	# Crossed leaves with a single bright facing edge. No per-blade boxes.
	for j in 4:
		var a:=i+j*1.7
		var w:=point3(a,.082,0)
		var root:=Vector3(x,0,z)
		var tip:=root+point3(a+1.57,.21,.28+.1*cos(j+i))
		var k:=root.lerp(tip,.6)+Vector3.UP*.086
		var c:String=["376058","465754","695253","2d5150"][j]
		m.tri(root-w,k+w*.88,tip,c)
		m.tri(root-w,root+w,k+w*.88,c)
		m.tri(k+w*.88,k+w*.56,tip,"838169")
