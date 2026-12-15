shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
varying float reach;
void vertex() { reach = VERTEX.z; }
void fragment() {
	ALBEDO = mix(vec3(0.28,0.95,1.),vec3(0.04,0.18,1.0),smoothstep(0.0,0.73,reach));
	ALPHA = 0.98*(1.0-smoothstep(0.0,0.97,reach));
}
