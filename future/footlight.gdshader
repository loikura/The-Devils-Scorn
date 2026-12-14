shader_type spatial;
render_mode cull_disabled, specular_disabled,ambient_light_disabled,fog_disabled;
uniform sampler2D drawing:source_color,filter_nearest,repeat_disable;
uniform bool inside=false;
uniform bool lead=false;
varying float warmth;
varying vec3 moon;

float hit(vec2 pos,vec2 lamp){
	vec2 u=pos-lamp;
	float fall=max(.0,1.-.054*dot(u,u));
	return fall*fall;
}

void vertex(){
	// Maintain the same silhouette from the scene camera and the shadow camera.
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 w=base+MAIN_CAM_INV_VIEW_MATRIX[0].xyz*VERTEX.x+MAIN_CAM_INV_VIEW_MATRIX[1].xyz*VERTEX.y;
	MODELVIEW_MATRIX=VIEW_MATRIX;
	VERTEX=w;
	vec2 p=base.xz;
	if(inside)warmth=hit(p,vec2(.0,-4.7))+hit(p,vec2(-5.5,.6))+hit(p,vec2(0.,5.6));
	else{
		warmth=hit(p,vec2(-4.38,13.8))+hit(p,vec2(5.42,13.8))+hit(p,vec2(-2.28,5.5))+hit(p,vec2(4.52,.4));
		warmth+=hit(p,vec2(-2.98,-7.))+hit(p,vec2(17.52,2.7))+hit(p,vec2(-18.48,1.))+hit(p,vec2(-7.48,-10.));
		warmth+=hit(p,vec2(-15.76,9.08))+hit(p,vec2(-15.94,-9.37))+hit(p,vec2(10.06,8.63))+hit(p,vec2(.0,-14.84));
		warmth+=hit(p,vec2(15.,-11.))+hit(p,vec2(0.,17.47))+hit(p,vec2(22.05,1.));
	}
	warmth=clamp(warmth,.0,1.);
}
void fragment(){
	vec4 ink=texture(drawing,UV);
	if (ink.a<.45)discard;
	vec2 shift=vec2(.012,.012);
	float edge=1.-texture(drawing,UV-shift).a;
	float opposite=1.-texture(drawing,UV+vec2(shift.x,-shift.y)).a;
	float foot=1.-.23*smoothstep(.76,1.,UV.y);
	vec3 cold=lead?vec3(.826,.797,.863):vec3(.706,.69,.797);
	if(inside)cold+=vec3(.054,.044,.02);
	float wick=warmth*(.94+.06*sin(TIME*4.25));
	vec3 paper=ink.rgb*mix(cold,vec3(.976,.836,.733),wick)*foot;
	paper+=vec3(.027,.021,.042)*(1.-UV.y)+vec3(.26,.133,.035)*wick*opposite;
	moon=(ink.rgb*vec3(.062,.093,.105)+vec3(.12,.19,.21)*edge*(1.-UV.y))*(1.-wick*.83);
	if(inside){paper+=moon*.6;moon=vec3(0.);}
	if(!OUTPUT_IS_SRGB){
		moon=pow(paper+moon,vec3(2.2))-pow(paper,vec3(2.2));
		paper=pow(paper,vec3(2.2));
	}
	EMISSION=paper;
	ALBEDO=vec3(1.);
}
void light(){
	if(LIGHT_IS_DIRECTIONAL)DIFFUSE_LIGHT+=moon*ATTENUATION;
}
