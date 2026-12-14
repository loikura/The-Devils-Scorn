extends RefCounted
## Original cemetery cast. Each drawing is reconstructed from joints and
## contour runs on a transparent 85-pixel square. Coordinates are absolute
## except for the current joint offset (dx,dy). Bottom row 84 is the heel ink.
const IDS := ["imp","hound","lost","crow","widow","bride","shade","ghoul","baby","digger"]
const BEATS := [9,13,12,8,14,13,10,11,8,14]
const SWAY := [0,1,2,2,2,1,0,-1,-2,-2,-2,-1]
const BREATHE := [0,-1,-1,-1,-1,0,0,1,1,1,0,0]
const PALETTE := {
	"i":"181422","d":"282034","v":"403349","m":"605063",
	"z":"8f7680","a":"bba3a0","p":"e6ceae","w":"fff1ce",
	"l":"50313b","b":"815044","o":"b5794c","y":"e9b965","f":"fff29a",
	"r":"782b41","s":"b23b49","t":"ec6b5b","x":"ffb489",
	"u":"292a45","j":"424466","k":"61688a","n":"9babbf","q":"e0e4e7",
	"e":"1c343d","h":"31535c","g":"53807d","c":"8bbbb1","L":"c5ffe3"
}
static var frames:Dictionary={}
static var ratios:Dictionary={}

static func idle(id:String, seconds:float)->Texture2D:
	var index:=IDS.find(id)
	if index<0:return null
	var frame:=posmod(floori(seconds*60.0/BEATS[index]),12)
	var key:=12*index+frame
	if not frames.has(key):
		var pen:=new()
		var page:=pen.illustrate(id,frame)
		frames[key]=ImageTexture.create_from_image(page)
		if frame==0:ratios[id]=float(page.get_used_rect().size.y)/page.get_height()
	return frames[key]

static func height(id:String)->float:
	if not ratios.has(id):idle(id,0.)
	return ratios.get(id,1.)

var im:Image
var ink:Dictionary={}
var dx:=0
var dy:=0
var lift:=0
var wind:=0
var echo:=0
var blink:=false
var tick:=0
var look:=0

func offset(x:=0,y:=0)->void:
	dx=x
	dy=y

func dot(k:String,x:int,y:int,w:=1,h:=1)->void:
	im.fill_rect(Rect2i(x+dx,y+dy,w,h),ink[k])

func stroke(k:String,coords:Array,thick:=1)->void:
	var pad:=thick/2
	for j in range(2,coords.size(),2):
		var x0:int=coords[j-2]
		var y0:int=coords[j-1]
		var x:int=coords[j]-x0
		var y:int=coords[j+1]-y0
		var steps:=maxi(1,maxi(absi(x),absi(y)))
		for n in steps+1:
			dot(k,x0+roundi(float(n*x)/steps)-pad,y0+roundi(float(n*y)/steps)-pad,thick,thick)

func el(k:String,x:int,y:int,rx:int,ry:int)->void:
	for a in range(-ry,ry+1):
		var radius:=floori((rx+.36)*sqrt(1.-pow(float(a)/(ry+.32),2.)))
		dot(k,x-radius,y+a,1+radius*2)

func shape(k:String,points:Array)->void:
	var top:int=points[1]
	var bottom:=top
	for j in range(3,points.size(),2):
		top=mini(top,points[j])
		bottom=maxi(bottom,points[j])
	var cuts:Array[int]=[]
	for y in range(top,bottom):
		cuts.clear()
		for i in range(0,points.size(),2):
			var a:int=points[i-1]
			var b:int=points[i+1]
			if (a>y)==(b>y):continue
			var x:int=points[i-2]
			cuts.append(roundi(x+(points[i]-x)*(y+.5-a)/(b-a)))
		cuts.sort()
		for j in range(0,cuts.size()-1,2):
			dot(k,cuts[j],y,maxi(1,cuts[j+1]-cuts[j]))

func seam(k:String,coords:Array,width:=3)->void:
	stroke("i",coords,width+2)
	stroke(k,coords,width)

func medal(x:int,y:int,light:="y")->void:
	el("l",x,y,3,3)
	el("o",x,y,2,2)
	dot(light,x-1,y-1,3,2)
	dot("w",x-1,y-1)
	dot("b",x,y,1,2)

func rose(x:int,y:int)->void:
	el("r",x,y,4,3)
	dot("r",x-2,y-4,4,8)
	stroke("s",[x+2,y+1,x-1,y+2,x-3,y,x-1,y-2,x+1,y-1],2)
	dot("t",x-3,y-1,2)
	dot("x",x-1,y-3,2)
	dot("t",x,y,2)

func boots(x:int,y:int,near:bool)->void:
	shape("i",[x-4,y-5,x+4,y-5,x+4,y+1,x-8,y+1,x-8,y-2,x-4,y-3])
	dot("b" if near else "v",x-4,y-4,7,3)
	dot("m" if near else "v",x-7,y-2,6,2)
	dot("o" if near else "m",x-5,y-2,3)
	dot("y" if near else "b",x-2,y-4,2,2)

