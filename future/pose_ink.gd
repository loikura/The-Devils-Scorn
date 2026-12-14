extends RefCounted
## A hand-built model sheet at 85 px. Face, held object and armature have
## independent poses. The ground row is shared by every view and profession.
const COLOURS={
	"i":"191322","d":"2b1e30","v":"49364a","n":"675063","z":"95757e","a":"c7a6a0","p":"e6cfc0","w":"fff1db",
	"L":"543044","l":"764139","b":"a3674b","g":"d99a55","y":"ffce75","Y":"fff5ad",
	"r":"701c36","f":"bc3741","F":"f87752","s":"b26563","t":"ec9d7b","u":"ffd0a0","U":"ffe3bc",
	"G":"204340","m":"34796b","q":"80d098","Q":"e2ffac","c":"afdfe0","o":"784264","O":"ce78ac"
}
const RAMP_KEYS=["0","1","2","3","h","j","k","K"]
# Forward / upward thumb displacement, shoulder lift, head turn, cloth lag, lids.
const IDLE=[
	[0,0,0,0,0,0],[0,-1,-1,0,1,0],[1,-1,-1,0,1,0],[1,0,0,0,0,0],
	[-1,1,1,-1,-1,1],[1,-1,0,0,-2,0],[2,-3,-1,1,-1,0],[3,-4,-1,2,1,0],
	[2,-4,-1,2,2,0],[2,-3,0,1,2,1],[1,-1,0,0,1,0],[0,0,0,0,1,0]
]
# Left and right relative to pelvis. One planted boot every frame.
const TRAVEL=[
	[0,-6,0,-3,0],[6,-4,1,-2,0],[11,-9,0,1,3],[6,-10,-1,2,7],
	[0,0,-2,2,6],[-5,7,-1,1,2],[-10,11,0,-1,0],[-9,6,2,-3,0]
]
var img:Image
var ink:Dictionary={}
var who:String
var side:bool
var back:bool
var moving:bool
var tick:int
var dx:int
var dy:int
var lift:int
var sway:int
var tail:int
var shut:bool
var pulse:bool
var rise:bool
var lean:int
var hip:int
var hx:int
var hy:int
var x0:=0
var y0:=0

func dot(c:String,x:int,y:int,w:=1,h:=1)->void:
	img.fill_rect(Rect2i(42+x0+x,y0+y,w,h),ink[c])

func line(c:String,x:int,y:int,u:int,v:int,w:=1)->void:
	var n:=maxi(1,maxi(absi(x-u),absi(y-v)))
	for j in n+1:
		dot(c,roundi(lerpf(x,u,float(j)/n))-w/2,roundi(lerpf(y,v,float(j)/n))-w/2,w,w)

func oval(c:String,x:int,y:int,w:int,h:int)->void:
	for j in range(-h,h+1):
		var n:=roundi(w*sqrt(1.-pow(j/(h+.26),2.)))
		dot(c,x-n,y+j,n*2+1)

func poly(c:String,pts:Array)->void:
	var lo:int=pts[1]
	var hi:=lo
	for j in range(1,pts.size(),2):
		lo=mini(lo,pts[j])
		hi=maxi(hi,pts[j])
	var edge:=PackedInt32Array()
	for y in range(lo,hi):
		edge.clear()
		for j in range(0,pts.size(),2):
			var a:int=pts[j-1]
			var b:int=pts[j+1]
			if (a>y)==(b>y):continue
			edge.append(roundi(lerpf(pts[j-2],pts[j],(y+.5-a)/(b-a))))
		edge.sort()
		for n in range(0,edge.size()-1,2):
			dot(c,edge[n],y,maxi(1,edge[n+1]-edge[n]))

func star(x:int,y:int,large:=false)->void:
	if large:
		dot("g",x-2,y-1,5,3)
		dot("g",x-1,y-2,3,5)
	dot("y",x,y-2,1,5)
	dot("y",x-2,y,5)
	dot("Y",x,y)

