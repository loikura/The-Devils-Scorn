extends RefCounted
## Native ink clusters on an 85-cell grid. Exports nearest 3× to a 256-square
## portrait. No imports, high-res portrait sampling or postprocess pixelation.
const TONES := {
	# cloak, reflected fold, key light, hot stitch, hair shade, hair, hair light
	"scavenger":["482435","7d343d","b35543","e28e5b","776476","bcadb0","efe2ce"],
	"sheriff":["242139","373451","555472","8685a3","975e43","d5a569","ffe7a3"],
	"thief":["4f2135","8c3039","ca4e42","ed9361","24202c","383045","635266"],
	"pacifist":["484242","777457","a2a077","d8cea1","786973","bcaeaf","f5e3c6"],
	"judge":["4c2434","782738","a94146","d87b57","776172","bfa6ac","f1e1cd"],
	"patient":["55424b","876863","b79c85","dfcaab","394347","6f8880","a9b8a0"],
	"swindler":["352036","582b48","844164","b36b79","684766","987797","d5b1bd"],
	"plague":["17232c","233b41","3d5e5b","73917e","232032","3e374c","766783"]
}
const BASE := {
	"i":"191624","d":"2c2131","v":"453344","n":"574456","l":"705047","b":"9d684f",
	"g":"bb8752","y":"f4ca77","w":"ffedc5","r":"9d2f3a","f":"cb5748","z":"938087",
	"a":"c7ac9d","p":"ead5bb","s":"ab6659","t":"e7a57b","u":"ffdab0","q":"74c199"
}
const RAMPS := ["0","1","2","3","h","j","k"]
static var cache:Dictionary={}
static var ratios:Dictionary={}

static func frame(id:String,facing:int,step:int)->Texture2D:
	if not TONES.has(id): id="scavenger"
	facing=posmod(facing,4)
	step=posmod(step,4)
	var key:=id+str(facing)+str(step)
	if not cache.has(key):
		var brush:=new()
		var page:=brush.make(id,facing,step)
		if facing==0 and step==0:
			ratios[id]=page.get_used_rect().size.y/256.
		cache[key]=ImageTexture.create_from_image(page)
	return cache[key]

static func height(id:String)->float:
	if not TONES.has(id): id="scavenger"
	if not ratios.has(id):frame(id,0,0)
	return ratios[id]

var img:Image
var color:Dictionary={}
var role:String
var side:bool
var back:bool
var ox:=0
var oy:=0
var beat:=0
var swing:=0
var tail:=0
var lift:=0

func dot(key:String,x:int,y:int,w:int=1,h:int=1)->void:
	img.fill_rect(Rect2i(42+ox+x,oy+y,w,h),color[key])

func line(key:String,x:int,y:int,u:int,v:int,w:=1)->void:
	var steps:=maxi(1,maxi(absi(x-u),absi(y-v)))
	for n in steps+1:
		dot(key,roundi(lerpf(x,u,float(n)/steps))-w/2,roundi(lerpf(y,v,float(n)/steps))-w/2,w,w)

# Each row is a hand-placed inclusive span, left then right.
func spans(key:String,y:int,pairs:Array)->void:
	for n in range(0,pairs.size(),2):
		dot(key,pairs[n],y,pairs[n+1]-pairs[n]+1)
		y+=1

func fill(key:String,xy:Array)->void:
	var n:=xy.size()
	var lo:int=xy[1]
	var hi:=lo
	for i in range(1,n,2):
		hi=maxi(hi,xy[i])
		lo=mini(lo,xy[i])
	for y in range(lo,hi):
		var cuts:Array[int]=[]
		for i in range(0,n,2):
			var ax:int=xy[i-2]
			var ay:int=xy[i-1]
			var bx:int=xy[i]
			var by:int=xy[i+1]
			if (ay>y)==(by>y):continue
			cuts.append(roundi(ax+(bx-ax)*(y+.5-ay)/(by-ay)))
		cuts.sort()
		for i in range(0,cuts.size()-1,2):
			dot(key,cuts[i],y,maxi(1,cuts[i+1]-cuts[i]))

