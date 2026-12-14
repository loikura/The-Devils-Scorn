shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D silhouette:filter_nearest,repeat_disable;
uniform bool flip=false;
uniform bool indoors=false;
uniform float length_m;
void vertex(){
	vec2 axis=normalize(INV_VIEW_MATRIX[0].xz);
	vec2 foot=MODEL_MATRIX[3].xz;
	float t=1.-UV.y;
	vec2 cast=vec2(.72,.49);
	if(indoors)cast=.52*normalize(foot-vec2(.0,-4.75)+vec2(.001));
	vec2 v=foot+length_m*(axis*(UV.x-.5)+cast*t);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(v.x,.054,v.y,1.);
}
void fragment(){
	vec2 uv=vec2(flip?1.-UV.x:UV.x,UV.y);
	vec2 k=vec2(.008+.019*(1.-UV.y));
	float mask=texture(silhouette,uv).a*.28+.18*(texture(silhouette,uv+k).a+texture(silhouette,uv-k).a+
	texture(silhouette,uv+vec2(k.x,-k.y)).a+texture(silhouette,uv+vec2(-k.x,k.y)).a);
	ALBEDO=vec3(.048,.039,.115);
	ALPHA=mask*mix(.17,.56,UV.y);
}
