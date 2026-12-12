shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform bool mono;
void fragment() {
	vec2 p = (UV-.5)*2.;
	float t = length(p);
	ALBEDO = mono ? vec3(.07) : vec3(.115,.058,.135);
	ALPHA = .27*(1.-smoothstep(.35,1.,t)) + .21*(1.-smoothstep(.58,.62,t));
}