func make(id:String,facing:int,step:int)->Image:
	img=Image.create(85,85,false,Image.FORMAT_RGBA8)
	for key in BASE:color[key]=Color(BASE[key])
	for i in RAMPS.size():color[RAMPS[i]]=Color(TONES[id][i])
	role=id
	side=facing>=2
	back=facing==1
	beat=step
	swing=[0,1,0,-1][step]
	lift=[0,1,-1,1][step]
	tail=[0,-2,-1,1][step]
	if side:
		leg(-1)
		leg(1)
	else:
		leg(1)
		leg(-1)
	ox=1 if side else -swing
	oy=lift
	if side:arm(-1)
	coat()
	if not side:arm(1)
	arm(-1 if not side else 1)
	if back:mantle()
	head()
	ornament()
	if facing==3: img.flip_x()
	var source:=img.duplicate() as Image
	var bounds:=source.get_used_rect()
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			if source.get_pixel(x,y).a<.5: continue
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if source.get_pixel(x+d.x,y+d.y).a<.5:
					img.set_pixel(x+d.x,y+d.y,color.i)
	img.resize(255,255,Image.INTERPOLATE_NEAREST)
	var page:=Image.create(256,256,false,Image.FORMAT_RGBA8)
	page.blit_rect(img,Rect2i(0,0,255,255),Vector2i(0,1))
	return page

func leg(sgn:int)->void:
	var phase:=sgn*swing
	var hip:=sgn*(2 if side else 4)
	var foot:=sgn*5
	var knee:=hip
	var toe:=83
	if side:
		foot=phase*10+sgn*2 if swing else sgn*2
		knee=roundi(foot*.46)+3
		if beat==2:
			foot=-5 if sgn==1 else 1
			knee=6 if sgn==1 else 2
		if phase<0: toe-=3
	else:
		if back:phase=-phase
		knee+=sgn
		if phase!=0:foot=sgn*4
		toe-=4 if phase<0 else 0
	if beat==2 and sgn==1:toe=78
	var light:bool=not side or sgn==1
	var pants:="v" if light else "d"
	line("i",hip,51,knee,65,7)
	line("i",knee,65,foot,toe-4,6)
	line(pants,hip,51,knee,64,5)
	line("n" if light else "v",hip-1,54,knee-1,62,2)
	line(pants,knee,65,foot,toe-4,4)
	line("d",knee,66,foot,toe-4,5)
	line("b" if light else "v",knee,67,foot,toe-6,2)
	dot("l",knee-3,65,6,2)
	dot("g",knee,66,2)
	var dx:=3 if side else 0
	dot("i",foot-3,toe-5,6,6)
	dot("i",foot-3,toe-3,7+dx,4)
	dot("l" if light else "d",foot-2,toe-5,4,4)
	dot("v",foot-2,toe-2,5+dx,2)
	dot("b" if light else "n",foot+dx-1,toe-2,3)
	dot("g" if light else "l",foot-1,toe-5,2)

func coat()->void:
	var hem:int={"thief":55,"scavenger":61,"plague":72,"judge":73,"pacifist":74,"sheriff":68,"patient":72,"swindler":67}[role]
	var far:=(-18+tail if side else -14+tail)
	var near:=6 if side else 14+tail
	fill("0",[-6,29,5,29,near,hem-3,near-5,hem,0,hem-4,far,hem+2,far+3,hem-8,far-2,hem-5,-11,44])
	fill("1",[-6,31,-3,35,-5,51,far+5,hem-6,far+2,hem-2,-12,52])
	fill("2",[-6,34,-7,44,far,hem-7,far+3,hem-16,-11,44])
	var wool:="a" if role in ["patient","pacifist"] else "v"
	var lining:="p" if wool=="a" else "n"
	fill(wool,[-7,28,7,28,6,43,near-1,hem-4,2,hem-2,-5,hem-6,-11,hem,-6,45])
	fill(lining,[2,34,5,38,near-2,hem-6,near-6,hem-5,1,48])
	fill("z" if wool=="a" else "d",[-3,43,-2,53,-7,hem-7,-3,hem-6,0,49])
	if role not in ["patient","pacifist"]:
		dot("d",-7,44,15,5)
		dot("l",-7,45,15,2)
		dot("g",3 if side else -1,45,3,3)
		dot("i",4 if side else 0,46)
	if role in ["judge","sheriff","swindler"]:
		line("g",7,48,near-2,hem-4)
		for j in 3:dot("y",4 if side else 2,36+j*3,2)
	if role=="thief":
		for x in range(-10,near-1,4):dot("p",x,52,3,3)
	if role=="patient":
		for i in range(6):
			var x:=far+5+i*3
			line("a",x,61,x-3,64+(i*7)%10,2)
	mantle()

