extends RefCounted
## Window builders share the mason's local coordinate system. The body of
## each wall is constructed around the opening. Glass only spans the inside.
const STONE = "474251"
const IRON = "211f30"
const BRASS = "95734a"
const TRIM = "736879"

static func fill(m,x1:float,x2:float,y1:float,y2:float,depth:float) -> void:
	if x2-x1>.0001 and y2-y1>.0001: m.box((x1+x2)*.5,(y1+y2)*.5,0,x2-x1,y2-y1,depth,STONE)

static func through(m,a:Vector3,b:Vector3,c:Vector3,d:Vector3,z:float) -> void:
	var k := Vector3.BACK*z*.5
	m.quad(a+k,b+k,c+k,d+k,STONE)
	m.quad(a-k,b-k,c-k,d-k,STONE)
	m.quad(a+k,b+k,b-k,a-k,"605969")

static func pane(m,a:Vector3,b:Vector3,c:Vector3,extent:Vector2,rose:bool) -> void:
	var index:int=m.vertices.size()
	m.tri(a,b,c,"00ff00" if rose else "00ffff")
	m.motion_keys.resize(index+3)
	for p in [a,b,c]:
		m.motion_keys[index]=Vector2(.5,.5)+Vector2(p.x,-p.y)/extent
		index+=1

static func round_light(m,y:float,radius:float,width:float,bottom:float,top:float,depth:float,damaged:bool) -> void:
	fill(m,-width,width,bottom,y-radius,depth)
	fill(m,-width,width,y+radius,top,depth)
	fill(m,-width,-radius,y-radius,y+radius,depth)
	fill(m,radius,width,y-radius,y+radius,depth)
	m.save(Vector3(0,y,0))
	var rays:=[1.,.91,.91,.67,.61,.72,.50,.57,.32,.67,.79,.76,.84,.83,.95,.91,1.]
	for i in 96:
		var a := Vector3(cos(i*TAU/96.),sin(i*TAU/96.),0.)
		var b := Vector3(cos((i+1)*TAU/96.),sin((i+1)*TAU/96.),0.)
		through(m,a*radius,b*radius,b*(radius/maxf(absf(b.x),absf(b.y))),a*(radius/maxf(absf(a.x),absf(a.y))),depth)
		var span := Vector2.ONE*radius*2.
		var p := a*radius
		var q := b*radius
		# A missing irregular sector, with exposed lead and bright cut edges.
		var j := i-77
		if damaged and j>=0 and j<16:
			var v := p*float(rays[j])
			var w := q*float(rays[j+1])
			pane(m,Vector3.ZERO,v,w,span,true)
			m.bar(v,w,.011,"c3def1",4)
			if j in [1,5,13]:
				m.bar(p,v,.014,IRON,5)
				m.bar(v,v*.76+Vector3(-.06,.02,.006),.007,"c5bfd8",4)
			if j in [0,1,2,3,6,7,8,11,12,13,14,15]:
				pane(m,p,q,(p+q)*(.454-.041*sin(float(j)*1.91)),span,true)
		else: pane(m,Vector3.ZERO,p,q,span,true)
	for sign_ in [1.,-1.]:
		var z:float=sign_*depth*.5
		m.arc(0,0,z,radius,radius,.093,IRON,0.,TAU,72)
		m.arc(0,0,z*1.19,radius*1.073,radius*1.073,.063,TRIM,0.,TAU,72)
		m.arc(0,0,z*1.37,radius*.971,radius*.971,.019,BRASS,0.,TAU,72)
		for i in 24:
			var u:=TAU*i/24.
			m.bar(Vector3(cos(u),sin(u),0.)*radius+Vector3.BACK*z,Vector3(cos(u),sin(u),0.)*radius*1.108+Vector3.BACK*z,.023,IRON)
	m.restore()

static func lancets(m,left:float,right:float,centers:Array,height:float,depth:float,top:float) -> void:
	var start := left
	var r:=.69
	var sill:=1.096
	var shoulder:=height-.87
	for x in centers:
		fill(m,start,x-r,0,top,depth)
		fill(m,x-r,x+r,0,sill,depth)
		fill(m,x-r,x+r,sill+height,top,depth)
		start=x+r
		m.save(Vector3(x,sill+height*.5,0.))
		var base:=-height*.5
		var mid:=base+shoulder
		var extent:=Vector2(2.*r,height)
		for s in [-1.,1.]:
			var p:=Vector3(s*r,mid,0.)
			var k:=Vector3(s*r,base,0.)
			var c:=Vector3(0.,mid,0.)
			var d:=Vector3(0.,base,0.)
			pane(m,d,p,k,extent,false)
			pane(m,c,p,d,extent,false)
			for z in [depth*.5,-depth*.5]:
				m.bar(k+Vector3.BACK*z,p+Vector3.BACK*z,.094,IRON,8)
				m.bar(k+Vector3(s*.09,0,z),p+Vector3(s*.09,0,z),.061,TRIM,8)
			for j in range(1,13):
				var u:=float(j)/12.
				var q:=Vector3(s*r*(1.-u*u),mid+(.87*u*(1.22-.22*u)),0.)
				through(m,p,q,Vector3(q.x,height*.5,0),Vector3(p.x,height*.5,0),depth)
				pane(m,c,p,q,extent,false)
				for z in [depth*.5,-depth*.5]:
					m.bar(p+Vector3.BACK*z,q+Vector3.BACK*z,.093,IRON,8)
					m.bar(p+Vector3(s*.075,.053,z),q+Vector3(s*.075,.053,z),.051,TRIM,8)
				p=q
		for v in [base+.16,base+height*.575]:
			m.box(0,v,.022,r*2.,.031,.046,IRON)
		m.box(0,base-.04,0.,1.84,.165,depth+.41,TRIM)
		m.box(0,base-.16,0.,1.66,.09,depth+.235,IRON)
		m.restore()
	fill(m,start,right,0,top,depth)
