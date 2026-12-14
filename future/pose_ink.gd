extends RefCounted
## Painted on a 128 × 128 grid. The last occupied row is always the shoe line.
## f = hair, j = middle tone, k = highlight, K = glint. 0..3 are textiles.
const PALETTE={
	"i":"211929","d":"332137","v":"544157","n":"857085","p":"dfc5ba","w":"fff2d7",
	"l":"773f48","b":"aa6150","g":"e19852","y":"ffd577","Y":"fff2b0",
	"s":"b95758","t":"f49e80","u":"ffd1a2","U":"ffe5bc","r":"822744","F":"f15047",
	"G":"23444b","m":"348476","q":"79d599","Q":"d9ffa7","c":"9ce6ed",
	"a":"904655","e":"301f37","X":"fffcdf","P":"ef8984","o":"b192ad","A":"d9d9e1"
}
const HAIR_KEYS=["0","1","2","3","f","j","k","K"]
const SHADES={
	"scavenger":["62303c","9d4434","c7633f","f6a452","604554","b29490","edd8c1","ffe8c9"],
	"sheriff":["29213c","514068","866080","ba7e88","87433c","d5803f","ffbd56","ffe99a"],
	"thief":["681933","aa1f39","ed3c3b","ff8751","291e32","43304a","644461","a5666e"],
	"pacifist":["414535","77834a","abaa5c","eadd85","a46a55","dba875","ffe0a2","fff5cf"],
	"judge":["521834","8b263e","ca3943","ff7759","72556a","ae8c9b","e1c5c2","fff2d8"],
	"patient":["75607d","ad92a0","e1cfd0","fff1d9","435366","779192","b9c9bd","e6e9d4"],
	"swindler":["351a38","69204a","ac3860","e16c77","60325a","995382","d58ac1","ffd1d2"],
	"plague":["162231","1e4150","34716f","77b797","2e2438","54405a","84657a","b99593"],
	"smuggler":["211b33","3d2b43","62435b","9f656a","564660","826e91","baa9cb","ebd3d8"]
}
const EYES={
	"scavenger":["2b4241","52a17a","c4f885"], "sheriff":["492b5b","a360be","f5a3d7"],
	"thief":["5b1c3e","da3339","ffb25d"],"pacifist":["294954","6f9887","cbd485"],
	"judge":["53243a","af5146","ffbf5b"],"patient":["2a415e","4a99a6","97f2de"],
	"swindler":["552150","cd3d80","ffc2cc"],"plague":["163648","17a58d","79ede7"],
	"smuggler":["482346","a33749","ff9e6a"]
}
const STEP=[0,3,5,3,0,-3,-5,-3]
const KNEE=[0,0,0,0,0,2,3,1]
const BOB=[-1,0,1,0,-1,0,1,0]
const BEAT=[0,0,0,0,1,1,0,-1,-1,0,0,0]
const SWAY=[0,0,1,1,1,0,-1,-1,-1,-1,0,0]
var im:Image
var ink:Dictionary={}
var x0:=0
var y0:=0
var role:String
var flank:bool
var rear:bool
var walk:bool
var phase:int
var wink:bool
var peak:bool
var ready_pose:bool
var lift:int
var wind:int
var swing:int
var gesture:=0

func at(x:int,y:int)->void:
	x0=x
	y0=y

func d(c:String,x:int,y:int,w:=1,h:=1)->void:
	im.fill_rect(Rect2i(x0+x+64,y+y0,w,h),ink[c])

func l(c:String,x:int,y:int,u:int,v:int,width:=1)->void:
	var n:=maxi(maxi(absi(x-u),absi(y-v)),1)
	for j in n+1:d(c,x+roundi(float((u-x)*j)/n)-width/2,y+roundi(float((v-y)*j)/n)-width/2,width,width)

func o(c:String,x:int,y:int,rx:int,ry:int)->void:
	for j in range(-ry,ry+1):
		var w:=roundi(rx*sqrt(1.-pow(float(j)/(ry+.24),2.)))
		d(c,x-w,y+j,2*w+1)

func p(c:String,a:Array)->void:
	var lo:int=a[1]
	var hi:=lo
	for j in range(1,a.size(),2):
		lo=mini(lo,a[j])
		hi=maxi(hi,a[j])
	var hits:=PackedInt32Array()
	for y in range(lo,hi):
		hits.clear()
		for j in range(0,a.size(),2):
			var v:int=a[j-1]
			var u:int=a[j+1]
			if (v>y)==(u>y):continue
			hits.append(roundi(lerpf(a[j-2],a[j],(y+.5-v)/(u-v))))
		hits.sort()
		for n in range(0,hits.size()-1,2):d(c,hits[n],y,maxi(1,hits[n+1]-hits[n]))

func spark(x:int,y:int,bright:="Y")->void:
	d("g",x-1,y-1,3,3)
	d("y",x-2,y,5)
	d("y",x,y-2,1,5)
	d(bright,x,y)

# 128 square hand-placed pixel grid. One unit is two texels. The face,
# torso, coat, and both boots use joint-relative coordinates. The far
# arm passes behind the coat. The trailing hem never changes foot contact.
var action:=0
var sway:=0
var lean:=0
var long_skirt:=false
var hood:=false

