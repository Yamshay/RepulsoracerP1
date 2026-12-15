shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
	ALBEDO = vec3(0.008,0.012,0.023);
	ALPHA = 0.67*(1.0-smoothstep(0.35,1.0,length(UV*2.0-1.0)));
}