func build(role:String,ramp:Array,view:int,walk:bool,beat:int)->Image:
	img=Image.create(85,85,false,Image.FORMAT_RGBA8)
	for name_ in COLOURS:ink[name_]=Color(COLOURS[name_])
	for j in RAMP_KEYS.size():ink[RAMP_KEYS[j]]=Color(ramp[j])
	who=role
	side=view>=2
	back=view==1
	moving=walk
	tick=beat
	var pose:Array=IDLE[0 if walk else tick]
	dx=pose[0]
	dy=pose[1]
	lift=TRAVEL[tick][2] if walk else pose[2]
	sway=pose[3]
	tail=TRAVEL[tick][3] if walk else pose[4]
	shut=pose[5]==1
	rise=not walk and tick in [5,6,7,8,9]
	pulse=not walk and tick in [7,8]
	hip=0 if walk else {"scavenger":-2,"sheriff":-3,"thief":-2,"pacifist":1,"judge":-1,"patient":-2,"plague":-1,"swindler":-3,"smuggler":-3}[role]
	lean={"scavenger":2,"sheriff":0,"thief":3,"pacifist":0,"judge":0,"patient":2,"plague":1,"swindler":0,"smuggler":1}[role]
	if walk:lean=3 if side else int(TRAVEL[tick][0]/6.)
	elif back:lean= -1
	elif not side:lean-=1
	if who=="thief":lift+=2
	if who=="patient":lift+=1
	hx=lean+(3 if side else 0)+sway
	hy=lift+(1 if who in ["scavenger","patient"] else 0)
	mantle()
	leg(-1)
	leg(1)
	coat()
	if side and moving:arm(-1)
	if not side and not back:arm(-1)
	if back:
		arm(-1)
		arm(1)
		back_cloak()
	x0=hx
	y0=hy
	head()
	x0=0
	y0=0
	if not back:arm(1)
	if view==3:img.flip_x()
	# Orthogonal ink rim at the logical pixel scale, no subpixel sprites.
	var source:=img.duplicate() as Image
	var box:=source.get_used_rect()
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			if source.get_pixel(x,y).a<.5:continue
			for n:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var tx:=x+n.x
				var ty:=y+n.y
				if tx>=0 and tx<85 and ty>=0 and ty<85 and source.get_pixel(tx,ty).a<.5:img.set_pixel(tx,ty,ink.i)
	img.resize(255,255,Image.INTERPOLATE_NEAREST)
	var out:=Image.create(256,256,false,Image.FORMAT_RGBA8)
	out.blit_rect(img,Rect2i(0,0,255,255),Vector2i(0,1))
	return out

func leg(sign_:int)->void:
	var distance:int={"scavenger":9,"sheriff":8,"thief":11,"pacifist":5,"judge":7,"patient":3,"swindler":8,"plague":8,"smuggler":5}[who]
	var ax:=hip+sign_*(2 if side else 4)
	var foot:=hip+distance+1 if sign_>0 else hip-4
	if side and sign_<0:foot-=2
	var knee:=roundi((ax+foot)/2.)+(2 if side else -sign_)
	var toe:=83
	if moving:
		var phase:=posmod(tick+(4 if sign_<0 else 0),8)
		var cycle:Array=TRAVEL[phase]
		foot=int(cycle[0])+2*sign_ if side else sign_*5
		toe-=int(cycle[4])
		knee=roundi((foot+ax)*.5)+(3+int(cycle[4]) if side else sign_)
		if not side:
			var ahead:=int(cycle[0])*(-1 if back else 1)
			toe+=mini(0,roundi(ahead*.28))
			if ahead>0:toe=83
			if sign_==1 and tick in [0,4]:toe=83
	if not moving:
		if who=="thief" and sign_>0:knee+=4
		elif who=="patient":knee+=-sign_*2
		elif who=="swindler" and sign_>0:knee-=3
		elif who=="smuggler" and sign_>0:foot=1
	var front:=sign_>0 or not side
	var bone:="n" if front else "v"
	line("i",ax,50,knee,65,8)
	line("i",knee,65,foot,toe-3,6)
	line("v" if front else "d",ax,51,knee,65,6)
	line(bone,ax,54,knee-1,63,3)
	line("d",knee,65,foot,toe-4,5)
	line("l" if front else "v",knee-1,65,foot-1,toe-5,2)
	dot("v",knee-3,64,7,3)
	dot("b" if front else "n",knee-3,64,6)
	var out:=1 if side or sign_>0 else -1
	var x:=foot-3 if out==1 else foot-6
	dot("d",foot-3,toe-5,6,6)
	dot("i",x,toe-3,10,4)
	dot(bone,x+1,toe-2,8,2)
	dot("z" if front else "n",x+(5 if out>0 else 1),toe-2,3)
	dot("b",foot-2,toe-5,5)
	dot("y" if front else "n",foot+1,toe-5,1,2)
	if who in ["smuggler","sheriff","thief"]:
		dot("g",knee-1,64,2,2)
		dot("y",knee-1,64)
	if who=="patient":
		line("p",knee,67,foot,79,4)
		for j in [69,73,77]:dot("a",foot-2,j,5)

