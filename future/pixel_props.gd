extends RefCounted
## Shared, unfiltered miniatures. Source portraits stay untouched. The
## wager emblems are drawn on a 28-pixel grid, including the gifts.
const Players=preload("res://future/pixel_cast.gd")
const I=preload("res://core/table_items.gd")
const ROOT:="res://assets/night/"
const PALETTE:={
	"o":"18131f","n":"332134","m":"66384a","r":"b43a51","p":"ff9273",
	"b":"805032","g":"c18745","y":"f4c26c","w":"fff1ba",
	"a":"605779","l":"adabb9","t":"4b8592","c":"8ce3cf","s":"dfe8db"
}
const ALIASES:={
	"沙漏":I.GLASS,"侧门铜钥匙":"钥匙","桌角钥匙":"钥匙","盗贼手套":I.GLOVE,
	"送葬钩":I.HOOK,"磨刀石":I.FILE,"错印勘误章":I.STAMP,"退件戳":I.STAMP,
	"职业骗子手册":"账本","手语基础教学":"账本","空白证词":"纸","寂宴印":I.STAMP,
	"铁扣腕带":"腕带","镜背银扣":"腕带","愚者的盾牌":"盾","守门人的门闩":"门闩",
	"止摆销":"门闩","锈迹斑斑的袖剑":"短刃","苦艾药膏":"药膏","旧章余灰·悔笔":"笔"
}
const EXTRA:=["钥匙","地图","账本","纸","笔","腕带","盾","门闩","短刃","药膏","备用止血包","干粮","宴杯","驿站铜铃"]
static var cache:={}
static var colors:={}
static var symbols:={}
static var suits:={}
var art:Image

static func icon(key:String,extent:=64)->Texture2D:
	var token:=key+"/"+str(extent)
	if cache.has(token):return cache[token]
	var file:=ROOT+key+".png"
	if not FileAccess.file_exists(file): return null
	var img:=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(file))!=OK:return null
	img.convert(Image.FORMAT_RGBA8)
	var size:=Vector2(img.get_size())
	var scale_:=float(extent)/maxf(size.x,size.y)
	img.resize(maxi(1,roundi(size.x*scale_)),maxi(1,roundi(size.y*scale_)),Image.INTERPOLATE_LANCZOS)
	var last:=img.get_size()-Vector2i.ONE
	for y in img.get_height():
		for x in img.get_width():
			var ink:=img.get_pixel(x,y)
			if ink.a<.39:
				img.set_pixel(x,y,Color.TRANSPARENT)
				continue
			var value:=(Vector3(ink.r,ink.g,ink.b)*1.08+Vector3(.015,.0,.039)).snapped(Vector3(.073,.069,.084))
			var pixel:=Color(value.x,value.y,value.z,1.)
			if x==0 or x==last.x or y==0 or y==last.y or img.get_pixel(x-1,y).a<.39 or img.get_pixel(x+1,y).a<.39 or img.get_pixel(x,y-1).a<.39 or img.get_pixel(x,y+1).a<.39:
				pixel=pixel.lerp(Color("#261b2c"),.53)
			img.set_pixel(x,y,pixel)
	cache[token]=ImageTexture.create_from_image(img)
	return cache[token]

static func portrait(key:String)->Texture2D:
	if Players.TONES.has(key):return Players.frame(key,0,0)
	return icon("bell_keeper" if key=="watchman" else key,72)

static func suit(id:int)->Texture2D:
	if suits.has(id): return suits[id]
	# Club, diamond, heart, spade. One shared white mask per suit.
	const HALF:=[
		[2,3,3,3,2,5,6,6,6,5,2,1,2,3],
		[0,1,2,2,3,4,5,5,4,3,2,2,1,0],
		[4,5,6,6,6,6,6,5,5,4,3,2,1,0],
		[0,1,2,3,4,5,6,6,6,5,2,1,2,3]]
	var image:=Image.create(13,14,false,Image.FORMAT_RGBA8)
	for y in 14:
		var radius:int=HALF[id][y]
		for x in range(-radius,radius+1):
			if id==2 and y<2 and absi(x)<2-y:continue
			if id in [0,3] and y==9 and x==0:continue
			image.set_pixel(x+6,y,Color.WHITE)
	suits[id]=ImageTexture.create_from_image(image)
	return suits[id]

