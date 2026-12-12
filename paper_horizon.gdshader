shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int layer = 0;
uniform vec3 high : source_color;
uniform vec3 low : source_color;
uniform vec3 accent : source_color;
uniform bool stars = false;
varying vec3 p;
float noise(vec2 q) {
	vec3 v = fract(vec3(q.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void vertex(){ p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec3 paint;
	if(layer == 0) {
		float depth = smoothstep(-1.5,2.4,p.y);
		paint = mix(low, high, depth);
		if(stars) {
			vec2 q = p.xy*vec2(4.,4.);
			float h = noise(floor(q));
			vec2 uv = abs(fract(q)-.5);
			float shine = 1.-smoothstep(.02,.064,length(uv)*(.65+uv.x*uv.y*9.));
			paint = mix(paint,accent,step(.70,h)*shine*(.69+.3*sin(TIME+h*79.)));
		}
	} else if(layer == 1) {
		vec2 q = p.xz;
		float crest = sin(q.x*.87+TIME*.4)*.15 + sin(q.x*.48-TIME*.52)*.12;
		q.y+=crest;
		vec2 uv = q*vec2(.63,5.6);
		uv.x += TIME*.21;
		uv.x += noise(vec2(floor(uv.y),.25));
		float h = noise(floor(uv));
		vec2 mark = fract(uv)-.5;
		float glint = 1.-smoothstep(.40,.51,length(mark*vec2(1.,3.8)));
		paint = mix(low,high,.46+.13*sin(q.y*2.52+TIME)+h*.15+.08*crest);
		paint = mix(paint,accent,glint*smoothstep(.54,.96,h)*(.56+.29*sin(TIME*1.62+h*210.)));
	} else {
		// Bits are extruded visually by two independent moving screens in front of the archive.
		vec2 q = layer==2 ? p.xy*vec2(5.1,3.6) : p.xz*vec2(1.6,1.);
		float channel = noise(vec2(floor(q.x),.37));
		q.y += TIME*(2.1+channel*4.)+channel*160.;
		float h = noise(floor(q));
		float trail = fract(q.y/21.+channel*60.);
		vec2 s = abs(fract(q)-.5);
		float ring = abs(length(s*vec2(1.35,1.))-.27);
		float one = max(s.x*.65,s.y-.22);
		float glyph = 1.-smoothstep(.037,.06,h<.5?ring:one);
		paint = mix(low,high,channel*.21+.075*sin(q.x*.16));
		paint = mix(paint,mix(high,accent,smoothstep(.91,.992,trail)),glyph*(.16+.84*trail)*step(.21,h));
	}
	ALBEDO = paint;
}
