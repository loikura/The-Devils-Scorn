shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 stone : source_color;
uniform vec3 meadow : source_color;
uniform bool etched = false;
uniform bool planks = false;
uniform float extent = 87.;
uniform sampler2D paths : filter_linear, repeat_disable;
uniform bool digital = false;
uniform bool border = false;
uniform int district = 0;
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
		float coast=length(vec2(cap*2.7,p.z))+.13*(rough-.5);
		if(coast>16.3) discard;
		float bank=texture(paths,vec2((p.x+13.)/(extent+26.),(p.z+20.)/40.)).r*5.;
		float band=bank+.34*(rough-.5)+.17*(value_noise(uv*1.61)-.5)+.06*grain;
		vec2 cells = uv*vec2(.845,1.74)+vec2(.17*sin(uv.y*2.09),.07*sin(uv.x*3.58));
		cells.x+=.5*mod(floor(cells.y),2.);
		float shade=dot_noise(floor(cells));
		vec2 corner=abs(fract(cells)-.5);
		float stone_edge=max(corner.x,corner.y)+.89*max(0.,corner.x+corner.y-.768)+rough*.042;
		float slab=1.-smoothstep(.45,.5,stone_edge);
		float wear=.5+.5*smoothstep(.3,.78,value_noise(uv*.44));
		vec3 soil=stone*(.884+(.066+shade*.12)*slab+.067*rough+.069*wear);
		soil *= 1.-.122*smoothstep(1.4,2.34,band);
		float cart=abs(abs(bank)-1.36)+.05*rough;
		soil *= 1.-.057*(1.-smoothstep(.07,.21,cart));
		float tufts=value_noise(uv*1.56)*.45+.55*value_noise(uv*.61);
		vec3 grass=meadow*(.912+.186*smoothstep(.25,.68,tufts)+rough*.042);
		grass+=vec3(.019,.017,.008)*smoothstep(.605,.67,tufts);
		grass*=1.-.108*smoothstep(2.41,4.62,band);
		float limit=2.19+.09*sin(uv.x*1.51)+.106*(rough-.5);
		tint=mix(soil,grass,smoothstep(limit-.16,limit+.22,band));
		if(digital){
			float wave=.5+.5*cos(uv.x*1.91+uv.y*1.18-TIME*2.3);
			float stripe=1.-smoothstep(.01,.052,abs(bank-1.88));
			tint+=vec3(.12,.47,.37)*stripe*(.32+.68*wave);
			// A moving clock signal is anchored to the pavement, not to the camera.
			vec2 loc=uv*vec2(2.35,.98);
			float bus=dot_noise(vec2(floor(loc.x),98.));
			loc.y+=bus*146.+TIME*(1.7+bus*1.1);
			float dot_=dot_noise(floor(loc));
			float level=fract(loc.y*.067);
			vec2 bits=abs(fract(loc)-.5);
			float zero=abs(length(bits*vec2(1.36,.88))-.262);
			float one=max(bits.x*.88,bits.y-.249);
			float font=1.-smoothstep(.025,.064,dot_>.47?zero:one);
			float gain=smoothstep(.08,.98,level)*smoothstep(.24,.38,bus);
			vec3 signal=mix(vec3(.09,.48,.42),vec3(.59,1.,.79),smoothstep(.84,.999,level));
			tint+=signal*font*gain*(.093+.51*smoothstep(1.95,2.3,band));
		}
		if(border){
			vec3 trim=vec3(.67,.41,.18);
			float inlay=1.-smoothstep(.012,.037,abs(bank-1.54));
			tint=mix(tint,trim,inlay*.45);
			tint*=vec3(1.04,.77,.75)+smoothstep(1.5,1.6,bank)*vec3(-.04,.23,.25);
		}
		if(district==3){
			// Thin roots and moss in the joints of the graveyard stones.
			vec2 roots = uv * vec2(.64,.88);
			float veins = value_noise(roots+rough*.078);
			float moss = 1.-smoothstep(.03,.057,abs(veins-.46));
			tint*=1.-.19*moss*(1.-.78*slab);
			float dapple = value_noise(uv*.47+vec2(.04*sin(TIME*.66),.14));
			tint *= .69+.37*smoothstep(.18,.85,dapple);
			tint += vec3(.018,.033,.024)*moss*step(2.28,band);
		} else if(district==1) {
			float soot=value_noise(uv*.193);
			tint *= .77+.28*smoothstep(.15,.75,soot);
			float dust=smoothstep(.74,.85,tufts)*smoothstep(.86,.98,grain);
			tint+=vec3(.45,.113,.02)*dust;
		} else if(district==5 || district==9) {
			// Orbit rings and soft lunar ripples over the two different night skies.
			float moon=length(vec2(mod(uv.x+8.,16.)-8.,uv.y));
			float r=moon*(district==5?1.17:.72);
			float track=abs(fract(r+sin(moon*2.-TIME)*.034)-.5);
			float crest = 1.-smoothstep(.012,.061,track);
			float glow = .57+.39*sin(r*1.8-TIME*.83);
			tint+=vec3(.078,.115,.159)*crest*glow*smoothstep(2.,3.2,band);
		} else if(district==8){
			float bands = smoothstep(.78,.99,cos(uv.x*2.52-uv.y*.79));
			tint*=1.-.14*bands;
		}
		tint=mix(tint,meadow,smoothstep(14.68,16.29,coast));
	}
	float light=value_noise(uv*.218 + vec2(TIME*.077,.0));
	tint*=.894+.153*smoothstep(.34,.64,light);
	tint+=(grain-.5)*.032;
	if(etched) tint=vec3(dot(tint,vec3(.2,.7,.1)));
	ALBEDO=tint;
}