func build(id:String,_ramp:Array,face:int,moving:bool,tick:int,move:=0)->Image:
	im=Image.create(128,128,false,Image.FORMAT_RGBA8)
	role=id
	for key in PALETTE:ink[key]=Color(PALETTE[key])
	for j in 8:ink[HAIR_KEYS[j]]=Color(SHADES[id][j])
	for j in 3:ink[["L","M","H"][j]]=Color(EYES[id][j])
	ink["i"]=Color("151221")
	ink["u"]=Color("e7aa83")
	ink["U"]=Color("ffddb1")
	ink["t"]=Color("bc6d57")
	ink["b"]=Color("734038")
	ink["p"]=Color("c6a28b")
	ink["g"]=Color("bd7945")
	ink["n"]=Color("72647a")
	ink["v"]=Color("44394f")
	ink["w"]=Color("f9ebc9")
	ink["s"]=Color("8a4743")
	ink["T"]=Color("61404a")
	ink["N"]=Color("313048")
	ink["B"]=Color("422738")
	ink["R"]=Color("ac2839")
	ink["V"]=Color("55253c")
	ink["C"]=Color("176371")
	flank=face>=2
	rear=face==1
	walk=moving
	action=move
	phase=tick
	hood=id in ["thief","scavenger"]
	long_skirt=id in ["judge","patient","pacifist","plague","smuggler"]
	lift=BOB[tick] if walk else BEAT[tick]
	sway=SWAY[tick] if not walk else STEP[(tick+7)%8]
	wind=SWAY[tick] if not walk else STEP[(tick+2)%8]
	swing=STEP[tick] if walk else 0
	wink=not moving and tick==1
	peak=not moving and tick in [6,7,8]
	ready_pose=not moving and tick in [5,6,7,8,9]
	lean=3 if walk and flank else 0
	if flank and id in ["thief","scavenger","plague"]:lean+=2
	if move:
		lift=[0,2,1,2,3,2][move]
		lean=[0,-5,9,-6,2,5][move]
		wind=[0,1,-4,3,1,-1][move]
		wink=move==3
	at(0,lift)
	cloak()
	at(0,0)
	leg(-1)
	leg(1)
	at(lean/3,lift)
	if long_skirt:skirt()
	else:panels()
	if flank and not rear:arm(-1)
	at(lean/2,lift)
	torso()
	if not flank:arm(-1)
	at(lean,lift)
	head()
	at(lean/2,lift)
	if not rear:arm(1)
	else:
		arm(1)
		if hood:pouch(-6,62)
	if not rear:
		at(lean,lift)
		finishing_locks()
	if face==3:im.flip_x()
	# Restrained one-pixel keyline at the silhouette only.
	var bytes:=im.get_data()
	for j in range(129,128*127-1):
		if bytes[4*j+3]==0:continue
		for delta in [-128,-1,1,128]:
			if bytes[(j+delta)*4+3]==0:im.set_pixel((j+delta)%128,(j+delta)/128,ink.i)
	im.resize(256,256,Image.INTERPOLATE_NEAREST)
	return im

func cloak()->void:
	var drift:=sway-(11 if walk else 0)
	var length:int={"scavenger":87,"thief":80,"sheriff":102,"judge":112,"pacifist":76,"patient":96,"swindler":107,"plague":112,"smuggler":108}[role]
	var hem:=-28+drift if flank else -28+sway
	var end:=13 if flank else 24
	if role not in ["patient","pacifist"]:
		p("i",[-12,37,7,40,14,56,end,length-6,8,length-11,-4,length,-12,length-7,hem-5,length+1,hem,length-7,hem-7,length-6,-19,58])
		p("0",[-11,38,4,40,11,55,end-2,length-8,6,length-13,-8,length-5,hem+3,length-1,hem+7,length-11,hem-4,length-8,-18,58])
		p("1",[-10,40,-19,61,hem+1,length-10,hem+11,length-17,hem+6,length-6,-15,length-16,-11,54])
		l("2",-17,55,hem+5,length-13,2)
		if role in ["sheriff","judge","swindler","smuggler"]:
			l("g",-17,54,hem+1,length-9)
			l("g",hem+1,length-9,hem+10,length-14)
			l("y",hem+8,length-14,hem+12,length-17)
			if role=="sheriff":p("V",[-10,48,-19,71,hem+9,95,-9,88])
	if role in ["thief","scavenger","pacifist","judge","patient"]:
		var tip:=-35+drift
		var h:=53+wind
		var ribbon:="2" if role!="judge" else "R"
		if role=="patient":ribbon="r"
		p("0" if role!="patient" else "B",[-6,37,-15,38,tip+13,h-9,tip,h-10,tip+4,h-5,tip-3,h-4,tip+12,h-1,-10,48,0,42])
		p(ribbon,[-8,38,-15,39,tip+12,h-7,tip+1,h-9,tip+7,h-6,tip+4,h-5,tip+14,h-4,-12,43])
		l("3" if role!="patient" else "R",tip+9,h-6,tip+18,h-6)
		if role=="thief":
			l("R",tip+1,h-6,tip-4,h-5,2)
			for j in 4:l("2",tip-4,h-6,tip-7+j,h+j-1)
	if role in ["judge","patient","sheriff","pacifist","swindler","smuggler","plague"]:
		var back:=-14+(drift/2 if flank else sway)
		var fall:int={"judge":78,"patient":85,"sheriff":69,"pacifist":39,"swindler":58,"smuggler":53,"plague":48}[role]
		for i in 5:
			var dx:=back+i*4
			var dy:=fall+int(6*sin(i*2.9))
			var bend:=dx-10+i%3*4
			p("f",[-11+i*3,16,-14+i*3,31,bend,dy-14,bend-5,dy-6,dx-1,dy-9,dx-7,dy,dx+5,dy-6,i*3-1,28])
			l("j",-10+i*3,26,bend+2,dy-12,3)
			l("k",bend+3,dy-14,bend,dy-9,2)
			l("j",bend,dy-9,dx-1,dy-11)
			d("K",bend+1,dy-13,2)