func illustrate(id:String,step:int)->Image:
	im=Image.create(85,85,false,Image.FORMAT_RGBA8)
	for k in PALETTE:ink[k]=Color(PALETTE[k])
	tick=step
	wind=SWAY[tick]
	echo=SWAY[posmod(tick-2,12)]
	lift=BREATHE[tick]
	look=int(tick in [2,3,4])
	blink=tick==8
	call("_"+id)
	# Integer coverage and a hard contact contour keep feet on the same row.
	var bytes:=im.get_data()
	var outline:Color=ink.i
	for i in range(86,85*84-1):
		var p:=i*4+3
		if bytes[p]==0:continue
		for shift in [-85,-1,1,85]:
			if bytes[p+4*shift]==0:im.set_pixel((i+shift)%85,(i+shift)/85,outline)
	im.resize(255,255,Image.INTERPOLATE_NEAREST)
	var square:=Image.create(256,256,false,Image.FORMAT_RGBA8)
	square.blit_rect(im,Rect2i(0,0,255,255),Vector2i(0,1))
	return square

# A scavenged bell and a coin which catches the child's gaze.
func _imp()->void:
	seam("v",[43,61,33,69,35,78],6)
	seam("m",[50,61,49,70,54,78],7)
	dot("s",46,67,4,4)
	dot("p",47,68,2)
	for y in [74,76]:
		stroke("a",[32,y,37,y-1])
		stroke("p",[49,y,55,y-1])
	boots(34,82,false)
	boots(54,83,true)
	offset(0,lift)
	shape("r",[51,39,64,44,72,42,66,51,79,55+echo,71,57+echo,60,55,63,61+echo,53,55])
	shape("s",[55,42,65,48,72,47,68,52,75,56+echo,63,52])
	shape("d",[37,41,54,37,59,59,63,66,54,62,53,68,43,65,35,68,36,63,30,66])
	shape("m",[37,44,50,42,55,60,48,65,45,55,42,64,34,62])
	shape("b",[36,46,42,47,39,60,33,63])
	for y in [49,55]:dot("y",41,y,2,2)
	# Far hand presents a little pearl.
	var y:=37+wind*2
	seam("m",[36,45,28,51,21,y+5],5)
	stroke("a",[27,51,21,y+6])
	el("z",20,y+3,4,3)
	dot("a",16,y+1,7,2)
	el("o",20,y-2,3,3)
	el("y",19,y-3,2,2)
	dot("w",18,y-4,2,2)
	stroke("i",[35,39,52,56],5)
	stroke("p",[35,39,52,56],3)
	shape("l",[48,52,62,52,65,59,63,67,54,70,45,66,44,60])
	shape("a",[47,55,62,53,62,66,51,69,45,64])
	shape("p",[47,54,58,56,49,65,46,63])
	for x in [50,55,59]:
		el("w",x,54,2,2)
	stroke("r",[46,55,51,57,59,57,65,55],2)
	dot("s",58,57,3,5)
	seam("m",[52,44,58,48,56,52],5)
	dot("a",53,50,5,3)
	shape("r",[29,37,51,32,60,38,58,46,46,45,35,48,30,45])
	stroke("s",[31,39,34,43,41,45,57,39],3)
	stroke("t",[31,38,39,42,48,39])
	offset(-look,lift+look)
	shape("i",[26,34,24,23,32,15,49,15,61,26,59,40,54,37,49,42,42,39,34,42])
	shape("m",[28,26,35,20,47,21,49,31,44,37,35,39,28,35])
	shape("z",[27,27,32,22,43,22,45,32,37,38,30,36])
	shape("b",[46,28,60,27,48,34])
	stroke("m",[48,30,55,29])
	for x in [29,39]:
		el("i",x,29,3,4)
		if blink:dot("z",x-3,25,7,4);dot("z",x-3,30,7,4)
		else:
			el("y",x-1,30,2,3)
			dot("o",x-2,29,2,3)
			dot("w",x-1,28,2,2)
	stroke("i",[31,34,35,35,39,33])
	dot("p",35,35,2)
	shape("d",[23,26,27,17,51,16,56,28,47,26,51,31,40,23,36,29,33,24,28,25,23,32])
	stroke("v",[28,22,34,19,39,25,39,19,49,25],2)
	shape("b",[22,25,30,13,45,9,61,16,68,23,69,32,75+echo,38,65,34,57,32,50,22,41,17,36,20,28,19])
	shape("o",[22,23,32,12,43,10,58,15,64,23,58,22,56,28,47,19,41,17,34,19,28,18])
	stroke("y",[22,24,31,14,43,10,50,12])
	shape("m",[51,14,58,17,54,23,48,17])
	seam("v",[31,16,25,11,26,8,30,5,33,6],3)
	seam("v",[49,20,58,16,61,10,59,7,54,5,51,8],4)
	stroke("m",[50,19,57,15,59,10,57,6,53,6])
	for x in [54,57]:stroke("b",[x,16,x+2,19])
	medal(74+echo,40)

