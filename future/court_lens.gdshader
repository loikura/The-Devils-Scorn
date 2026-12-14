shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D scene_image : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform bool inside;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	vec2 p=SCREEN_UV;
	float far=1.-smoothstep(.12,.675,p.y);
	float near=smoothstep(.81,1.,p.y);
	float blur=max(far,near*.88);
	// Sample only the opaque architecture. The actors, particles, shadows
	// and UI are drawn afterwards, so there is no doubled contour.
	vec3 paper=textureLod(scene_image,p,blur*(inside?2.15:3.36)).rgb;
	vec3 halo=textureLod(scene_image,p,4.3).rgb;
	float light=smoothstep(.32,.74,halo.r)*smoothstep(.0,.27,halo.r-halo.b);
	paper+=vec3(.42,.22,.067)*light;
	float corner=length((p-.5)*vec2(1.22,.83));
	float quiet=smoothstep(.32,.704,corner);
	vec3 haze=inside?vec3(.22,.112,.13):vec3(.104,.149,.304);
	paper=mix(paper,haze,far*(.168+.071*sin(p.x*14.+TIME*.28)));
	if(!inside){
		// Under the rose is the warm axis of the composition.
		vec2 u=(p-vec2(.461,.576))*vec2(1.16,1.6);
		paper+=vec3(.106,.043,.012)*exp2(-dot(u,u)*19.);
		float column=p.x+.212*p.y+.008*sin(.28*TIME);
		float rays=exp2(-pow(abs(column-.454),2.)*204.)+.54*exp2(-pow(abs(column-.478),2.)*1087.);
		rays*=smoothstep(.04,.47,p.y)*(1.-smoothstep(.45,.83,p.y));
		paper+=vec3(.051,.085,.127)*rays;
		paper*=vec3(.967,.99,1.113);
		paper+=vec3(.035,.07,.123)*smoothstep(.24,.61,p.y)*(1.-smoothstep(.53,.79,p.y))*(1.-quiet);
	}
	ALBEDO=paper*(1.-quiet*.24);
	ALPHA=1.;
}
