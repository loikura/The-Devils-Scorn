extends RefCounted
## Rendered from the same rig in the field, the chapter and the picker.
## Cache only the poses actually seen. Never advance the gameplay RNG.
const Ink=preload("res://future/pose_ink.gd")
const TONES:={
	"scavenger":["4d2336","8a3235","b8513c","fb9b61","735465","af8a88","e0beb0","ffe6d2"],
	"sheriff":["2b1837","543058","734774","b27893","955043","d98346","f7b857","ffe1a2"],
	"thief":["55172f","a52430","e14539","ff9b55","23192a","392633","64404e","ab7574"],
	"pacifist":["423940","72703c","9d9e50","eecc7d","8a605c","c79b83","f2d59c","fff2da"],
	"judge":["46112f","7d193a","b62841","e66e59","674255","a36e77","d3a9a2","ffe0ce"],
	"patient":["715965","a7888a","eccec1","fff7e3","3f394e","698188","a8b9b4","dbe6cc"],
	"swindler":["2f1734","59204f","8c355a","dc6485","5a2c52","965078","d68bb0","f8c1bc"],
	"plague":["151926","173b3f","246058","65a484","29243b","453954","6e5c76","a89999"],
	"smuggler":["1f1c2a","30293a","503a46","997553","4b3550","80617f","bea0ae","edd0c8"]
}
const PERIOD:={"scavenger":3.72,"sheriff":4.52,"thief":3.4,"pacifist":4.68,"judge":5.1,"patient":4.23,"swindler":3.91,"plague":5.25,"smuggler":4.06}
const KEYS:=[0.,.106,.183,.255,.316,.348,.402,.462,.574,.667,.705,.818]
static var cache:Dictionary={}
static var ratios:Dictionary={}

static func frame(id:String,facing:int,step:int)->Texture2D:
	step=posmod(step,4)
	return atlas(id,facing,step!=0,2*step)

static func walk(id:String,facing:int,phase:float)->Texture2D:
	return atlas(id,facing,true,posmod(floori(phase*2.),8))

static func idle(id:String,facing:int,seconds:float)->Texture2D:
	var u:float=fposmod(seconds/PERIOD.get(id,4.),1.)
	var beat:=KEYS.bsearch(u,false)-1
	return atlas(id,facing,false,maxi(0,beat))

static func atlas(id:String,facing:int,moving:bool,beat:int)->Texture2D:
	if not TONES.has(id):id="scavenger"
	var key:=id+str(posmod(facing,4))+("m" if moving else "s")+str(beat)
	if not cache.has(key):
		var page:=Ink.new().build(id,TONES[id],posmod(facing,4),moving,beat)
		if not moving and facing==0 and beat==0:
			ratios[id]=page.get_used_rect().size.y/256.
		cache[key]=ImageTexture.create_from_image(page)
	return cache[key]

static func height(id:String)->float:
	if not TONES.has(id):id="scavenger"
	if not ratios.has(id):frame(id,0,0)
	return ratios[id]