# The lead hangs slack while one ear tracks a noise.
func _hound()->void:
	var ear:=maxi(wind,0)*3
	stroke("i",[56,72,64,76,72,72+echo,77,62+echo],8)
	stroke("j",[57,70,64,74,71,71+echo,77,62+echo],5)
	stroke("k",[64,73,71,69+echo,77,62+echo])
	shape("u",[20,72,29,57+lift,43,57+lift,53,53+lift,63,55,69,63,67,71,59,81,32,80])
	shape("j",[28,69,33,59+lift,51,57+lift,59,54+lift,64,58,56,63,54,70,46,69,43,74])
	shape("k",[32,60+lift,41,56+lift,57,53+lift,63,55,58,57,48,58,45,61,43,59])
	el("d",57,71,10,10)
	el("u",55,69,10,9)
	shape("j",[46,65,52,60,61,61,64,65,53,64,53,71])
	stroke("k",[49,63,54,61,60,62])
	seam("j",[37,71,29,79,15,79],6)
	seam("u",[59,73,55,79,44,80],5)
	seam("m",[28,71,24,76,9,76],4)
	seam("k",[37,73,29,80,15,80],6)
	for i in [7,14,43]:
		el("a",i,77 if i==7 else 81,5,2)
		dot("m",i-2,77 if i==7 else 81,1,3)
		dot("m",i+1,77 if i==7 else 81,1,3)
	offset(0,lift*2)
	shape("j",[18,61,29,45,34,46,37,40,38,48,46,48,42,52,51,58,45,59,48,66,41,64,40,71,30,66])
	shape("k",[23,58,27,48,37,44,36,50,44,50,40,53,46,56,37,54,34,56])
	shape("r",[27,47,34,48,40,62,37,70,32,73,34,61])
	stroke("s",[30,47,36,55,37,65],3)
	for i in 4:dot("y",32+i*2,49+i*5,2,2)
	medal(36,69)
	shape("u",[9,44+ear,16,45+ear,25,54,24,61,14,57])
	shape("j",[4,63,16,58,16,53,24,48,32,51,35,60,33,67,37,71,26,69,19,73,8,71])
	shape("k",[7,64,16,58,19,53,28,53,22,60,18,63])
	shape("p",[5,64,12,64,20,67,26,65,20,72,10,72,6,69])
	shape("a",[22,72,26,65,34,61,33,69,37,74,27,71,26,76])
	dot("i",4,63,7,4)
	dot("m",5,63,4)
	stroke("l",[7,68,13,69,19,67])
	shape("u",[22,57,26,48,38,38+ear,36,53,29,58])
	shape("k",[23,54,27,47,38,38+ear,31,49])
	shape("r",[26,54,35,44+ear,32,52])
	stroke("i",[15,61,19,63,24,60],2)
	if ear>0:dot("y",18,61,4,2)
	dot("n",16,57,5)
	offset()
	for i in 5:
		var x:=39+5*i
		var y:=74+roundi(sin(i*.6)*8)
		el("b",x,y,3,1)
		dot("i",x-1,y,3)
		dot("y",x-2,y-1,3)

# A thief checks the price of the ring in its bill.
func _crow()->void:
	for x in [38,48]:
		seam("b",[x+3,64,x-1,76,x+1,81],2)
		seam("b",[x+4,82,x,81,x-8,82],2)
		stroke("y",[x,80,x-4,81])
	offset(0,lift)
	shape("i",[24,49,38,46,53,52,79,71+echo,65,70+echo,74,75+echo,55,70,42,73,29,66])
	shape("j",[37,49,49,51,74,68+echo,58,65,61,70,48,62])
	shape("u",[23,47,37,39,47,44,60,62,50,60,54,66,47,64,42,72,33,68,28,61,25,63])
	shape("k",[23,49,39,43,47,51,37,53,32,59,29,57,27,62])
	shape("v",[28,40,46,46,54,48,63,57,71,66+echo,63,64,64,67,51,65,39,57])
	for i in 4:
		var x:=42+i*5
		var y:=55+i*2
		shape("u",[x-2,y-7,x+13,y+6,x+9,y+8,x-1,y+3])
		stroke("j",[x+2,y-2,x+7,y+4,x+10,y+5],2)
		stroke("h",[x+5,y-1,x+12,y+5])
	shape("j",[31,43,41,42,53,47,58,54,51,52,53,56,44,54,46,57,37,54])
	stroke("k",[36,45,42,44,51,48,54,51],2)
	stroke("g",[36,47,41,46,47,49])
	var y:=3*look+wind
	offset(2-look,lift+y)
	shape("u",[15,40,19,32,28,26,40,28,47,25,44,30,50,32,42,35,44,42,37,51,29,53,29,59,23,53,19,57,21,48])
	shape("j",[16,40,21,31,30,27,39,29,32,32,36,32,30,38,27,43])
	shape("k",[20,33,28,28,35,29,25,34,29,34,23,36])
	stroke("g",[21,34,26,31,31,31])
	shape("i",[2,45,7,40,19,38,26,44,14,48,6,48,3,51])
	shape("k",[4,44,9,41,17,39,20,42,11,43])
	dot("n",10,41,6)
	stroke("r",[22,43,26,48,37,46,44,41],3)
	stroke("s",[23,43,27,47,36,45],2)
	el("i",25,38,4,3)
	if not blink:
		el("y",24,38,2,2)
		dot("r",23,37,2,3)
		dot("w",24,36,2)
	else:stroke("k",[22,38,27,37])
	stroke("i",[10,46,9+echo,53],2)
	el("y",10+echo,54,4,4)
	el("l",10+echo,54,3,3)
	stroke("w",[6+echo,53,8+echo,50,11+echo,50])
	dot("L",10+echo,55,2,2)

