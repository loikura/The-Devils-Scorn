shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform bool cloth;
uniform float wind=0.;
uniform float gait=0.;
uniform float haste=0.;
uniform bool ember;
varying vec3 cloth_light;
varying vec3 norm;
void vertex(){
	if(cloth){
		float length_ = max(0.,-VERTEX.y);
		float p = wind*3.+VERTEX.x*8.+length_*4.;
		VERTEX.x += (.024*sin(p)+.039*haste*sin(gait+length_*2.))*length_;
		VERTEX.z += (.018*sin(p*.78)+.022*haste*cos(gait*.76+length_))*length_;
	}
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 paint=COLOR.rgb;
	if (OUTPUT_IS_SRGB) {paint=pow(max(paint,vec3(.00005)),vec3(.45455));}
	cloth_light=paint;
}
void fragment(){
	vec3 paint=cloth_light;
	vec3 n=normalize(norm);
	float light=dot(n,normalize(vec3(-.51,.78,.21)));
	float lit=smoothstep(-.18,.0,light)*.31+.22*smoothstep(.29,.54,light)+.47*smoothstep(-.42,.85,light);
	vec3 col=paint*mix(vec3(.57,.57,.72),vec3(1.18,1.12,1.07),lit);
	float rim=1.-smoothstep(.06,.34,abs(dot(n,normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz))));
	col+=rim*vec3(.12,.075,.055)*smoothstep(-.19,.36,light);
	col*=1.-.30*(1.-smoothstep(.0,.135,abs(dot(n,normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz)))));
	if(ember && paint.r>.93 && paint.g>.82){col=vec3(1.,.88+.04*sin(wind*7.),.42);}
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
}
