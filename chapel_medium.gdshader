shader_type spatial;
// Colour is painted on the meshes. The paging grid remains anchored in the
// stone when the camera turns, even in low-resolution mode.
render_mode unshaded, cull_disabled;
uniform float exposure = 1.;
uniform bool pixel = false;
uniform vec2 hero = vec2(.5,.61);
uniform float aspect = 1.777;
uniform float front = 100.;
uniform bool reveal = false;
uniform bool distant=false;
uniform bool outside = false;
uniform bool floor_tile = false;
uniform bool lawn = false;
uniform bool shake = false;
uniform float t = 0.;
uniform vec4 hearth[14];
varying vec3 p;
varying vec3 n;
varying float lamp;
varying float light_dist;
varying float depth;

float rand2(vec2 p0){
	vec3 v=fract(vec3(p0.xyx)*vec3(.1331,.117,.0932));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float cloud(vec2 p0){
	vec2 a=floor(p0);
	vec2 b=smoothstep(vec2(0.),vec2(1.),fract(p0));
	return mix(mix(rand2(a),rand2(a+vec2(1.,0.)),b.x),mix(rand2(a+vec2(0.,1.)),rand2(a+vec2(1.)),b.x),b.y);
}
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if (shake) {
		float wind=sin(t*1.33+p.z)+.32*cos(p.x*1.92+t*2.73);
		VERTEX.x+=.026*wind*min(1.,abs(VERTEX.y)*3.);
	}
	depth=-(VIEW_MATRIX*vec4(p,1.)).z;
	lamp=0.;
	for(int i=0;i<14;i++){
		vec3 q=hearth[i].xyz-p;
		float fall=1./(1.+dot(q,q)*.5);
		lamp+=fall*hearth[i].w*(.95+.057*cos(t*7.17+float(i)*5.))*max(.32,dot(normalize(q),n)*.8+.24);
	}
}
void fragment(){
	float dice=rand2(floor(FRAGCOORD.xy));
	if(distant && depth<front+.55)discard;
	if(reveal && depth<front-1.6 && p.y>2.52 && depth<front*.57)discard;
	if(exposure<.999&&dice>exposure)discard;
	if(reveal && depth<front-.42) {
		float f=length((SCREEN_UV-hero)*vec2(aspect,.76));
		if(f<.176&&dice>smoothstep(.096,.176,f))discard;
	}
	vec3 face=normalize(n);
	vec3 ink=COLOR.rgb;
	vec2 slab=(abs(face.y)>.55?p.xz:(abs(face.x)>.55?p.zy:p.xy));
	float fleck=rand2(floor(slab*63.));
	float warp=cloud(slab*2.)-.5;
	float grain=cloud(slab*12.)-.5;
	float torch=lamp;
	// Unbroken floor slabs and walls need light within a face as well.
	if(floor_tile||lawn){
		torch=0.;
		for(int i=0;i<14;i++){
			vec3 q=hearth[i].xyz-p;
			float fall=1./(1.+dot(q,q)*.55);
			torch+=fall*hearth[i].w*(.94+.065*cos(t*7.17+float(i)*5.))*.72;
		}
	}
	if(floor_tile){
		vec2 grid=slab*vec2(.945,1.23)+.008*grain;
		grid.x+=mod(floor(grid.y),2.)*.5;
		vec2 edge=abs(fract(grid)-.5);
		float joint=max(max(edge.x,edge.y),.51*(edge.x+edge.y)+.04);
		ink*=.89+.18*rand2(floor(grid))-.37*smoothstep(.474,.5,joint);
		ink+=.042*(1.-smoothstep(.0,.019,abs(joint-.46)));
	}
	if(lawn){
		vec2 g=slab;
		float z=clamp((g.y-3.)/15.,0.,1.);
		float side=3.9*sin(3.14159*z)*pow(max(sin(3.14159*z),0.),.35);
		float gap=abs(abs(g.x)-side);
		float road=1.-smoothstep(.69,1.46,gap+warp*.52+grain*.31);
		vec2 grid=g*vec2(1.45,2.24)+vec2(0.,.12*grain+.12*warp);
		grid.x+=.5*mod(floor(grid.y),2.)+.12*warp;
		vec2 h=abs(fract(grid)-.5);
		float cracks=smoothstep(.427,.485,max(max(h.x,h.y),.5*(h.x+h.y)+.045));
		ink=mix(ink*(.9+warp*.4),vec3(.39,.435,.51)*(.78+.25*rand2(floor(grid))-.18*cracks),road);
	}
	float moon=dot(normalize(vec3(-.58,.71,-.38)),face);
	float rim=abs(dot(face,normalize(INV_VIEW_MATRIX[3].xyz-p)));
	float metal=step(.95,ink.r)*step(.51,ink.g)*(1.-step(.6,ink.b));
	float glass=step(.90,ink.b)*step(.28,ink.g);
	float exposure_=.61+.14*smoothstep(-.24,.06,moon)+.25*smoothstep(.33,.64,moon);
	float hatch=step(.75,fract(dot(slab,vec2(9.2,5.))+warp))*(1.-smoothstep(-.4,.28,moon));
	vec3 base=ink*(exposure_+.23*warp+.1*grain+.048*fleck-.066*hatch)*vec3(.85,.94,1.13);
	base+=vec3(.38,.174,.044)*torch*(.42+ink.r);
	if(!outside) {
		// The rose projects a broken band of violet onto the nave.
		vec2 lightvec=vec2(p.x+.14*(p.z+7.),(p.z+7.5)*.59);
		float r=length(lightvec);
		float ray=.3+.7*smoothstep(.02,.3,abs(sin(atan(lightvec.y,lightvec.x)*6.)));
		base+=vec3(.086,.065,.25)*ray*(1.-smoothstep(1.3,2.65,r))*(.54+.12*sin(t*.6));
	}
	base*=.77+.23*smoothstep(.04,.25,rim);
	base=mix(base,vec3(1.,.726,.36)*(.95+.06*sin(t*4.31+p.x*3.77)),metal);
	base=mix(base,ink*(1.05+.09*sin(t*.74)),glass);
	float d=clamp((depth-10.)*.029,0.,1.);
	float ground_mist=(1.-smoothstep(.0,2.6,p.y))*(.06+.13*cloud(p.xz*.45+vec2(t*.06,t*.017)));
	base*=mix(vec3(.57,.64,.79),vec3(.94,.853,.82),clamp(torch*.69+metal*.81,0.,1.));
	base*=1.-.30*smoothstep(.19,.73,length(SCREEN_UV-.5));
	float haze=smoothstep(.0,1.,d)*.53+(outside?ground_mist:.012);
	base=mix(base,vec3(.183,.248,.364)+vec3(.037,.045,.053)*warp,clamp(haze,0.,.92));
	if(pixel){
		float b=mod(floor(FRAGCOORD.x)+2.*floor(FRAGCOORD.y),4.);
		base=floor(base*22.+.23+b*.17)/22.;
	}else{
		base+=(dice-.5)*.016;
	}
	ALBEDO=OUTPUT_IS_SRGB?base:pow(max(vec3(0.),base),vec3(2.2));
}
