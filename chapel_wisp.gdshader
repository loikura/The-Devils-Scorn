shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform float t;
uniform bool pixel;
varying float opacity;
varying vec3 hue;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	vec4 q=VIEW_MATRIX*vec4(p,1.);
	bool mote=length(MODEL_MATRIX[2].xyz)<.5;
	float r=p.x*29.+p.z*13.;
	if(mote) {
		q.xy+=.33*vec2(cos(t*.91+r),sin(t*1.07+r));
		q.z+=sin(t*.44+r)*.33;
	}
	q.xy+=VERTEX.xy;
	POSITION=PROJECTION_MATRIX*q;
	opacity=mote?.69+.28*sin(t*2.34+r):.61+.06*sin(t*5.113+r);
	hue=mote&&mod(r,3.)>1.?vec3(.46,.78,1.):vec3(1.,.51,.178);
}
void fragment(){
	float a=max(0.,1.-2.*distance(UV,vec2(.5)));
	if(pixel)a=floor(a*8.)/8.;
	ALBEDO=hue;
	ALPHA=a*a*opacity;
}
