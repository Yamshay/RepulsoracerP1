shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 hue;
uniform float pulse;
uniform float flex;
float hash(float v){return fract(sin(v*23.39)*4351.7);}
float noise(float v){return mix(hash(floor(v)),hash(ceil(v)),fract(v))-.5;}
void fragment(){
	float x=UV.x;
	float y=UV.y-.5;
	float amp=sin(x*3.14159);
	float t=TIME*8.;
	float core=0.;
	float halo=0.;
	for(int i=0;i<5;i++){
		float j=float(i);
		float v=x*9.+j*63.+t*(j+1.)*.46;
		float offset=(.12+.05*flex+j*.064)*amp*(noise(v)+.48*noise(v*2.9)+.23*noise(v*7.1));
		float d=abs(y-offset);
		core+=exp(-d*(i==0?79.:190.))*(i==0?2.3:.74);
		halo+=exp(-d*21.)*.32;
	}
	float spark=exp(-length(vec2(min(x,1.-x)*2.,y))*13.);
	ALBEDO=(core*vec3(.64,.76,1.)+hue*(halo*1.85+core+spark*4.))*(1.+pulse*.56);
	ALPHA=smoothstep(.0,.12,.5-abs(y));
}
