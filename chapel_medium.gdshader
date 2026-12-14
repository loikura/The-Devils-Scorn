shader_type spatial;
// Colour is painted on the meshes. The paging grid remains anchored in the
// stone when the camera turns, even in low-resolution mode.
render_mode unshaded, cull_disabled;
uniform sampler2D ashlar : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float interior;
uniform bool seating;
uniform bool courtyard;
uniform sampler2D rose : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D lancet : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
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
uniform vec3 knock=vec3(0.);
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
	if(distant && (depth<front+.55||interior>.96))discard;
	if(outside && interior>.99 && depth<front-1.8)discard;
	if(reveal && depth<front-1.6 && p.y>2.52 && depth<front*.57)discard;
	if(exposure<=0. || (exposure<.999 && dice>exposure))discard;
	if(reveal && depth<front-.42 && (!courtyard || (p.y>1.28 && depth<front-1.14))) {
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
	bool mural=ink.r<.005 && ink.g>.99; vec3 glazing=vec3(0.);
	bool round_pane=ink.b<.5;
	if(mural) {
		vec3 pigment=round_pane?texture(rose,UV).rgb:texture(lancet,UV).rgb;
		vec3 emission=pigment*(.89+.08*sin(t*.83+p.x*.3)) * vec3(.91,.98,1.08);
		float dusk=smoothstep(9.,33.,depth);
		glazing=mix(emission+vec3(.015,.021,.042),vec3(.16,.22,.34),dusk*.36);
	}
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
	// Worn stone courses and seam shadow follow the architecture.
	if(!outside && !floor_tile && abs(face.y)<.31 && abs(ink.b-ink.r)<.115 && ink.r>.21 && p.y>1.4){
		vec3 relief=texture(ashlar,slab*vec2(.277,.38)).rgb;
		ink*=clamp(.12+relief*vec3(3.10,2.81,2.19),vec3(.36),vec3(1.42));
	}
	if(seating&&ink.r>ink.b*1.21&&ink.g<.45){
		float line=cloud(slab*vec2(1.8,42.)+warp);
		ink*=.83+.28*line;
	}
	if(seating&&p.y<.909&&ink.r>.3){
		float frame=abs(abs(p.x)-.85);
		float filigree=abs(abs(p.x)-.7-.12*sin(p.z*5.));
		float shine=(1.-smoothstep(.0,.022,filigree))*smoothstep(.2,.5,abs(sin(p.z*5.)));
		ink+=vec3(.17,.13,.06)*(shine+.14*step(frame,.2));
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
		vec2 lightvec=vec2((p.x+.25*(p.z+7.)),(p.z+7.5)*.594);
		float r=length(lightvec);
		vec3 filtered=textureLod(rose,.5+lightvec*.21,4.0).rgb;
		float flux=(1.-smoothstep(1.35,2.39,r))*(.60+.04*sin(t*.8));
		float window=abs(mod(p.z+6.7,3.19)-1.595);
		float aisle=smoothstep(2.8,5.,abs(p.x))*(1.-smoothstep(.0,1.,window));
		float floor_light=1.-smoothstep(1.0,3.1,p.y);
		base+=vec3(.06,.084,.235)*aisle;
		base+=flux*(vec3(.038,.065,.095)+filtered*vec3(.44,.61,.95))*floor_light;
		base*=.84+.16*smoothstep(.0,1.1,5.36-abs(p.x));
		if(floor_tile){
			float row=abs(mod((p.z+2.31)+.595,1.19)-.595);
			float under=(1.-smoothstep(.19,.53,row))*smoothstep(1.24,1.55,abs(p.x))*(1.-smoothstep(4.21,4.51,abs(p.x)));
			float sides=(1.-smoothstep(.2,.63,-p.z-5.91))*(1.-smoothstep(.3,.64,p.z+2.31));
			base*=1.-.58*under*sides;
			base*=.55+.45*smoothstep(.0,.92,min(5.41-abs(p.x),p.z+13.25));
		}
	}
	base*=.77+.23*smoothstep(.04,.25,rim);
	base=mix(base,vec3(1.,.726,.36)*(.95+.06*sin(t*4.31+p.x*3.77)),metal);
	base=mix(base,ink*(1.05+.09*sin(t*.74)),glass);
	float d=clamp((depth-10.)*.032,0.,1.);
	float ground_mist=(1.-smoothstep(.0,2.6,p.y))*(.06+.13*cloud(p.xz*.45+vec2(t*.06,t*.017)));
	base*=mix(vec3(.57,.64,.79),vec3(.94,.853,.82),clamp(torch*.69+metal*.81,0.,1.));
	base*=1.-.30*smoothstep(.19,.73,length(SCREEN_UV-.5));
	float haze=smoothstep(.0,1.,d)*.53+(outside?ground_mist:.012);
	base=mix(base,vec3(.183,.248,.364)+vec3(.037,.045,.053)*warp,clamp(haze,0.,.92));
	if(distant){
		base=mix(base*.46,vec3(.15,.20,.30),.38+.44*(1.-smoothstep(1.,8.,p.y)));
	}
	if(outside){
		float edge=smoothstep(8.,13.,abs(p.x))*.64;
		float night=max(smoothstep(20.,27.,p.z)*.72,edge);
		base=mix(base,vec3(.04,.043,.092),night);
		base=mix(base,vec3(.018,.017,.041),interior*.91);
	}
	if(lawn) {
		base*=1.-.46*smoothstep(1.8,3.55,abs(p.x))*smoothstep(18.8,25.,p.z);
	}
	if(pixel){
		float b=mod(floor(FRAGCOORD.x)+2.*floor(FRAGCOORD.y),4.);
		base=floor(base*22.+.23+b*.17)/22.;
	}else{
		base+=(dice-.5)*.016;
	}
	float ring=abs(distance(p.xz,knock.xy)-(1.-knock.z)*1.38);
	base+=knock.z*vec3(.74,.39,.10)*(1.-smoothstep(.04,.2,ring));
	if(mural)base=glazing;
	if(!outside && abs(p.x)>4. && p.y>4. && interior>.3)
		base*=1.-.75*smoothstep(4.,6.4,p.y)*interior;
	ALBEDO=OUTPUT_IS_SRGB?base:pow(max(vec3(0.),base),vec3(2.2));
}
