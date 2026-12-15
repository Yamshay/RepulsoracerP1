shader_type spatial;
render_mode cull_disabled;
varying vec3 sleeve;
void vertex(){
	sleeve = VERTEX;
}
void fragment(){
	float a = atan(sleeve.y,sleeve.x);
	float u = cos(10.*a+214.*sleeve.z);
	float v = cos(10.*a-214.*sleeve.z);
	float strand = max(u,v)*.5+.5;
	float tracer = smoothstep(.85,.96,cos(a*3.+sleeve.z*8.));
	ALBEDO = mix(vec3(.019,.034,.045)+vec3(.085)*strand,vec3(.22,.34,.39),tracer);
	METALLIC = .48;
	ROUGHNESS = .44-.17*strand;
}
