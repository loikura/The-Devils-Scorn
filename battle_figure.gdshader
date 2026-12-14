shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_prepass_alpha, shadows_disabled;
uniform sampler2D drawing : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 rect;
uniform float aspect;
uniform vec2 texel;
uniform vec4 rim : source_color;
uniform bool chief;
uniform bool gravedigger;
uniform bool lampbearer;
uniform bool flip;
uniform bool mono;
uniform bool echo;
uniform bool chapel = false;
uniform bool native_pixels;
uniform float rows=92.;
uniform float metric=1.;
uniform vec4 hearth[14];
uniform bool hovered;
uniform bool hovering;
uniform float clock_offset;
uniform float bank;
uniform float hurt;
uniform float strike;
uniform float arrival=1.;
varying float tide;
varying float glow;
void vertex(){
	// A single hinged cel. No UV displacement or stretching of the drawing.
	tide = sin(TIME * (chief ? 1.47 : 2.18) + clock_offset);
	vec2 d=vec2((UV.x-.5)*aspect,1.-UV.y);
	float a=native_pixels?round(bank*35.)/35.:bank+.004*tide;
	d=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*d;
	if(hovering) d.y+=.044+.027*tide;
	vec4 foot=VIEW_MATRIX*MODEL_MATRIX[3];
	foot.xy+=d*(2./metric)*length(MODEL_MATRIX[1].xyz);
	glow=0.;
	if(chapel){
		vec3 world=(INV_VIEW_MATRIX*foot).xyz;
		for(int i=7; i<13; i++){
			vec3 delta=hearth[i].xyz-world;
			float flame=.95+.057*cos(TIME*7.17+float(i)*5.);
			glow+=hearth[i].w*flame/(1.+dot(delta,delta)*.5);
		}
	}
	POSITION=PROJECTION_MATRIX*foot;
}
void fragment(){
	vec2 st=vec2(flip?1.-UV.x:UV.x,UV.y);
	vec2 grid=vec2(round(rows*aspect),rows);
	vec2 stride=rect.zw/grid;
	vec2 uv=rect.xy+(floor(st*grid)+.5)*stride;
	float lod=max(0.,log2(stride.y/texel.y)-.26);
	vec4 art;
	float key=.0;
	float pale=.0;
	if(native_pixels){
		vec2 dot_uv=(floor(st/texel)+.5)*texel;
		art=textureLod(drawing,dot_uv,0.);
		vec2 rim_step=vec2(gravedigger?.0065:.012);
		key=1.-step(.41,textureLod(drawing,dot_uv-rim_step,0.).a);
		pale=1.-step(.41,textureLod(drawing,dot_uv+vec2(rim_step.x,-rim_step.y),0.).a);
	}else{
		// A single brush pixel across all scales. Neighbour silhouettes
		// pick out folds facing the light without outlining every detail.
		art=textureLod(drawing,uv,lod);
		key=1.-step(.41,textureLod(drawing,uv+stride*vec2(1.,-1.),lod).a);
		pale=1.-step(.41,textureLod(drawing,uv-stride*vec2(1.,-1.),lod).a);
	}
	if(art.a<.43)discard;
	float top=1.-smoothstep(.13,.96,st.y);
	vec3 color=art.rgb*(.96+.145*top);
	vec3 gold=rim.rgb;
	if(native_pixels){
		color*=mix(vec3(.80,.81,.95),vec3(1.,1.,1.),.46+.54*top);
		color+=pale*vec3(.068,.142,.218)*top;
		if(gravedigger){
			vec2 flame=vec2(.46,.76)+vec2(.03*tide,.009*tide);
			float warm=1.-smoothstep(.02,.34,length(st-flame));
			float coal=1.-smoothstep(.0,.066,length(st-vec2(.381,.282)));
			color*=mix(vec3(.77,.83,.96),vec3(1.13,1.04,.87),warm);
			color+=vec3(.36,.142,.018)*warm*warm*(.87+.13*cos(TIME*8.));
			color+=vec3(.74,.067,.013)*coal*(.84+.16*tide);
		}
	}
	if(echo) color=mix(color,vec3(.84,.28,.28)*dot(color,vec3(.28,.5,.22)),.57);
	if(chief) color+=gold*top*(.027+.012*tide);
	if(chapel){
		float light=clamp(glow*.70,0.,1.);
		color*=mix(vec3(.90,.92,1.10),vec3(1.12,1.01,.89),light);
		color+=vec3(.103,.050,.012)*light;
		color+=vec3(.022,.029,.065)*top*st.x;
	}
	// The smaller attendant rekindles the boss's shield each round. Its
	// light remains readable when a pull swaps the order of the two.
	if(lampbearer){
		float lantern=1.-smoothstep(.0,.62,length(st-vec2(.27,.34)));
		color=mix(color,mono?vec3(1.):gold,lantern*(.18+.07*tide));
	}
	if(!native_pixels){
		float value=dot(color,vec3(.26,.57,.17));
		color=mix(vec3(.077,.054,.12),color, .76+.28*smoothstep(.08,.46,value));
		color=mix(color,vec3(.085,.055,.115),.66*pale);
	}
	float edge=key*(.14+.23*top);
	float touch=hovered?.137:0.;
	color=mix(color,gold,clamp(edge+touch+strike*.082,0.,.82));
	if(chief && arrival<1.){
		// Warm rim appears first, then a sloping break in the shadow
		// travels from the head down to the ground.
		float wave=1.68*arrival-.31-st.y-.15*(st.x-.5);
		float lit=smoothstep(-.23,.23,wave);
		float crest=1.-smoothstep(.0,.18,abs(wave));
		color=mix(vec3(.012,.009,.031)+color*.13+gold*(key+pale)*.22,color,lit);
		color+=gold*crest*(.07+.22*key);
	}
	color=mix(color,vec3(1.,.83,.77),hurt*.49);
	if(mono){
		float l=dot(color,vec3(.299,.587,.114));
		float screen=step(.65,fract((FRAGCOORD.x+FRAGCOORD.y)*.33))*.052;
		color=vec3(mix(l,smoothstep(.05,.64,l),.41)-screen*sin(l*3.14159));
	}
	ALBEDO=native_pixels?color:round(color*vec3(18.,17.,20.))/vec3(18.,17.,20.);
	ALPHA=1.;
}
