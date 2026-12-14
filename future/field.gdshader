shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 pawn;
uniform vec2 pin;
uniform float aspect=1.77;
uniform bool day;
uniform bool floor_surface;
uniform bool reveal;
uniform float eye;
uniform float sun_time;
varying vec3 world;
#include "res://future/weathering.gdshaderinc"
varying vec3 grain_axis;
varying float light;
varying float depth;
float hash(vec2 a){
	vec3 x=fract(vec3(a.xyx)*vec3(.1031,.1030,.0973));
	x+=dot(x,x.yzx+33.33);
	return fract((x.x+x.y)*x.z);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	depth=-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).z;
	grain_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	light=dot(normalize(MODEL_NORMAL_MATRIX*NORMAL),normalize(vec3(-.48,.80,.41)));
}
void fragment(){
	vec3 ink=COLOR.rgb;
	vec2 uv=world.xz;
	float grain=hash(floor(world.xz*23.+world.y*10.));
	float d=length(world.xz-pawn.xz);
	if(reveal && depth<eye-.20 && world.y>.24){
		float dist=length((SCREEN_UV-pin)*vec2(aspect,1.));
		if(dist<.14 && hash(floor(FRAGCOORD.xy))>smoothstep(.092,.14,dist))discard;
	}
	float key=.57+.12*step(-.28,light)+.18*step(.16,light)+.15*step(.60,light);
	vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	float edge=smoothstep(.06,.28,abs(dot(face,normalize(VERTEX))));
	ink*=key*(.88+.12*edge);
	if(floor_surface && world.y>=-.01 && world.y<.05){
		vec2 p=uv*vec2(.82,1.27);
		p.x+=.5*mod(floor(p.y),2.);
		vec2 corner=abs(fract(p)-.5);
		float joint=max(corner.x,corner.y);
		ink*=.92+hash(floor(p))*.119-.19*step(.484,joint);
		ink+=.035*step(.469,joint)*(1.-step(.484,joint));
		ink*=.87+.13*smoothstep(-.3,1.,sin(p.x*.82+p.y*.44)+grain*.19);
		ink*=.52+.48*(1.-smoothstep(8.25,11.5,max(abs(uv.x)*.84,abs(uv.y))));
	}
	if(!day){
		vec2 panel=abs(grain_axis.x)>.68?world.zy:world.xy;
		if(abs(grain_axis.y)>.76)panel=world.zx;
		if(world.y>.05 && COLOR.r<.58 && COLOR.r>.218 && COLOR.r>COLOR.g*1.25 && COLOR.b<.39){
			ink=old_oak(ink,panel);
		}
		float lantern=(1.-smoothstep(.0,3.6,d))*(.94+.06*sin(sun_time*3.));
		ink*=vec3(.91,.93,1.06);
		ink+=vec3(.16,.087,.025)*lantern;
		ink+=vec3(.036,.028,.041)*(grain-.50);
		ink*=mix(.84,1.,smoothstep(.06,.44,ink.r));
		if(world.y>.14 && COLOR.r>.73 && COLOR.r-COLOR.b>.23){
			ink+=vec3(.19,.09,.036)*smoothstep(.69,.97,COLOR.r);
		}
		ink=mix(ink,vec3(.18,.19,.26),.32*smoothstep(20.,42.,depth));
	}
	ink=floor(max(ink,vec3(0.))*41.+.5)/41.;
	ALBEDO=OUTPUT_IS_SRGB?ink:pow(ink,vec3(2.2));
}