func mantle()->void:
	var edge:=-15+tail if side else -12+tail
	var extent:=6 if side else 12
	if role=="patient":return
	if back:
		var t:=52 if role in ["scavenger","thief"] else 65
		fill("1",[-8,31,8,31,12+tail,t-3,1+tail,t,-14+tail,t+2,-9,41])
		fill("2",[-6,31,2,36,-10+tail,t,-12+tail,t-2,-7,45])
		line("3",-7,38,-11+tail,t-4)
		line("g",-9+tail,t-3,8+tail,t-5)
	fill("1",[-6,27,5,27,extent,36,8,35,6,38,2,36,edge,40,edge+2,36,-10,31])
	fill("2",[-5,27,4,27,0,31,-8,34,edge,37,-9,31])
	line("3",-6,29,-12,34)
	line("g" if role in ["judge","sheriff","thief","swindler"] else "0",edge+1,39,1,35)
	if not back and role in ["judge","sheriff","swindler"]:
		var x:=5 if side else 0
		fill("p",[x-4,27,x+3,28,x+2,33,x+4,37,x,36,x-1,39,x-2,34])
		dot("g",x-2,31,3,3)
		dot("w",x-1,31)
	if role=="plague":
		for j in range(6):
			var h:=-8+j*3
			fill("1" if j%2 else "2",[h,31,h+2,35,h-4,42+j%3,h-2,36])

func arm(sign_:int)->void:
	var x:=sign_*9
	var end:=sign_*10
	var elbow:=sign_*11
	var y:=50+sign_*swing
	if side:
		x=0 if sign_>0 else 6
		elbow=x-sign_*swing*5
		end=elbow+4-sign_*swing*4
		y-=absi(end-x)/3
		if role in ["judge","pacifist","swindler"]: y-=4
		if role=="thief": y-=2
	if role=="patient":end-=2
	var cloth:="a" if role in ["pacifist","patient","thief"] else "0"
	line("i",x,33,elbow,42,6)
	line("i",elbow,42,end,y-1,5)
	line(cloth,x,33,elbow,42,5)
	line("p" if cloth=="a" else "1",x-1,34,elbow-1,41,3)
	line("l" if role in ["scavenger","thief"] else cloth,elbow,42,end,y-1,4)
	dot("b" if role=="patient" else "g",end-2,y-2,4,2)
	dot("d",end-2,y,4,4)
	dot("t" if role in ["pacifist","patient","judge"] else "v",end-1,y,3,3)
	dot("p" if cloth=="a" else "2",x-2,34,3,2)
	dot("3",x-1,34)
	if sign_<0 or back:return
	if role=="patient":
		line("r",end,y+1,end+swing,y+9)
		dot("l",end+swing-1,y+9,3,4)
		dot("g",end+swing-2,y+11,5,2)
		dot("y",end+swing-1,y+10,2)
		return
	if role in ["plague","scavenger"]:
		dot("d",end,y+3,1,4)
		dot("i",end-3,y+6,7,8)
		dot("g",end-2,y+6,5,2)
		dot("q" if role=="plague" else "y",end-2,y+8,5,4)
		dot("w",end-1,y+9,2,2)
		dot("b",end-3,y+12,7)
	if role=="judge":
		end-=4
		y-=4
		dot("d",end-2,y+2,7,10)
		dot("g",end-2,y+3,6,8)
		dot("l",end-1,y+4,4,6)
		dot("y",end,y+6,2)
		dot("p",end-2,y+1,7)
		dot("u",end+4,y+5,2,2)
	if role=="swindler":
		fill("a",[end-1,y+3,end+2,y-5,end+9,y-3,end+4,y+3])
		line("w",end+1,y+2,end+4,y-4,2)
		dot("r",end+4,y-2)
	elif role=="thief":
		dot("p",end+1,y+2,4,6)
		dot("r",end+2,y+4,2,2)

