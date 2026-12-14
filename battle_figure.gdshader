shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_prepass_alpha, shadows_disabled;
uniform sampler2D drawing : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 rect;
uniform float aspect;
uniform vec2 texel;
uniform vec4 rim : source_color;
uniform bool chief;
uniform bool lampbearer;
uniform bool flip;
uniform bool mono;
uniform bool echo;
uniform bool hovered;
uniform bool hovering;
uniform float clock_offset;
uniform float bank;
uniform float hurt;
uniform float strike;
varying float tide;
void vertex(){
	// A single hinged cel. No UV displacement or stretching of the drawing.
	tide = sin(TIME * (chief ? 1.47 : 2.18) + clock_offset);
	vec2 d=vec2((UV.x-.5)*aspect,1.-UV.y);
	float a=bank+.006*tide;
	d=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*d;
	if(hovering) d.y+=.044+.027*tide;
	vec4 foot=VIEW_MATRIX*MODEL_MATRIX[3];
	foot.xy+=d*2.*length(MODEL_MATRIX[1].xyz);
	POSITION=PROJECTION_MATRIX*foot;
}
void fragment(){
	vec2 st=vec2(flip?1.-UV.x:UV.x,UV.y);
	vec2 uv=rect.xy+st*rect.zw;
	vec4 art=texture(drawing,uv);
	if(art.a<.13) discard;
	// One side light warms the face. Sample coverage rather than contrast
	// to avoid tracing every fold and brush mark.
	float key=1.-texture(drawing,uv+vec2(4.,-3.)*texel).a;
	float pale=1.-texture(drawing,uv-vec2(3.,1.)*texel).a;
	float top=1.-smoothstep(.13,.96,st.y);
	vec3 color=art.rgb*(.96+.145*top);
	vec3 gold=rim.rgb;
	if(echo) color=mix(color,vec3(.84,.28,.28)*dot(color,vec3(.28,.5,.22)),.57);
	if(chief) color+=gold*top*(.027+.012*tide);
	// The smaller attendant rekindles the boss's shield each round. Its
	// light remains readable when a pull swaps the order of the two.
	if(lampbearer){
		float lantern=1.-smoothstep(.0,.62,length(st-vec2(.27,.34)));
		color=mix(color,mono?vec3(1.):gold,lantern*(.18+.07*tide));
	}
	float edge=key*(.27+.22*top)+(chief?.235:.116)*pale;
	float touch=hovered?.137:0.;
	color=mix(color,gold,clamp(edge+touch+strike*.082,0.,.82));
	color=mix(color,vec3(1.,.83,.77),hurt*.49);
	if(mono){
		float l=dot(color,vec3(.299,.587,.114));
		float screen=step(.65,fract((FRAGCOORD.x+FRAGCOORD.y)*.33))*.052;
		color=vec3(mix(l,smoothstep(.05,.64,l),.41)-screen*sin(l*3.14159));
	}
	ALBEDO=color;
	ALPHA=smoothstep(.13,.89,art.a);
}
