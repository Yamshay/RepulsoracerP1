shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
float line(float d,float w,float aa){
	return 1.-smoothstep(w,w+aa,abs(d));
}
void fragment(){
	vec2 p=UV;
	float x=abs(p.x);
	float aa=clamp(fwidth(p.x),.012,.20);
	float ay=clamp(fwidth(p.y),.025,.35);
	float u=abs(mod(x+3.5,7.)-3.5);
	float v=abs(mod(p.y+floor(x/7.+.5)*6.,24.)-12.);
	float seam=max(line(u-3.5,.022,aa),line(v-12.,.028,ay));
	float channel=line(u-3.23,.083,aa);
	float dash=line(v-8.,1.68,ay)*channel;
	float brushed=texture(grain,p*vec2(2.,.035)).r;
	vec3 ceramic=mix(vec3(.17,.246,.32),vec3(.25,.35,.44),brushed*.63+.23*step(3.5,x));
	vec3 insert=vec3(.034,.074,.125);
	ALBEDO=mix(ceramic,insert,max(seam,channel*.78));
	float edge=line(x-18.3,.11,aa);
	ALBEDO=mix(ALBEDO,vec3(.66,.84,.88),edge);
	EMISSION=vec3(.04,.51,.72)*(dash+.48*edge);
	ROUGHNESS=.51+.14*brushed-.14*channel;
	METALLIC=.36+.22*channel;
	SPECULAR=.32;
}
