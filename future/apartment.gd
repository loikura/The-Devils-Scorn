extends RefCounted
## The wedding flat is a cutaway. The blue light comes from two broken
## fanlights, the warm light from the grate and the last wedding candles.
const Lace=preload("res://future/vestry.gd")
const DARK := "1d1929"
const WOOD := "472c36"
const OAK := "855243"
const RUST := "76404a"
const TRIM := "bd8859"
const GOLD := "e7b267"
const RED := "8c3345"
const WINE := "542338"
const WAX := "ffe4a0"
const LINEN := "e8d7bc"
const STONE := "625867"
var m
var blocks:Array

static func build(kiln,barriers:Array)->void:
	var home:=new()
	home.m=kiln
	home.blocks=barriers
	home.room()

func block(x:float,z:float,w:float,d:float)->void:
	blocks.append(Rect2(x-w*.5,z-d*.5,w,d))

func room()->void:
	# Exposed black edge of a stage. Leave the entry open to the viewer.
	m.box(0,-.51,0,15,1.,12.78,"14131f")
	m.box(0,-.15,0,14.2,.25,12.2,WOOD)
	for i in 31:
		var z:=-5.95+i*.395
		var x:=-7.
		while x<6.99:
			var w:=minf(7.-x,m.r(1.45,4.55))
			m.box(x+w*.5,-.055,z,w-.009,.11,.384,m.pick(["694844","785048","6d4b4a","684545","745150"]))
			x+=w
	m.box(0,2.85,-6.2,14.6,5.8,.45,"394156")
	block(0,-6.13,14.8,.50)
	for j in 29:
		var dx:=-7.+j*.5
		m.box(dx,3.3,-5.967,.07,4.5,.026,"494966")
		for k in 4:
			m.box(dx+.25,1.77+k,-5.944,.136,.136,.036,"56546a",PI*.25)
	for h in [.16,.98,1.14,5.08,5.36,5.74]:
		m.box(0,h,-5.92,14.5,.175,.25,WOOD)
		m.box(0,h+.081,-5.79,14.5,.046,.037,TRIM)
	for j in 20:
		m.box(-6.65+j*.7,.58,-5.91,.68,.72,.16,"523541")
	for s:float in [-1.,1.]:
		block(s*7.14,0,.43,12.1)
		m.box(s*7.14,.64,0,.38,1.3,12.3,WOOD)
		m.box(s*7.14,1.315,0,.47,.09,12.3,OAK)
		m.box(s*7.14,2.68,-3.93,.38,3.05,4.4,"343044")
		for j in 8:
			var z:=j*1.54-5.7
			var h:=5.67 if j<3 else 1.71
			m.box(s*6.98,h*.5,z,.42,h,.26,WOOD)
			m.box(s*6.98,h,z,.54,.125,.37,TRIM)
		m.beam(Vector3(s*7.,5.16,-4.08),Vector3(s*7.,2.11,-.6),.28,.29,WOOD)
		m.box(s*4.,.23,6.14,6,.5,.4,DARK)
		m.box(s*4.,.51,6.14,6,.089,.42,OAK)
		block(s*4.,6.14,6,.4)
		# A tied-back pair of tapestries frames the front door.
		m.box(s*1.14,.86,6.16,.3,1.77,.35,WOOD)
		m.box(s*1.14,1.71,6.16,.38,.14,.44,TRIM)
		m.ball(s*1.14,1.94,6.16,.29,.39,.29,GOLD)
		m.box(s*1.14,.87,5.92,.15,1.42,.08,WINE)
		m.box(s*1.14,.64,5.85,.16,.15,.09,GOLD)
		for i in 3:
			candle(s*(1.6+i*.16),.57,6.13,.20+i*.16)
		window(s*3.67,s)
		shelf(s*5.95)
	for j in 3:
		m.box(0,-.085-j*.17,6.27+j*.33,2.08,.155,.34,OAK)
		m.box(0,-.006-j*.17,6.29+j*.33,1.5,.008,.33,WINE)
	carpet()
	hearth()
	ledger()
	closet()
	bed()
	# The bride has trailed red petals from the bedroom to the grate.
	for i in 78:
		var t:float=m.r(0.,1.)
		var x:float=-5.6+t*6.2+m.r(-.65,.65)
		var z:float=4.1-t*7.9+.72*sin(t*9.)+m.r(-.65,.65)
		m.box(x,.048,z,m.r(.05,.12),.008,.074,m.pick([RUST,"c5414a","d36c6c",WINE]),0,m.r(-PI,PI))
	for p:Vector2 in [Vector2(-6.1,-.4),Vector2(5.65,4.6),Vector2(3.3,-5.25)]:
		block(p.x,p.y,1.18,.8)
		m.save(Vector3(p.x,0,p.y),1.,m.r(-.13,.13))
		m.box(0,.32,0,1.14,.61,.8,WOOD)
		m.box(0,.66,0,1.21,.13,.83,OAK)
		for s:float in [-1.,1.]:
			m.box(s*.38,.375,0,.075,.73,.86,TRIM)
		m.box(0,.51,.424,.14,.23,.047,GOLD)
		for j in 4:
			candle(m.r(-.44,.44),.73,m.r(-.26,.26),m.r(.17,.55))
		m.restore()
		m.shade(p.x,p.y,3.25,3.15,.28,0.,true)

