shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
void fragment(){
	vec2 p=UV;
	float x=abs(p.x);
	float y=p.y;
	float fine=texture(grain,p/8.).r;
	float rough=texture(grain,p*vec2(.04,.007)).r;
	float seam = min(abs(fract((x+3.)/6.)-.5)*6.,abs(fract(y/15.)-.5)*15.);
	float sep=1.-smoothstep(.012,.047,seam);
	float longline=1.-smoothstep(.017,.064,abs(x-10.3));
	float tread=1.-smoothstep(.0,2.,abs(x-7.));
	float metal=step(15.5,x);
	float edge=step(16.,x);
	float grate=step(.29,fract(y*1.8))*step(x,17.5)*edge;
	float stripe = (1.-smoothstep(.06,.12,abs(x-15.3))) + step(.78,fract(y/14.))*step(8.88,x)*step(x,9.02);
	vec3 asphalt=vec3(.055,.071,.094)*(.59+fine*.38+rough*.55-.22*tread);
	ALBEDO = mix(asphalt,vec3(.16,.19,.24)*(.76-.61*grate),metal)*(1.-.64*sep-.5*longline)+vec3(.46,.5,.55)*stripe;
	METALLIC=.28+metal*.36;
	ROUGHNESS=.31+.18*fine+.07*rough-.08*tread;
	EMISSION=vec3(.015,.16,.23)*exp((x-19.)*.64)*(.65+.35*cos(y*.52));
	SPECULAR=.47;
}