func head()->void:
	ox+=3 if side else 0
	if role in ["thief","scavenger"]:
		fill("0",[-7,14,-3,10,4,10,9,16,9,24,0,32,-10,28,-16,31,-12,25,-10,17])
	if role in ["patient","judge","sheriff"]:
		var at:=-9 if side else 0
		var fall:=51 if role=="patient" else 37
		fill("h",[at-4,17,at+5,20,at+9,30,at+tail+6,fall-4,at+tail+4,fall-7,at+tail-4,fall+3,at+tail-3,fall-4,at-10+tail,fall,at-8,29])
		for n in [-5,0,5]:
			var a:int=at+n
			var end:int=a+tail-3
			var tip:int=fall+int(n)%3*2
			fill("j",[a-2,21,a+2,24,a,30,end+4,tip-8,end,tip+1,end+1,tip-7,end-2,tip-6,a-2,30])
			line("k",a+1,22,a-1,26)
			line("k",a-1,26,a,29)
			if n<0:line("k",a-2,32,end-1,tip-6)
	spans("h",11,[-4,3,-6,5,-7,6,-8,7,-8,8,-8,8,-8,9,-8,8,-8,8,-9,7,-8,7,-7,7,-8,6,-7,6,-8,6,-6,5,-5,4])
	fill("j",[-8,16,-4,12,4,12,7,16,4,14,7,22,0,20,-6,27,-5,22,-8,23])
	if not back:
		var x:=3 if side else 0
		spans("s",18,[x-5,x+5,x-6,x+5,x-6,x+5,x-5,x+5,x-5,x+5,x-5,x+5,x-4,x+4,x-3,x+4,x-2,x+3])
		fill("t",[x-5,19,x+4,17,x+5,23,x+2,27,x-3,25])
		dot("u",x,21,4,5)
		if side:dot("u",9,22,1,2)
		for eye in ([6] if side else [-3,3]):
			dot("i",eye-1,20,3)
			dot("i",eye,21,2,2)
			dot("1",eye+1,22)
			dot("s",eye-1,23,2)
		dot("s",x+1,25,2)
		fill("j",[-7,15,0,12,4,14,8,20,3,17,3,20,-1,17,-3,21,-4,18,-7,24])
		line("k",-6,16,-3,13,2)
		dot("k",0,14,3,2)
		dot("k",-5,19,1,3)
		if role=="patient":line("j",1,14,-1,25,2)
	if role in ["thief","scavenger"]:
		fill("1",[-13,20,-8,12,-4,9,4,9,9,13,10,18,6,14,-1,12,-6,16,-9,24,-12,29,-17,30,-13,24])
		fill("2",[-16,27,-11,16,-6,11,0,9,6,11,8,14,-1,12,-7,17,-10,24])
		line("3",-10,15,-4,10)
		dot("3",-6,12,5)
		if back:
			fill("1",[-10,15,6,11,9,16,8,24,11,28,0,33,-11,26])
			fill("2",[-8,15,1,11,7,14,4,15,6,23,1,28,-7,25])
			line("3",-6,16,-3,13,2)
		if role=="scavenger":
			dot("b",-11,19,4,4)
			dot("y",-10,19,2)
			dot("0",-9,20)
		else:
			for i in 3:line("1",-9,23,-17+tail,24+i*5,2)
			line("g",-6,15,-9,25)
	elif role in ["sheriff","swindler","plague"]:
		var top:=4 if role=="swindler" else 9
		var brim:=15 if role=="plague" else 10
		fill("i",[-10,top,8,top-1,7,13,brim+2,15,-brim-2,15,-7,12])
		dot("0",-8,top,15,13-top)
		dot("1",-7,top,8,12-top)
		dot("g" if role=="sheriff" else "1",-8,12,16,2)
		dot("g",4,11,3,3)
		dot("w",5,11)
		dot("2",-brim,14,brim*2)
		if role!="plague":
			fill("a",[-6,11,-11,7,-18,8,-22,13,-20,6,-16,3,-10,4])
			line("p",-20,8,-15,4,2)
			dot("w",-17,4,5)
		elif not back:
			fill("i",[-7,15,8,15,8,20,15,27,6,24,1,28,-6,25])
			fill("n",[4,19,7,20,14,26,6,24])
			for eye in ([4] if side else [-4,4]):
				dot("g",eye-2,17,5,5)
				dot("0",eye-1,18,3,3)
				dot("q",eye,18,2)
	elif role=="pacifist":
		dot("h",-11,12,6,9)
		dot("j",-10,13,4,6)
		dot("k",-9,13,4,2)
		line("1",-8,19,-13+tail,26,2)