func candle(x:float,y:float,z:float,h:float)->void:
	m.drum(x,y+.022,z,.184,.043,.184,TRIM,1.,8)
	m.drum(x,y+h*.5,z,.102,h,.102,LINEN,.93,7)
	m.drum(x,y+h+.083,z,.094,.177,.094,"ff993d",.024,6,.13)
	m.ball(x,y+h+.065,z+.016,.057,.114,.059,"fff6b5")

func window(x:float,s:float)->void:
	m.save(Vector3(x,0,-5.86))
	m.box(0,2.56,0,2.66,2.58,.16,DARK)
	m.coin(0,3.79,.014,2.64,2.64,.15,DARK,26)
	m.coin(0,3.79,.109,2.28,2.28,.09,"95cdd8",26)
	m.arc(0,3.79,.19,1.165,1.165,.042,TRIM,0.,PI)
	for i in 9:
		var a:=PI*i/8.
		m.bar(Vector3(0,3.79,.201),Vector3(1.14*cos(a),3.79+1.14*sin(a),.201),.026,"364059")
	m.arc(0,3.79,.201,.55,.55,.039,DARK,0.,PI,12)
	m.arc(0,3.79,.204,.44,.44,.035,TRIM,0.,PI,12)
	m.coin(0,3.79,.238,.38,.38,.077,"e2f2ec")
	for i in 4:
		var dx:=-.874+.582*i
		for j in 4:
			var dy:=1.7+.583*j
			var c:String=["53658b","6695b6","8bbdd2","b1d8de"][j]
			m.box(dx,dy,.112,.545,.53,.04,c)
			m.box(dx,dy,.151,.147,.147,.023,"bad9db" if j>1 else "879ac3",PI*.25)
			for q:float in [-1.,1.]:
				m.box(dx,dy,.148,.013,.73,.018,"3c445d",q*PI*.25)
	# One shattered corner with branching cracks extending from the void.
	m.save(Vector3(.857*s,2.92,.187))
	var cracks:=[Vector2(-.11,-.27),Vector2(.20,-.17),Vector2(.26,.21),Vector2(-.14,.15),Vector2(-.27,-.02)]
	for i in cracks.size():
		var a:Vector2=cracks[i]
		var b:Vector2=cracks[(i+1)%cracks.size()]
		var v:=Vector3(a.x,a.y,0)
		m.tri(Vector3.ZERO,v,Vector3(b.x,b.y,0),"242f50")
		m.bar(v,v*2.8,.012,DARK,4,.17)
	m.restore()
	m.box(0,1.36,.15,2.98,.17,.56,OAK)
	for q:float in [-1.,1.]:
		m.box(q*1.23,2.56,.157,.066,2.32,.084,TRIM)
		for i in 4:
			var dx:=q*(1.04+i*.105)
			var p:=Vector3(dx,4.94,.25+i*.063)
			var tie:=Vector3(q*(1.34+i*.059),2.31,p.z+.065)
			var hem:=Vector3(dx+q*.17,.33+.108*(i%3),p.z+.21)
			m.bar(p,tie,.211,RED if i%2 else WINE,6,.53)
			m.bar(tie,hem,.113,WINE if i%2 else RUST,6,1.78)
			m.bar(hem,hem+Vector3.UP*.072,.203,TRIM,6,.98)
		m.drum(q*1.43,2.35,.403,.51,.143,.43,GOLD)
	m.bar(Vector3(-1.77,5.08,.447),Vector3(1.77,5.08,.447),.045,GOLD)
	m.curve(Vector3(-1.5,5.05,.455),Vector3(1.5,5.05,.455),.37,.106,WINE)
	m.curve(Vector3(-1.5,4.96,.553),Vector3(1.5,4.96,.553),.37,.02,GOLD)
	m.restore()
	# Broken shaft of light crosses the floorboards.
	for i in 4:
		for j in 3:
			var u:=x-.885+i*.596+j*s*.19
			var v:=-4.91+j*1.02
			m.box(u,.012,v,.53,.008,.97,["77728a","7c7b91","707086"][j],0,s*.177)

