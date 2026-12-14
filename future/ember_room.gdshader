shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 pawn;
uniform vec2 pin;
uniform float aspect=1.77;
uniform bool reveal;
uniform float eye;
uniform float sun_time;
uniform bool floor_surface;
uniform bool day;
uniform float table_scale=0.;
varying vec3 world;
#include "res://future/weathering.gdshaderinc"
varying vec3 wood_normal;
varying float side;
varying float depth;
float noise_at(vec2 u){
	vec3 x=fract(vec3(u.xyx)*vec3(.1031,.1030,.0973));
	x+=dot(x,x.yzx+33.33);
	return fract((x.x+x.y)*x.z);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(table_scale>0.) world=(world/table_scale+vec3(0.,0.,4.122))/vec3(1.05,.538,.504);
	depth=-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).z;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	wood_normal=n;
	side=dot(n,normalize(vec3(-.48,.74,.5)));
}
float halo(vec3 delta,float stretch){
	float f=max(0.,1.-dot(delta,delta)*stretch);
	return f*f;
}
void fragment(){
	if(reveal && depth<eye-.20 && world.y>.24){
		float rad=length((SCREEN_UV-pin)*vec2(aspect,1.));
		if(rad<.14 && noise_at(floor(FRAGCOORD.xy))>smoothstep(.092,.14,rad))discard;
	}
	float t=sun_time;
	float flutter=.944+.035*sin(5.04*t)+.021*cos(t*16.3);
	vec3 p=world;
	vec3 col=COLOR.rgb;
	vec2 plane=abs(wood_normal.x)>.61?p.zy:p.xy;
	if(abs(wood_normal.y)>.71)plane=p.zx;
	if(col.r<.66 && col.r>.215 && col.r>col.g*1.23 && col.b<.45)col=old_oak(col,plane);
	if(abs(p.x)<1.6 && p.z< -4.3 && p.y>1.2 && col.r>.24 && col.r<.58 && col.b>.3)col=vesper_stone(col,plane,p.y);
	float dust=noise_at(floor(p.xz*36.+p.y*25.));
	float f=.63+.13*step(-.1,side)+.17*step(.43,side)+.13*step(.69,side);
	vec3 base=col*f*vec3(.62,.594,.87)+vec3(.016,.012,.034);
	float fire=halo(p-vec3(.0,.8,-4.18),.038);
	float gold=halo(p-vec3(-6.,1.1,-.36),.128)+halo(p-vec3(5.55,1.1,4.55),.132)+halo(p-vec3(-4.46,1.56,-3.91),.155);
	gold+=halo(p-vec3(0.,2.,5.99),.074)+halo(p-vec3(3.3,1.61,-4.95),.14);
	vec3 lantern=vec3(.94,.42,.121);
	base+=(.74*col+.093)*lantern*flutter*(fire+gold);
	base+=vec3(.156,.065,.016)*halo(p-pawn-vec3(0.,.86,.0),.095);
	float pane=abs(p.x)-3.67;
	float z=max(.0,p.z+5.8);
	float blue=halo(vec3(pane,p.y-3.,z),.078);
	base+=vec3(.034,.15,.25)*blue+vec3(.1,.2,.15)*col*blue;
	if(p.y<.12 && p.y>-.01){
		float grain=sin(111.*p.z+sin(p.x*2.+8.*p.z)*.38+2.*dust);
		if(abs(p.x)>1.9)base*=.953+.041*grain;
		// Trace the diamond lights through the two tall window mullions.
		float u=pane+.217*z-.09*p.y;
		float v=.595*z+p.y;
		float width=1.-smoothstep(1.13,1.25,abs(u));
		float height=smoothstep(1.21,1.5,v)*(1.-smoothstep(3.72,4.,v));
		float lead=smoothstep(.034,.095,abs(fract(u*1.716+.5)-.5));
		lead*=smoothstep(.035,.122,abs(fract((v-.25)*1.71)-.5));
		float pool=width*height*(.28+.72*lead);
		base+=vec3(.12,.223,.354)*pool+vec3(.043,.092,.142)*exp(-u*u*.46)*smoothstep(1.,2.,v)*(1.-smoothstep(3.8,5.,v));
		base+=vec3(.21,.094,.024)*flutter*exp(-abs(p.x)*1.78)*fire*(.54+.3*dust);
	}
	if(p.y>1.3 && p.z< -5.56 && col.b>col.r*1.17)base+=blue*(col*vec3(.39,.55,.58)+vec3(.014,.036,.069));
	if(p.y>.5 && col.r>.92 && col.g>.47 && col.b<.78)base+=flutter*col*vec3(.47,.45,.23);
	base+=vec3(.91,.33,.052)*halo(p-vec3(0.,.78,-4.54),.64)*flutter;
	base*=mix(.73,1.,smoothstep(.08,.44,base.r+base.b));
	base+=vec3(.016,.017,.035)*(dust-.5);
	base*=1.-.37*smoothstep(.44,.97,length((SCREEN_UV-.5)*vec2(1.24,1.32)));
	base=floor(max(vec3(.0),base)*68.+.5)/68.;
	ALBEDO=OUTPUT_IS_SRGB ? base : pow(base,vec3(2.2));
}