func leg(side:int)->void:
	var frame:=posmod(phase+(4 if side<0 else 0),8)
	var dx:=side*(4 if flank else 6)
	var boot:=side*(8 if flank else 9)
	var y:=126
	var bend:=side*7
	if walk:
		if flank:
			boot=STEP[frame]*3
			bend=boot/2+KNEE[frame]*3+1
		else:
			boot=side*(8+absi(swing)/3)
			bend=side*8
		y-=KNEE[frame]*3
	elif action:
		boot=side*[0,11,18,12,9,12][action]
		bend=boot/2+lean
	elif role in ["thief","scavenger","sheriff","plague"]:
		boot+=side*3
		bend+=int(flank)*2
	elif role in ["patient","pacifist","judge"]:boot-=side*3
	var knee:int=95-(KNEE[frame]*2 if walk else 0)
	if not action and not walk:
		if role=="thief" and side<0:boot-=4;bend-=1
		elif role=="sheriff" and side<0:boot+=6;bend+=3
		elif role=="swindler" and side>0:boot+=5;bend+=2
		elif role=="judge" and side<0:boot-=3
	var shadow:=side<0 and flank
	var broad:=role=="scavenger"
	var thigh:="v"
	var gleam:="n"
	match role:
		"scavenger":thigh="T";gleam="p"
		"thief":thigh="N";gleam="v"
		"sheriff":thigh="p";gleam="w"
		"swindler":thigh="V";gleam="2"
		"patient":thigh="p";gleam="w"
		"pacifist":thigh="1";gleam="2"
		"plague":thigh="0";gleam="1"
	var width:=14 if broad else (9 if role in ["thief","patient"] else 11)
	l("i",dx,68,bend,knee,width+2)
	l("d" if shadow else thigh,dx,70,bend,knee,width)
	if not shadow:l(gleam,dx+2,72,bend+2,knee-2,2)
	if broad:
		p("T",[dx-7,76,dx+7,74,bend+8,knee-6,bend+4,knee+4,bend-6,knee+3,bend-8,knee-4])
		l("B",bend-6,knee-6,bend+3,knee-2,2)
		l("b",bend-5,knee-1,bend+5,knee-3)
		d("n",bend-5,knee-10,5,4)
		d("p",bend-4,knee-9,2)
	var cuff:int=knee-5 if role in ["thief","sheriff","smuggler","swindler"] else knee+4
	var calf:=9 if role in ["sheriff","plague","smuggler"] else 7
	l("i",bend,knee,boot,y-5,calf+2)
	l("d" if shadow else thigh,bend,knee,boot,y-4,calf)
	if role=="patient":
		l("p",bend,knee,boot,y-4,6)
		l("w",bend+2,knee,boot+2,y-5,2)
		l("r",boot-2,y-9,boot+3,y-6)
		l("r",boot-3,y-5,boot+2,y-10)
	else:
		var leather:="b" if broad else "d"
		l("i",bend,cuff,boot,y-5,calf+2)
		l("d" if shadow else leather,bend,cuff+1,boot,y-5,calf-1)
		if not shadow:l("T" if broad else "v",bend+2,cuff+1,boot+2,y-5,2)
		d("i",bend-5,cuff-2,11,4)
		d("g" if role in ["sheriff","smuggler","swindler"] else "v",bend-4,cuff-1,9)
		if broad or role=="thief":
			for j in 3:
				var k:=roundi(lerpf(float(bend),float(boot),.23+j*.24))
				l("T" if role=="thief" else "p",k-3,cuff+3+j*5,k+3,cuff+1+j*5,2)
				d("g",k+2,cuff+1+j*5)
		if role=="sheriff":
			for j in 3:d("g",bend+2,cuff+3+j*5,2,2)
			d("y",boot+1,y-9,3,2)
	var f:=1 if flank else side
	var toe:=boot+f*(9 if role in ["sheriff","thief","swindler","patient"] else 7)
	var heel:=boot-f*4
	p("i",[heel,y-6,boot+f*3,y-7,toe,y-3,toe+f,y,heel,y+1])
	l("i",heel,y,toe,y)
	l("v" if not broad else "b",heel+f,y-3,toe-f,y-2,3)
	l("n" if role!="patient" else "w",boot+f*2,y-5,toe-f,y-3)
	if role=="sheriff" or role=="swindler":l("g",boot,y-1,toe,y-1)

func skirt()->void:
	var wide:=22 if role in ["plague","judge","smuggler"] else 20
	var hem:int={"judge":110,"pacifist":105,"plague":106,"patient":114,"smuggler":102}[role]
	if flank:wide-=3
	var gust:=sway/2-5 if walk and flank else sway/2
	var pale:=role in ["pacifist","patient","smuggler"]
	p("i",[-10,59,11,61,wide+gust,hem-1,5,hem+2,-8,hem,-wide-1+gust,hem+3,-15,83])
	p("n" if pale else "0",[-9,62,10,63,wide-2+gust,hem-2,0,hem,-wide+gust,hem+1])
	for j in range(-2,3):
		var a:=j*7+gust
		var b:=j*4
		var y:=hem-2+int(cos(float(j)+sway)*2.)
		p("p" if pale else "1",[b-2,65,b+2,64,a+5,y,a-3,y+2])
		p("w" if pale else "2",[b+1,68,a+2,y-9,a+4,y-1,a+1,y])
		l("n" if pale else "0",a-2,y+1,a+4,y)
		if role=="patient":
			l("w",a,y-10,a-4,y+3,2)
			if j%2==0:l("r",a-1,y-9,a+1,y-6)
	if role=="patient":return
	var mid:=6 if flank else 0
	p("0",[-13,60,mid,62,mid-4,83,mid-9,hem-7,-wide+gust-3,hem,-16,87])
	p("1",[-11,61,mid-2,62,mid-10,hem-10,-wide+gust,hem-4,-15,86])
	l("g" if role!="pacifist" else "2",mid-1,67,mid-9,hem-7,2)
	if role=="judge" or role=="smuggler":
		l("g",mid-8,hem-7,-wide+gust-1,hem)
		for i in 3:spark(mid-9-i,77+i*7)
	if role=="plague":
		for i in 5:p("1",[-13+i*6,73,-8+i*6,71,-6+i*6,96,-12+i*6,109+i%2*4])
		l("q",6,83,10,100)
	if role=="pacifist":
		l("2",-12,85,-18,92,2)
		for j in 3:d("3",-14-j*2,85+j*3,2,3)

