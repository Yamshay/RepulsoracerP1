shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float flare;
uniform float shift;
varying float reach;
void vertex(){reach=VERTEX.z;}
void fragment(){
	float wave=.75+.25*cos(reach*26.-TIME*42.);
	vec3 col=mix(vec3(.11,.42,1.),vec3(.16,.93,1.),flare);
	col=mix(col,vec3(1.,.39,.08),shift);
	ALBEDO=col*(1.4+flare*1.9)*wave+vec3(.48)*(1.-reach);
	ALPHA=1.-smoothstep(.12,1.,reach);
}