func mantle()->void:
	var end:int={"scavenger":61,"sheriff":72,"thief":52,"pacifist":70,"judge":75,"patient":71,"swindler":69,"plague":73,"smuggler":71}[who]
	var x:=-20+tail-(4 if side else 0)-(5 if moving else 0)
	var y:=end+lift
	var right:=6 if side else 15
	if who=="patient":return
	var wave:=tail*2
	poly("0",[-8,31,6,31,right,y-2,6,y-5,1,y-3,-5,y-9,x+7,y+1,x+5,y-4,x-3,y-1,x+1,y-8,x-1,y-9,-13,44])
	poly("1",[-6,32,-11,52,x+2,y-4,x+1,y-10,x+11,y-24,-10,35])
	poly("2",[-6,32,-12,46,x+2,y-7,x+2,y-12,x+12,y-25,-10,35])
	line("3",-9,37,x+4,y-11)
	if who in ["sheriff","judge","smuggler","swindler"]:
		line("b",x+1,y-8,x+14,y-13)
		line("g",x+1,y-7,x+6,y-9)
		dot("y",x+4,y-5,2,2)
	if who in ["thief","scavenger","pacifist","swindler"]:
		var w:=-31+tail if side or moving else -25+tail
		var e:=38+wave
		poly("0",[-5,31,-13,31,-21,35,w,e-2,w-3,e+4,w+3,e+2,w+6,e+5,-16,40,-8,36])
		poly("1",[-8,32,-15,32,w+6,e,w,e+1,w-3,e+5,w+2,e-5,-17,33])
		poly("2",[-8,32,-15,32,w+4,e-3,w,e,w+8,e-2,-17,35])
		line("3",-12,32,w+7,e-3)
		if who=="thief":
			line("b",w,e,w+5,e-2)
			dot("y",w+1,e)
			poly("1",[-10,34,w+3,48+wave,w+10,49+wave,w+6,53+wave,-18,43])

func back_cloak()->void:
	if who=="patient":return
	var x:=-14+tail
	var h:=54 if who in ["thief","scavenger"] else 66
	poly("1",[-8,31,10,31,14+tail,h-4,5,h,1,h-2,x,h+3,x+3,45])
	poly("2",[-9,32,1,36,x+3,h,x,h-4])
	poly("0",[3,33,9,37,12+tail,h-5,6,h-1])
	line("3",-9,36,x+2,h-6)
	line("g",x+1,h-2,8+tail,h-6)
	if who in ["scavenger","thief","pacifist","smuggler"]:
		line("i",-9,30,9,50,3)
		line("b",-9,30,9,50)
		bag(1,41)
	if who in ["judge","sheriff","swindler"]:
		for s in [-1,1]:line("g",s*8,42,0,50)
		star(0,50,true)

func bag(x:int,y:int)->void:
	dot("i",x-6,y,13,13)
	dot("l",x-5,y+1,11,10)
	dot("b",x-5,y+1,10,5)
	dot("g",x-4,y+1,9)
	line("d",x-4,y+6,x+4,y+6)
	dot("d",x-1,y+4,3,5)
	dot("y",x,y+5,2,2)
	dot("w",x,y+5)
	dot("b",x-4,y+7,2,3)
	dot("a",x+1,y-3,4,3)
	dot("p",x+1,y-3,3)
	dot("g",x-3,y+10,2,4)
	dot("y",x-3,y+13,4)

