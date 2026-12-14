shader_type spatial;
render_mode cull_disabled,ambient_light_disabled,specular_disabled,fog_disabled;
uniform vec3 pawn;
uniform vec2 pin;
uniform float aspect=1.77;
uniform bool day;
uniform bool floor_surface;
uniform bool reveal;
uniform bool moonlit=false;
uniform float eye;
uniform float sun_time;
varying vec3 world;
varying vec3 plane;
varying vec3 direct;
varying float depth;
float hash(vec2 a){
	vec3 x=fract(vec3(a.xyx)*vec3(.1031,.1030,.0973));
	x+=dot(x,x.yzx+33.33);
	return fract((x.x+x.y)*x.z);
}
float wash(vec2 p){
	vec2 cell=floor(p);
	vec2 r=fract(p);
	r=r*r*(3.-2.*r);
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),r.x),
		mix(hash(cell+vec2(0,1)),hash(cell+1.),r.x),r.y);
}
#include "res://future/verge_wind.gdshaderinc"
#include "res://future/weathering.gdshaderinc"
void vertex(){
	VERTEX=wind_verge(VERTEX,UV,TIME);
	plane=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	depth=-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).z;
}
float road(vec2 p){
	float path=abs(p.x-1.5*sin(p.y*.39)) - 1.95;
	float crossroad=abs(p.y-1.-1.2*sin(p.x*.34)) - 1.6;
	float west=abs(p.x+15.-sin(p.y*.4)) - 1.2;
	float east=abs(p.x-14.+1.3*sin(p.y*.35)) - 1.3;
	float side=abs(p.y-11.2+.92*cos(p.x*.42)) - 1.15;
	float rear=abs(p.y+9.5+.83*cos(p.x*.41)) - 1.25;
	return min(min(path,crossroad),min(max(min(west,east),abs(p.y)-12.2),max(min(side,rear),abs(p.x)-16.)));
}
float falloff(vec3 v,float inv_square){
	float r=max(0.,1.-dot(v,v)*inv_square);
	return r*r;
}
// Splay the same twelve leaded panes as the rose window in vestry.gd
// over the rainy stones. Bleed the red and amber light into their grout.
vec3 glass_pool(vec2 p,float mottling){
	vec2 lamp=vec2(p.x-.24*(p.y+15.1),(p.y+11.92)*1.46);
	lamp+=vec2(1.,-.51)*mottling*.21;
	float r=length(lamp);
	float sector=atan(lamp.y,lamp.x+.0001)*1.9098593;
	float axis=(fract(sector)-.5)*.5235988;
	float delta=abs(sin(axis))*r;
	float group=mod(floor(sector),2.);
	float stone=r+.074*mottling;
	float ring=length(vec2(stone-1.68,delta));
	float gem=1.-smoothstep(.09,.39,ring);
	float rim=smoothstep(.37,.69,stone)*(1.-smoothstep(1.1,1.56,stone));
	float star=(1.-smoothstep(.13,.255,delta/(r+.001)))*rim;
	vec3 gold=vec3(1.,.585,.205);
	vec3 ruby=vec3(.936,.118,.241);
	vec3 cyan=vec3(.145,.523,.937);
	vec3 fine=mix(gold,ruby,group)*gem*1.32 + mix(ruby,cyan,group)*star;
	fine+=gold*(1.-smoothstep(.12,.62,r))*1.61;
	fine+=vec3(.14,.011,.028)*(1.-smoothstep(.81,2.68,r));
	return fine;
}
// Geometry is shaded in the pigments' display space. The light's attenuation
// supplies the real shadow visibility, independent of the simulated lanterns.
vec2 fire(vec3 p,vec3 lamp,vec3 eye_pos,float wet){
	vec3 d=lamp-p;
	float rr=dot(d,d);
	float q=max(0.,1.-rr*.036);
	float lit=q*q*(.29+.83*max(0.,dot(plane,d)*inversesqrt(.25+rr)));
	float glitter=0.;
	if(wet>0. && q>0.){
		vec2 ray=eye_pos.xz-lamp.xz;
		vec2 aim=ray*inversesqrt(max(.001,dot(ray,ray)));
		vec2 gleam=d.xz+ray*(lamp.y/max(1.,eye_pos.y+lamp.y));
		vec2 stain=vec2(dot(aim,gleam)*.54,dot(vec2(-aim.y,aim.x),gleam)*2.42);
		glitter=exp2(-dot(stain,stain)*2.)*wet*q;
	}
	return vec2(lit,glitter);
}
void fragment(){
	vec2 uv=world.xz;
	if(reveal && eye<39. && depth<eye-.20 && world.y>.24){
		float dist=length((SCREEN_UV-pin)*vec2(aspect,1.));
		if(dist<.153 && hash(floor(FRAGCOORD.xy))>smoothstep(.1,.153,dist))discard;
	}
	float h=world.y;
	vec2 brush=floor((uv+vec2(.4,.57)*h)*22.)/22.;
	float grain=hash(floor(brush*22.+.3))-.5;
	float stain=wash(brush*1.56);
	float dapple=wash(brush*.31);
	float moon=dot(plane,normalize(vec3(-.83,1.,-.56)));
	float sky=clamp(plane.y*.46+plane.z*.15+.49,0.,1.);
	vec3 ink=COLOR.rgb;
	float wet=0.;
	if(floor_surface && h>=-.005 && h<.006){
		float ridges=wash(brush*vec2(3.4,5.21));
		vec2 p=uv*vec2(1.33,2.14);
		p.x+=.5*mod(floor(p.y),2.)+.05*sin(uv.y*3.);
		p+=(ridges-.5)*.104;
		float cell=hash(floor(p));
		vec2 tile=fract(p);
		float joint=max(abs(tile.x-.5),abs(tile.y-.5));
		float trail=road(uv)+(cell-.5)*.64+grain*.13;
		float verge=trail+.25*(stain-.5)+.11*(ridges-.5);
		float mixstone=1.-smoothstep(-.29,.32,verge);
		float gaps=.45-.049*step(.68,ridges+.21*grain)-.064*smoothstep(.76,.98,tile.x+tile.y-1.);
		float stone=.69+cell*.33-.38*smoothstep(gaps,gaps+.042,joint);
		stone+=.198*smoothstep(.37,.439,joint)*step(joint,gaps)*step(.53,tile.y);
		stone-=.24*step(.81,cell)*(1.-smoothstep(.012,.046,abs(tile.x-.58+.235*tile.y+.143*ridges)));
		stone+=.19*smoothstep(.32,.39,tile.y-.5)*(1.-step(.44,joint));
		stone+=.073*grain+.09*(ridges-.5)+.16*(stain-.5);
		float moss=.40*ridges+.26*stain+.34*dapple;
		vec3 land=mix(vec3(.096,.103,.18),vec3(.201,.376,.34),smoothstep(.27,.76,moss));
		land+=vec3(.11,.074,.022)*step(.36,grain)*step(.57,moss);
		float edge_moss=smoothstep(-.96,.22,verge)*smoothstep(.45,.77,.65*stain+.35*ridges+.21*grain);
		vec3 pavement=mix(vec3(.38,.425,.51),vec3(.197,.304,.268),.76*edge_moss)*stone;
		pavement*=1.-.23*smoothstep(.62,.86,.45*stain+.55*dapple+.17*ridges);
		ink=mix(land,pavement,mixstone);
		ink*=1.-.24*step(.36,trail)*step(trail,.68);
		wet=mixstone*(.28+.72*smoothstep(.48,.68,.44*dapple+.32*stain+.24*ridges+.25*grain));
		wet*=.67+.33*step(joint,.44);
		ink*=1.-.27*wet;
	}else{
		vec2 plane_uv=abs(plane.x)>abs(plane.z)?vec2(world.z,h):vec2(world.x,h);
		if(abs(plane.y)>.8)plane_uv=uv;
		bool wood=UV.x>60.;
		if(wood){
			ink=blackthorn(ink,UV-vec2(64.,0.),h);
		}else if(COLOR.r>.277 && COLOR.r<.56 && COLOR.r>COLOR.g*1.265 && COLOR.b<.37 && COLOR.g>.151){
			ink=old_oak(ink,plane_uv);
		}else if(h>.035 && COLOR.r<.71 && COLOR.r>.282 && COLOR.g>.26 && COLOR.b>.32 && abs(plane.y)<.95){
			ink=vesper_stone(ink,plane_uv,h);
		}
		if(!wood && h>3.1 && abs(plane.y)>.27 && abs(plane.y)<.78 && COLOR.r<.38){
			vec2 tile=vec2(world.z*2.65,h*3.31);
			tile.x+=.5*mod(floor(tile.y),2.);
			float tile_edge=fract(tile.y)-.22*pow(abs(fract(tile.x)-.5)*2.,2.);
			ink*=.83+.4*hash(floor(tile))+.22*step(.71,tile_edge)-.36*step(tile_edge,.085);
		}
		ink*=.91+.125*stain+.058*grain;
	}
	vec3 F=CAMERA_POSITION_WORLD;
	vec2 lights=vec2(0.);
	if(!reveal && eye>26.){
		// The battle stage uses a scaled reconstruction of the chapel.
		float s=aspect>2.3?1.:.637;
		lights=fire(world,vec3(-.53,1.,-3.25)*s,F,wet);
		lights+=fire(world,vec3(-4.91,1.6,-1.2)*s,F,wet);
		lights+=fire(world,vec3(5.7,1.6,-1.2)*s,F,wet);
	}else{
		if(uv.y>-1.){
			lights+=fire(world,vec3(-4.38,2.13,13.8),F,wet);
			lights+=fire(world,vec3(5.42,2.13,13.8),F,wet);
			lights+=fire(world,vec3(-2.28,2.13,5.5),F,wet);
			lights+=fire(world,vec3(-15.76,2.,9.08),F,wet);
			lights+=fire(world,vec3(10.06,2.34,8.63),F,wet);
			lights+=fire(world,vec3(sign(uv.x)*2.33,2.49,17.47),F,wet)*.76;
		}
		if(uv.y<.5){
			lights+=fire(world,vec3(-2.98,2.13,-7.),F,wet);
			lights+=fire(world,vec3(-7.48,2.13,-10.),F,wet);
			lights+=fire(world,vec3(0.,1.3,-14.86),F,wet);
			lights+=fire(world,vec3(-15.94,2.34,-9.37),F,wet);
			lights+=fire(world,vec3(15.,1.58,-10.5),F,wet);
		}
		lights+=fire(world,vec3(4.52,2.13,.4),F,wet);
		lights+=fire(world,vec3(-18.48,2.13,1.),F,wet);
		lights+=fire(world,vec3(17.52,2.13,2.7),F,wet);
		lights+=fire(world,vec3(22.05,2.49,1.-sign(uv.y-1.)*2.33),F,wet);
	}
	float edge=abs(dot(plane,normalize(F-world)));
	float fresnel=pow(max(0.,1.-edge),3.);
	float breath=.94+.038*sin(sun_time*4.43+uv.x)+.023*cos(sun_time*8.+uv.y);
	float key=lights.x*breath;
	vec3 lamp=vec3(1.,.495,.135);
	vec3 skyfill=mix(vec3(.285,.277,.484),vec3(.387,.461,.714),sky);
	vec3 base=ink*skyfill*(.91+.16*dapple)+vec3(.012,.013,.029);
	base+=lamp*(ink*.83+.103)*key;
	base+=vec3(1.,.656,.288)*lights.y*breath;
	// Fixed direction of the guide light keeps the path readable during turns.
	vec3 guide=world-pawn-vec3(0.,1.,-.44);
	base+=vec3(.16,.092,.034)*falloff(guide,.083);
	if(moonlit){
		float path_lamp=falloff(guide,.050);
		base+=path_lamp*path_lamp*vec3(.199,.126,.045)*sky;
	}
	float strip=wash(vec2(uv.x+.436*uv.y,.14*uv.y)+vec2(.008*sun_time,0.)+vec2(.35)*dapple);
	float shaft=smoothstep(.47,.91,strip)*smoothstep(.4,1.1,sky);
	float silhouette=smoothstep(.06,.37,moon);
	vec3 keylight=ink*vec3(.391,.49,.617)*(.31+.66*max(0.,moon)+.30*shaft);
	keylight+=vec3(.089,.173,.20)*fresnel*silhouette;
	keylight+=wet*vec3(.19,.33,.36)*(.23+1.62*shaft)*(.29+2.3*fresnel);
	keylight+=vec3(.028,.072,.074)*shaft*sky;
	keylight*=.88+.25*stain;
	if(moonlit){
		keylight*=vec3(.33,.399,.445)*(.69+.47*shaft);
		if(wet>0. && abs(uv.x-1.)<3.2 && abs(uv.y+11.92)<2.36){
			base+=glass_pool(uv,(stain-.48)+grain*.41)*(.158+.178*wet+.055*grain)*breath;
		}
		if(wet>0. && abs(uv.x)<2. && uv.y< -11.4){
			float lengthwise=1.-smoothstep(-14.2,-11.4,uv.y);
			float beam=1.-smoothstep(.04,.39+.23*(1.-lengthwise),abs(uv.x+(stain-.5)*.25));
			base+=vec3(.55,.259,.076)*beam*lengthwise*(.32+wet);
		}
		base+=vec3(.152,.055,.012)*key;
		if(UV.x>60.){
			// Cool reflected light catches raised strips of bark.
			keylight+=max(0.,ink.r-.22)*vec3(.12,.19,.27)*sky;
		}
		base*=mix(vec3(.941,.957,1.),vec3(1.12,1.01,.92),min(1.,key));
	}
	float glow=smoothstep(.73,.97,COLOR.r)*smoothstep(.22,.42,COLOR.r-COLOR.b);
	if(COLOR.r>.91 && COLOR.b>.54 && COLOR.g>.74)glow=1.;
	float ruby=step(.86,COLOR.r)*step(COLOR.g,.398)*step(.295,COLOR.b);
	float azure=step(.8,COLOR.b)*step(.69,COLOR.g)*step(COLOR.r,.48);
	base=mix(base,COLOR.rgb*vec3(1.15,1.14,1.07)*breath,max(max(azure,ruby),glow));
	if(uv.y< -12. && abs(uv.x)<3. && h>3.1){
		float aura=falloff(world-vec3(0.,7.,-15.1),.088);
		base+=vec3(.223,.075,.052)*aura;
	}
	float fade=max(depth-eye,0.);
	float wick=1.-smoothstep(.1,.87,glow);
	float fringe=length((SCREEN_UV-.5)*vec2(1.35,1.48));
	float shade=1.-.55*smoothstep(.28,1.04,fringe)*wick;
	base*=shade;
	keylight*=shade;
	vec2 gust=uv*vec2(.158,.29)+vec2(-.061,.016)*sun_time;
	float drift=wash(gust)*.68+wash(gust*1.78+vec2(0.,.041)*sun_time)*.32;
	float ground_mist=smoothstep(.32,.83,drift)*(.064+.32*smoothstep(1.,15.,fade));
	float mist=smoothstep(.7,32.,fade)*.75+ground_mist*(1.-smoothstep(.0,2.62,h));
	mist*=.61+.39*wick;
	float far=max(smoothstep(29.,57.,fade),smoothstep(2.,25.,max(abs(uv.x)-23.,abs(uv.y)-19.)));
	vec3 vapour=mix(vec3(.115,.146,.29),vec3(.234,.382,.588),drift)+vec3(.02,.033,.045)*shaft;
	base=mix(base,vapour,mist);
	base=mix(base,vec3(.082,.118,.183),far);
	keylight*=(1.-mist)*(1.-far);
	base=max(vec3(0.),base+grain*.012);
	if(!moonlit){
		base+=keylight*.91;
		keylight=vec3(0.);
	}
	EMISSION=OUTPUT_IS_SRGB ? base : pow(base,vec3(2.2));
	direct=OUTPUT_IS_SRGB ? keylight : pow(base+keylight,vec3(2.2))-EMISSION;
	ALBEDO=vec3(1.);
}
void light(){
	if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT+=direct*ATTENUATION;
}
