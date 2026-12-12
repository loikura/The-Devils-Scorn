shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 stone : source_color;
uniform vec3 meadow : source_color;
uniform bool etched = false;
uniform bool planks = false;
uniform float extent = 87.;
varying vec3 p;
float dot_noise(vec2 uv) {
	vec3 v = fract(vec3(uv.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float value_noise(vec2 p0){
	vec2 i=floor(p0);
	vec2 f=fract(p0);
	f=f*f*(3.-2.*f);
	return mix(mix(dot_noise(i),dot_noise(i+vec2(1.,0.)),f.x),
		mix(dot_noise(i+vec2(0.,1.)),dot_noise(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 uv=p.xz;
	float rough=value_noise(uv*4.);
	float grain=dot_noise(floor(uv*57.));
	float bank=uv.y+.49*sin(uv.x*.398)+.28*sin(uv.x*.956+1.4);
	float band=abs(bank)+.5*(rough-.5)+.42*(value_noise(uv*1.61)-.5)+.1*grain;
	vec3 tint;
	if(planks){
		vec2 tile=uv*vec2(.63,2.);
		tile.x+=.47*mod(floor(tile.y),2.);
		vec2 cell=abs(fract(tile)-.5);
		float rim=smoothstep(.465,.497,max(cell.x,cell.y));
		float pattern=value_noise(vec2(uv.x*1.16,uv.y*19.3));
		float bolt=1.-smoothstep(.035,.065,length((cell-vec2(.416,.334))*vec2(2.,1.)));
		tint=stone*(.94+.18*dot_noise(floor(tile))-.19*rim+.10*pattern-.22*bolt);
	} else {
		float cap=max(max(-p.x-5.5,p.x-extent-5.5),0.);
		float border=length(vec2(cap*1.22,p.z))+.13*(rough-.5);
		if(border>9.1) discard;
		band = length(vec2(cap,band));
		vec2 cells = uv*vec2(.845,1.74)+vec2(.17*sin(uv.y*2.09),.07*sin(uv.x*3.58));
		cells.x+=.5*mod(floor(cells.y),2.);
		float shade=dot_noise(floor(cells));
		vec2 corner=abs(fract(cells)-.5);
		float stone_edge=max(corner.x,corner.y)+.89*max(0.,corner.x+corner.y-.768)+rough*.042;
		float slab=1.-smoothstep(.45,.5,stone_edge);
		float wear=.5+.5*smoothstep(.3,.78,value_noise(uv*.44));
		vec3 soil=stone*(.884+(.066+shade*.12)*slab+.067*rough+.069*wear);
		soil *= 1.-.122*smoothstep(2.,3.64,band);
		float cart=abs(abs(bank)-1.36)+.05*rough;
		soil *= 1.-.057*(1.-smoothstep(.07,.21,cart));
		float tufts=value_noise(uv*1.56)*.45+.55*value_noise(uv*.61);
		vec3 grass=meadow*(.912+.186*smoothstep(.25,.68,tufts)+rough*.042);
		grass+=vec3(.019,.017,.008)*smoothstep(.605,.67,tufts);
		grass*=1.-.108*smoothstep(5.41,7.62,band);
		float limit=3.419+.259*sin(uv.x*1.51)+.182*(rough-.5);
		tint=mix(soil,grass,smoothstep(limit-.16,limit+.22,band));
		tint=mix(tint,meadow,smoothstep(7.68,9.079,border));
	}
	float light=value_noise(uv*.218 + vec2(TIME*.077,.0));
	tint*=.894+.153*smoothstep(.34,.64,light);
	tint+=(grain-.5)*.032;
	if(etched) tint=vec3(dot(tint,vec3(.2,.7,.1)));
	ALBEDO=tint;
}