func panels()->void:
	var k:=sway/2
	if role=="scavenger":
		p("B",[-12,60,10,61,14,75,6,78,-2,76,-10,82,-15,76])
		p("b",[-10,62,10,63,12,72,1,73,-10,79])
		l("p",4,72,9,70)
	elif role=="thief":
		p("i",[-10,62,9,61,14,75,3,72,-5,78,-13,83])
		p("0",[-10,62,8,62,11,72,6,70,-8,76,-14,84])
		p("2",[-9,64,7,62,10,67,-11,70])
		p("1",[-9,66,-13,68,-21+k,93,-14+k,87,-12,92,-7,73])
		l("g",-11,71,-16+k,87)
	elif role=="sheriff":
		p("0",[-12,60,11,60,16,81,4,76,0,70,-13,83,-17,88])
		l("g",1,68,14,79,2)
		l("g",0,69,-14,84,2)
		l("2",-10,66,-15,79)
	else:
		p("1",[-12,63,12,63,16,87,4,74,0,69,-10,91,-17,96])
		l("g",0,69,-15,94)
		l("g",0,70,15,86)
		for j in 3:d("y",-9-j,72+j*4,2,2)


func torso()->void:
	var mid:=5 if flank else 0
	var width:=12 if flank else 15
	var coat:="p" if role in ["pacifist","patient"] else "0"
	var fold:="w" if role in ["pacifist","patient"] else "1"
	var accent:="g" if role in ["sheriff","judge","swindler","smuggler"] else "2"
	p("i",[-width,42,-6,36,7,36,width,42,10,57,12,65,-12,65,-10,55])
	p(coat,[-width+1,43,-5,36,7,37,width-1,43,9,55,11,64,-11,64,-9,57])
	p(fold,[-7,40,6,38,width-2,43,7,58,9,61,0,62,-5,55,-3,49])
	if role in ["sheriff","judge","swindler"]:
		for j in 4:
			l("g",-13+j,63+j*2,-7+j,69+j)
	if rear:
		p("1",[-14,40,0,37,14,41,6,49,0,54,-8,50])
		l(accent,-12,44,0,53)
		l(accent,0,53,12,44)
		if role!="patient":spark(0,48)
		return
	d("t",mid-5,31,9,10)
	p("p",[mid-7,38,mid+6,38,mid+1,54])
	p("w",[mid-6,38,mid+4,38,mid,48])
	if role in ["scavenger","thief","pacifist"]:
		p("0",[-16,39,-6,35,13,36,10,45,-6,50,-15,47])
		p("1",[-14,39,-3,37,13,37,7,43,-6,47])
		l("2",-11,40,0,43,2)
		l("3",0,43,10,38)
		l("2",-4,46,6,43)
		if role=="pacifist":
			for i in 10:
				var x:=mid-9+i*2
				var y:=46+int(9*sin(PI*i/10.))
				o("B",x,y,1,2)
				d("g",x,y-1)
			spark(mid,56)
		else:
			l("i",-10,46,11,60,5)
			l("b",-10,46,11,60,3)
			l("g",-9,45,8,56)
			if role=="thief":
				o("y",-5,48,3,3)
				o("0",-4,47,2,2)
			else:
				for j in 2:
					o("g",-3+j*4,50+j*2,2,2)
					d("B",-4+j*4,50+j*2,2)
					d("y",-4+j*4,52+j*2,2,5)
	elif role=="patient":
		l("n",-9,39,3,49,2)
		d("w",-9,49,17,10)
		for i in 3:l("n",-9,51+4*i,7,56+3*i)
		l("r",-8,42,7,63)
	elif role=="plague":
		for k in range(-2,3):
			p("i",[k*5-4,40,k*5+3,39,k*5-4,56+absi(k)])
			p("2",[k*5-4,41,k*5+1,40,k*5-4,52+absi(k)])
			l("3",k*5-2,43,k*5-4,50)
		l("g",-10,52,9,61,2)
		for k in 3:d("q",k*4,56+k*2,2,3)
	else:
		p("0",[-width,42,-7,36,mid,54,-9,49])
		p("1",[-width,40,-6,37,mid-2,50,-10,45])
		l("g",-8,37,mid-1,52)
		p("w",[mid-3,40,mid+4,40,mid+2,45,mid+4,48,mid-3,47,mid,43])
		spark(mid,41)
		d("r",mid,41)
		for row in range(3):
			d("g",mid-4,52+row*4,2,2)
			d("y",mid-4,52+row*4)
			d("g",mid+3,52+row*4,2,2)
	if role!="patient":
		d("i",-11,61,23,6)
		d("B",-11,62,23,4)
		d("b",-10,62,21)
		d("g",mid-3,62,6,4)
		d("d",mid-2,63,4,2)
		d("y",mid-3,62,3)
	if role in ["scavenger","thief"]:pouch(-11,62)

func pouch(x:int,y:int)->void:
	d("i",x-5,y,12,12)
	d("B",x-4,y+1,10,10)
	d("b",x-4,y+1,10,5)
	d("g",x-4,y+1,9)
	d("g",x-1,y+4,3,4)
	d("y",x-1,y+4,2)