func shelf(x:float)->void:
	block(x,-5.48,1.63,.87)
	m.box(x,1.94,-5.64,1.62,3.88,.55,WOOD)
	for s:float in [-1.,1.]:
		m.box(x+s*.76,1.95,-5.32,.136,3.91,.53,OAK)
	for i in 6:
		var y:=.19+i*.71
		m.box(x,y,-5.364,1.64,.104,.67,OAK)
		m.box(x,y,-5.,1.66,.054,.06,TRIM)
		if i==5:break
		var dx:=-.667
		while dx<.564:
			var w:float=m.r(.078,.202)
			var h:float=m.r(.34,.61)
			var c:String=m.pick([RED,WINE,"3b6672","95837c","a57a5a","555775"])
			m.box(x+dx+w*.5,y+.052+h*.5,-5.237,w-.011,h,.411,c)
			m.box(x+dx+w*.5,y+.052+h*.75,-5.026,w*.76,.044,.028,TRIM)
			dx+=w

func carpet()->void:
	m.box(0,.019,.9,3.66,.007,9.93,WINE)
	m.box(0,.023,.9,3.25,.008,9.69,"782535")
	for s:float in [-1.,1.]:
		for r:float in [1.42,1.635,1.754]:
			m.box(r*s,.029,.9,.029,.006,9.87,TRIM)
		for j in 30:
			m.box(s*1.526,.033,-3.8+j*.32,.101,.009,.101,TRIM,0,PI*.25)
		for j in 21:
			m.box(-1.74+j*.172,.024,.9+s*5,.084,.012,.195,TRIM)
	for j in 4:
		var z:=-2.36+2.19*j
		for i in 4:
			m.box(0,.029+i*.003,z,1.52-i*.104,.005,1.52-i*.104,[OAK,WINE,TRIM,"682738"][i],0,PI*.25)
		for k in 8:
			var a:=k*PI*.25
			m.box(.3*sin(a),.041,z+.3*cos(a),.125,.005,.45,RUST if k%2 else TRIM,0,a)
		m.drum(0,.043,z,.27,.006,.27,TRIM,1.,8)

func hearth()->void:
	block(0,-5.26,3.38,1.6)
	m.box(0,2.84,-5.56,2.92,5.66,.874,"4e4054")
	m.box(0,.923,-5.048,2.33,1.83,.22,"281724")
	m.box(0,.11,-4.87,3.36,.23,1.29,STONE)
	for s:float in [-1.,1.]:
		for j in 6:
			m.box(s*1.231,.285+j*.295,-5.026,.614,.285,.847,STONE if j%2 else "706374")
		for h:float in [2.13,2.72,3.43,4.96]:
			m.box(s*1.201,h,-5.,.24,.091,.23,TRIM)
		for j in 3:
			candle(s*(.91+j*.244),2.17,-4.69,.29+.164*j)
	m.box(0,1.893,-5.,3.16,.25,.91,STONE)
	m.box(0,2.068,-4.997,3.5,.19,1.12,"927767")
	m.box(0,2.063,-4.413,3.4,.044,.055,GOLD)
	for i in 4:
		m.coin(0,3.644,-5.05+i*.042,2.23-i*.151,2.656-i*.136,.07,[WOOD,TRIM,OAK,DARK][i],26)
	# A wedding portrait, but the groom's silhouette has been cut away.
	for s:float in [-1.,1.]:
		m.ball(s*.329,3.274,-4.891,.777,.939,.077,"b9b5b3" if s<0 else "0b1120")
		m.coin(s*.329,3.916,-4.838,.536,.68,.047,LINEN if s<0 else "0b1120")
	m.arc(-.33,3.734,-4.76,.36,.563,.062,"ac9294",-.19,PI+.19,12)
	m.arc(-.33,4.191,-4.744,.279,.12,.064,RED,0,PI,10)
	# The wedding cameo, edged with pearls. The missing groom is a black
	# cutout with torn, pale edges around the hat and lapels.
	wedding_cameo()
	for j in 9:
		var x:=-.71+j*.181
		m.bar(Vector3(x-.115,.23,-4.801),Vector3(x+.223,.43,-4.643),.093,WOOD)
		m.drum(x,.642,-4.759,.342,m.r(.45,1.113),.276,"da4c2f",.013,6,m.r(-.16,.16))
		m.drum(x,.515,-4.6,.207,m.r(.32,.68),.19,WAX,.014,5)
		m.bar(Vector3(x,.23,-4.395),Vector3(x,.513,-4.383),.024,DARK)
	m.bar(Vector3(-.774,.488,-4.368),Vector3(.774,.488,-4.368),.025,WOOD)
	m.shade(0,-4.09,6.68,6.44,.57,0.,true)

