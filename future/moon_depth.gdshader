shader_type spatial;
render_mode cull_disabled,unshaded;
#include "res://future/verge_wind.gdshaderinc"
void vertex(){
	VERTEX=wind_verge(VERTEX,UV,TIME);
}
void fragment(){
	ALBEDO=vec3(0.);
}
