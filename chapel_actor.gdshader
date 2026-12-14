shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_prepass_alpha, shadows_disabled;
uniform sampler2D drawings : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cell = vec4(0.,0.,.333333,.5);
uniform bool mirror;
uniform bool mono;
uniform float paper_height = 2.;
uniform float bank;
uniform float bounce;
uniform float hit;
uniform float frame_ratio = 0.;
uniform float shine;
uniform bool pixel;
uniform float glow = 0.;
uniform float clock;
uniform float indoor;
void vertex() {
	// Stand the illustrated cel in camera space with a hinge at its feet.
	// Its actual foot stays on the path for every heading and pitch.
	vec2 d = vec2(UV.x-.5,1.-UV.y);
	d.x *= frame_ratio > .01 ? frame_ratio : cell.z * 1.5 / cell.w;
	float a = bank;
	d = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*d;
	d.y += bounce;
	vec4 foot = VIEW_MATRIX * MODEL_MATRIX[3];
	foot.xy += d*paper_height*length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * foot;
}
void fragment() {
	vec2 st = vec2(mirror ? 1.-UV.x : UV.x, UV.y);
	if(pixel) st=(floor(st*64.)+.5)/64.;
	vec2 uv = cell.xy + st*cell.zw;
	vec4 ink = pixel ? textureLod(drawings,uv,2.55) : texture(drawings,uv);
	if(ink.a<.135) discard;
	vec3 color = ink.rgb;
	if (mono) {
		float l = dot(color,vec3(.299,.587,.114));
		float tone = smoothstep(.29,.7,l);
		float screen = step(.64,fract((FRAGCOORD.x+FRAGCOORD.y)*.33))*.05;
		color = vec3(mix(l*.58,tone*.62+.38*l,.76)-screen*sin(l*3.14159));
	}
	color = mix(color,vec3(1.,mono?1.:.87,mono?1.:.82),hit);
	color += shine*vec3(1.,mono?1.:.71,mono?1.:.24);
	float source=glow*(.96+.04*sin(clock*6.7))*smoothstep(.0,.46,1.-UV.y);
	float wax= smoothstep(.2,.0+1.,1.-UV.y)*max(0.,1.-3.6*abs(st.x-.75))*step(.1,frame_ratio);
	float edge=1.-smoothstep(.0,.68,texture(drawings,uv+vec2(-.012,-.009)*cell.zw).a);
	color *= mix(vec3(.77,.82,1.02),vec3(1.05,.94,.83),source);
	color *= mix(.59,1.,smoothstep(.0,.21,1.-UV.y));
	color += vec3(.18,.083,.025)*(source*(.55+UV.x*.86)+wax*(.42+.06*sin(clock*4.)));
	color += edge*vec3(.24,.34,.51)*(.26+indoor*.22);
	if(pixel){
		color = floor(color*13.+.5)/13.;
		ink.a=step(.40,ink.a);
	}
	ALBEDO = color;
	ALPHA = smoothstep(.135,.94,ink.a);
}