func arm(s:int)->void:
	var near:=s>0
	var reach:=s*16
	var h:=72
	var x:=s*12 if not flank else (-5 if near else 8)
	var coat:="1" if near or not flank else "0"
	var seam:="2" if near or not flank else "1"
	var hand:="u" if role in ["pacifist","patient","judge","scavenger"] else "v"
	if walk:
		if flank:reach=x-s*swing*3+3
		h-=absi(swing)*(1 if flank else int(swing*s<0))
	if not walk and not rear:
		if near:
			match role:
				"scavenger":reach=11;h=52-int(peak)*7
				"sheriff":reach=10;h=46-int(peak)*3
				"thief":reach=13;h=43-int(ready_pose)*7
				"pacifist":reach=22;h=47-int(peak)*4
				"swindler":reach=15;h=52-int(peak)*6
				"judge":reach=10;h=59
				"patient":reach=17;h=37-int(peak)*3
				"plague":reach=22;h=47+wind
				"smuggler":reach=19;h=48
		elif role in ["sheriff","swindler","smuggler"]:reach=-10;h=61
		elif role in ["judge","patient"]:reach=0;h=62
	if action:
		reach=[0,-20,34,4,18,22][action] if near else [0,17,-18,15,19,-13][action]
		h=[0,40,45,46,39,60][action] if near else [0,54,68,63,49,68][action]
	var elbow:=Vector2i((x+reach)/2+(s*5 if not flank else -3),maxi(56,(h+44)/2+6))
	if action==2 and near:elbow=Vector2i(13,47)
	var sleeve:=12 if long_skirt else 9
	l("i",x,44,elbow.x,elbow.y,sleeve+2)
	l("i",elbow.x,elbow.y,reach,h,9)
	l(coat,x,44,elbow.x,elbow.y,sleeve)
	l(seam,x-2,43,elbow.x-3,elbow.y-2,2)
	l("0",elbow.x-4,elbow.y-3,elbow.x+3,elbow.y-5,2)
	l("0",elbow.x,elbow.y,reach,h,7)
	l(coat,elbow.x-1,elbow.y,reach-1,h,4)
	if role in ["sheriff","smuggler"]:
		d("b",x-5,41,12,4)
		d("y",x-5,41,11,2)
		for j in 5:
			d("g",x-4+j*2,44,1,5+j%2*2)
			d("y",x-4+j*2,45,1,2)
	if role in ["pacifist","patient","judge"]:
		p("p" if role!="judge" else "0",[elbow.x-6,elbow.y-3,elbow.x+6,elbow.y-4,reach+5,h+4,elbow.x-4,elbow.y+10])
		l("w" if role!="judge" else "2",elbow.x-4,elbow.y+6,reach,h+1,2)
	if role=="plague":
		for j in 4:
			p("0",[x-7+j*3,40,x-2+j*3,41,x-12+j*3,59-j])
			l("2",x-5+j*3,43,x-10+j*3,54-j)
	if role=="scavenger":
		for j in 4:
			var b:=Vector2i(Vector2(elbow).lerp(Vector2(reach,h),float(j)/4.))
			l("p",b.x-3,b.y+1,b.x+2,b.y-2)
	p("i",[reach-4,h-2,reach-2,h-4,reach+3,h-3,reach+4,h+1,reach+1,h+5,reach-3,h+3])
	p(hand,[reach-3,h-1,reach-2,h-3,reach+2,h-2,reach+3,h+1,reach+1,h+4,reach-2,h+2])
	l("p" if hand=="u" else "n",reach-2,h-2,reach+1,h-1)
	if role in ["thief","patient","judge","smuggler"]:
		for j in 3:l("p" if role!="thief" else "b",x-2+j*2,46,x+j*2-4,48)
	if role=="patient":
		l("r",elbow.x-3,elbow.y-3,elbow.x+2,elbow.y-4)
		l("V",elbow.x,elbow.y,elbow.x-3+wind,elbow.y+12)
	if not walk and not rear and near and (not action or action==4):prop(reach,h)
	elif near and action==2:
		if role in ["swindler","thief","sheriff"]:card(reach+2,h-4,1)
		elif role in ["patient","plague","judge"]:spark(reach+3,h-2)

func card(x:int,y:int,tilt:int)->void:
	p("b",[x-4,y+1,x-4+tilt,y-11,x+4+tilt,y-10,x+4,y+1])
	p("w",[x-3,y,x-3+tilt,y-10,x+3+tilt,y-9,x+3,y])
	p("r",[x+tilt,y-8,x+2+tilt,y-5,x+tilt,y-2,x-2+tilt,y-5])

func prop(x:int,y:int)->void:
	match role:
		"thief":
			p("b",[x-7,y-7,x+2,y-9,x+5,y-4,x-5,y-1])
			l("p",x-6,y-4,x+1,y-7,4)
			d("y",x-3,y-6,2)
		"sheriff":
			for k in 6:l("y",x,y,x+roundi(6*cos(k*PI/3.)),y+roundi(6*sin(k*PI/3.)),2)
			o("g",x,y,4,4)
			o("b",x,y,2,2)
			d("Y",x-2,y-2,2)
		"scavenger":
			p("i",[x-6,y-2,x-5,y-9,x+1,y-11,x+6,y-7,x+5,y-1,x,y+1])
			p("n",[x-5,y-3,x-4,y-8,x+1,y-10,x+5,y-7,x+2,y-1])
			l("p",x-4,y-7,x+1,y-9,2)
			d("u",x-3,y-1,6,2)
		"pacifist":
			l("b",x-2,y,x+7,y-2,2)
			o("B",x+2,y-6,6,4)
			o("b",x+2,y-7,5,3)
			o("T",x-2,y-10,4,4)
			d("w",x-4,y-11,2)
			l("g",x-5,y-9,x-8,y-9,2)
			l("b",x+4,y-5,x+11,y-9+wind,3)
			l("p",x,y-7,x+5,y-8)
		"judge":
			d("i",x-12,y-17,20,23)
			d("g",x-11,y-16,18,21)
			d("B",x-10,y-15,16,19)
			d("b",x-9,y-14,14,17)
			l("g",x-3,y-13,x-3,y-4)
			d("y",x-8,y-11,11)
			for s in [-1,1]:
				var f:int=x-3+4*s
				l("g",f,y-10,f-2,y-7)
				l("g",f,y-10,f+2,y-7)
				d("y",f-2,y-7,5)
			d("p",x-9,y+2,13)
			d("u",x+3,y-4,4,5)
		"patient":
			l("R",x,y+2,x-1+wind,y+9)
			x+=wind
			p("b",[x-2,y+7,x+2,y+7,x+3,y+13,x+6,y+16,x-6,y+16,x-3,y+13])
			d("g",x-2,y+9,3,6)
			d("y",x-2,y+9,1,4)
			d("y",x-5,y+15,9)
			d("B",x,y+16,2,2)
			l("r",x+2,y-1,x+6,y+16)
		"swindler","smuggler":
			for i in range(-1,2):card(x+i*4,y-1+absi(i)*2,i*3)
			d("v",x-4,y-2,8,4)
		"plague":
			l("g",x,y,x+wind,y+8)
			x+=wind
			o("i",x,y+15,7,9)
			o("g",x,y+15,6,8)
			o("G",x,y+15,5,7)
			o("m",x,y+15,4,6)
			o("q",x,y+16,3,4)
			l("Q",x-2,y+16,x+2,y+13,2)
			d("y",x-3,y+7,6,2)
			d("g",x-4,y+22,9,2)


