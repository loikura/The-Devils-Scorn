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
varying vec3 plane;
varying float light;
varying float depth;
float hash(vec2 a){
	vec3 x=fract(vec3(a.xyx)*vec3(.1031,.1030,.0973));
	x+=dot(x,x.yzx+33.33);
	return fract((x.x+x.y)*x.z);
}
void vertex(){
	plane=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	depth=-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).z;
	light=dot(normalize(MODEL_NORMAL_MATRIX*NORMAL),normalize(vec3(-.55,.8,.26)));
}
float orb(vec3 p){
	float q=max(0.,1.-dot(p,p)*.055);
	return q*q;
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
void fragment(){
	vec3 ink=COLOR.rgb;
	vec2 uv=world.xz;
	float grain=hash(floor(uv*18.+world.y*9.));
	if(reveal && eye<39. && depth<eye-.20 && world.y>.24){
		float dist=length((SCREEN_UV-pin)*vec2(aspect,1.));
		if(dist<.153 && hash(floor(FRAGCOORD.xy))>smoothstep(.1,.153,dist))discard;
	}
	float key=.49+.17*step(-.29,light)+.17*step(.16,light)+.19*step(.62,light);
	ink*=key;
	if(world.y>.04 && COLOR.r<.7 && COLOR.r>.285 && COLOR.g>.29 && COLOR.b>.36){
		vec2 uvw=vec2(uv.x+uv.y,world.y);
		if(abs(plane.y)>.8)uvw=uv;
		uvw*=vec2(1.24,2.51);
		uvw.x+=.5*mod(floor(uvw.y),2.);
		vec2 tilt=fract(uvw);
		float crack=max(abs(tilt.x-.5),abs(tilt.y-.5));
		float mottled=hash(floor(uvw));
		ink*=.75+.21*mottled+.12*step(.86,tilt.y)-.245*step(.458,crack+.016*grain);
		ink*=mix(vec3(.47,.68,.65),vec3(1.),smoothstep(.1,1.1,world.y-.46*mottled));
	}
	if(world.y>3.1 && abs(plane.y)>.27 && abs(plane.y)<.78 && COLOR.r<.38){
		vec2 tile=vec2(world.z*2.65,world.y*3.31);
		tile.x+=.5*mod(floor(tile.y),2.);
		float tile_edge=fract(tile.y)-.22*pow(abs(fract(tile.x)-.5)*2.,2.);
		ink*=.83+.4*hash(floor(tile))+.22*step(.71,tile_edge)-.36*step(tile_edge,.085);
	}
	if(floor_surface && world.y>=-.005 && world.y<.006){
		vec2 p=uv*vec2(1.52,2.14);
		p.x+=.5*mod(floor(p.y),2.)+.04*sin(uv.y*3.);
		float cell=hash(floor(p));
		vec2 corner=abs(fract(p)-.5);
		float joint=max(corner.x,corner.y);
		float trail=road(uv)+(cell-.5)*.64+grain*.13;
		float mixstone=1.-smoothstep(-.22,.34,trail);
		float stone=.81+cell*.23-.32*step(.462,joint)+.12*step(.39,joint)*(1.-step(.462,joint));
		float moss=sin(uv.x*1.13+uv.y)+cos(uv.y*2.13+.65*uv.x)+.72*grain;
		vec3 land=mix(vec3(.145,.162,.22),vec3(.203,.293,.292),smoothstep(-1.,2.,moss));
		land+=vec3(.089,.045,.026)*step(.83,grain)*step(.41,cell);
		ink=mix(land,vec3(.375,.377,.434)*stone,mixstone);
		ink*=1.-.27*step(.36,trail)*step(trail,.68);
	}
	float fires=orb(world-vec3(0,1,-14.2))+orb(world-vec3(-15,1,-9.5))+orb(world-vec3(11,1,8.7))+orb(world-vec3(-14,1,9.3))+orb(world-vec3(21,1,1))+orb(world-vec3(15,1,-9));
	fires+=orb(world-vec3(4.9,2,13.8))+orb(world-vec3(-4.9,2,13.8))+orb(world-vec3(-2.8,2,5.5))+orb(world-vec3(4,2,.4))+orb(world-vec3(-3.5,2,-7));
	float breath=.943+.043*sin(sun_time*4.43+uv.x)+.023*cos(sun_time*8.+uv.y);
	ink=ink*vec3(.93,.96,1.09)+vec3(.347,.164,.044)*fires*breath;
	ink+=vec3(.125,.077,.028)*orb(world-pawn-vec3(0.,1.,0.));
	if(COLOR.r>.77 && COLOR.r-COLOR.b>.2)ink+=vec3(.32,.19,.044)*breath;
	ink+=.039*(grain-.5);
	float fade=max(depth-eye,0.);
	float silence=smoothstep(.0,1.,fires);
	ink*=mix(vec3(.79,.84,.97),vec3(1.05,.98,.86),silence);
	float penumbra=smoothstep(0.,1.,length((SCREEN_UV-.5)*vec2(1.38,1.39)));
	ink*=1.-.51*penumbra;
	ink+=vec3(.006,.026,.043)*step(0.,sin(uv.y*.87+uv.x*.19+sun_time*.21))*smoothstep(2.,13.,fade);
	float mist=smoothstep(2.,31.,fade)*.69+(.083+.058*sin(uv.x*.67+uv.y*.42+sun_time*.37))*(1.-smoothstep(.31,2.84,world.y));
	ink=mix(ink,vec3(.17,.259,.37),mist);
	ink=mix(ink,vec3(.087,.13,.194),smoothstep(31.,61.,fade));
	float boundary=max(abs(uv.x)-23.,abs(uv.y)-19.);
	float cold=smoothstep(2.,23.,boundary);
	ink=mix(ink,vec3(.092,.127,.196),cold);
	ink=floor(max(ink,vec3(0.))*54.+.5)/54.;
	ALBEDO=OUTPUT_IS_SRGB?ink:pow(ink,vec3(2.2));
}