func coat()->void:
	var h:int={"scavenger":56,"sheriff":64,"thief":54,"pacifist":71,"judge":74,"patient":70,"swindler":64,"plague":72,"smuggler":73}[who]
	var left:=hip-14+tail-(6 if side else 0)
	var right:=(7 if side else 13)+tail
	var pale:=who in ["patient","pacifist"]
	var formal:=who in ["judge","sheriff","swindler","smuggler"]
	var hem:=h+lift
	var w:="p" if pale else ("1" if who in ["judge","plague"] else "v")
	poly("i",[lean-9,31,lean+9,31,hip+7,47,right,hem-1,right-4,hem+2,hip+2,hem,hip-4,hem-2,left-1,hem+2,hip-8,46])
	poly("a" if pale else "0",[lean-8,30,lean+8,30,hip+6,48,right-1,hem-2,right-4,hem,hip+2,hem-3,hip-4,hem-4,left+1,hem,hip-7,46])
	poly(w,[lean-8,32,lean+7,32,hip+4,48,right-4,hem-4,hip+4,hem-6,hip,hem-5,left+4,hem-2,hip-6,46])
	poly("w" if pale else "2",[lean-7,34,hip-2,38,hip-6,50,left+3,hem-3,left+2,hem-7,hip-7,46])
	poly("z" if pale else "d",[hip,46,hip+3,46,hip+4,53,hip,hem-4,hip-4,hem-5])
	if who=="smuggler":
		poly("G",[hip-2,48,hip+4,49,right-1,hem-4,3,hem-4])
		line("m",hip+2,52,right-6,hem-5)
	if pale or who=="smuggler":
		for j in 7:
			var x:=left+3+j*(right-left-4)/7
			var n:=hem-j%3
			poly("a",[x-1,hem-8,x+2,hem-7,x+4,n,x+2,n+2,x,n+1])
			dot("p" if who=="smuggler" else "w",x,n-3,2,4)
			if who=="patient":
				line("z",x+1,n-7,x-1,n-3)
				dot("r",x+2,n-3)
	else:
		line("b",left+2,hem-3,hip-3,hem-7)
		line("g",left+3,hem-3,hip-3,hem-7)
	if who=="patient":
		line("r",lean-6,33,hip+2,43)
		line("f",lean+7,38,hip-5,46)
	else:
		dot("i",hip-8,45,16,6)
		dot("l",hip-8,46,16,3)
		dot("b",hip-8,46,16)
		var bx:=hip+(6 if side else 2)
		dot("g",bx-2,46,4,4)
		dot("y",bx-2,46,3)
		dot("d",bx-1,47,2,2)
	if not back:
		if who in ["scavenger","thief","smuggler","pacifist"]:
			line("d",lean+6,33,hip-8,47,3)
			line("b",lean+6,33,hip-8,47)
			bag(hip-10-(3 if side else 0),44+lift)
		if formal:
			var xx:=lean+(6 if side else 1)
			poly("a",[xx-4,29,xx+3,29,xx+2,34,xx+5,39,xx+1,38,xx,42,xx-5,39,xx-3,36])
			poly("w",[xx-3,29,xx+3,31,xx,33,xx+2,37,xx-3,36,xx-1,34])
			line("g",hip-1,50,left+4,hem-4)
			for j in 3:dot("y",hip+3,52+3*j,2,2)
		if who=="pacifist":
			line("l",lean+5,32,hip,44)
			for j in 6:dot("b",hip+5-j,33+j*2,2,2)
	if who=="patient":return
	y0=lift
	x0=lean
	if who=="plague":
		for j in range(-15,12,4):
			var tip:=48+absi(j)
			poly("1",[j,32,j+6,36,j-6+tail,tip,j-4,tip-8,j-7,tip-5])
			poly("2",[j,34,j+2,36,j-4+tail,tip-5])
			line("3",j+2,35,j-2,42)
	else:
		var lft:=-15+tail
		var rgt:=9 if side else 13
		poly("0",[-9,29,7,28,rgt,35,8,38,5,37,-4,40,lft,38,lft+1,33])
		poly("1",[-10,30,7,29,rgt-1,34,4,33,-4,38,lft,37])
		poly("2",[-9,30,4,31,-6,33,lft+2,36])
		line("3",lft+2,35,-8,31)
		if not back:
			var pin:=5 if side else 1
			if formal:
				poly("p",[pin-4,31,pin+2,29,pin+5,33,pin+1,34,pin+4,39,pin-5,37])
				dot("r",pin-4,32,9,2)
				star(pin,33,true)
				dot("r",pin,33)
			elif who=="thief":
				star(-9,34,true)
			elif who=="scavenger":
				dot("b",-9,33,5,5)
				star(-7,35)
	x0=0
	y0=0

func shoulder_frill(x:int,y:int)->void:
	dot("0",x-5,y-1,11,5)
	for j in 5:
		var l:=5-j%2+(2 if j==1 else 0)
		dot("b",x-4+j*2,y,l/3+1,l)
		dot("g",x-4+j*2,y+1,1,l-1)
	dot("y",x-4,y,8)
	dot("w",x-2,y,2)

