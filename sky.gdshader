shader_type sky;
uniform int region;
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	p3 += dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float field(vec2 p){
	vec2 i = floor(p), u = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
void sky(){
	vec3 d = EYEDIR;
	float h = max(0.,d.y);
	vec3 sun = normalize(vec3(1.,.17,-.51));
	float l = max(dot(d,sun),0.);
	vec3 dusk = mix(vec3(.57,.42,.49),vec3(1.95,.70,.265),l*l*l);
	vec3 c = mix(dusk,vec3(.098,.16,.34),1.-exp(-h*6.5));
	c *= 1.0-.78*smoothstep(.22,1.,h);
	vec2 p = d.xz/(h+.068)*vec2(1.9,3.5);
	float cloud = field(p)*.56+field(p*2.24)*.25+field(p*5.)*.13+field(p*11.)*.06;
	c = mix(c,c*.45+vec3(.66,.24,.16)*pow(l,9.),smoothstep(.43,.7,cloud)*smoothstep(.01,.2,h));
	c += vec3(1.,.55,.21)*(pow(l,140.)*2.1+smoothstep(.99925,.99939,l)*7.);
	if(region == 1) {
		c=mix(vec3(1.6,.74,.3),vec3(.095,.17,.36),1.-exp(-h*3.6));
		c+=pow(cloud,3.)*vec3(.7,.3,.14)+vec3(1.,.83,.42)*(pow(l,72.)*.7+smoothstep(.9982,.9983,l)*6.);
	} else if(region == 2) {
		c=mix(vec3(.68,1.,1.35),vec3(.026,.15,.37),1.-exp(-h*4.2));
		c+=smoothstep(.38,.67,cloud)*vec3(.48,.58,.66)+pow(l,410.)*1.4;
	}
	vec3 moon = normalize(vec3(-.25,.24,1.));
	float m = distance(d,moon)/.135;
	if (m<1.) {
		float a = max(0., dot(normalize(d-moon*dot(moon,d)),sun)*m+.32*sqrt(1.-m*m));
		c = mix(c,c*.7+vec3(.85,.63,.55)*a+.12*pow(m,12.),.85);
	}
	COLOR = mix(c,vec3(.027,.048,.09),smoothstep(0.,.30,-d.y));
}
