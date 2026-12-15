shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float strength = 3.0;
void fragment(){
	ALBEDO = pow(COLOR.rgb,vec3(2.2))*strength;
}
