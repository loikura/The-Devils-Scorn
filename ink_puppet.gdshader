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
uniform float shine;
void vertex() {
	// Stand the illustrated cel in camera space with a hinge at its feet.
	// Its actual foot stays on the path for every heading and pitch.
	vec2 d = vec2(UV.x-.5,1.-UV.y);
	d.x *= cell.z * 1.5 / cell.w;
	float a = bank;
	d = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*d;
	d.y += bounce;
	vec4 foot = VIEW_MATRIX * MODEL_MATRIX[3];
	foot.xy += d*paper_height*length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * foot;
}
void fragment() {
	vec2 st = vec2(mirror ? 1.-UV.x : UV.x, UV.y);
	vec2 uv = cell.xy + st*cell.zw;
	vec4 ink = texture(drawings,uv);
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
	ALBEDO = color;
	ALPHA = smoothstep(.135,.94,ink.a);
}
