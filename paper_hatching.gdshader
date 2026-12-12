shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
uniform float width = .007;
uniform bool etched = false;
uniform int motion = 0;
void vertex(){
	// UV carries the mechanism and travel in world units, baked at assembly.
	if (UV.x>.5) {
		float phase=UV.y;
		if (UV.x<1.5) VERTEX.y+=phase*(.15+.177*sin(TIME*.92));
		else if (UV.x<2.5) VERTEX.y+=phase*.254*sin(TIME*1.39);
		else if (UV.x<3.5) VERTEX.xy+=phase*vec2(.11*cos(TIME*.82),.154*sin(TIME*1.53));
		else if (UV.x<4.5) VERTEX.xyz+=phase*vec3(2.278*cos(TIME*.50),.623*cos(TIME*.50)+.26*sin(TIME*.50),-2.271*sin(TIME*.50));
		else if (UV.x<5.5) {
			float run=sin(TIME*.86)*phase;
			VERTEX.xy+=vec2(run,run*.241+.034*abs(sin(14.*run)));
		}
		else if (UV.x<6.5) VERTEX.xy+=phase*vec2(.187*sin(TIME*1.01),.113*cos(TIME*1.51));
	}
	if(motion==1) {
		VERTEX.y += .142*sin(TIME*1.3 + VERTEX.x*.8 + VERTEX.z*.3);
		VERTEX.x += .167*cos(TIME*.91 + VERTEX.z);
	}
	VERTEX += NORMAL*width;
}
void fragment(){
	vec3 ink = etched ? vec3(.087,.074,.08) : vec3(.19,.128,.19)+COLOR.rgb*.13;
	ALBEDO = OUTPUT_IS_SRGB?ink:pow(ink,vec3(2.2));
}