func _ghoul()->void:
	# One heel up and both wrists resting on the cobbles.
	seam("v",[54,58,64,64,59,78],9)
	seam("h",[51,60,38,70,49,79],9)
	stroke("g",[51,57,38,69,46,76],3)
	boots(50,83,true)
	boots(59,81,false)
	seam("h",[31,51,18,63,11,80],7)
	stroke("g",[29,51,16,63,12,72],3)
	for i in 3:seam("a",[11+i*2,77,6+i*2,80,5+i*2,82],1)
	offset(0,lift)
	shape("e",[20,51,29,33,45,28,59,37,62,43,68,53,59,65,46,63,37,55])
	shape("h",[28,43,32,34,44,29,56,36,58,44,51,42,46,53,37,54])
	for j in 6:
		var x:=25+j*6
		var y:=33+absi(j-3)*2
		shape("g",[x,y,x+6,y-8,x+7,y+1,x+5,y+5])
		stroke("a",[x+2,y-2,x+6,y-8])
	shape("r",[46,31,54,33,65,40,62,45,76,54+echo,66,52,69,58,79,66+echo,60,61,58,68,51,65,56,50])
	stroke("s",[51,35,61,40,59,45,65,50],3)
	stroke("v",[56,55,66,62,67,56],2)
	for i in 4:
		stroke("a",[35+i*3,45+i*2,41+i*3,42+i*2,45+i*3,48+i*2],2)
	# Near arm anchors the hunched silhouette.
	offset()
	seam("h",[35,43+lift,26,60,34,78],9)
	stroke("g",[31,44+lift,24,60,33,76],4)
	stroke("c",[31,43+lift,24,57],2)
	stroke("a",[28,62,34,70],2)
	stroke("m",[21,59,29,60],3)
	dot("y",22,58,3,2)
	for i in 4:seam("a",[31+i*2,76,26+i*3,80,25+i*3,83],1)
	offset(-look,lift*2)
	shape("v",[12,51,16,40,25,36,37,41,35,51,29,58,28,63,15,64])
	shape("g",[12,48,15,40,24,37,34,42,28,46,30,52,24,59,14,56])
	shape("c",[12,49,15,41,22,39,27,41,20,43,17,49])
	shape("i",[13,52,28,53,29,59,22,65,14,60])
	stroke("r",[15,57,23,61,28,56],2)
	for i in [14,18,22,25]:
		shape("p",[i,53,i+3,53,i+2,57+(i%3)])
		dot("a",i+1,60,1,2)
	stroke("i",[13,46,17,49],2)
	stroke("i",[20,49,26,46],3)
	if not blink:
		dot("t",14,47,2,2)
		dot("y",21,48,3,2)
	shape("d",[15,41,17,37,28,34,39,39,36,46,43,50,33,49,28,42,22,44,23,39])
	stroke("m",[18,38,27,36,35,40])