func ledger()->void:
	block(-3.75,-4.,2.49,1.12)
	m.save(Vector3(-3.75,0,-4.))
	for s:float in [-1.,1.]:
		for v:float in [-1.,1.]:
			m.drum(s*1.017,.513,v*.384,.143,1.02,.146,WOOD,1.36,7)
		m.box(s*.844,.846,.057,.59,.29,.92,OAK)
		m.ball(s*.844,.853,.531,.067,.067,.087,GOLD)
	m.box(0,1.,0,2.49,.175,1.134,WOOD)
	m.box(0,1.097,0,2.536,.068,1.157,OAK)
	m.box(0,1.115,.581,2.534,.042,.036,TRIM)
	for s:float in [-1.,1.]:
		m.box(s*.217,1.169,.084,.446,.072,.603,RED)
		m.box(s*.209,1.218,.084,.406,.05,.57,LINEN,-s*.084)
		for j in 5:
			m.box(s*.207,1.251,.001+j*.059,.274,.019,.014,WOOD,-s*.084)
	m.drum(.286,1.264,.287,.104,.028,.104,"c63c33")
	for j in 3:candle(-.94+j*.12,1.13,-.267+j*.197,.622-j*.164)
	m.drum(.766,1.221,-.187,.198,.185,.198,DARK,.52,8)
	m.bar(Vector3(.766,1.292,-.187),Vector3(1.,1.9,-.16),.014,GOLD)
	m.ball(.945,1.726,-.17,.117,.442,.066,LINEN,-.42,7)
	m.restore()
	m.shade(-4.35,-3.82,4.91,4.46,.344,0.,true)

func closet()->void:
	block(5.829,.79,1.707,2.)
	m.save(Vector3(5.96,.064,.88),1.,-1.09,-.065)
	m.coin(0,2.961,.152,1.441,.54,.188,OAK,18)
	m.coin(0,2.93,.264,1.183,.407,.083,WOOD,18)
	Lace.diamond(m,0,3.081,.348,.228,.19,TRIM)
	Lace.diamond(m,0,3.071,.368,.109,.096,RED)
	for k:float in [-1.,1.]:
		m.drum(k*.807,3.,.134,.161,.481,.16,OAK,.447,7)
		m.ball(k*.807,3.273,.134,.145,.209,.129,TRIM,0,6)
		m.box(k*.934,1.521,.461,.043,2.283,.049,TRIM)
		m.box(k*.937,1.489,.444,.132,2.51,.157,WOOD)
		for j in 3:m.box(k*.937,.51+.998*j,.466,.182,.073,.231,TRIM)
	m.box(0,1.43,0,1.95,2.86,.823,WOOD)
	for h:float in [.213,2.748,2.917]:
		m.box(0,h,0,2.11,.149,.956,OAK)
		m.box(0,h,.482,2.133,.055,.044,TRIM)
	for s:float in [-1.,1.]:
		m.save(Vector3(s*.884,1.461,.442),1.,.16*s)
		m.box(-s*.417,0,0,.824,2.261,.09,OAK)
		for y:float in [-.555,.555]:
			m.box(-s*.417,y,.051,.662,.979,.045,TRIM)
			m.box(-s*.417,y,.077,.604,.922,.034,WOOD)
		m.ball(-s*.706,0,.121,.108,.108,.157,GOLD)
		m.restore()
	m.restore()