func arm(s:int)->void:
	var ox:=lean+(s*9 if not side else (0 if s==1 else 6))
	var oy:=34+lift
	var ex:=ox+4*s
	var ey:=oy+9
	var tx:=ox+4*s
	var ty:=oy+17
	var carry:=s==1
	var sleeve:="p" if who in ["patient","pacifist","thief"] else "1"
	if not moving:
		if carry:
			match who:
				"scavenger":
					ex=11
					ey=43+lift
					tx=11+dx
					ty=34+dy
				"sheriff":
					ex=14
					tx=11+dx
					ty=37+dy
				"thief":
					ex=16
					tx=11+dx
					ty=34+dy
				"swindler","smuggler":
					ex=13
					tx=18+dx
					ty=34+dy
				"judge":
					ex=15
					tx=9+dx
					ty=43+int(dy*.6)
				"patient":
					ex=19
					ey=36+lift
					tx=16+dx
					ty=23+dy
				"plague":
					ex=14
					tx=21+dx
					ty=33+dy
				"pacifist":
					ex=13
					tx=21+dx
					ty=36+dy
			if side:
				ex-=5
				tx+=1
				ey+=1
		else:
			match who:
				"scavenger","sheriff","swindler","smuggler":
					ex-=3
					tx=-9
					ty=46+lift
				"thief":
					ex=-16
					ey=40
					tx=-23+tail
					ty=48+lift
				"patient","pacifist":
					ex=-7
					tx=2+dx
					ty=40+dy
				"judge":
					ex=-11
					tx=-3
					ty=46
				"plague":
					tx=-14+tail
	else:
		var s1:=int(TRAVEL[tick][0])*s
		ex=ox-int(s1*.5) if side else ox+2*s
		tx=ex+5-int(s1*.5) if side else ex-int(s1*.17)
		ty=oy+14-absi(s1)/2-int(s1*.4)
		if carry and who in ["judge","patient","pacifist","plague"]:
			ex=9 if side else 13
			tx=(16 if side else 12)+int(s1*.18)
			ty=39+lift
	if back and not moving:
		ex=ox+5*s
		ey=oy+8
		tx=ex+1
		ty=oy+12
		if carry:tx+=dx
		ty+=dy
	line("i",ox,oy,ex,ey,8)
	line("i",ex,ey,tx,ty,7)
	line("a" if sleeve=="p" else "0",ox,oy,ex,ey,6)
	line(sleeve,ox-1,oy,ex-1,ey-1,4)
	line("w" if sleeve=="p" else "2",ox-2,oy,ex-2,ey-1,2)
	var fore:="l" if who in ["scavenger","thief"] else sleeve
	line(fore,ex,ey,tx,ty,5)
	line("b" if fore=="l" else ("w" if fore=="p" else "2"),ex-1,ey-1,tx-1,ty,2)
	var cx:=roundi(lerpf(ex,tx,.75))
	var cy:=roundi(lerpf(ey,ty,.75))
	dot("d",cx-3,cy-1,7,3)
	dot("p" if fore=="l" else "g",cx-3,cy-1,6,2)
	dot("w",cx-2,cy-1,2)
	if who=="sheriff":shoulder_frill(ox,oy-1)
	if who=="judge":
		dot("b",ox-3,oy,6,5)
		star(ox,oy+2)
		if carry and not back:book(tx-5,ty-5)
	if moving and s==-1 and side:return
	if carry and not back:held(tx,ty)
	var bare:=who in ["patient","judge","pacifist","scavenger"]
	dot("d",tx-2,ty-2,5,5)
	dot("t" if bare else "v",tx-2,ty-2,4,4)
	dot("u" if bare else "n",tx-2,ty-2,4)
	if bare:dot("U",tx-1,ty-2,2)
	if carry and who=="pacifist" and not back:dot("U",tx,ty-3,8)
	if carry and back and who=="scavenger":stone(tx+3,ty-2)

func stone(x:int,y:int)->void:
	oval("d",x,y,5,5)
	oval("n",x,y,4,4)
	oval("z",x-1,y-1,3,3)
	dot("a",x-2,y-3,4)
	dot("v",x,y,1,2)
	dot("n",x-2,y-2)

func book(x:int,y:int)->void:
	x0=x
	y0=y
	poly("i",[-8,-7,5,-10,10,6,-4,9])
	poly("b",[-7,-6,5,-9,9,6,-4,8])
	poly("l",[-6,-5,4,-8,8,5,-3,7])
	line("p",-7,-6,4,-9)
	line("g",-6,-5,-3,7)
	oval("g",1,0,4,4)
	oval("l",1,0,3,3)
	dot("y",1,-2,1,5)
	dot("y",-1,-1,5)
	dot("g",-1,1,5)
	x0=0
	y0=0

