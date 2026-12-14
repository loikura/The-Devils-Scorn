shader_type canvas_item;
render_mode unshaded;
uniform float lightning : hint_range(0.0, 1.0) = 0.0;
uniform float frame_width = 1.0;

float scatter(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float taper(vec2 uv, vec2 center, float k) {
	vec2 d=(uv-center)*vec2(1.777,1.)/k;
	float t=TIME*4.8+31.*center.x;
	float flicker=.79+.14*sin(t)+.07*sin(t*1.89+.68);
	float wick=1.-smoothstep(0.,.013,length(d*vec2(1.,.47)));
	return flicker*(.22*exp(-length(d)*32.)+wick*.47);
}
void fragment(){
	vec2 uv=vec2(.5+(UV.x-.5)*frame_width,UV.y);
	float offset=uv.x-clamp(uv.x,0.,1.);
	float fold=exp(-18.*abs(offset));
	uv.x-=offset+sign(offset)*(.055*(1.-fold));
	vec3 art=texture(TEXTURE,uv).rgb;
	float v=length((uv-vec2(.5,.187))/vec2(.181,.207));
	float jaw=1.-smoothstep(.56,1.11,v);
	float bolt=1.-smoothstep(.07,.19,length((uv-vec2(.746,.126))*vec2(1.67,.79)));
	float window=1.-smoothstep(.39,.59,length((uv-vec2(.50,.13))*vec2(1.54,1.)));
	float side=smoothstep(.065,.244,abs(uv.x-.50));
	float aisles=smoothstep(.4,.75,uv.y);
	float shimmer=.5+.22*sin(TIME*2.7)+.18*sin(TIME*4.19+uv.x*6.)+.10*sin(TIME*7.1);
	float warm=side*aisles*shimmer;
	vec3 tint=vec3(.85,.80,.81)+vec3(.28,.16,.09)*warm;
	vec3 shade=art*tint*(1.-.83*jaw)*(1.-.81*bolt)*(1.-.17*window);
	shade+=art*vec3(.87,1.,1.18)*lightning*(.14+.48*window+.45*jaw+.31*bolt);
	float glow=taper(uv,vec2(.047,.513),1.5)+taper(uv,vec2(.067,.535),1.)
		+taper(uv,vec2(.249,.664),.93)+taper(uv,vec2(.31,.718),.56)
		+taper(uv,vec2(.942,.585),1.4)+taper(uv,vec2(.961,.575),1.2)
		+taper(uv,vec2(.76,.682),.88)+taper(uv,vec2(.699,.724),.63);
	shade+=vec3(1.,.5,.17)*glow;
	// Dust in the updraft of warm air between the pews.
	vec2 a=uv*vec2(27.,14.);
	a.y+=TIME*.378;
	a.x+=.23*sin(TIME*.73+a.y*.67);
	float pick=scatter(floor(a));
	float coal=(1.-smoothstep(.003,.034,length((fract(a)-.5)*vec2(1.5,.79))))*step(.90,pick);
	coal*=side*(.54+.45*sin(pick*98.+TIME*2.7));
	vec3 lit=shade+vec3(.97,.53,.17)*coal;
	COLOR=vec4(lit*mix(.09,1.,fold),1.);
}
