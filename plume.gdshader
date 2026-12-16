shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float flare;
uniform float shift;
uniform vec3 tint;
varying float reach;
varying vec2 radial;
void vertex(){ reach=VERTEX.z; radial=VERTEX.xy; }
void fragment(){
	float a = atan(radial.y,radial.x+.00001);
	float streak = sin(13.*a + reach*5. - TIME*5.) * sin(7.*a - reach*7. + TIME*8.);
	float pulse = pow(.5+.5*cos(reach*24.-TIME*4.+streak*.65),3.);
	float shock = .66+.28*pulse+.16*streak;
	vec3 col = mix(tint,vec3(1.,.38,.045),shift*.87);
	ALBEDO = (col+vec3(.035,.06,.12)*flare)*(.95+flare*.87)*shock+vec3(.18)*pow(1.-reach,3.);
	ALPHA = (1.-smoothstep(.0,.99,reach))*(.48+.14*sin(TIME*36.-reach*48.+streak*3.));
}
