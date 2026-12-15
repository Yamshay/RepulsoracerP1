shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
varying vec3 wn;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=MODEL_NORMAL_MATRIX*NORMAL;
}
float hash(vec2 p) {
	vec3 r=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.x+r.y)*r.z);
}
void fragment(){
	vec3 n = normalize(wn);
	float face = abs(n.y);
	vec2 q=vec2(dot(pos.xz,vec2(-n.z,n.x)),pos.y)/vec2(2.1,3.25);
	vec2 id=floor(q);
	vec2 f=fract(q);
	float panel = smoothstep(.02,.08,f.x)*(1.-smoothstep(.9,.99,f.x))*smoothstep(.19,.24,f.y)*(1.-smoothstep(.68,.76,f.y));
	float room=hash(id+floor(pos.xz/140.));
	float band=step(.19,fract(q.y/9.));
	float lit = smoothstep(.69,.88,room)*band;
	float ribs=step(.1,fract(q.x*.20));
	float glass = panel*ribs*step(face,.5);
	ALBEDO = pow(COLOR.rgb,vec3(2.2))*(.58+.52*ribs+.15*band)*(1.-.61*glass);
	METALLIC=.54;
	ROUGHNESS=.26+.17*(1.-glass);
	vec3 neon=mix(vec3(.28,.65,1.),vec3(1.,.67,.32),step(.45,hash(floor(id/vec2(7,4)))));
	float dist=length(VERTEX);
	float windows=mix(glass*lit,.071,smoothstep(400.,1000.,dist));
	EMISSION=neon*windows*(.25+room*.75)+vec3(.018,.033,.065)*smoothstep(50.,450.,dist);
}