# The lost dead man turns a creased map over and over. His own mark is on
# the back, just out of his line of sight.
func _lost()->void:
	seam("d",[39,51,37,63,28,77],7)
	seam("v",[47,52,54,65,50,79],8)
	stroke("m",[45,54,52,65,49,75],3)
	dot("z",46,74,8,3)
	dot("b",26,73,8,2)
	boots(27,82,false)
	boots(51,83,true)
	offset(0,lift)
	shape("e",[30,34,46,28,55,32,56,51,70+echo,64,58,63,60,68,45,61,37,59,28,66,32,53,25,42])
	shape("h",[39,34,51,31,52,47,62+echo,62,47,54,41,56])
	shape("g",[36,35,47,32,40,44,39,54,30,60])
	shape("a",[31,31,40,35,33,49,29,45])
	shape("r",[33,34,39,35,35,37,34,46,31,43])
	stroke("m",[30,51,40,54,48,60,54,60])
	dot("y",44,54,2,2)
	dot("p",46,56,2)
	shape("g",[45,33,47,38,53,36,50,44,38,48])
	shape("m",[22,27,29,19,47,21,49,31,40,36,36,41,30,38,27,33])
	offset(-look,lift+2*look)
	shape("h",[28,17,44,16,47,24,41,30,35,34,27,31,22,26])
	shape("c",[24,20,38,18,37,23,33,27,33,32,24,29])
	el("e",28,24,4,3)
	dot("L",26,24,2,2)
	dot("e",22,23,2,3)
	stroke("u",[24,28,30,30,33,28])
	for j in 3:dot("i",25+3*j,28+j%2,1,3)
	shape("m",[34,19,47,21,49,25,46,32,43,30,40,36,36,34,38,26,34,30])
	stroke("z",[41,22,40,30,38,31])
	# Moth-eaten, overlarge travelling hat.
	shape("i",[14,22,23,16,22,6,35,3,42,7,44,13,55,15,53,19,41,22,31,20,24,23])
	shape("v",[17,20,25,16,23,7,34,5,40,8,44,15,50,16,44,18,33,17])
	shape("m",[23,7,34,5,27,9,29,16,24,14])
	stroke("b",[24,14,34,14,42,12],3)
	stroke("z",[17,21,27,17,32,17])
	dot("y",37,12,3,2)
	medal(43,15)
	# Paper creases and a crimson route, carried up to the chin.
	var yy:=wind*2
	offset(-look,lift+yy)
	shape("b",[6,34,15,37,22,35,34,41,29,58,20,53,14,56,10,51])
	shape("p",[6,33,15,36,22,34,34,40,29,56,20,51,14,54,10,50])
	shape("a",[15,36,22,34,20,51,14,54])
	stroke("w",[7,35,12,49])
	stroke("b",[16,37,16,42,14,50])
	stroke("r",[11,40,14,43,19,40,25,46])
	stroke("r",[22,47,26,43])
	stroke("o",[23,39,28,41])
	dot("b",16,47,3)
	dot("g",9,45,4,4)
	dot("c",9,45,3,2)
	offset(0,lift)
	seam("h",[51,35,49,49,35,47+yy],7)
	stroke("g",[50,34,48,47,35,45+yy],3)
	stroke("e",[43,42+yy,42,49+yy],3)
	dot("o",42,45+yy,2,2)
	el("g",32,46+yy,4,3)
	dot("c",29,44+yy,5,2)

# Thread runs from her mouth to the needle. A tiny tremor pulls it taut.
func _widow()->void:
	shape("d",[37,36,54,35,58,53,69,72,65,79,56,81,40,83,26,82,19,79,26,65])
	shape("v",[37,44,49,40,44,60,47,70,40,80,31,81,30,78,24,79])
	shape("m",[40,42,50,46,43,68,37,76,34,74])
	shape("u",[53,43,59,55,61,70,66,76,57,78,49,75,54,66])
	for j in 5:
		stroke("z",[26+j*7,77-j%2*2,32+j*7,78-j%2*2])
		dot("a",28+j*7,76,2)
	dot("v",29,82,19,2)
	# A large bun held by funerary pins.
	offset(0,lift)
	el("v",56,18,10,10)
	el("z",56,17,8,8)
	el("m",57,16,5,6)
	stroke("a",[50,14,54,11,59,13])
	stroke("b",[49,25,70,9],2)
	medal(69,9)
	shape("r",[42,26,55,24,61,28,68,43,66,61,59,53,57,60,49,50,29,48,22,37])
	shape("s",[45,28,57,30,62,35,62,43,53,39,43,46,30,43])
	shape("l",[61,39,64,42,66,54,60,49,57,55,49,49])
	for i in 4:stroke("o",[56+i*2,32+i,58+i*2,38+i])
	stroke("i",[53,41,55,52,46,63],7)
	stroke("v",[53,41,55,52,46,63],5)
	stroke("b",[52,42,53,53,48,59],2)
	dot("p",44,59,6,5)
	stroke("a",[43,60,40,54,40,48],2)
	stroke("a",[46,58,45,53],2)
	offset(-look,lift+look)
	shape("z",[25,18,35,10,46,15,48,22,40,35,34,38,25,34,23,29,19,28])
	shape("p",[25,17,34,13,43,21,37,31,31,36,24,31,23,28,19,28])
	stroke("m",[22,29,31,31,36,29],2)
	for i in 4:stroke("r",[24+3*i,28+i%2,25+3*i,32+i%2])
	dot("v",24,23,3,3)
	stroke("i",[30,23,38,22],2)
	if not blink:
		el("v",33,25,3,2)
		dot("y",32,24,2,2)
	stroke("z",[29,28,34,28])
	shape("m",[20,21,21,14,31,8,40,7,51,14,53,25,49,31,47,39,40,32,41,23,36,15,23,25])
	shape("a",[20,20,23,14,34,8,44,11,50,18,46,23,39,14,32,15,27,20])
	stroke("p",[23,16,32,11,37,11])
	stroke("z",[43,19,45,24,43,30,46,34],2)
	stroke("a",[49,19,48,29,54+echo,37])
	rose(48,18)
	# She signs with one hand and makes a long stitch with the other.
	offset(0,lift)
	var x:=15+wind*2
	var y:=47+echo
	seam("v",[32,41,26,56,x+1,y+3],6)
	stroke("m",[28,48,25,53,x+2,y+1],2)
	dot("a",x-3,y-3,7,7)
	dot("p",x-3,y-4,3,6)
	stroke("p",[x,y-2,x-4,y-8,x-4,y-10],2)
	stroke("p",[x+1,y,x+4,y-4],2)
	stroke("q",[x-1,y-8,x+2,y+3])
	stroke("t",[x-1,y-8,22,41+wind*2,29-look,31+look])
	medal(41,43)

