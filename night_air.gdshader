shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform int weather = 1;
uniform bool roaming = false;
uniform vec3 ink : source_color;
varying vec2 drift;

float rand(vec2 xy) {
	vec3 a=fract(vec3(xy.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float mist(vec2 p) {
	vec2 x=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(rand(x),rand(x+vec2(1.,0.)),u.x),mix(rand(x+vec2(0.,1.)),rand(x+vec2(1.)),u.x),u.y);
}
void vertex() {
	POSITION=vec4(VERTEX.xy,1.,1.);
	drift = vec2(dot(INV_VIEW_MATRIX[3].xz, INV_VIEW_MATRIX[0].xz),dot(INV_VIEW_MATRIX[3].xz,INV_VIEW_MATRIX[2].xz));
}
float mote(vec2 p, float size_,float speed) {
	float h = rand(floor(p));
	vec2 v = (fract(p)-.5) + .2*vec2(cos(h*83.),sin(h*25.+TIME*speed));
	float turn=h*6.28+TIME*speed;
	v = mat2(vec2(cos(turn),-sin(turn)),vec2(sin(turn),cos(turn)))*v;
	float shape = length(v*vec2(1.4,.8));
	if(weather==2) shape=max(abs(v.x),abs(v.y)*.65);
	if(weather==9) shape=abs(length(v)-.068)*2.7;
	if(weather==5) shape=min(length(v*vec2(.6,2.)),length(v*vec2(2.,.6)));
	return (1.-smoothstep(size_*.36,size_,shape))*smoothstep(.66,.78,h)*(.62+.37*sin(h*982.+TIME*1.9));
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = (uv-.5)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
	vec2 space = p + (roaming ? drift*vec2(.024,.012):vec2(0.));
	float night = smoothstep(.25,.83,length((uv-vec2(.5,.55))*vec2(1.17,.91)));
	float edge = weather==4?.085:(roaming?.51:.36);
	float dark=night*edge;
	float vapour=0.;
	float lit=0.;
	vec2 sweep=vec2(.048,.124);
	float radius=.042;
	float rate=.84;
	if(weather==3 || weather==9 || weather==1 || weather==8){
		vec2 layer = space*vec2(2.25,9.) + vec2(TIME*.104,0.);
		float fog = .64*mist(layer)+.36*mist(2.21*layer+vec2(-TIME*.43,.0));
		float veil = smoothstep(.27,.84,fog);
		vapour=veil*(.33+.67*smoothstep(.04,.46,abs(uv.y-.51)));
		if(weather==3){
			vapour*=.29;
			sweep=vec2(-.013,.027);
			rate=.44;
		} else if(weather==9){
			vapour*=.16;
			radius=.026;
			sweep=vec2(.012,.051);
		} else {
			vapour*=.083;
			if(weather==8) sweep=vec2(.19,.017);
			else sweep=vec2(-.045,.145);
		}
	} else if(weather==2 || weather==6){
		float ray=p.x-.29*p.y;
		float strand=smoothstep(.93,1.,cos(ray*(weather==2?19.:8.)+sin(TIME*.46)*.54));
		vapour=strand*(1.-uv.y)*.095;
		sweep=vec2(.021,-.087);
		radius=weather==2?.069:.042;
	} else if(weather==7){
		lit=.028*(1.-smoothstep(.0,.02,abs(fract(uv.y+TIME*.14)-.5)));
		dark+=.028*step(.5,fract(FRAGCOORD.y*.5));
	} else if(weather==5){
		sweep=vec2(.036,.003);
		radius=.061;
	} else {
		sweep=vec2(.033,-.022);
		radius=.021;
	}
	if(weather!=7 && weather!=10){
		vec2 wind=(space+sweep*TIME);
		wind.x+=.033*cos(3.*space.y+TIME*rate);
		lit+=mote(wind*vec2(5.1,5.4),radius,rate)*.8;
		lit+=mote((space+sweep*TIME*.57)*9.2,radius*.51,rate)*.51;
	}
	float amount=clamp((lit+vapour)*(roaming?1.:.54),.0,.91);
	float opacity=dark*(1.-amount)+amount;
	ALBEDO=mix(vec3(.018,.012,.036),ink,amount/max(opacity,.0001));
	ALPHA=opacity;
}