func held(x:int,y:int)->void:
	x0=x
	y0=y
	match who:
		"scavenger":
			stone(3,-4)
			dot("t",3,-2,3)
			dot("u",5,-4,2,2)
		"sheriff":
			for n in range(-2,3):
				line("g",2,-5,2+n*2,-9+absi(n),3)
				line("g",2,-5,2+n*2,-1-absi(n),3)
			star(2,-5,true)
			dot("b",2,-5,2,2)
			if rise:star(4,-8)
		"plague":
			var v:=tail
			line("g",0,0,v,4)
			oval("b",v,10,6,8)
			oval("G",v,10,5,7)
			oval("m",v,10,5,6)
			oval("q",v,10,4,5)
			if pulse:oval("Q",v,10,4,5)
			dot("y",v-4,3,9)
			dot("g",v-3,17,7)
			dot("Y",v-2,17,3)
			dot("w",v-4,7,2,3)
			var wing:=2 if pulse else 4
			line("Q",v,12,v-wing,9,2)
			line("Q",v,12,v+wing,9,2)
			dot("m",v,10,1,4)
		"patient":
			var v:=-tail-1
			line("r",0,0,v,11)
			line("f",0,-2,4,4)
			line("r",4,4,-2,13)
			dot("g",v-2,10,5,5)
			dot("l",v,11,3,4)
			dot("b",v-3,14,7,2)
			dot("y",v-3,14,5)
			dot("w",v-2,11,2)
			dot("g",v,16)
		"pacifist":
			if not moving:
				var high:=-3 if tick in [5,6,7] else 0
				y0+=high
				line("b",4,-5,4,-3)
				oval("b",4,-8,5,4)
				oval("l",1,-10,3,3)
				dot("i",0,-11,2,2)
				dot("w",0,-11)
				dot("y",-4,-9,3)
				dot("f",0,-8,4,3)
				dot("F",1,-8,3)
				dot("p",2,-5,4)
				line("l",7,-8,12,-9+tail,2)
				if rise:
					line("b",5,-8,10,-14,3)
					line("g",6,-10,11,-16,2)
					line("p",9,-12,11,-14)
				else:line("g",4,-9,8,-8,2)
		"swindler","thief","smuggler":
			var fan:=who=="swindler"
			var count:=1 if not fan else (4 if rise else 3)
			for j in count:
				var a:=(j*4-4 if fan else 3)
				var b:=-10 if fan else (-13 if who=="smuggler" else -6)
				if who=="smuggler":
					var i:=tail+2
					line("g",0,0,i,7)
					dot("b",i-3,6,7,10)
					dot("g",i-2,7,5,8)
					dot("l",i-1,8,3,6)
					dot("i",i,10,1,3)
					dot("w",i-2,7,3)
				else:
					poly("l",[-3,0,a-3,b-1,a+4,b-2,3,1])
					poly("p",[-2,0,a-2,b,a+3,b-1,2,0])
					dot("w",a-2,b,4)
					dot("f" if j%2==0 else "i",a-1,b+2,2,2)
	x0=0
	y0=0