# Her bouquet is the only part of the gown with any colour left.
func _bride()->void:
	var trail:=echo*2
	shape("j",[36,28,55,15,60,32,58,41,69+wind,49,64+trail,50,67+wind,58,77+wind,65,67+trail,63,65+trail,68,51,59])
	shape("n",[46,19,53,17,58,32,55,42,62+wind,48,60+trail,54,69+wind,60,65+wind,60,51,52])
	stroke("q",[56,21,58,31,57,40,66+wind,48])
	for j in 3:dot("q",64+wind+3*j,56+j*3,2,2)
	shape("k",[38,35,49,34,49,47,57,54,61,68,74,79,60,81,46,83,30,84,17,79,22,66,31,53])
	shape("n",[40,46,52,44,53,50,64,70,72,77,60,77,52,71,54,79,35,81,21,77,26,66])
	shape("q",[37,47,46,46,39,69,48,77,32,77,33,72,22,74,30,54])
	shape("w",[37,48,33,62,30,62,30,67,25,70])
	shape("q",[49,49,59,65,54,62,66,75,55,73,50,62])
	shape("k",[43,50,46,65,43,61,45,71,42,67])
	stroke("a",[21,76,28,79,34,79,41,80,50,77])
	for i in 6:dot("p",23+i*5,77+roundi(2.*sin(i*.63)),2,2)
	dot("n",37,82,7,2)
	offset(0,lift)
	shape("j",[30,16,49,10,56,20,53,31,60+wind,47,53,43,50,49,35,35,27,36])
	stroke("m",[50,20,49,31,54+echo,39,56+wind,38])
	shape("k",[34,30,45,29,51,35,46,44,52,48,45,51,34,47,35,42,30,36])
	shape("q",[34,32,47,32,42,44,39,48,32,39])
	dot("r",36,43,10,3)
	stroke("s",[42,45,46+wind,55,53+echo,60],2)
	# Single bowed face, in profile.
	offset(-look,lift+look)
	shape("a",[25,16,34,9,46,15,46,24,41,29,41,33,36,34,34,30,28,29,24,24])
	shape("w",[25,18,36,14,39,18,35,26,30,29,25,24])
	dot("x",26,24,3,1)
	stroke("v",[26,20,30,21,34,19],2)
	if not blink:
		dot("j",29,21,3,3)
		dot("g",29,23,2)
		dot("w",30,21)
	dot("m",26,26,2)
	shape("v",[22,17,27,9,40,7,51,17,49,27,44,29,46,35,39,32,36,24,35,16,30,19,31,15,23,21])
	shape("m",[23,15,28,11,37,10,33,15,28,15,24,19])
	stroke("z",[38,16,39,27,43,31],2)
	shape("n",[20,16,27,8,41,5,51,10,56,19,55+wind,35,61+echo,48,51+echo,40,46,30,45,18,36,13])
	shape("q",[21,14,30,7,41,6,48,10,54,19,52,32,46,16,40,13])
	stroke("w",[24,13,36,7,43,7,49,12])
	for i in [0,1,2,3]:
		dot("w",47+i,24+i*4,2,2)
	rose(39,12)
	rose(46,17)
	stroke("p",[40,27,38,31,33,33])
	medal(35,35)
	offset(0,lift)
	seam("n",[48,35,49,43,31,45+wind],5)
	stroke("q",[47,36,48,42,33,44+wind],3)
	# Bouquet, ribbons and hands
	offset(0,lift+wind)
	stroke("e",[24,39,34,52],3)
	stroke("r",[30,45,29,53,24+echo,57],2)
	stroke("g",[22,40,18,33,29,39,30,31],3)
	rose(27,35)
	rose(20,39)
	rose(29,41)
	dot("a",29,44,5,4)
	dot("w",27,44,5,2)

