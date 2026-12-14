shader_type canvas_item;
render_mode unshaded;

uniform float lightning : hint_range(0.0, 1.0) = 0.0;
uniform float frame_width = 1.0;

float scatter(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

void fragment() {
	vec2 uv = vec2(.5 + (UV.x-.5)*frame_width,UV.y);
	float offset = uv.x-clamp(uv.x,0.,1.);
	float fold = exp(-19.*abs(offset));
	uv.x -= offset + sign(offset)*(.055*(1.-fold));
	vec3 ink = texture(TEXTURE, uv).rgb*mix(.18,1.,fold);
	float jaw = 1.0 - smoothstep(.55, 1.2, length((uv - vec2(.51,.215))/vec2(.157,.17)));
	float corners = smoothstep(.38,.73,length(uv-vec2(.5,.39)));
	float fire = .5+.5*sin(TIME*1.7+.8*sin(TIME*2.6));
	float window = 1.-smoothstep(.03,.46,distance(uv,vec2(.91,.105)));
	float claw = 1.-smoothstep(.13,.32,abs(abs(uv.x-.5)-.345)+.45*abs(uv.y-.455));
	vec3 lamplight = mix(vec3(.64,.57,.53),vec3(.94,.86,.8),claw*(.64+.22*fire));
	vec3 shade = ink*lamplight*(1.-.37*jaw-.36*corners);
	vec3 flash = vec3(.65,.83,1.)*lightning*(.22+.97*jaw+.86*window+.15*claw);
	// Wind carries the odd ember across the illustration. The type remains still.
	vec2 a = uv*vec2(22.,13.);
	a.y += TIME*.57;
	a.x += .23*sin(TIME*.7+a.y*.71);
	float pick = scatter(floor(a));
	vec2 dust = fract(a)-.5;
	float coal = (1.-smoothstep(.002,.043,length(dust*vec2(1.5,.83))))*step(.86,pick);
	coal *= smoothstep(.1,.32,abs(uv.x-.5))*(.54+.45*sin(pick*98.+TIME*2.7));
	COLOR = vec4(shade + ink*flash + vec3(.92,.31,.09)*coal,1.);
}
