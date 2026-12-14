shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform vec4 rim : source_color;
uniform bool mono;
uniform float arrival=1.;
varying vec2 q;
void vertex(){
	// An eclipse hangs behind the enemy's shoulders. It moves with their
	// physical slot, including through a successful player reposition.
	q=vec2(UV.x-.5, .5-UV.y);
	vec2 d=q * 1.02 + vec2(-.031,.666);
	vec4 foot=VIEW_MATRIX*MODEL_MATRIX[3];
	foot.xy+=d*2.*length(MODEL_MATRIX[1].xyz);
	foot.z-=.035;
	POSITION=PROJECTION_MATRIX*foot;
}
float stroke(float d,float rad,float w){
	return 1.-smoothstep(w*.17,w,abs(d-rad));
}
void fragment(){
	float d=length(q);
	if(d>.5) discard;
	float phi=atan(q.y,q.x+.00001);
	float pulse=.5+.5*sin(TIME*1.05);
	float shadow=.45*(1.-smoothstep(.26,.5,d));
	float flare=(1.-smoothstep(.07,.39,d))*(.18+.053*pulse);
	float threads=stroke(d,.294,.0025)*.66+stroke(d,.306,.0019)*.49;
	float turn=phi+TIME*.049;
	threads*=smoothstep(-.64,.81,sin(turn*3.)+.36*cos(7.*turn));
	float tooth=abs(fract(turn*7.63944)-.5);
	threads+=(1.-smoothstep(.014,.053,tooth))*stroke(d,.305,.016)*.72;
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
	float light=(threads+flare)*(.66+.32*grain);
	if(arrival<1.){
		float bloom=sin(arrival*3.14159265);
		float radius=.10+.34*(1.-pow(1.-arrival,2.));
		float edge=stroke(d,radius,.006);
		light+=bloom*(edge*.41+.32*(1.-smoothstep(.2,.48,d)));
		light=min(light,1.);
	}
	vec3 dark=mono?vec3(.84):vec3(.043,.023,.062);
	vec3 gold=mono?vec3(.04):rim.rgb;
	float amount=shadow+light*(1.-shadow);
	ALBEDO=mix(dark,gold,light/max(amount,.001));
	ALPHA=amount;
}