func head()->void:
	var hood:=who in ["thief","scavenger"]
	var noble:=who in ["sheriff","smuggler","swindler","plague"]
	var long:=who in ["judge","sheriff","patient"]
	if long:
		var x:=-9 if side else -5
		var h:=54 if who=="patient" else 44
		for j in 4:
			var u:=x-3+j*4
			var wind:=-4+tail-j%2*4-(4 if moving else 0)
			var bottom:=h-absi(j-1)*3
			poly("h",[u-2,18,u+6,17,u+4,30,u+wind+7,38,u+wind+3,bottom,u+wind-4,bottom+3,u+wind-1,bottom-5,u+wind-5,bottom-9,u-2,29])
			poly("j",[u,26,u+4,27,u+wind+5,37,u+wind+2,bottom-2,u+wind-3,bottom,u+wind+1,bottom-5,u+wind-2,36])
			line("k",u+1,26,u+wind-1,36)
			line("k",u+wind,36,u+wind+1,39)
			if j%2:dot("K",u+wind,34,2)
	if who in ["judge","pacifist","patient"]:
		var x:=-12 if side else -9
		oval("h",x,14,8,7)
		oval("j",x-1,13,6,6)
		line("k",x-6,13,x-3,9,2)
		line("K",x-4,10,x-1,9)
		line("h",x-4,11,x-1,15)
		var stain:="1" if who=="pacifist" else "r"
		poly(stain,[x,14,x-4,9,x-6,10,x-5,16,x-10,22,x-6,21,x-4,24])
		line(stain,x-2,16,x-10+tail,29,2)
		line(stain,x-10+tail,29,x-8+tail,36,2)
		dot("g" if who=="pacifist" else "f",x-4,15,3,3)
	if hood:
		poly("0",[-10,30,-17+tail,29,-15,20,-13,13,-16+tail,9,-5,5,5,5,12,10,14,20,12,26,6,30])
		poly("d",[-12,29,-13,18,-7,10,6,9,12,14,11,28,4,32])
	oval("h",0,20,12,12)
	oval("j",0,17,11,10)
	if back:
		if hood:
			poly("1",[-13,27,-16,20,-13,9,-3,5,7,7,13,14,13,25,9,31,2,35,-10,31])
			poly("2",[-14,18,-10,10,-3,6,8,8,12,16,7,13,8,24,0,31,-10,27])
			line("3",-12,13,-5,7,2)
			line("0",-8,19,0,29)
			dot("b",-8,14,7,6)
			line("g",-8,19,-3,14)
			dot("g",-1,15,1,3)
			return
		if long:
			for j in [-7,-2,3,8]:
				line("h",j,15,j-2,28,2)
				line("k",j+2,17,j,27)
			dot("1" if who=="sheriff" else "r",-5,22,11,4)
			line("f",-1,25,-8+tail,37,2)
		if noble:hat()
		return
	var x:=3 if side else 1
	# One continuous light cheek, a short jaw and a shaded temple.
	oval("s",x,23,9,8)
	oval("t",x,24,9,7)
	poly("u",[x-6,20,x+7,18,x+9,23,x+8,27,x+4,31,x-2,31,x-6,27])
	dot("U",x+2,24,5,4)
	dot("U",x,26,5,4)
	if side:dot("u",12,24,2,2)
	if who!="plague":
		eye(x+(3 if side else -3),false)
		if not side:eye(x+5,true)
		var m:=x+(7 if side else 2)
		dot("s",m-1,28,3)
		if who in ["thief","pacifist","swindler","smuggler"]:
			dot("L",m-2,27,2)
			dot("L",m+1,27)
			dot("p",m-1,27,2)
		elif who=="patient":dot("s",m,29)
		if who=="scavenger":
			dot("b",x-6,26,2)
			dot("r",x-4,27)
		if who=="pacifist":
			for j in ([3] if side else [-3,5]):
				var g:int=j+x
				dot("b",g-3,21,7)
				dot("l",g-4,22,1,4)
				dot("b",g+3,22,1,4)
				dot("l",g-3,26,6)
				dot("w",g-2,21,2)
	# Hair falls in stepped curls; side view has a full ear instead of two eyes.
	var edge:=-4 if side else -8
	poly("h",[edge-2,13,edge+5,14,edge+4,19,edge+1,23,edge,28,edge+3,31,edge+1,35,edge-2,32,edge-5,34,edge-4,27,edge-7,24])
	poly("j",[edge-1,14,edge+3,16,edge+1,21,edge-2,24,edge-1,29,edge-3,32,edge-5,27,edge-1,20])
	line("k",edge-3,24,edge-2,28,2)
	dot("K",edge-3,25,2)
	if side and not hood:
		oval("t",edge+1,23,2,3)
		dot("s",edge,22,2,3)
		dot("g",edge,26,2,3)
		dot("Y",edge,28)
	if who=="judge":
		poly("j",[-8,16,-6,9,3,7,11,13,13,20,7,15,3,16,2,20,-4,17,-8,21])
		line("k",-9,18,-4,9,3)
		line("K",-6,14,-1,9)
		line("h",-3,10,1,16)
		line("k",3,10,10,16,2)
	elif who!="plague":
		poly("h",[-9,16,2,8,8,11,12,15,12,22,9,18,8,20,6,18,6,21,1,18,-1,22,-3,20,-6,23])
		poly("j",[-10,17,-5,10,2,9,8,12,10,16,5,14,5,20,1,16,-1,20,-3,16,-7,21])
		line("k",-9,17,-5,12,3)
		dot("K",-8,15,3,2)
		dot("k",-2,12,3,4)
		line("k",3,12,7,16,2)
		dot("K",5,13,2)
		if who=="patient":
			line("j",3,14,-1,25,2)
			line("k",4,14,0,22)
			line("k",-7,14,-11,24)
			line("h",7,14,5,25)
			line("j",9,11,10,20)
		if who=="swindler":
			poly("p",[4,17,11,16,12,21,8,26,4,25,6,22])
			line("l",6,20,10,21,2)
			dot("i",7,22,2)
			dot("g",9,18,2)
		if who=="scavenger":
			line("j",-1,12,1,21,2)
			line("k",0,14,1,19)
			dot("K",0,13,2)
		if who=="pacifist":
			line("k",-1,10,2,18,2)
			dot("K",-2,11,2)
	if hood:cap()
	if noble:hat()
	if who in ["swindler","smuggler"]:
		for j in 6:
			var u:=-9-j*2+int(j*tail/4.)
			var y:=26+j*3
			oval("h",u,y,3,3)
			oval("j",u+(j%2)*2-1,y-1,2,2)
			dot("k",u-1,y-2,2)
		dot("r",-20+tail,42,5,3)
		line("f",-18+tail,44,-22+tail,49,2)

