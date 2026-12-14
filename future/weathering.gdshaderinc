// World-space surface relief. Procedural chipped margins follow the individual
// stones. Drips cross several courses. Bark uses coordinates along each limb.
float dither_cell(vec2 a){
	vec3 r=fract(vec3(a.xyx)*vec3(.1031,.103,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.x+r.y)*r.z);
}
float vellum(vec2 p){
	vec2 c=floor(p),w=fract(p);
	w=w*w*(3.-2.*w);
	return mix(mix(dither_cell(c),dither_cell(c+vec2(1,0)),w.x),
		mix(dither_cell(c+vec2(0,1)),dither_cell(c+1.),w.x),w.y);
}
vec3 blackthorn(vec3 color,vec2 bark,float ht){
	vec2 p=floor(bark*54.)/54.;
	// Bark plates split at the knots and catch a thin cold edge.
	float twist=vellum(p*vec2(4.51,1.8));
	vec2 q=p*vec2(2.76,1.37);
	q.x+=.118*sin(q.y*2.6)+.26*twist;
	vec2 pit=fract(q)-.5;
	float knot=length(pit)*1.66;
	float curl=sin(knot*16.)*(1.-smoothstep(.06,.63,knot));
	float u=q.x+.24*pit.x*(1.-smoothstep(.0,.47,knot))+.021*curl;
	float grain=vellum(vec2(42.*u,q.y*8.3));
	float v=u*5.24+.19*grain+.17*sin(p.y*4.86);
	float angle=fract(v);
	float split=1.-smoothstep(.026,.162,angle);
	float lip=smoothstep(.15,.32,angle)*(1.-smoothstep(.25,.4,angle));
	float patch=vellum(p*vec2(9.31,4.134));
	float chips=dither_cell(floor(p*54.));
	float moss=smoothstep(.42,.69,.5*patch+.32*twist+.18*chips+.32*(1.-smoothstep(.11,1.36,ht)));
	float wear=.68+.38*patch+.47*grain-.74*split+.43*lip-.21*curl-.55*(1.-smoothstep(.04,.16,knot));
	vec3 dry=color*max(.22,wear)+vec3(.115,.083,.07)*lip*step(.58,grain);
	vec3 rot=vec3(.106,.19,.174)*(.49+.85*chips+.61*grain);
	return mix(dry,rot,.81*moss);
}
vec3 old_oak(vec3 color,vec2 timber_face){
	vec2 uv=floor(timber_face*55.)/55.;
	float knot=vellum(uv*vec2(4.22,1.65));
	float band=uv.x+.042*knot+.011*sin(uv.y*5.13);
	float line=vellum(vec2(band*76.,uv.y*4.74));
	float planks=fract((uv.x+.009*knot)*3.34);
	float crack=(1.-smoothstep(.02,.093,planks))+.66*step(.82,line)*smoothstep(.22,.56,knot);
	float worn=vellum(uv*vec2(17.,2.34));
	float grain=.46+.37*knot+.45*line+.28*worn-.52*crack+.24*step(.94,planks);
	return mix(color*max(.19,grain),vec3(.142,.166,.202),smoothstep(.6,.97,worn)*.64);
}
vec3 vesper_stone(vec3 color,vec2 face,float ht){
	vec2 f=floor(face*44.)/44.;
	float coat=vellum(f*vec2(1.886,1.213));
	float wet=vellum(f*vec2(7.73,.942));
	float grit=dither_cell(floor(f*44.));
	float pock=vellum(f*vec2(12.96,15.44));
	vec2 blocks=f*vec2(1.163,2.68);
	blocks.x+=.5*mod(floor(blocks.y),2.)+.064*floor(coat*3.);
	vec2 tile=floor(blocks);
	float r=dither_cell(tile);
	vec2 inner=fract(blocks);
	vec2 d=min(inner,1.-inner)*vec2(1.75,1.);
	float joint=min(d.x,d.y);
	float chip=.029+.097*smoothstep(.57,.87,pock+.115*grit);
	float round_corner=.12*(1.-smoothstep(.04,.24,length(d)));
	float edge=joint-round_corner-chip;
	float cement=1.-smoothstep(-.013,.028,edge);
	float face_light=step(.50,inner.y)+step(.61,inner.x)*.24;
	float lip=(1.-smoothstep(.023,.074,abs(edge-.031)))*face_light;
	float scar=abs(inner.x-.5-.25*sin(r*17.)-.30*(inner.y-.47)-.165*(pock-.44));
	float fissure=(1.-smoothstep(.004,.039,scar))*step(.78,r)*smoothstep(.21,.69,inner.y);
	float scab=step(.76,pock)*step(.56,grit);
	float stain=.26*coat+.17*pock+.46*wet+.11*grit;
	float algae=smoothstep(.58,.764,stain+.246*(1.-smoothstep(.06,1.42,ht)));
	float salt=smoothstep(.64,.793,coat*.62+pock*.19+grit*.19);
	float dust=.84+.38*r+.235*(grit-.5)+.249*(pock-.5)+.22*(coat-.5);
	dust*=1.-.34*smoothstep(.47,.91,wet);
	dust+=.28*lip-.41*fissure-.21*scab;
	vec3 stone=color*dust+vec3(.143,.122,.105)*salt;
	stone=mix(stone,vec3(.097,.076,.138)*(.88+.42*pock),cement*.83);
	stone=mix(stone,vec3(.124,.220,.181)*(.49+grit*.86+pock*.55),algae*.79);
	return stone*(.78+.22*smoothstep(.01,.97,ht));
}