static func item(name_:String)->Texture2D:
	var id:String=ALIASES.get(name_.trim_prefix("精制·"),name_.trim_prefix("精制·"))
	if symbols.has(id):return symbols[id]
	if not I.SHORT.has(id) and id not in I.GIFTS and id not in EXTRA:return null
	if colors.is_empty():
		for code in PALETTE:colors[code]=Color(PALETTE[code])
	var tool:=new()
	tool.art=Image.create(28,28,false,Image.FORMAT_RGBA8)
	tool.glyph(id)
	var rim:=tool.art.duplicate() as Image
	for y in range(1,27):
		for x in range(1,27):
			if tool.art.get_pixel(x,y).a==0.:continue
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if tool.art.get_pixel(x+d.x,y+d.y).a==0.:rim.set_pixel(x+d.x,y+d.y,colors.o)
	symbols[id]=ImageTexture.create_from_image(rim)
	return symbols[id]

func box(key:String,x:int,y:int,w:=1,h:=1)->void:
	art.fill_rect(Rect2i(x,y,w,h),colors[key])

func line(key:String,x:int,y:int,u:int,v:int,w:=1)->void:
	var count:=maxi(maxi(absi(x-u),absi(y-v)),1)
	for i in count+1:
		box(key,roundi(lerpf(x,u,float(i)/count)),roundi(lerpf(y,v,float(i)/count)),w,w)

func disk(key:String,x:int,y:int,r:int)->void:
	for j in range(-r,r+1):
		var rad:=roundi(sqrt(float(r*r-j*j)))
		box(key,x-rad,y+j,1+2*rad)

func eye(x:int,y:int)->void:
	box("s",x-4,y-1,9,3)
	box("w",x-3,y-2,7,5)
	disk("r",x,y,2)
	box("o",x,y-1,1,3)
	box("w",x-1,y-1)