func eye(x:int,far:bool)->void:
	var wide:=4 if far else 5
	var ex:=x-2
	var high:=who in ["patient","thief","pacifist","smuggler"]
	var dark:=who in ["judge","sheriff","scavenger"]
	var y:=22 if high else 21
	line("h",x-2,y-3,x+1,y-(2 if dark else 3))
	if shut or (pulse and who=="thief" and not far):
		line("i",x-2,y+2,x+1,y+1)
		dot("s",x-3,y+3,3)
		return
	dot("p",ex,y,wide,3)
	dot("w",ex,y+1,wide,2)
	dot("i",ex-1,y,wide+1)
	if high:dot("i",ex,y-1,wide-1)
	if dark:dot("i",ex+wide-1,y+1)
	var u:=x+(-1 if pulse else 0)
	dot("d",u-1,y+1,3,3)
	var hue:="o" if who in ["swindler","sheriff"] else ("r" if who in ["thief","smuggler"] else "l")
	dot(hue,u,y+2,2,2)
	dot("c" if who=="patient" else "g",u+1,y+3)
	dot("w",u-1,y+1)
	dot("s",ex,y+4,2)

func cap()->void:
	var e:=-17+tail
	var edge:=13 if side else 12
	poly("1",[e,28,-15,20,-13,12,-16,8,-6,5,4,5,11,10,edge,15,8,11,1,10,-5,14,-11,22,-12,29])
	poly("2",[e,27,-14,14,-12,10,-14,8,-6,5,3,6,8,8,-1,8,-7,13,-12,20,-14,29])
	line("3",-12,10,-5,6,2)
	line("0",-11,18,-3,11)
	if who=="scavenger":
		dot("b",-13,14,6,6)
		dot("g",-12,14,4,5)
		dot("y",-12,14,2)
		dot("l",-11,18,2)
		line("l",-13,13,-11,15)
		line("b",-10,13,-8,11)
	else:
		line("g",-10,18,-3,10)
		for j in [-10,-7,-4]:dot("y",j,6-j,2)
		dot("b",e,22,5,4)
		line("r",e,23,e-4,31+tail,2)
		dot("f",e-5,30+tail,3,4)

func hat()->void:
	var broad:=who=="plague"
	var bright:=who in ["sheriff","swindler"]
	y0=maxi(y0,-1)
	if broad and not back:
		poly("i",[-10,17,10,16,12,23,20,29,19,32,13,29,6,28,1,32,-8,30,-11,22])
		poly("v",[6,21,11,21,19,30,11,27,6,27])
		line("z",9,22,17,28)
		dot("b",12,26,2)
		dot("g",15,28)
		for j in ([4] if side else [-5,5]):
			var eye_x:int=j
			oval("l",eye_x,21,5,5)
			oval("g",eye_x,21,4,4)
			oval("G",eye_x,21,3,3)
			oval("m",eye_x+1,21,2,2)
			dot("q",eye_x-2,19,3,2)
			dot("Y",eye_x-2,19)
			dot("q",eye_x,23,2)
			if rise:dot("Q",eye_x+1,20,2,3)
	var w:=20 if broad else (17 if who=="swindler" else 14)
	var y:=16 if broad else 14
	var top:=6
	var silk:="r" if who in ["smuggler","swindler"] else "l"
	poly("i",[-w-1,y+2,-11,y-3,-12,top+1,-7,top-1,9,top-2,12,top,10,y-3,w+2,y-2,w-1,y+1,1,y+2,-11,y+3])
	poly("0",[-10,y-2,-11,top+1,10,top-1,9,y-3,-3,y])
	poly("1",[-11,top+2,7,top,3,top+2,-9,y-3])
	line(silk,-10,y-2,10,y-5,2)
	line("g",-9,y-1,11,y-4)
	line("2",-w,y+1,w,y-2)
	if bright:
		var fx:=-24+tail
		poly("a",[-8,y-3,-13,6,-19,4,fx,7,fx-4,16,fx+1,13,fx,17,fx+6,11,-16,10])
		poly("p",[-9,y-3,-18,3,fx,6,fx-4,13,fx,10,fx-1,14,fx+6,8,-16,9])
		line("w",fx,8,-18,4,2)
		dot("w",-19,4,4)
		line("z",fx+2,9,-15,7)
		if who=="swindler":
			line("f",-8,9,-18,8,2)
			line("r",-18,8,-24+tail,19,2)
			line("r",-22+tail,11,-26+tail,15)
		oval("l",-8,y-4,4,4)
		oval("g",-8,y-4,3,3)
		oval("1",-8,y-4,2,2)
		star(-8,y-4)
	elif who=="smuggler":
		oval("a",-11,y-7,4,3)
		oval("w",-6,y-7,3,3)
		oval("p",-11,y-3,3,2)
		oval("a",-6,y-3,2,2)
		line("g",-9,y-6,-8,y-2,2)
	elif broad:
		for j in [-9,-6,-3,0,3,6]: dot("g",j,11-j/6,2,2)
