shader_type canvas_item;
render_mode unshaded;

uniform float lightning : hint_range(0.0, 1.0) = 0.0;
uniform float frame_width = 1.0;

void fragment() {
	vec2 uv = vec2(.5 + (UV.x-.5)*frame_width,UV.y);
	// Continue the velvet at both edges on ultrawide screens, preserving the face.
	float offset = uv.x-clamp(uv.x,0.,1.);
	float fold = exp(-19.*abs(offset));
	uv.x -= offset + sign(offset)*(.055*(1.-fold));
	vec3 ink = texture(TEXTURE, uv).rgb*mix(.22,1.,fold);
	float jaw = 1.0 - smoothstep(0.4, 1.1, length((uv - vec2(0.5, 0.365)) / vec2(0.13, 0.14)));
	float edge = smoothstep(0.45, 0.76, length(uv-vec2(0.5,0.38)));
	float shade = (1.-smoothstep(.115,.235,abs(uv.x-.5))) * smoothstep(.43,.57,uv.y);
	float ambient = 1.0 - .39*jaw - .32*edge - .39*shade;
	vec3 light = vec3(ambient) + lightning * (jaw * vec3(0.58, 0.61, 0.66) + vec3(.09,.12,.17));
	COLOR = vec4(ink * light, 1.0);
}
