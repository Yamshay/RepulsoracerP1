shader_type spatial;
varying vec2 wp;
void vertex(){ wp=VERTEX.xz; }
void fragment(){
	float ripples = .5+.25*sin(wp.y*1.1+sin(wp.x*.5)+TIME)+.25*sin(wp.y*.48+wp.x*.14-TIME*.4);
	ALBEDO = mix(vec3(.012,.098,.175),vec3(.047,.28,.35),ripples);
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(vec3(.04*sin(wp.x),1.,.15*ripples)),0.)).xyz);
	ROUGHNESS=.21;
	METALLIC=.48;
}