func glyph(id:String)->void:
	match id:
		I.COIN,"腕带":
			disk("b",14,15,10)
			disk("y",14,13,10)
			disk("g",14,13,8)
			disk("b",14,14,6)
			disk("y",14,13,5)
			box("n",12,11,5,5)
			line("w",6,10,11,5,2)
			if id=="腕带":
				line("m",4,17,20,6,4)
				disk("l",15,13,5)
				disk("c",15,12,3)
				box("s",14,10,2,2)
		I.TICKET,I.WRIT,"地图","账本","纸":
			box("g",4,5,20,18)
			box("w",4,5,18,16)
			for n in 3: box("b",7,9+4*n,9,1)
			box("r",18,5,2,17)
			if id==I.TICKET:
				box("n",4,12,2,3)
				for n in 4: box("g",16,6+n*4,1,2)
				box("p",18,9,2,4)
			elif id=="账本":
				box("m",4,4,19,18)
				box("r",5,4,3,18)
				eye(15,13)
			elif id=="地图":
				line("t",6,15,17,7,2)
				line("r",14,12,21,19,2)
				line("r",14,19,21,12,2)
			elif id==I.WRIT:
				disk("r",17,18,5)
				box("p",15,15,4,2)
		I.SCOPE,I.FILE,"短刃","笔":
			line("b",4,20,19,5,4)
			line("s",3,19,18,4,3)
			if id==I.SCOPE:
				line("g",11,9,17,3,7)
				line("y",10,9,16,3,4)
				line("n",15,3,22,10,3)
				line("c",18,3,23,8,2)
				line("y",5,16,10,21,2)
			elif id==I.FILE:
				for n in range(5,17,3): line("a",n,18-n+5,n+3,21-n+5)
				line("g",18,5,22,1,3)
			elif id=="短刃":
				line("n",3,19,7,15,4)
				line("y",4,12,14,22,2)
			else: line("r",12,10,19,3,5)
		I.GLOVE,I.LEFT_HAND:
			var tint:="y" if id==I.LEFT_HAND else "s"
			box("m",8,13,13,11)
			box(tint,7,12,14,9)
			line(tint,3,11,8,17,3)
			for i in 4:
				var x:=6+4*i
				var y:int=[6,3,4,7][i]
				box(tint,x,y,3,9)
				box("g" if id==I.LEFT_HAND else "l",x+2,y+2,1,6)
			box("g",8,21,12,2)
			if id==I.LEFT_HAND:eye(14,15)
			else: disk("r",14,16,2)
		I.GLASS:
			box("g",13,4,3,19)
			box("y",9,22,11,2)
			line("w",3,9,23,5,2)
			for x in [6,21]:
				var h:=9 if x==6 else 6
				line("l",x,h,x-4,h+8)
				line("l",x,h,x+4,h+8)
				box("g",x-4,h+8,9,2)
				box("y",x-2,h+10,5,1)
			disk("r",14,7,2)
		I.FUTURE,"药膏":
			disk("l",14,16,9)
			disk("t",14,17,8)
			box("c",10,4,9,5)
			box("g",10,3,9,3)
			box("s",7,12,2,5)
			if id==I.FUTURE:eye(15,16)
			else:
				box("p",14,13,2,9)
				box("p",11,16,8,2)
		I.CROWN:
			for i in range(3,24):
				var h:=5+mini(i-3,13-i) if i<13 else 5+mini(i-13,23-i)
				box("y",i,h,1,18-h)
			box("g",4,17,19,4)
			box("w",4,18,19,1)
			disk("r",13,14,3)
		I.PURSE:
			disk("b",14,16,9)
			disk("g",13,15,8)
			box("m",9,3,11,5)
			box("y",8,8,12,2)
			disk("w",14,16,4)
			disk("y",14,17,3)
		I.HOOK,"钥匙":
			if id=="钥匙":
				line("g",8,9,21,22,3)
				line("y",19,20,23,16,2)
				line("y",15,16,18,13,2)
				disk("w",8,8,6)
				disk("n",8,8,3)
			else:
				disk("s",18,6,4)
				disk("n",18,6,2)
				box("s",17,9,3,12)
				line("l",17,20,13,23,3)
				box("s",8,22,6,3)
				line("s",7,21,6,14,3)
				line("s",6,14,11,17,2)
				box("g",14,10,9,2)
		I.COFFIN,"盾":
			for n in range(4,24):
				var r:=mini(8,4+mini(n-4,(23-n)/2))
				if id=="盾":r=mini(10,24-n)
				box("g",14-r,n,2*r+1)
				box("n",16-r,n,maxi(1,2*r-3))
			if id=="盾":eye(14,12)
			else:
				box("w",13,7,3,14)
				box("w",9,11,11,2)
		I.JOKE:
			# A torn court mask with a curled fool's cap.
			for n in 13:
				var w := 9 - maxi(0,n-6)
				box("g",14-w,11+n,2*w+1)
				box("w",14-w,11+n,2*w)
			for x in [6,14,22]:
				var k := 3 if x==14 else 6
				line("m",x,k,clampi(x,8,20),10,4)
				disk("y",x,k,2)
				box("w",x-1,k-1)
			box("r",5,10,19,2)
			for x in [8,16]:box("n",x,14,4,2)
			box("r",10,18,9)
			box("r",12,19,5,2)
			box("r",8,17,2)
			box("r",19,17,2)
		I.DREAM:
			# A crescent cradling an eyelid.
			disk("g",14,14,11)
			disk("n",14,14,10)
			disk("c",14,14,9)
			disk("a",16,12,8)
			eye(15,14)
			box("y",18,2,1,7)
			box("w",16,5,5,1)
			box("w",7,10)
			box("w",20,19)
		I.WEEPING:
			box("b",5,3,18,22)
			box("g",5,3,17,21)
			box("w",6,4,15,19)
			for x in [7,10]:box("o",x,6,1,4)
			box("o",8,5,2)
			box("o",8,8,2)
			disk("n",14,10,3)
			for x in [11,17]:disk("n",x,14,3)
			box("n",13,13,3,6)
			box("n",12,19,5)
			box("p",13,9,2)
			line("t",19,16,19,21,2)
			disk("t",20,22,3)
			disk("c",19,21,2)
			box("s",18,20,2)
		I.OBIT:
			box("g",6,3,16,21)
			box("n",7,4,14,19)
			line("w",9,18,13,7,2)
			line("w",13,7,17,18,2)
			box("w",11,14,6,2)
			line("r",4,18,22,8,2)
		I.STAMP,"驿站铜铃":
			disk("g",13,9,6)
			disk("w",12,8,4)
			box("g",10,12,7,5)
			box("y",6,16,15,3)
			box("b",4,19,19,3)
			if id==I.STAMP:
				for y in 4:box("n",12-y,5+y,1+2*y)
				box("n",9,9,7,1)
				box("n",12,10,1,1)
				box("n",11,11,3,1)
				box("r",4,22,19,2)
			else:disk("y",13,23,2)
		I.CLAIM,I.COAT:
			box("b",6,8,16,16)
			box("w",7,7,14,15)
			box("w",9,4,10,3)
			disk("n",14,7,2)
			if id==I.CLAIM:
				box("m",13,11,2,9)
				box("m",10,13,8,2)
			else:
				line("m",8,15,13,11,2)
				line("m",13,11,18,15,2)
				box("m",8,17,12,2)
		I.DANCE:
			for x in [9,21]:
				var y:=8 if x==9 else 4
				box("w",x,y,2,14)
				disk("g",x-2,y+13,3)
			line("y",9,8,21,4,3)
			line("y",9,12,21,8,2)
		I.VEIL:
			for y in range(4,22):
				var w:=mini(11,3+(y-4)/2)
				box("a",14-w,y,2*w+1)
				box("n",16-w,y,2*w-3)
			eye(14,13)
			for x in range(6,24,4):disk("l",x,22,1)
		I.KISS:
			for x in [10,18]:disk("r",x,13,6)
			line("r",5,13,12,18,3)
			line("r",20,15,14,19,3)
			box("m",5,13,17,2)
			box("p",7,9,5,2)
			box("p",11,16,6,2)
			disk("c",20,21,2)
		I.SHOE:
			line("r",6,18,20,6,4)
			box("m",19,10,3,12)
			box("r",4,17,11,5)
			box("g",4,21,11,2)
			disk("y",9,17,2)
		I.DIE:
			box("b",5,5,19,19)
			box("w",4,4,18,18)
			for x in [9,17]:
				for y in [8,13,18]:disk("r",x,y,2)
		"门闩":
			box("b",3,10,22,7)
			box("g",3,10,22,2)
			for x in [6,19]:box("l",x,7,3,14)
		"备用止血包":
			box("m",7,4,14,5)
			box("b",4,9,20,15)
			box("w",4,8,20,14)
			box("r",12,10,4,10)
			box("r",9,13,10,4)
		"干粮":
			disk("g",10,15,7)
			disk("g",17,15,7)
			box("y",7,8,14,9)
			for x in [7,12,17]:line("w",x,13,x+3,9,2)
		"宴杯":
			disk("y",14,12,7)
			box("n",6,4,17,4)
			box("r",8,9,13,4)
			box("g",13,17,3,7)
			box("y",9,23,11,2)
