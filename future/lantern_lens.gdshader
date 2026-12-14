shader_type canvas_item;
render_mode unshaded;
uniform float overview;
uniform bool inside;

uniform vec2 hero;
uniform float landmark;
vec3 hot(vec3 v){return v*smoothstep(.73,1.,v.r)*smoothstep(.26,.82,v.g)*smoothstep(.12,.44,v.r-v.b);}
void fragment(){
	vec2 p=UV;
	vec2 px=TEXTURE_PIXEL_SIZE;
	vec3 v=texture(TEXTURE,p).rgb;
	float height=1./px.y;
	float front=smoothstep(.79,1.025,p.y);
	float far=1.-smoothstep(.0,.45,p.y);
	// When the chapel leads the shot, rack focus onto the central window.
	far*=1.-.89*landmark*(1.-smoothstep(.096,.25,abs(p.x-.5)));
	float soft=clamp(far+.92*front,.0,1.)*(1.-overview);
	vec2 delta=(p-hero)*vec2(px.y/px.x,1.);
	soft*=smoothstep(.15,.28,length(delta));
	float radius=min(6.65,height*(inside?.0033:.0067))*soft;
	if(radius>.52){
		vec2 offset=px*radius;
		vec3 b=vec3(.0);
		for(int i=0;i<12;i++){
			float a=float(i)*2.39996;
			b+=texture(TEXTURE,p+offset*vec2(cos(a),sin(a))*sqrt((float(i)+.5)/12.)).rgb;
		}
		v=mix(v,b/12.,min(.957,1.53*soft));
	}
	vec3 lamp=vec3(0.);
	for(int i=0;i<8;i++){
		float a=float(i)*2.39996;
		lamp+=hot(texture(TEXTURE,UV+px*vec2(cos(a),sin(a))*(3.+1.66*float(i))).rgb);
	}
	v+=lamp*(inside?.029:.044);
	float matte=dot(v,vec3(.231,.648,.121));
	v=mix(vec3(matte),v,1.062);
	v*=vec3(.99,.982,.994);
	v+=vec3(.035,.018,.014)*smoothstep(.42,.89,matte);
	float f=length((UV-vec2(.5,.49))*vec2(1.09,.96));
	float rim=smoothstep(.367,.761,f);
	v*=1.-.238*rim;
	if(!inside){
		v.b+=.035*rim+.023*far;
		v.g*=1.-.112*rim;
	}
	COLOR=vec4(v,1.);
}
