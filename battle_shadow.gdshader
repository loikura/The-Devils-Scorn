shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform sampler2D drawing : filter_linear_mipmap, repeat_disable;
uniform vec4 rect;
uniform float aspect;
uniform bool flip;
uniform bool mono;
uniform float bank;
uniform float metric=1.;

void vertex(){
	float elevation=1.-UV.y;
	// Orthographic and perspective battle cameras both look down -Z.
	// Cast the painted silhouette across the floor from the left footlight.
	VERTEX=vec3((UV.x-.5)*aspect+elevation*(.385-bank),.004,-.635*elevation)*2./metric;
}
void fragment(){
	float h=1.-UV.y;
	vec2 st=vec2(flip?1.-UV.x:UV.x,UV.y);
	vec2 ink=rect.xy+st*rect.zw;
	vec2 spread=(.003+.012*h)*rect.zw;
	float coverage=texture(drawing,ink,1.).a*2.;
	coverage+=texture(drawing,ink+spread,1.).a+texture(drawing,ink-spread,1.).a;
	spread.x*=-1.;
	coverage+=texture(drawing,ink+spread,1.).a+texture(drawing,ink-spread,1.).a;
	float opacity=mix(.53,.047,smoothstep(.0,1.,h))*coverage/6.;
	ALBEDO=mono?vec3(.028):vec3(.023,.014,.050);
	ALPHA=opacity;
}
