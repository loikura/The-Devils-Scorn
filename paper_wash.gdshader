shader_type spatial;
render_mode unshaded, cull_disabled;
// All ceramics, plaster and enamel share this wash. The brush follows the model.
uniform bool lookout = false;
uniform bool etching = false;
uniform int movement = 0;
uniform vec3 twilight : source_color = vec3(1.0);
varying vec3 p;
varying vec3 n;
varying float pulse;
varying float dissolve;
float speck(vec2 co) {
	vec3 v = fract(vec3(co.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void vertex() {
	// UV carries the mechanism and travel in world units, baked at assembly.
	if (UV.x>.5) {
		float phase=UV.y;
		if (UV.x<1.5) VERTEX.y+=phase*(.15+.177*sin(TIME*.92));
		else if (UV.x<2.5) VERTEX.y+=phase*.254*sin(TIME*1.39);
		else if (UV.x<3.5) VERTEX.xy+=phase*vec2(.11*cos(TIME*.82),.154*sin(TIME*1.53));
		else if (UV.x<4.5) VERTEX.xyz+=phase*vec3(2.278*cos(TIME*.50),.623*cos(TIME*.50)+.26*sin(TIME*.50),-2.271*sin(TIME*.50));
		else if (UV.x<5.5) {
			float run=sin(TIME*.86)*phase;
			VERTEX.xy+=vec2(run,run*.241+.034*abs(sin(14.*run)));
		}
		else if (UV.x<6.5) VERTEX.xy+=phase*vec2(.187*sin(TIME*1.01),.113*cos(TIME*1.51));
	}
	pulse = 0.;
	dissolve = 0.;
	if (movement == 1) {
		VERTEX.y += .142*sin(TIME*1.3 + VERTEX.x*.8 + VERTEX.z*.3);
		VERTEX.x += .167*cos(TIME*.91 + VERTEX.z);
	}
	if (movement == 3) {
		float gust = sin(TIME*2.3+VERTEX.x*1.48+VERTEX.z*.53)+.41*sin(TIME*3.44+VERTEX.z*1.3);
		VERTEX.x += .084*gust*clamp(VERTEX.y,.0,1.);
		VERTEX.z += .032*gust*VERTEX.y;
	}
	if (movement == 4) {
		float age=fract(COLOR.r+TIME*.285);
		float scale_=COLOR.g*1.32;
		VERTEX.y+=age*1.71*scale_;
		VERTEX.x-=scale_*(age*age*2.816+age*.224*cos(age*4.5+TIME*1.2));
		VERTEX.z+=age*.18*sin(TIME*1.22);
		VERTEX+=NORMAL*scale_*(.276*age);
		dissolve=smoothstep(.61,1.,age);
		COLOR.rgb=mix(vec3(.64,.63,.65),vec3(.964,.93,.845),smoothstep(.0,.51,age));
	}
	if (movement == 5) {
		VERTEX.y += .153*sin(TIME*1.1 + VERTEX.x*1.67+VERTEX.z*.92);
		VERTEX.x += .64*sin(TIME*.631 + VERTEX.z*.58);
	}
	if (movement == 2) {
		pulse = sin(TIME*2.+VERTEX.x*13.+VERTEX.z*7.)*.12;
		VERTEX.y += .16*sin(TIME*1.3 + VERTEX.x*2. + VERTEX.z*2.);
		VERTEX.x += .08*cos(TIME*1.7 + VERTEX.z*1.8);
	}
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	if (dissolve>.0 && speck(floor(FRAGCOORD.xy))<dissolve) discard;
	if (lookout && p.y>.23 && -VERTEX.z < 32.1) {
		vec2 focus = (SCREEN_UV-vec2(.5,.551))*vec2(2.30,1.);
		float reveal = smoothstep(.069,.135,length(focus));
		if (reveal<.999 && speck(floor(FRAGCOORD.xy*.73))>=reveal) discard;
	}
	vec3 normal = normalize(n);
	float sun = dot(normal,normalize(vec3(-.52,.85,.28)));
	float light = .771 + .127*smoothstep(-.12,.09,sun) + .128*smoothstep(.3,.48,sun);
	light += .035*normal.y;
	float rim = abs(dot(normal, INV_VIEW_MATRIX[2].xyz));
	float edge = 1.-smoothstep(.02,.26,rim);
	vec3 paint = COLOR.rgb;
	if (lookout && abs(p.y)<.025 && normal.y>.94 && abs(p.z)<4.8){
		float t = abs(p.z + .29*sin(p.x*1.12)+.45*cos(p.x*.39));
		vec2 cells=p.xz*vec2(1.2,2.)+vec2(.12*sin(p.z*3.),.11*sin(p.x*4.));
		cells.x+=.5*mod(floor(cells.y),2.);
		float shade=speck(floor(cells));
		vec2 corner=abs(fract(cells)-.5);
		float patch=1.-smoothstep(.43,.49,max(corner.x,corner.y)+.9*max(0.,corner.x+corner.y-.75));
		paint*=.94+(.05+shade*.072)*patch + .045*(1.-smoothstep(1.7,4.2,t));
		paint*=.83+.17*(1.-smoothstep(3.38,4.87,t));
	}
	vec3 stroke = vec3(.13,.10,.16);
	float specks = speck(floor(FRAGCOORD.xy*.60))-.5;
	if (etching) {
		float value = dot(paint,vec3(.28,.54,.18));
		float stripe = smoothstep(.86,.90,fract(dot(FRAGCOORD.xy,vec2(.125,.15))));
		value *= .93 + .07*light - .14*stripe*(1.-smoothstep(-.6,.23,sun));
		paint = mix(vec3(.07,.075,.095),vec3(.99,.985,.965),value);
		paint = mix(paint,vec3(.08),edge*.83);
	} else {
		paint *= mix(vec3(.89,.91,1.),vec3(1.,1.,.97),light-.38)*light;
		paint = mix(paint,stroke,.29*edge);
	}
	paint += pulse + specks*.026;
	if (!OUTPUT_IS_SRGB) paint = pow(max(paint,vec3(0.)),vec3(2.2));
	// Restrict the warm highlights to windows and candles. Depth falls away
	// into the local night colour and distant masonry merges with the mist.
	vec3 dyed = paint*twilight;
	if(!etching){
		float lamplight = smoothstep(.86,.99,COLOR.r)*smoothstep(.53,.76,COLOR.g)*(1.-smoothstep(.36,.69,COLOR.b));
		float gleam = .87+.065*sin(TIME*3.56+p.z)+.042*sin(TIME*7.8+p.x);
		dyed = mix(dyed,vec3(1.,.68,.31)*gleam,lamplight);
		float horizon = smoothstep(33.,46.,-VERTEX.z);
		vec3 haze = vec3(.025,.033,.058)+pow(twilight,vec3(2.))*vec3(.18,.245,.29);
		dyed = mix(dyed,haze,horizon*(lookout?.77:.43));
	}
	ALBEDO = dyed;
}
