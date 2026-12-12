shader_type spatial;
render_mode cull_disabled,blend_mix,unshaded,depth_draw_never;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 q=UV;
	float flicker=sin(TIME*1.65+p.x*2.71+p.z)*.038;
	float radius=length(q);
	float lamp=COLOR.r;
	float fade=(1.-smoothstep(.53,.99,radius+flicker))*.81+.19*(1.-smoothstep(.12,.98,radius));
	vec3 paint=mix(vec3(.088,.045,.165),vec3(1.,.732,.267),lamp);
	ALBEDO=OUTPUT_IS_SRGB?paint:pow(paint,vec3(2.2));
	ALPHA=mix(fade,1.-smoothstep(.0,1.,radius),lamp)*COLOR.a*(1.+flicker*lamp*4.);
}