func head()->void:
	var capped:=role in ["sheriff","smuggler","swindler","plague"]
	if hood:
		if flank:p("0",[-19,42,-18,22,-14,10,-4,6,7,8,12,15,6,22,-5,35,-4,40])
		else:p("0",[-20,41,-18,23,-14,10,-4,6,7,8,15,14,18,27,15,43,7,38,-5,43])
	if role=="plague":
		if not rear:beak()
		else:p("0",[-15,14,14,13,15,34,3,41,-13,37])
		hat()
		return
	if rear:
		back_hair()
		if capped:hat()
		return
	if flank:profile()
	else:front()
	if hood:rim()
	elif capped:hat()
	elif role=="pacifist":
		o("f",-13,16,6,7)
		o("j",-13,15,5,6)
		l("k",-16,16,-11,11,2)
		l("1",-15,10,-9,18,2)
		l("2",-16,11,-9,16)
		l("1",-14,15,-21,37+wind,2)
	elif role=="judge":
		p("0",[-11,23,-22,19,-18,27,-22,35,-11,28])
		l("R",-12,23,-20,22,2)
		l("1",-14,25,-20,43+wind,2)
	elif role=="patient":
		l("r",-8,13,-16,20)
		l("R",-12,18,-16,32)
		l("V",-13,29,-20,53+wind)

func back_hair()->void:
	if hood:
		p("0",[-20,37,-18,19,-13,11,-3,6,9,9,17,19,20,40,5,36,-4,43])
		p("1",[-18,32,-15,17,-11,11,0,8,8,10,14,17,17,33,10,30,-2,38,-10,30])
		l("2",-15,16,-5,10,3)
		l("0",-15,23,-6,31)
		l("2",5,31,12,24)
		if role=="scavenger":
			p("b",[-13,15,-5,12,-2,19,-10,23])
			l("p",-11,15,-9,20)
		else:
			l("g",0,9,-3,25)
			l("R",-3,24,-11,40+wind,3)
			d("g",-12,39+wind,4,3)
		return
	p("f",[-14,29,-13,17,-8,11,-1,8,8,10,14,18,13,35,0,44,-14,35])
	for j in range(-2,3):
		var a:=j*5
		p("j",[a-2,14,a+3,13,a+5,26,a,37,a-4,26])
		l("k",a-1,16,a+2,24,2)
		l("f",a+2,26,a,34)
		d("K",a,19,3)
	if role=="pacifist":
		o("j",1,19,7,7)
		l("k",-4,15,5,21,2)
		l("1",-5,25,6,24,3)
		l("2",-3,26,4,48+wind,2)
	else:
		for j in range(-2,3):
			var a:=j*6
			var tip:=a+sway
			var low:=52+roundi(sin(j*4.)*6.)
			if role in ["judge","patient","sheriff"]:low+=12
			l("j",a,28,tip+2,low-8,5)
			l("k",a+2,31,tip,low-5,2)
			l("j",tip,low-6,tip-4,low)
		if role=="judge":l("1",-10,32,10,31,3)

func finishing_locks()->void:
	# A second row of curls falls in front of the shoulder. The rear strands
	# trail instead, leaving the jaw and the profession's prop unobscured.
	match role:
		"sheriff","judge","patient":
			var length:=5 if role=="judge" else 4
			for i in length:
				var a:=-12-i
				var b:=-14-i*2+sway*i/3
				var y:=28+i*5
				l("f",a,y,b-5,y+5,3)
				l("j",a,y,b-5,y+4,2)
				l("k",b-5,y+4,b-6,y+7,2)
				l("j",b-6,y+7,b-3,y+9)
				d("K",b-4,y+3,2)
			if not flank:
				l("j",12,26,10,32,2)
				l("k",10,31,14,37)
				l("j",14,37,12,42)
			if role=="patient":
				l("k",-8,18,-4,28)
				l("j",-4,28,-8,38)
				l("j",-9,31,-16,48)
				l("k",6,24,3,34)
			if role=="judge":
				l("j",-4,13,-10,21,2)
				l("K",-10,21,-8,26)
				l("k",-8,26,-11,32)
		"thief":
			l("f",-9,23,-7,32,2)
			l("j",-7,32,-10,37)
			l("g",-12,19,-7,14)
			l("g",-7,14,-1,12)
		"scavenger":
			l("k",-8,17,-7,21,2)
			l("K",0,15,-2,19)
			l("j",-8,26,-10,32,2)
			d("k",-11,31,3)
		"swindler":
			for i in 5:
				var a:=-16-i+wind*i/5
				o("f",a,31+i*4,3,3)
				l("j",a-2,29+i*4,a+2,32+i*4,3)
				d("k",a-2,29+i*4,2)
			d("y",-21+wind,50,4,2)
		"pacifist":
			l("k",-6,14,-11,18,2)
			l("K",-10,19,-9,23)
			l("j",-9,23,-12,30)
		"plague":
			l("g",-5,14,8,12)
			d("y",5,11,3)
			l("v",-10,27,-13,34,2)
			l("n",-12,27,-16,31)

func profile()->void:
	# Forehead steps into a short bridge. Keep mouth and jaw off the contour.
	p("f",[-13,29,-14,20,-11,14,-4,10,4,11,10,16,10,24,6,31,-2,38,-11,36,-9,32])
	p("t",[-5,20,8,16,10,22,10,26,12,29,10,30,9,35,6,37,-1,35,-6,30])
	p("u",[-3,19,9,19,10,25,9,26,11,29,9,31,9,35,6,36,0,33,-2,28])
	p("U",[1,20,8,20,9,24,8,27,10,29,8,30,9,33,6,35,1,32])
	d("U",9,28,2)
	d("s",7,31,2)
	if role in ["thief","swindler"]:d("s",6,30)
	d("u",5,32,3)
	o("s",-2,28,2,3)
	d("u",-3,26,3,4)
	d("t",-2,27,2)
	if role in ["smuggler","sheriff","swindler"]:d("y",-2,31,1,3)
	eye(6,1)
	hair()
	if role=="swindler":
		l("g",-1,19,10,20,2)
		l("w",0,20,5,30,2)
		l("y",5,30,10,26)
		d("r",8,24,2,2)
	if role=="pacifist":
		d("b",2,23,8)
		d("g",2,24,1,4)
		d("b",3,28,6)
		l("b",-3,24,2,25)
		d("Y",3,24,2)
	if role=="patient":d("c",5,27,1,3)