# A reflection that has slipped away from its owner.
func _shade()->void:
	var drift:=wind+echo
	shape("i",[36,57,56,62,49,73,58,77,75,79,56,84,24,84,11,81,30,78,19+drift,74,41,72])
	shape("u",[37,66,49,65,44,74,64,80,26,81,42,78,31,74])
	stroke("k",[13,81,24,82,43,82])
	offset(wind,lift*2)
	shape("i",[28,28,33,15,42,11,55,14,60,26,53,37,63,38,72+echo,56,60,49,66+echo,70,52,60,47,76,38,78,30,69,34,51,24,58,31,44,23,45,32,35])
	shape("u",[28,28,35,16,44,12,55,15,60,24,54,31,47,35,59,42,65,52,56,46,55,55,44,50,43,65,35,70,38,58,35,53,38,40,33,37])
	shape("j",[28,27,33,16,41,12,55,14,45,16,36,22,34,30,31,29])
	stroke("k",[33,19,40,14,47,13])
	shape("i",[29,29,36,23,48,24,43,33,35,38,31,36])
	if not blink:
		el("L",34,29,1,2)
		el("c",40,28,1,3)
		dot("w",39,27)
	stroke("k",[36,36,43,35,51,29])
	shape("j",[27,37,35,33,45,38,57,35,45,44,36,41])
	stroke("g",[31,36,38,38,46,39])
	stroke("k",[50,39,57,45,60+echo,54])
	stroke("g",[38,52,35,60,39,68])
	seam("u",[47,40,42,50,25,46+echo],6)
	stroke("j",[44,42,40,48,25,45+echo],3)
	el("u",22,45+echo,5,4)
	for j in 4:
		var y:=43+j*2+echo
		seam("j",[21,y,12+j*2,y-2,6+j*2,y-7+wind],1)
		dot("c",5+j*2,y-8+wind,2,2)
	for j in 3:
		var x:=57+j*6+echo
		var y:=30+j*2+wind*2
		stroke("j",[x,y,x+1,y-6,x+4,y-10],2)
		dot("c",x+3,y-11,2)

func _baby()->void:
	# A kneeling ghost, both arms clamped around a patched hare.
	shape("m",[20,58,61,51,69,73,60,77,66,81,48,84,32,81,25,84,15,82,19,77,11,69])
	shape("a",[22,55,59,55,65,73,55,76,57,79,45,81,24,77,19,82,20,74,13,70])
	shape("p",[21,61,44,63,52,78,34,76,28,69,23,76,14,69])
	stroke("z",[24,70,32,75,39,77])
	offset(wind,lift*2)
	shape("p",[20,46,36,43,61,48,64,58,55,72,28,68])
	el("v",39,37,24,23)
	el("n",39,37,23,22)
	# A hood with scalloped lace over a head much too large for the blanket.
	for j in 11:
		var a:=j*.31
		var x:=39-roundi(23.*cos(a))
		var y:=36-roundi(21.*sin(a))
		el("a",x,y,5,5)
		el("p",x-1,y-2,4,4)
		dot("w",x-2,y-4,4,2)
	for j in 2:
		var x:=17+43*j
		stroke("r",[x,36,x+6*j,53,x+12*j+echo,58],3)
		rose(x,37)
	el("v",36,39,19,18)
	el("a",35,41,17,16)
	el("p",32,42,14,13)
	shape("m",[18,36,23,26,31,22,42,23,50,30,51,40,44,35,39,32,40,39,32,34,29,29,23,38])
	stroke("z",[45,31,39,26,32,25,27,29])
	shape("i",[15,32,30,36,54,31,52,43,34,46,16,43])
	stroke("v",[17,35,30,39,47,37,52,34],2)
	stroke("m",[18,41,27,43,35,42])
	for j in 4:stroke("z",[20+j*7,37+j%2,22+j*7,41+j%2])
	el("i",29,50,6,4)
	shape("r",[22,50,32,47,31,55,24,61,14,60,8+echo,53,9+echo,48,17,54])
	stroke("s",[29,51,22,57,16,57,10+echo,53],4)
	stroke("t",[28,50,21,55,15,55,10+echo,50],2)
	dot("x",16,54,3)
	# Cloth rabbit.
	offset(wind,echo)
	seam("b",[43,58,38,48],4)
	seam("b",[50,58,53,45,56,42],4)
	el("l",47,63,9,9)
	el("o",46,61,8,7)
	el("b",45,60,6,5)
	stroke("i",[40,58,44,62])
	stroke("i",[40,62,44,58])
	dot("y",48,58,3,3)
	dot("p",44,63,3,2)
	dot("r",43,68,7,4)
	seam("a",[59,56,61,64,51,69],6)
	stroke("p",[58,55,59,62,53,66],2)
	shape("m",[32,58,43,67,46,74,26,70,21,66])
	stroke("p",[26,64,34,68,40,68],5)
	dot("w",39,66,4,4)

