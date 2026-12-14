extends RefCounted
## Vary the actual section, bend and twist of each limb. Rings reuse vertices,
## duplicating just the UV seam. U runs around the bark, V follows the branch.
const Clay=preload("res://paper_kiln.gd")
static func limb(m:Clay,nodes:Array,thickness:Array,sides:int,seed_:float)->void:
	var start:=m.vertices.size()
	var ref:Vector3=(nodes[-1]-nodes[0]).normalized()
	var tangent:=ref.cross(Vector3.FORWARD if absf(ref.z)<.8 else Vector3.UP).normalized()
	var length:=0.
	var stride:=sides+1
	var radius:float=thickness[0]
	m.motion_keys.resize(start)
	for ring in nodes.size():
		var center:Vector3=nodes[ring]
		var axis:Vector3=(nodes[mini(nodes.size()-1,ring+1)]-nodes[maxi(0,ring-1)]).normalized()
		if ring>0:length+=center.distance_to(nodes[ring-1])
		var second:=axis.cross(tangent).normalized()
		tangent=second.cross(axis)
		for j in stride:
			var k:=float(j%sides)
			var a:=TAU*k/sides+sin(seed_+length*.82)*.32+length*.34
			var b:=.94+.12*sin(k*2.93+seed_)+.095*cos(k*2.1+length*1.44)
			var spoke:=tangent*cos(a)+second*sin(a)
			var local:Vector3=center+spoke*b*thickness[ring]
			m.vertices.append(m.pose*local)
			m.normals.append((m.pose.basis*(spoke+axis*.08)).normalized())
			var tone:float=.80+.23*cos(k*2.93+seed_)+.12*sin(seed_+length*3.)
			m.tints.append(Color(.318*tone,.218*tone,.257*tone))
			m.motion_keys.append(Vector2(64.+float(j)/sides*TAU*radius,seed_+length))
			if ring>0 and j>0:
				var i:=m.vertices.size()-1
				for index in [i-stride-1,i-1,i,i-stride-1,i,i-stride]:m.indices.append(index)

static func stump(m:Clay,p:Vector3,seed_:float)->void:
	var bend:=Vector3(cos(seed_),0,sin(seed_))
	var joint:=p*.48+bend*.195
	limb(m,[Vector3.DOWN*.21,Vector3.UP*.14-bend*.067,p*.24-bend*.061,joint,p*.72+bend*.048,p,p+Vector3.UP*.32],[.63,.508,.363,.285,.33,.357,.12],13,seed_)
	for i in 6:
		var angle:=i*TAU/6.+seed_
		var spread:=Vector3(cos(angle),0,sin(angle))
		var curl:=Vector3(spread.z,0,-spread.x)*.21
		var toe:=spread*(1.20+.28*cos(angle*3.))
		limb(m,[p*.37+bend*.08,spread*.39+Vector3.UP*.32,spread*.71+curl+Vector3.UP*.087,toe+curl*.45+Vector3.DOWN*.11],[.132,.212,.119,.018],6,seed_+i)
		if i%2==0:limb(m,[spread*.54+Vector3.UP*.11,spread*.87-curl,spread*1.14-2.*curl-Vector3.UP*.11],[.113,.066,.012],5,seed_+i)

static func crown(m:Clay,root:Vector3,knee:Vector3,end:Vector3,n:Vector3,seed_:float)->void:
	var outward:=Vector3(n.z,0,-n.x)
	var bow:=outward*sin(seed_)*.29
	var crook:=root.lerp(knee,.38)+bow+Vector3.UP*.13
	var joint:=knee.lerp(end,.52)-bow-Vector3.UP*.18
	limb(m,[root-Vector3.UP*.14,crook,knee-n*.09,knee,joint,end,end+n*.25+Vector3.UP*.24],[.251,.195,.145,.16,.091,.052,.011],8,seed_)
	var claw:=knee+Vector3.UP*1.24-n*.34+outward*.13
	limb(m,[knee,knee+Vector3.UP*.39+n*.105,claw,claw+outward*.16+Vector3.UP*.43],[.118,.086,.041,.006],6,seed_+2.)
	limb(m,[joint,joint+n*.47+Vector3.UP*.29,joint+n*.7+Vector3.UP*.59],[.061,.043,.008],5,seed_+.51)
	for j in 4:
		var a:=knee.lerp(claw,j*.22+.25)
		var side:=outward*(1. if j%2==0 else -1.)
		var b:=a+side*(.28+.13*sin(j+seed_))+n*.18+Vector3.UP*.23
		m.bar(a,b,.039,"3a3038",4,.6)
		m.bar(b,b+Vector3.UP*.32-n*.1+side*.21,.023,"4a3841",4,.04)
		if j%2==1:m.bar(b,b+n*.27+Vector3.UP*.18,.017,"312433",4,.04)
	# Single jagged spur above the break in the bark.
	var tip:=crook-outward*.36+Vector3.UP*.42
	m.bar(crook,tip,.083,"3d2932",5,.46)
	m.bar(tip,tip+n*.23+Vector3.UP*.31,.041,"4a333e",4,.09)
