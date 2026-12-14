extends RefCounted
## Each guest is assembled on an integer 42×42 grid. Features share an
## origin with the face; only cloth, props and gaze lag the main gesture.
const COLORS:={
	"#":"171524","D":"2f243e","d":"45304a","m":"755061","b":"ac6d6e","n":"dda193",
	"p":"ffc8ab","P":"ffe2c4","w":"fff4dc","W":"fffbf2","x":"f78d86",
	"R":"69213b","r":"ac294a","t":"e9475d","T":"ff9c7d","o":"b86747","y":"f5b548","Y":"fff59b",
	"u":"2a2b4d","k":"494771","s":"776d9b","l":"aaa3c9","v":"d2cee1","q":"eeeef1",
	"g":"204152","G":"366373","a":"579ca2","A":"95d3c1","L":"caffde"
}
const BOB:=[0,0,0,1,1,1,1,0,0,0,0,0]
const LAG:=[0,1,1,2,2,2,1,1,0,0,-1,-1]
var im:Image
var pen:Dictionary={}
var tick:=0
var nod:=0
var lift:=0
var turn:=0
var blink:=false

func stamp(x:int,y:int,rows:Array)->void:
	for j in rows.size():
		var row:String=rows[j]
		for i in row.length():
			var key:=row[i]
			if key!=".":im.set_pixel(x+i,y+j,pen[key])

func mark(x:int,y:int,key:String,width:=1,height:=1)->void:
	im.fill_rect(Rect2i(x,y,width,height),pen[key])

func frame(id:String,t:int)->Image:
	if id!="imp":return preload("res://future/vesper_folk.gd").new().portrait_frame(id,t)
	im=Image.create(42,42,false,Image.FORMAT_RGBA8)
	for k in COLORS:pen[k]=Color(COLORS[k])
	tick=t
	nod=BOB[t]
	turn=int(t in [3,4,5,6])
	lift=LAG[(t+8)%12]
	blink=t==9
	imp()
	# Paint a contiguous ink silhouette once after all moving parts meet.
	var bytes:=im.get_data()
	for i in range(43,42*41-1):
		if bytes[i*4+3]==0:continue
		for offset in [-42,1,-1,42]:
			if bytes[(i+offset)*4+3]==0:mark((i+offset)%42,(i+offset)/42,"#")
	im.resize(252,252,Image.INTERPOLATE_NEAREST)
	var out:=Image.create(256,256,false,Image.FORMAT_RGBA8)
	out.blit_rect(im,Rect2i(0,0,252,252),Vector2i(2,4))
	return out

func imp()->void:
	# Narrow rump, baggage slung behind, one shoulder higher than the other.
	stamp(10,28,[
		"......oooyoooooo",
		".....oyoyyooRyrrR",
		".....oooyyooRdDrR",
		".....ooyoyoRRdddd",
		"....mRoobooRddmmdd",
		"....mRrrRddDdmmdDD",
		"...mDdRRddddmmDdD",
		"...dmmddD...dmmdd",
		"..DmmD.......dmmd",
		"..nnp.........ppn",
		".ddDD.........DDDd",
		"dmmdD.........dmmdd",
		"DDDDD.........DDDDD"
	])
	var tail:int=LAG[tick]
	stamp(24+tail,24+nod,[
		"...RRRrrr",
		"RrrrtttR",
		"rrttrrrrRRr",
		"rrrrRrrrR",
		"RRRR..rrr",
		".......rrr"
	])
	stamp(12,22+nod,[
		"......DddddddD",
		"....Rrttrrrrrrr",
		"...RRrrrttrrRRR",
		"...RrrrRRRRRmDD",
		"...mdqooooddmmd",
		"...dmqvbyombmdD",
		"...DdmqvooybddDl",
		"....DmqlvoobDlv",
		"......DvlvvlvlD"
	])
	stamp(22,28+nod,[
		"..vvllll",
		".wWwWwWwn",
		".npppppn",
		"RrrrrrrrR",
		"nPPPPpnnn",
		"nPPppppnn",
		".pppppnn",
		"..nnnnn"
	])
	stamp(4,22+nod,[
		"......mmmd",
		".....dmmmdD",
		"....dmmmdd",
		"...DmmmdD",
		"..dmmddD",
		"..dmmDd",
		"...DD"
	])
	var x:=6-turn
	var y:=2+nod
	stamp(x,y,[
		"....ddd..............ddd",
		"...ddmdD............DmmdD",
		"..Dmd.................DmdD",
		".Dmmd...ooyyyoooooo...DmmdD",
		".Dmmd..oyYYYYyoyyyoo..DmmdD",
		".DdmddooyyyyooyyyyoooddmddD",
		"..DdmDoyyyyyyyyyyooooDmddD",
		"...DDoyyyyyooyyyoooooDDdooo",
		"...oyyyyooooooooyyoooooooyoo",
		"..oyyooobbbooooooooooooooooob",
		"..ooobbbbbbbboooobbbbbooooooob",
		".oobbbddddddbbbbbbbbddboooooob",
		".obbdmmdmdddddddmmddmdboooooob",
		".bdmmdddmdmdmmddddmddmdbooooob",
		".ddmddmmdmdmdmmdmdddmmdDboooob",
		".dDddDmDmmdDdmmdmmDddmDbbboobb",
		".ddmmDmmmmDmmmmDmmdmmDdpb.bbbo",
		".dDmmmmmmmmmmmmmmmdmmdbo",
		".dDmmmmmmmmmmmmmmmdmmdo",
		".dDmmmmmmmmmmmmmmmdmmD",
		"..DmmmmmmmmmmmmmmmDmD",
		"..dmmbmmmmmmmmmmbmmDd",
		"...dmmbmmmmmmmmbmmdD",
		"....dmmmmbbbbbmmmdD",
		"......DDmmmmmmmDD",
		"........RRrrrRR"
	])
	stamp(x+19,y+16,["...obpnn","..bbppn",".ddmnb",".ddbb"])
	stamp(x+26,y+16+tail,[".oy","oyYy","yyyyo",".obo"])
	for i in [x+3,x+12]:
		if blink:mark(i,y+19,"#",5)
		else:stamp(i,y+16,[".###.","#yyY#","#Ywy#","#Yyy#","#yyo#",".###."])
	stamp(x+6,y+21,["#...#..#",".###.##.","..W....."])
	stamp(4,23+lift,[
		"..o",
		".yYy",
		".yyo",
		"..o",
		"..b.b",
		".bnnbb",
		"..bmm"
	])