func front()->void:
	var wide:=11 if role in ["scavenger","judge","pacifist"] else 10
	p("f",[-14,20,-10,14,-3,10,6,11,13,18,13,31,4,37,-5,37,-13,31])
	p("t",[-wide,18,wide,18,wide,28,8,33,1,38,-2,38,-9,32,-wide,27])
	p("u",[-wide+1,20,wide,19,wide-1,29,6,34,0,37,-6,33,-wide+1,28])
	p("U",[-6,20,9,19,9,29,6,33,1,36,-3,34,-7,28])
	d("t",0,28,1,2)
	d("u",-1,30,2)
	d("s",-2,32,4)
	if role in ["swindler","thief","smuggler"]:d("s",2,31,2)
	if role=="judge":
		d("s",-2,31,5)
		l("t",-8,28,-5,30)
		d("t",4,31,1,2)
	elif role=="thief":
		d("r",-2,31,6,2)
		d("w",-1,31,4)
	elif role=="pacifist":
		l("s",-3,31,0,33)
		l("s",0,33,4,31)
	elif role=="scavenger":
		l("s",-8,27,-7,31)
		l("p",5,29,8,28,2)
	elif role=="smuggler":
		d("f",6,28)
	for s in [-1,1]:
		eye(5*s,s)
		if role=="pacifist":
			d("b",s*5-4,22,9)
			d("b",s*5-3,28,7)
			d("g",s*9,23,1,5)
			d("b",s,23,1,5)
			d("Y",s*5-2,23,2)
		if role in ["smuggler","sheriff","swindler"]:d("y",s*10,30,1,4)
	hair()

func eye(x:int,s:int)->void:
	var y:=24
	if role=="judge":y=23
	if role=="patient":y=25
	if role=="swindler" and s==1 and not flank:
		p("g",[0,20,11,18,9,26,5,31,1,26])
		p("w",[1,20,9,19,8,25,5,29,2,25])
		l("g",2,21,6,26)
		d("r",5,22,2,5)
		d("Y",5,22)
		return
	var inner:=x-s*3
	var outer:=x+s*3
	var angle:=1 if role!="patient" else -1
	l("f",inner,y-2,outer,y-2-angle*2,1 if role in ["thief","patient"] else 2)
	if wink or (role=="pacifist" and peak):
		l("i",inner+1*s,y+2,outer,y+1)
		return
	d("w",x-2,y,5,3)
	d("L",x-1,y,3,3)
	d("M",x-1,y+2,3)
	d("H",x,y+2)
	l("i",inner,y+1,outer,y-angle,1)
	d("i",x-2,y,5)
	d("i",outer,y-angle,1,2)
	d("X",x-1,y+1)
	if role=="patient":
		d("n",x-2,y+3,4)
		d("M",x-1,y+3,2)
	elif role=="judge":d("s",x-2,y+3,4)
	elif role=="sheriff":d("s",outer,y+2)
	elif role=="thief":d("r",x-1,y+2,2)
	elif role=="scavenger":d("t",x-2,y+3,3)

func hair()->void:
	p("f",[-14,26,-14,16,-9,11,-3,9,5,9,10,13,13,20,10,24,8,19,3,21,2,18,-4,21,-7,18,-10,26])
	p("j",[-13,21,-12,15,-5,10,4,10,10,14,12,19,7,17,4,20,2,16,-2,20,-5,16,-10,23])
	var locks:Array
	match role:
		"scavenger":locks=[[-9,-13,25],[-5,-8,23],[-4,-6,20],[0,-3,24],[2,3,21],[5,8,23],[7,13,20]]
		"judge":locks=[[-1,-12,25],[-1,-8,19],[2,-2,23],[4,7,20],[6,12,25]]
		"pacifist":locks=[[-5,-10,23],[-1,-5,20],[1,1,23],[5,7,19],[8,10,24]]
		"thief":locks=[[-9,-11,26],[-6,-9,21],[-3,0,26],[-1,3,21],[2,6,23],[6,11,23]]
		"patient":locks=[[-8,-12,28],[-3,-8,22],[2,-2,26],[4,2,30],[5,8,22],[9,11,31]]
		"swindler":locks=[[-8,-11,23],[-2,-7,20],[3,-1,25],[4,3,20],[7,10,24]]
		_:locks=[[-8,-11,27],[-4,-8,20],[1,-4,23],[3,0,19],[5,7,21],[7,11,25]]
	if flank:
		locks=[[-8,-12,25],[-6,-7,24],[-2,-3,26],[0,1,27],[3,4,21],[6,10,22],[8,13,19]]
		if role=="scavenger":locks=[[-6,-12,24],[-5,-7,22],[-4,-8,27],[-2,2,25],[1,5,23],[4,9,20],[6,13,22]]
		if role=="judge":locks=[[-7,-13,23],[-5,-6,22],[-3,1,25],[3,6,19],[7,12,21]]
		if role=="patient":locks=[[-7,-12,26],[-4,-5,25],[1,1,29],[2,4,25],[6,8,22],[7,12,26]]
	for tuft in locks:
		var a:int=tuft[0]
		var b:int=tuft[1]
		var h:int=tuft[2]
		p("f",[a-4,14,a+3,13,b+2,h-3,b,h+1,b-2,h-3])
		p("j",[a-3,14,a+2,13,b+1,h-3,b,h,b-1,h-2])
		l("k",a-1,14,b,h-3,2)
		d("K",a-1,15,2)
	for side in [-1,1]:
		if flank and side==1:continue
		var point:int=11*side
		var length:=36 if role not in ["scavenger","thief","pacifist"] else 31
		p("f",[9*side,18,14*side,17,15*side,27,point,length,point-2*side,25])
		l("j",side*10,19,side*13,26,3)
		l("k",side*13,25,side*11,length-2,2)
		d("K",side*12-1,23,2)
	if role in ["swindler","smuggler"]:
		for j in 7:
			var x:=-13-j+((j+1)%2)*3+wind*j/6
			o("f",x,29+j*4,4,4)
			o("j",x,28+j*4,3,3)
			l("k",x-2,27+j*4,x+1,30+j*4)
		d("g",-21+wind,55,6,3)
	if role=="scavenger":
		p("k",[-10,24,-8,30,-14,34,-12,30,-16,32,-12,26])
	if role=="judge" or role=="sheriff":
		for j in 3:
			l("j",-12-j,26+j*2,-9-j,30+j*2,2)
			l("k",-9-j,30+j*2,-12-j,34+j*2)
	if role=="patient" and not flank:
		p("f",[4,15,10,16,7,26,4,30,5,24,1,27])
		l("k",7,16,5,26,2)
		l("j",3,19,2,31)

