vec3 wind_verge(vec3 v,vec2 key,float t){
	if(key.x>7.5 && key.x<8.5){
		float phase=v.x*.94+v.z*.58+1.68*t;
		float breeze=.54*sin(phase)+.31*sin(v.z*2.17+3.16*t)+.15*cos(v.x+2.3*t);
		float tip=smoothstep(.04,.42,v.y);
		v.x+=.081*tip*breeze;
		v.z+=.034*tip*cos(phase);
	}
	return v;
}