# The gravedigger's weight rests on the shovel as he counts his unlit lamps.
func _digger()->void:
	var sweep:=echo*2
	shape("i",[30,28,54,25,67,38,68,50,79,62+sweep,66,59,72,70,80,75+sweep,66,73,72,80,58,76,49,80,35,74,23,78,28,67,21,70])
	shape("e",[37,32,52,29,63,35,65,47,62,43,64,55,74,65+sweep,62,60,62,66,68,72+sweep,59,69,59,74,35,72])
	shape("h",[54,35,60,37,59,44,66,54,58,50,61,60,56,56,52,44])
	shape("r",[58,38,62,47,66,52,68,59,77+echo,66,68,63,60,54])
	dot("s",66,57,3,3)
	seam("v",[41,53,33,68,31,77],9)
	seam("d",[47,51,56,63,57,78],10)
	stroke("m",[51,62,54,72,54,79],2)
	dot("o",50,66,11,2)
	dot("b",50,70,11,2)
	dot("b",28,72,10,2)
	boots(30,83,false)
	boots(57,83,true)
	offset(0,lift)
	shape("d",[28,31,50,23,57,34,51,48,57,63,61,73,48,67,41,60,31,71,26,63,29,49,22,41])
	shape("m",[29,35,45,30,44,42,39,51,33,53,32,62,26,64])
	shape("r",[34,35,44,31,38,39,36,53,33,52])
	shape("e",[48,28,56,29,51,48,57,66,49,62,40,42])
	stroke("g",[49,30,44,41,47,54,53,63],2)
	stroke("b",[28,51,42,49,52,46],5)
	stroke("o",[30,50,43,48])
	medal(37,50)
	for j in 4:dot("y",40,36+3*j,2,2)
	# A votive taper is pinned to each sleeve.
	shape("e",[24,31,35,25,54,25,67,38,58,35,62,40,46,36,32,28,18,40])
	shape("h",[24,31,36,26,52,26,62,33,48,31,45,34,32,28,24,35])
	stroke("o",[44,34,52,32,62,36],2)
	stroke("y",[43,33,53,31,60,34])
	for j in 6:
		dot("o",50+2*j,34+j/3,1,4+j%3)
		dot("p",50+2*j,38+j/3+j%3)
	# Low face under an asymmetrical coffin-shaped hat.
	offset(-look,lift+look)
	shape("i",[23,14,48,13,52,23,52,31,45,29,46,34,27,33,22,27])
	shape("g",[28,19,42,15,43,25,37,28,36,33,27,34,26,29,22,28])
	shape("a",[25,19,39,17,39,25,34,28,34,31,27,33,28,27,22,27])
	shape("p",[25,21,34,19,32,24,35,26,28,28,28,25,23,27])
	el("i",33,23,4,3)
	dot("i",24,22,3,3)
	dot("s",31,22,3,3)
	if not blink:dot("f",31,23,2)
	stroke("d",[27,28,34,29,37,26])
	for i in 4:dot("i",28+i*2,28,1,3)
	shape("m",[40,21,47,17,49,22,53,30,48,28,50,32,41,27,38,32])
	stroke("z",[43,20,43,25,48,29])
	shape("i",[12,26,20,19,18,9,37,3,45,5,47,14,57,15,52,19,34,21,19,25])
	shape("u",[14,24,21,20,19,9,35,5,44,6,46,15,52,16,33,19])
	shape("j",[19,10,32,5,40,6,32,8,32,15,24,17])
	stroke("m",[16,23,30,18,52,16])
	stroke("r",[21,17,36,12,46,11],3)
	stroke("o",[20,19,37,14,45,13])
	medal(41,12)
	dot("q",40,9,2)
	# Long, tarnished iron spade planted at the foot.
	offset()
	seam("b",[14,32,21,70],4)
	stroke("o",[12,32,19,68],1)
	seam("b",[14,31,8,27,7,23,17,21,19,25,14,31],2)
	stroke("y",[7,22,16,20])
	shape("i",[12,67,31,64,30,77,22,84,14,78])
	shape("k",[13,68,29,66,29,76,22,82,15,77])
	shape("n",[13,68,19,68,22,80,16,76])
	shape("j",[22,71,29,66,27,76,23,80])
	stroke("q",[14,70,16,76,21,80])
	stroke("m",[19,61,22,76],3)
	dot("y",19,63,3)
	seam("e",[28,36+lift,24,47+lift,15,40],7)
	stroke("g",[25,35+lift,22,43+lift,15,38],2)
	dot("p",12,37,7,5)
	for j in [13,16]:stroke("l",[j,38,j+1,42])
	# Lamp swings on an articulated bronze chain.
	var mx:=39+wind
	var my:=47+lift
	seam("u",[55,37+lift,51,46+lift,mx,my],8)
	stroke("h",[53,37+lift,50,44+lift,mx,my-2],3)
	stroke("o",[44+wind,my-4,46+wind,my+3],3)
	dot("p",mx-4,my-2,7,5)
	for j in 3:dot("z",mx-4+j*2,my+1,1,3)
	var lamp:=mx+echo
	stroke("o",[mx,my,lamp,my+10],2)
	stroke("y",[mx,my+3,lamp,my+5])
	offset(lamp-39,my-47)
	shape("i",[32,60,39,55,46,60,44,70,39,74,34,70])
	shape("s",[34,60,44,60,42,69,36,69])
	el("y",39,65,3,4)
	shape("f",[36,66,39+wind,60,42,66,39,69])
	dot("w",38,65,2,3)
	stroke("o",[33,59,39,55,45,59])
	dot("y",34,70,9)
	dot("o",38,73,3,2)
