shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
varying vec2 offset;
varying float warmth;
varying float broad;
void vertex(){
	float phase=VERTEX.x*4.181+VERTEX.z*2.012;
	broad=smoothstep(2.22,4.82,abs(UV.x));
	warmth=.94+.052*sin(phase+TIME*4.7)+.025*sin(phase-TIME*11.2);
	vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	eye.xy+=UV*vec2(.97,1.14);
	eye.z+=.205;
	POSITION=PROJECTION_MATRIX*eye;
	offset=sign(UV);
}
void fragment(){
	float r=dot(offset,offset);
	float spread=exp2(-r*9.)*.152+exp2(-r*33.)*.189;
	float core=exp2(-r*135.)*.141;
	vec3 tint=mix(vec3(1.,.46,.095),vec3(1.,.42,.145),broad);
	vec3 glow=tint*(spread+.46*core)*(1.-.53*broad);
	glow+=vec3(1.,.79,.42)*core;
	ALBEDO=OUTPUT_IS_SRGB ? glow : pow(glow,vec3(1.68));
	ALPHA=warmth*(1.-smoothstep(.53,1.,r));
}