func bed()->void:
	block(-5.45,4.425,2.63,2.56)
	m.save(Vector3(-5.458,0,4.45))
	m.box(0,.409,0,2.548,.441,2.74,WOOD)
	m.box(0,.733,0,2.515,.26,2.689,"c3a6a4")
	m.box(0,.821,-1.279,2.619,1.53,.135,OAK)
	m.box(0,1.13,-1.182,2.403,.673,.108,WINE)
	for s:float in [-1.,1.]:
		m.ball(.583*s,.961,-.776,1.168,.395,.7,LINEN)
		m.drum(s*1.252,1.,-1.25,.177,1.95,.177,WOOD,.632,7)
		m.ball(s*1.252,2.03,-1.25,.193,.296,.193,GOLD)
	m.box(0,.947,.463,2.578,.157,1.949,RED,0,.046)
	for i in 13:
		var x:=-1.2+.2*i
		m.box(x,.714,1.368,.21,.663,.183,WINE if i%3==0 else RED)
		m.box(x,.485,1.467,.202,.053,.023,TRIM)
	m.box(0,1.053,.971,2.556,.049,.133,TRIM,0,.045)
	m.box(0,1.046,-.303,2.59,.117,.222,"c8a3a0",0,.045)
	for j in 9:
		m.box(-1.05+.264*j,1.064,.762,.124,.014,.133,"c4815d",0,.785)
	for k:float in [-1.,1.]:
		m.box(k*.322,1.045,.198,.056,.018,.959,WINE,0,k*.791)
		m.box(k*.322,1.045,.198,.056,.018,.959,WINE,0,-k*.791)
	m.coin(0,1.523,-1.136,.699,.514,.081,OAK)
	Lace.diamond(m,0,1.524,-1.075,.197,.158,TRIM)
	m.arc(0,1.43,-1.11,.553,.28,.047,TRIM,0.,PI,12)
	m.restore()

func wedding_cameo()->void:
	m.save(Vector3(0,3.64,-4.766))
	for i in 28:
		var a:=TAU*i/28.
		m.coin(.98*cos(a),1.205*sin(a),-.053,.051,.052,.055,"d5a473",6)
	for s:float in [-1.,1.]:
		m.arc(s*.84,-.75,.011,.18,.27,.035,TRIM,-.24,PI+.24,9,-s*.67)
		Lace.diamond(m,s*.948,-.774,.064,.069,.137,GOLD)
	m.box(.337,.552,.004,.514,.532,.075,"0d0f1a",-.07)
	m.box(.329,.428,.048,.733,.075,.065,"080b16",-.07)
	m.box(.329,.501,.054,.544,.078,.018,"33213a",-.07)
	m.tri(Vector3(.087,-.024,.037),Vector3(.319,-.388,.065),Vector3(.542,-.008,.047),"433550")
	m.tri(Vector3(.311,-.102,.075),Vector3(.494,-.049,.081),Vector3(.511,-.214,.072),WINE)
	m.tri(Vector3(.311,-.102,.075),Vector3(.165,-.059,.073),Vector3(.147,-.201,.076),WINE)
	# Profile, hair, dark ribbon and veil.
	m.coin(-.364,.251,.061,.518,.618,.081,"6d4953",18)
	m.coin(-.31,.237,.111,.356,.419,.057,"d0a496",15)
	m.tri(Vector3(-.202,.344,.15),Vector3(-.071,.196,.15),Vector3(-.182,.155,.15),"d0a496")
	m.box(-.242,.272,.152,.124,.033,.045,WOOD,-.28)
	m.box(-.208,.144,.161,.089,.026,.037,RED)
	m.coin(-.473,.368,.143,.335,.34,.049,"835766",12)
	m.box(-.42,.524,.165,.396,.187,.072,"6b434f",-.584)
	m.quad(Vector3(-.604,.408,.024),Vector3(-.62,-.209,.077),Vector3(-.755,-.509,.065),Vector3(-.765,.069,.048),"b09ba6")
	m.arc(-.362,.194,.186,.321,.413,.044,"d4bfba",.91,3.45,11)
	m.coin(-.566,.439,.235,.225,.186,.062,"ac3946",10)
	m.coin(-.533,.437,.283,.109,.109,.046,"fa9b6d",8)
	m.tri(Vector3(-.576,-.038,.183),Vector3(-.274,-.267,.168),Vector3(-.117,-.014,.138),"875966")
	m.arc(-.364,-.11,.213,.221,.198,.031,"e4d1bc",PI,TAU,9)
	m.coin(-.364,-.32,.241,.128,.155,.031,RED,8)
	m.restore()
	for s:float in [-1.,1.]:
		m.box(1.184*s,1.162,-4.558,.079,1.162,.121,"a58477")
		m.box(1.18*s,1.695,-4.544,.489,.151,.168,TRIM)
		m.curve(Vector3(s*1.601,2.135,-4.418),Vector3(s*.298,2.135,-4.414),.331,.033,TRIM)
		m.save(Vector3(1.518*s,2.23,-4.355))
		Lace.ivy(m,0.,0.,0.,1.133,.126*s,1)
		m.restore()
	m.coin(0,2.063,-4.315,.497,.44,.164,WOOD)
	Lace.diamond(m,0.,2.063,-4.197,.131,.183,GOLD)