func rim()->void:
	var point:=13 if flank else 15
	p("0",[-21,41,-18,24,-17,16,-11,10,-2,6,6,8,point,13,point+2,21,8,16,0,14,-7,16,-13,23,-13,32,-8,39])
	p("1",[-19,39,-17,22,-14,15,-6,10,0,7,9,11,point,16,5,13,-3,13,-10,17,-14,26,-13,34])
	p("2",[-17,25,-14,15,-6,10,1,8,8,11,-1,10,-10,15])
	l("3",-11,14,-6,11,2)
	if not flank:
		p("0",[9,14,15,17,18,36,12,40,14,28])
		l("2",13,17,16,30,2)
	if role=="thief":
		l("g",-14,23,-11,16)
		l("g",-11,16,-3,12)
		for i in 4:
			var x:=-13+i*3
			var y:=20-i*2
			d("y",x,y-2,2,2)
			d("g",x-2,y-1,2)
		l("2",-15,19,-25,32,3)
		d("g",-26,31,4,2)
		l("R",-25,34,-29,41+wind,3)
	else:
		p("b",[-17,19,-11,14,-8,20,-13,25])
		p("p",[-16,19,-12,16,-9,20,-13,24])
		for i in 3:l("b",-15+i*2,17+i*2,-17+i*2,19+i*2)
		l("T",-17,30,-14,32)
		d("g",-18,31,2,3)

func hat()->void:
	if role=="plague":
		p("i",[-14,20,-11,7,7,5,12,9,13,19])
		p("0",[-11,17,-10,8,6,6,10,9,11,17])
		l("v",-9,9,0,7,2)
		l("b",-12,15,12,13,3)
		d("g",2,12,7,5)
		d("B",3,13,5,3)
		l("i",-25,21,23,16,5)
		l("1",-25,20,22,15,2)
		l("2",-20,19,-11,18)
		return
	var fraud:=role=="swindler"
	if fraud:
		p("i",[-13,17,-18,8,-13,4,11,5,11,14])
		p("1",[-13,16,-16,8,-12,5,10,6,10,14])
		l("2",-13,7,7,6,2)
		l("0",-14,13,10,10,4)
	else:
		p("i",[-16,17,-15,11,-8,7,10,6,16,10,16,15,5,19])
		p("1",[-15,16,-14,11,-8,8,9,7,15,10,14,14,6,17])
		p("0",[-12,14,8,9,14,10,14,14,-11,17])
		l("2",-13,11,-6,8,2)
		d("3",-10,9,4)
	var end:=19 if flank else 15
	p("i",[-17,17,10,13,end,15,end-2,18,-10,21,-18,20])
	l("g",-16,17,13,13)
	l("y",-11,17,8,14)
	l("n",-9,20,end-1,16)
	if role=="smuggler":
		d("g",-2,10,10,3)
		p("p",[-12,14,-21,8,-20,15,-15,16,-19,21,-11,18,-7,20,-7,13])
		l("b",-11,15,-10,27)
		d("y",-11,24,3,4)
		return
	var feather:="k" if fraud else "p"
	var plume:="2" if fraud else "w"
	p(feather,[-7,15,-14,8,-19,4,-26,6,-32,12,-33,20,-29,16,-29,19,-24,13,-24,16,-20,11,-15,13])
	p(plume,[-9,13,-15,8,-21,5,-26,7,-31,13,-28,12,-22,8,-18,9])
	l("w",-24,6,-19,5,2)
	l("b",-22,8,-9,15)
	spark(-9,15)
	if fraud:
		for i in 4:l("g",-9,15,-9+int(cos(i*1.57)*6),15+int(sin(i*1.57)*6))
		o("0",-10,15,2,2)
		d("y",-10,15)
	else:
		o("g",6,12,4,4)
		spark(6,12)

func beak()->void:
	p("i",[-14,14,13,15,14,28,7,37,-5,39,-14,34])
	var oculars:=[5] if flank else [-7,7]
	for x in oculars:
		o("b",x,24,6,6)
		o("y",x,24,5,5)
		o("G",x,24,4,4)
		o("m",x,25,3,3)
		d("q",x-2,23,2,3)
		d("Q",x-1,22,2)
	var mid:=6 if flank else 0
	var tip:=23 if flank else 2
	p("i",[mid-5,29,mid,24,tip-2,31,tip+1,42,tip-6,37,mid-4,35])
	p("n",[mid-4,29,mid,26,tip-3,31,tip,40,tip-5,36,mid-3,34])
	p("v",[mid-2,29,tip-3,33,tip,40,tip-6,36,mid-3,34])
	l("p",mid,27,tip-3,32)
	for i in 3:d("i",mid+i*(3 if flank else 1)-2,30+i,1,2)
	l("g",-10,26,-10,37)
	spark(-10,36)