func ornament()->void:
	var near:=-6 if side else -9
	if role in ["sheriff","swindler"]:
		if role=="sheriff":
			line("p",-19,10,-15,5,3)
			line("a",-19,9,-22,14,2)
			line("p",-21,11,-24,13)
			dot("w",-16,4,5,2)
			dot("g",-11,8,3,3)
			dot("y",-11,8,2)
			line("2",-8,10,-2,9,2)
		else:
			line("f",-8,7,-14,5,2)
			line("r",-14,5,-21,18,2)
			line("1",-11,10,-15+tail,23,3)
			dot("y",-10,10,3,3)
			if not back:
				var xx:=8 if side else 2
				fill("p",[xx-3,17,xx+3,16,xx+2,22,xx-1,24,xx-2,20])
				dot("d",xx-1,20,3)
				dot("i",xx,21)
				dot("g",xx,18)
		if not back and role=="sheriff":
			var spot:=-1 if side else -5
			dot("g",spot-2,32,5,3)
			dot("y",spot,31,1,5)
			dot("w",spot,32)
		if back:
			line("g",-7,50,5,53)
			line("b",-8,52,2,55)
			dot("y",2,53,3,2)
	if role in ["sheriff","judge","swindler"]:
		var h:int=58 if role=="swindler" else 63
		if side:
			line("g",-17+tail,h,-11,h-4)
			line("b",-14+tail,h-4,-8,h-8)
		elif not back:
			line("b",5,47,9+tail,h-4)
	if role=="patient":
		var x:=-9 if side else -5
		dot("r",x-2,18,5,3)
		line("f",x,19,x-5+tail,34)
		line("r",x-5+tail,34,x-6+tail,42)
		line("h",x-2,26,x+1,33)
		if not back:
			line("r",-5,33,0,39)
			line("r",0,39,-2,45)
	if role in ["pacifist","scavenger","thief"]:
		var attach:=-6 if side else -9
		if not side or back:
			line("d",6,33,attach,50,3)
			line("b",6,33,attach,50)
		var x:=near-7 if side else near
		var y:=44 if role!="pacifist" else 33
		if role=="pacifist":
			dot("l",x-4,y+2,10,14)
			dot("b",x-4,y+2,4,12)
			dot("a",x-5,y,12,6)
			dot("g",x-5,y+1,11,2)
			dot("l",x-4,y,2,7)
			dot("l",x+4,y,2,7)
			line("r",x+1,y+11,x+4,y+18)
			if not back:
				for u in ([6] if side else [-3,3]):
					dot("l",u-2,19,5)
					dot("l",u-2,20,1,3)
					dot("l",u-1,23,3)
					dot("l",u+2,20,1,3)
					dot("w",u-1,20)
		else:
			dot("d",x-4,y,10,11)
			dot("l",x-3,y+1,8,9)
			dot("b",x-3,y+2,7,3)
			dot("y",x,y+4,2,2)
			dot("g",x+1,y+8,1,4)
			dot("g",x+1,y+11,3)
			dot("g",x-1,y+7,1,3)
			dot("w",x+2,y-1,2,2)
			dot("p",x-2,y-2,3,3)
		if role=="scavenger":
			dot("b",near,32,4,4)
			dot("g",near,32,2)
			dot("d",near+1,34)
		if role=="thief":
			dot("y",near-3,31,2,2)
			line("r",near,28,near-8+tail,37,2)
			dot("f",near-9+tail,37,3,4)
	if role=="judge":
		var x:=-11 if side else -7
		dot("r",x-4,20,6,3)
		dot("f",x-2,20,3)
		line("r",x,21,x-3+tail,30,2)
		dot("g",near,33,4,4)
		dot("y",near+1,33)
		dot("g",near+1,36,1,5)
		dot("y",near,41,3,2)
	if role=="plague":
		for j in 4:
			var x:=near-8+4*j
			var extent:=54+(3-j)*4
			fill("1",[x,34,x+3,40,x-3+tail,extent,x-2,extent-10,x-5+tail,extent-4])
			fill("2",[x-1,38,x+1,42,x-4+tail,extent-8])
			line("3",x-1,40,x-2,43)
		if side:
			line("n",8,19,14,25)
			dot("g",3,17,2)
			dot("w",4,18)


